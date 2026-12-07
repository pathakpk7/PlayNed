"""Service layer for Perception Arena modes, progression, achievements, ghost challenges, tournaments, and leaderboards."""

import hashlib
import json
import random
import string
import time
import uuid
from datetime import datetime, timedelta, timezone
from typing import Any, Dict, List, Optional, Tuple
from sqlalchemy.orm import Session

from backend.app.games.perception_arena.challenges import get_challenge, list_challenges
from backend.app.games.perception_arena.config import (
    ACHIEVEMENTS_CATALOG,
    ARENA_CONFIG,
    CHALLENGE_IDS,
    DIFFICULTY_LEVELS,
    SKILL_ATTRIBUTE_LABELS,
    SURVIVAL_MAX_HP,
    SURVIVAL_STARTING_HP,
    WEEKEND_THEMES,
    calculate_level_from_xp,
)
from backend.app.games.perception_arena.models import (
    DBPerceptionAchievement,
    DBPerceptionAttempt,
    DBPerceptionDailyAttempt,
    DBPerceptionDailyChallenge,
    DBPerceptionGhostAttempt,
    DBPerceptionGhostChallenge,
    DBPerceptionLeaderboard,
    DBPerceptionPlayerStats,
    DBPerceptionSession,
    DBPerceptionTournament,
    DBPerceptionTournamentParticipant,
)

# Simple in-memory rate limit tracker: (player_id, bucket) -> list[timestamps]
_RATE_BUCKETS: Dict[Tuple[str, str], List[float]] = {}


def check_rate_limit(player_id: str, bucket: str, max_calls: int = 40, window_seconds: int = 60) -> None:
    now = time.time()
    key = (player_id, bucket)
    calls = [t for t in _RATE_BUCKETS.get(key, []) if now - t < window_seconds]
    if len(calls) >= max_calls:
        raise ValueError("Rate limit exceeded. Please wait a moment before submitting again.")
    calls.append(now)
    _RATE_BUCKETS[key] = calls


def get_utc_today_str() -> str:
    return datetime.now(timezone.utc).strftime("%Y-%m-%d")


def get_utc_weekend_key(dt: Optional[datetime] = None) -> str:
    ref = dt or datetime.now(timezone.utc)
    iso = ref.isocalendar()
    return f"{iso.year}-W{iso.week:02d}"


def _difficulty_for_index(base_diff: str, idx: int, escalate: bool = False) -> str:
    if not escalate:
        return base_diff if base_diff in DIFFICULTY_LEVELS else "medium"
    start_idx = DIFFICULTY_LEVELS.index(base_diff) if base_diff in DIFFICULTY_LEVELS else 0
    target_idx = min(len(DIFFICULTY_LEVELS) - 1, start_idx + (idx // 3))
    return DIFFICULTY_LEVELS[target_idx]


def _generate_rounds(
    *,
    seed: str,
    game_ids: List[str],
    difficulty: str,
    escalate: bool = False,
    start_index: int = 0,
) -> List[Dict[str, Any]]:
    rounds: List[Dict[str, Any]] = []
    for offset, gid in enumerate(game_ids):
        r_idx = start_index + offset
        ch = get_challenge(gid)
        if not ch:
            raise ValueError(f"Unknown perception challenge '{gid}'.")
        diff = _difficulty_for_index(difficulty, r_idx, escalate=escalate)
        rounds.append(ch.generate_round(seed=seed, difficulty=diff, round_index=r_idx))
    return rounds


def _sanitize_rounds_item(round_spec: Dict[str, Any]) -> Dict[str, Any]:
    ch = get_challenge(round_spec["gameId"])
    if not ch:
        return {}
    return ch.sanitize_round_for_client(round_spec)


# ==============================================================================
# DAILY & WEEKEND CHALLENGES
# ==============================================================================


def get_or_create_daily_challenge(db: Session, utc_date: Optional[str] = None) -> DBPerceptionDailyChallenge:
    date_str = utc_date or get_utc_today_str()
    existing = (
        db.query(DBPerceptionDailyChallenge)
        .filter(DBPerceptionDailyChallenge.challenge_date == date_str)
        .first()
    )
    if existing:
        return existing

    seed = hashlib.sha256(f"playned_perception_daily_{date_str}".encode("utf-8")).hexdigest()[:16]
    # All 8 challenges every day in deterministic order, progressive difficulty
    rng = random.Random(int(seed, 16))
    ordered_games = list(CHALLENGE_IDS)
    rng.shuffle(ordered_games)

    rounds: List[Dict[str, Any]] = []
    for idx, gid in enumerate(ordered_games):
        diff = "easy" if idx < 2 else ("medium" if idx < 5 else ("hard" if idx < 7 else "expert"))
        ch = get_challenge(gid)
        if ch:
            rounds.append(ch.generate_round(seed=seed, difficulty=diff, round_index=idx))

    daily = DBPerceptionDailyChallenge(
        challenge_date=date_str,
        seed=seed,
        rounds_json=json.dumps(rounds),
        created_at=datetime.now(timezone.utc),
    )
    db.add(daily)
    db.commit()
    db.refresh(daily)
    return daily


def compute_daily_streaks(db: Session, player_id: str) -> Tuple[int, int]:
    attempts = (
        db.query(DBPerceptionDailyAttempt)
        .filter(DBPerceptionDailyAttempt.player_id == player_id)
        .order_by(DBPerceptionDailyAttempt.challenge_date.desc())
        .all()
    )
    if not attempts:
        return 0, 0

    dates = sorted({a.challenge_date for a in attempts}, reverse=True)
    parsed = [datetime.strptime(d, "%Y-%m-%d").date() for d in dates]
    today = datetime.now(timezone.utc).date()

    best = 1
    run = 1
    for i in range(1, len(parsed)):
        if (parsed[i - 1] - parsed[i]).days == 1:
            run += 1
            best = max(best, run)
        else:
            run = 1

    current = 0
    if (today - parsed[0]).days <= 1:
        current = 1
        for i in range(1, len(parsed)):
            if (parsed[i - 1] - parsed[i]).days == 1:
                current += 1
            else:
                break

    return current, best


def get_daily_overview(db: Session, player_id: Optional[str] = None, utc_date: Optional[str] = None) -> Dict[str, Any]:
    date_str = utc_date or get_utc_today_str()
    daily = get_or_create_daily_challenge(db, date_str)
    rounds = json.loads(daily.rounds_json)

    attempt = None
    current_streak = 0
    best_streak = 0
    global_rank = None
    previous_days: List[Dict[str, Any]] = []

    if player_id:
        attempt = (
            db.query(DBPerceptionDailyAttempt)
            .filter(
                DBPerceptionDailyAttempt.challenge_date == date_str,
                DBPerceptionDailyAttempt.player_id == player_id,
            )
            .first()
        )
        current_streak, best_streak = compute_daily_streaks(db, player_id)
        past = (
            db.query(DBPerceptionDailyAttempt)
            .filter(DBPerceptionDailyAttempt.player_id == player_id)
            .order_by(DBPerceptionDailyAttempt.challenge_date.desc())
            .limit(10)
            .all()
        )
        previous_days = [
            {
                "challengeDate": p.challenge_date,
                "totalScore": p.total_score,
                "averageAccuracy": round(p.average_accuracy, 1),
                "totalTimeMs": p.total_time_ms,
                "gameScores": json.loads(p.game_scores_json or "{}"),
            }
            for p in past
        ]

    leaderboard = get_leaderboard(db, scope="daily", challenge_date=date_str, page=1, page_size=25)["entries"]
    if player_id and attempt:
        for row in leaderboard:
            if row["playerId"] == player_id:
                global_rank = row["rank"]
                break

    return {
        "challengeDate": date_str,
        "totalChallenges": len(rounds),
        "maxPossibleScore": int(ARENA_CONFIG["daily_max_score"]),
        "gamesOrder": [{"gameId": r["gameId"], "difficulty": r["difficulty"]} for r in rounds],
        "completed": attempt is not None,
        "canSubmitOfficial": attempt is None,
        "officialScore": attempt.total_score if attempt else None,
        "officialAccuracy": round(attempt.average_accuracy, 1) if attempt else None,
        "gameScores": json.loads(attempt.game_scores_json or "{}") if attempt else {},
        "globalRank": global_rank,
        "currentStreak": current_streak,
        "bestStreak": best_streak,
        "previousResults": previous_days,
        "leaderboard": leaderboard,
    }


def get_weekend_overview(db: Session, player_id: Optional[str] = None) -> Dict[str, Any]:
    now = datetime.now(timezone.utc)
    week_key = get_utc_weekend_key(now)
    theme_idx = abs(hash(week_key)) % len(WEEKEND_THEMES)
    theme = WEEKEND_THEMES[theme_idx]
    is_weekend_window = now.weekday() >= 4  # Fri-Sun active window (or playable anytime in demo with weekend tag)

    lb = get_leaderboard(db, scope="weekend", weekend_key=week_key, page=1, page_size=20)["entries"]
    completed = False
    if player_id:
        completed = (
            db.query(DBPerceptionLeaderboard)
            .filter(
                DBPerceptionLeaderboard.mode == "weekend",
                DBPerceptionLeaderboard.weekend_key == week_key,
                DBPerceptionLeaderboard.player_id == player_id,
            )
            .first()
            is not None
        )

    return {
        "weekendKey": week_key,
        "theme": theme,
        "isActiveWindow": True,
        "isOfficialWeekendDays": is_weekend_window,
        "completed": completed,
        "leaderboard": lb,
    }


# ==============================================================================
# PLAYER STATS, SKILL RADAR & ACHIEVEMENTS
# ==============================================================================


def _get_or_create_player_stats(db: Session, player_id: str, player_name: str = "Player") -> DBPerceptionPlayerStats:
    stats = db.query(DBPerceptionPlayerStats).filter(DBPerceptionPlayerStats.player_id == player_id).first()
    if not stats:
        stats = DBPerceptionPlayerStats(
            player_id=player_id,
            player_name=player_name or "Player",
            skill_stats_json="{}",
            updated_at=datetime.now(timezone.utc),
        )
        db.add(stats)
        db.flush()
    elif player_name and player_name != "Player":
        stats.player_name = player_name
    return stats


def _evaluate_achievements(
    db: Session,
    stats: DBPerceptionPlayerStats,
    skill_map: Dict[str, Any],
    latest_result: Optional[Dict[str, Any]] = None,
) -> List[Dict[str, Any]]:
    already = {
        row.achievement_id
        for row in db.query(DBPerceptionAchievement).filter(DBPerceptionAchievement.player_id == stats.player_id).all()
    }
    newly_unlocked: List[Dict[str, Any]] = []

    for ach in ACHIEVEMENTS_CATALOG:
        aid = ach["id"]
        if aid in already:
            continue

        rule = ach["rule"]
        rtype = rule["type"]
        earned = False

        if rtype == "total_challenges_completed":
            earned = stats.total_challenges_completed >= rule["threshold"]
        elif rtype == "daily_completed":
            earned = stats.daily_completed_count >= rule["threshold"]
        elif rtype == "survival_level":
            earned = stats.survival_best_level >= rule["threshold"]
        elif rtype == "multiplayer_wins":
            earned = stats.multiplayer_wins >= rule["threshold"]
        elif rtype == "distinct_games_completed":
            completed_games = [gid for gid in CHALLENGE_IDS if (skill_map.get(gid) or {}).get("count", 0) > 0]
            earned = len(completed_games) >= rule["threshold"]
        elif rtype == "game_accuracy" and latest_result:
            if latest_result.get("gameId") == rule["game_id"] and latest_result.get("accuracy", 0.0) >= rule["threshold"]:
                earned = True
        elif rtype == "any_game_accuracy" and latest_result:
            if latest_result.get("gameId") in rule["game_ids"] and latest_result.get("accuracy", 0.0) >= rule["threshold"]:
                earned = True
        elif rtype == "game_accuracy_difficulty" and latest_result:
            if (
                latest_result.get("gameId") == rule["game_id"]
                and latest_result.get("difficulty") in rule["difficulties"]
                and latest_result.get("accuracy", 0.0) >= rule["threshold"]
            ):
                earned = True
        elif rtype == "sequence_length" and latest_result:
            if latest_result.get("gameId") == "sequence_recall":
                seq_len = int((latest_result.get("details") or {}).get("sequenceLength", 0))
                if seq_len >= rule["threshold"] and latest_result.get("accuracy", 0.0) >= rule["min_accuracy"]:
                    earned = True

        if earned:
            db.add(
                DBPerceptionAchievement(
                    player_id=stats.player_id,
                    achievement_id=aid,
                    unlocked_at=datetime.now(timezone.utc),
                )
            )
            stats.total_xp += int(ach.get("xp_reward", 50))
            lvl_info = calculate_level_from_xp(stats.total_xp)
            stats.level = lvl_info["level"]
            newly_unlocked.append(
                {
                    "id": aid,
                    "name": ach["name"],
                    "description": ach["description"],
                    "category": ach["category"],
                    "xpReward": ach["xp_reward"],
                    "icon": ach["icon"],
                }
            )
            already.add(aid)

    return newly_unlocked


def get_player_profile(db: Session, player_id: str) -> Dict[str, Any]:
    stats = db.query(DBPerceptionPlayerStats).filter(DBPerceptionPlayerStats.player_id == player_id).first()
    if not stats:
        skill_radar = [
            {
                "gameId": gid,
                "label": SKILL_ATTRIBUTE_LABELS[gid],
                "score": 0.0,
                "attempts": 0,
                "bestScore": 0,
                "bestAccuracy": 0.0,
            }
            for gid in CHALLENGE_IDS
        ]
        return {
            "playerId": player_id,
            "playerName": "Player",
            "totalGamesPlayed": 0,
            "totalChallengesCompleted": 0,
            "overallAccuracy": 0.0,
            "bestScore": 0,
            "bestDailyScore": 0,
            "dailyStreak": 0,
            "bestDailyStreak": 0,
            "survivalBestLevel": 0,
            "survivalBestScore": 0,
            "multiplayerWins": 0,
            "totalXp": 0,
            "levelInfo": calculate_level_from_xp(0),
            "skillProfile": skill_radar,
            "strongestSkill": None,
            "weakestSkill": None,
            "disclaimer": "Skill scores reflect in-game performance in Perception Arena and are not a clinical or scientific intelligence measurement.",
            "achievements": _build_achievement_list(set()),
            "recentTrend": [],
        }

    skill_map = json.loads(stats.skill_stats_json or "{}")
    skill_radar: List[Dict[str, Any]] = []
    played_skills: List[Tuple[str, float]] = []

    for gid in CHALLENGE_IDS:
        entry = skill_map.get(gid, {})
        cnt = int(entry.get("count", 0))
        avg_acc = round(entry.get("accuracy_sum", 0.0) / cnt, 1) if cnt > 0 else 0.0
        skill_radar.append(
            {
                "gameId": gid,
                "label": SKILL_ATTRIBUTE_LABELS[gid],
                "score": avg_acc,
                "attempts": cnt,
                "bestScore": int(entry.get("best_score", 0)),
                "bestAccuracy": round(float(entry.get("best_accuracy", 0.0)), 1),
            }
        )
        if cnt > 0:
            played_skills.append((SKILL_ATTRIBUTE_LABELS[gid], avg_acc))

    played_skills.sort(key=lambda x: x[1], reverse=True)
    strongest = played_skills[0][0] if played_skills else None
    weakest = played_skills[-1][0] if len(played_skills) > 1 else None

    unlocked_rows = db.query(DBPerceptionAchievement).filter(DBPerceptionAchievement.player_id == player_id).all()
    unlocked_map = {r.achievement_id: r.unlocked_at.isoformat() if r.unlocked_at else "" for r in unlocked_rows}

    recent_attempts = (
        db.query(DBPerceptionAttempt)
        .filter(DBPerceptionAttempt.player_id == player_id, DBPerceptionAttempt.is_valid.is_(True))
        .order_by(DBPerceptionAttempt.created_at.desc())
        .limit(20)
        .all()
    )
    trend = [
        {
            "gameId": a.game_id,
            "accuracy": round(a.accuracy, 1),
            "rawScore": a.raw_score,
            "difficulty": a.difficulty,
            "createdAt": a.created_at.isoformat() if a.created_at else "",
        }
        for a in reversed(recent_attempts)
    ]

    current_streak, best_streak = compute_daily_streaks(db, player_id)
    overall_acc = round(stats.accuracy_sum / stats.total_challenges_completed, 1) if stats.total_challenges_completed > 0 else 0.0

    return {
        "playerId": stats.player_id,
        "playerName": stats.player_name,
        "totalGamesPlayed": stats.total_games_played,
        "totalChallengesCompleted": stats.total_challenges_completed,
        "overallAccuracy": overall_acc,
        "bestScore": stats.best_score,
        "bestDailyScore": stats.best_daily_score,
        "dailyStreak": current_streak,
        "bestDailyStreak": max(best_streak, stats.best_daily_streak),
        "survivalBestLevel": stats.survival_best_level,
        "survivalBestScore": stats.survival_best_score,
        "multiplayerWins": stats.multiplayer_wins,
        "totalXp": stats.total_xp,
        "levelInfo": calculate_level_from_xp(stats.total_xp),
        "skillProfile": skill_radar,
        "strongestSkill": strongest,
        "weakestSkill": weakest,
        "disclaimer": "Skill scores reflect in-game performance in Perception Arena and are not a clinical or scientific intelligence measurement.",
        "achievements": _build_achievement_list(set(unlocked_map.keys()), unlocked_map),
        "recentTrend": trend,
    }


def _build_achievement_list(unlocked_ids: set[str], unlocked_dates: Optional[Dict[str, str]] = None) -> List[Dict[str, Any]]:
    dates = unlocked_dates or {}
    return [
        {
            "id": a["id"],
            "name": a["name"],
            "description": a["description"],
            "category": a["category"],
            "xpReward": a["xp_reward"],
            "icon": a["icon"],
            "unlocked": a["id"] in unlocked_ids,
            "unlockedAt": dates.get(a["id"]),
        }
        for a in ACHIEVEMENTS_CATALOG
    ]


# ==============================================================================
# SESSION LIFECYCLE (SOLO MODES)
# ==============================================================================


def start_session(
    db: Session,
    *,
    mode: str,
    player_id: str,
    player_name: str = "Player",
    game_id: Optional[str] = None,
    difficulty: str = "medium",
    num_rounds: int = 3,
    replay: bool = False,
    challenge_date: Optional[str] = None,
    ghost_code: Optional[str] = None,
    tournament_id: Optional[str] = None,
) -> Dict[str, Any]:
    mode_clean = (mode or "quick_play").lower().strip()
    valid_modes = {"daily", "quick_play", "unlimited", "skill_training", "survival", "weekend", "ghost", "tournament"}
    if mode_clean not in valid_modes:
        raise ValueError(f"Unsupported Perception Arena mode '{mode}'.")
    if not player_id or not player_id.strip():
        raise ValueError("Valid player_id is required.")

    diff_clean = (difficulty or "medium").lower().strip()
    if diff_clean not in DIFFICULTY_LEVELS:
        diff_clean = "medium"

    num_rounds = max(1, min(16, int(num_rounds)))
    seed = uuid.uuid4().hex[:16]
    is_replay = False
    target_date: Optional[str] = None
    weekend_key: Optional[str] = None
    resolved_game_id = game_id or "mixed"

    if mode_clean == "daily":
        target_date = challenge_date or get_utc_today_str()
        daily = get_or_create_daily_challenge(db, target_date)
        seed = daily.seed
        existing = (
            db.query(DBPerceptionDailyAttempt)
            .filter(
                DBPerceptionDailyAttempt.challenge_date == target_date,
                DBPerceptionDailyAttempt.player_id == player_id,
            )
            .first()
        )
        if existing and not replay:
            raise ValueError("You have already completed today's Daily Challenge. Practice replay mode is available.")
        if existing or target_date != get_utc_today_str():
            is_replay = True
        rounds = json.loads(daily.rounds_json)
        resolved_game_id = "mixed"

    elif mode_clean == "weekend":
        weekend_key = get_utc_weekend_key()
        theme_idx = abs(hash(weekend_key)) % len(WEEKEND_THEMES)
        theme = WEEKEND_THEMES[theme_idx]
        seed = hashlib.sha256(f"playned_weekend_{weekend_key}".encode("utf-8")).hexdigest()[:16]
        rounds = _generate_rounds(seed=seed, game_ids=theme["games"], difficulty=theme["difficulty"], escalate=False)
        resolved_game_id = "mixed"

    elif mode_clean == "ghost":
        if not ghost_code:
            raise ValueError("ghost_code is required for Ghost Challenge.")
        ghost = db.query(DBPerceptionGhostChallenge).filter(DBPerceptionGhostChallenge.ghost_code == ghost_code.upper().strip()).first()
        if not ghost:
            raise ValueError("Ghost Challenge not found.")
        if ghost.expires_at.replace(tzinfo=timezone.utc) < datetime.now(timezone.utc):
            raise ValueError("This Ghost Challenge has expired.")
        existing_attempt = (
            db.query(DBPerceptionGhostAttempt)
            .filter(
                DBPerceptionGhostAttempt.ghost_code == ghost.ghost_code,
                DBPerceptionGhostAttempt.player_id == player_id,
            )
            .first()
        )
        if existing_attempt:
            raise ValueError("You have already completed this Ghost Challenge.")
        seed = ghost.seed
        rounds = json.loads(ghost.rounds_json)
        diff_clean = ghost.difficulty
        resolved_game_id = "mixed"

    elif mode_clean == "tournament":
        if not tournament_id:
            raise ValueError("tournament_id is required.")
        t = db.query(DBPerceptionTournament).filter(DBPerceptionTournament.id == tournament_id).first()
        if not t:
            raise ValueError("Tournament not found.")
        part = (
            db.query(DBPerceptionTournamentParticipant)
            .filter(
                DBPerceptionTournamentParticipant.tournament_id == tournament_id,
                DBPerceptionTournamentParticipant.player_id == player_id,
            )
            .first()
        )
        if not part:
            raise ValueError("Please register for this tournament first.")
        if part.completed:
            raise ValueError("You have already completed your tournament run.")
        seed = t.seed
        rounds = json.loads(t.rounds_json)
        diff_clean = t.difficulty
        resolved_game_id = "mixed"

    elif mode_clean == "survival":
        rng = random.Random(int(seed, 16))
        gids = [rng.choice(CHALLENGE_IDS) for _ in range(12)]
        rounds = _generate_rounds(seed=seed, game_ids=gids, difficulty="easy", escalate=True)
        diff_clean = "easy"
        resolved_game_id = "mixed"

    elif mode_clean == "unlimited":
        if game_id and game_id != "mixed":
            if not get_challenge(game_id):
                raise ValueError(f"Unknown challenge '{game_id}'.")
            gids = [game_id for _ in range(10)]
            resolved_game_id = game_id
        else:
            rng = random.Random(int(seed, 16))
            gids = [rng.choice(CHALLENGE_IDS) for _ in range(10)]
            resolved_game_id = "mixed"
        rounds = _generate_rounds(seed=seed, game_ids=gids, difficulty=diff_clean, escalate=True)

    else:
        # quick_play or skill_training
        target_gid = game_id or "count"
        if not get_challenge(target_gid):
            raise ValueError(f"Unknown challenge '{target_gid}'.")
        resolved_game_id = target_gid
        gids = [target_gid for _ in range(num_rounds)]
        rounds = _generate_rounds(seed=seed, game_ids=gids, difficulty=diff_clean, escalate=False)

    now = time.time()
    session = DBPerceptionSession(
        id=str(uuid.uuid4()),
        mode=mode_clean,
        game_id=resolved_game_id,
        difficulty=diff_clean,
        seed=seed,
        rounds_json=json.dumps(rounds),
        player_id=player_id,
        player_name=(player_name or "Player").strip(),
        challenge_date=target_date,
        weekend_key=weekend_key,
        ghost_code=ghost_code.upper().strip() if ghost_code else None,
        tournament_id=tournament_id,
        is_replay=is_replay,
        current_index=0,
        round_started_at=now,
        status="in_progress",
        hp=SURVIVAL_STARTING_HP,
        max_hp=SURVIVAL_MAX_HP,
        survival_level=1,
        started_at=datetime.now(timezone.utc),
    )
    db.add(session)
    db.commit()
    db.refresh(session)
    return get_session_state(db, session.id, player_id=player_id)


def get_session_state(db: Session, session_id: str, player_id: Optional[str] = None) -> Dict[str, Any]:
    session = db.query(DBPerceptionSession).filter(DBPerceptionSession.id == session_id).first()
    if not session:
        raise ValueError("Session not found.")
    if player_id and session.player_id != player_id:
        raise ValueError("Unauthorized access to session.")

    rounds = json.loads(session.rounds_json)
    attempts = (
        db.query(DBPerceptionAttempt)
        .filter(DBPerceptionAttempt.session_id == session.id)
        .order_by(DBPerceptionAttempt.round_index.asc())
        .all()
    )
    answered_indices = {a.round_index for a in attempts}

    current_round = None
    if session.status == "in_progress" and session.current_index < len(rounds):
        if session.current_index not in answered_indices:
            current_round = _sanitize_rounds_item(rounds[session.current_index])

    history = [
        {
            "roundIndex": a.round_index,
            "gameId": a.game_id,
            "difficulty": a.difficulty,
            "rawScore": a.raw_score,
            "accuracy": round(a.accuracy, 2),
            "responseTime": a.response_time_ms,
            "maxScore": a.max_score,
            "isValid": a.is_valid,
            "xpEarned": a.xp_earned,
            "details": json.loads(a.result_details_json or "{}"),
        }
        for a in attempts
    ]

    avg_acc = round(session.accuracy_sum / session.completed_rounds, 1) if session.completed_rounds > 0 else 0.0
    is_endless_style = session.mode in ("unlimited", "survival")

    return {
        "sessionId": session.id,
        "mode": session.mode,
        "gameId": session.game_id,
        "difficulty": session.difficulty,
        "status": session.status,
        "isReplay": session.is_replay,
        "challengeDate": session.challenge_date,
        "weekendKey": session.weekend_key,
        "ghostCode": session.ghost_code,
        "tournamentId": session.tournament_id,
        "currentIndex": session.current_index,
        "totalRounds": None if is_endless_style else len(rounds),
        "hp": session.hp,
        "maxHp": session.max_hp,
        "survivalLevel": session.survival_level,
        "totalScore": session.total_score,
        "totalXp": session.total_xp,
        "completedRounds": session.completed_rounds,
        "averageAccuracy": avg_acc,
        "totalResponseTimeMs": session.total_response_time_ms,
        "currentRound": current_round,
        "history": history,
    }


def _record_leaderboard(
    db: Session,
    *,
    session_id: str,
    player_id: str,
    player_name: str,
    mode: str,
    game_id: str,
    score: int,
    accuracy: float,
    level_reached: int = 1,
    completion_time_ms: int = 0,
    challenge_date: Optional[str] = None,
    weekend_key: Optional[str] = None,
) -> None:
    existing = (
        db.query(DBPerceptionLeaderboard)
        .filter(
            DBPerceptionLeaderboard.session_id == session_id,
            DBPerceptionLeaderboard.player_id == player_id,
        )
        .first()
    )
    if existing:
        return
    db.add(
        DBPerceptionLeaderboard(
            session_id=session_id,
            player_id=player_id,
            player_name=player_name or "Player",
            mode=mode,
            game_id=game_id or "mixed",
            challenge_date=challenge_date,
            weekend_key=weekend_key,
            score=int(score),
            accuracy=round(float(accuracy), 2),
            level_reached=int(level_reached),
            completion_time_ms=int(completion_time_ms),
            created_at=datetime.now(timezone.utc),
        )
    )


def _finalize_session(db: Session, session: DBPerceptionSession, stats: DBPerceptionPlayerStats) -> None:
    if session.status == "completed":
        return

    session.status = "completed"
    session.completed_at = datetime.now(timezone.utc)
    avg_acc = round(session.accuracy_sum / session.completed_rounds, 2) if session.completed_rounds > 0 else 0.0

    stats.total_games_played += 1
    if session.total_score > stats.best_score:
        stats.best_score = session.total_score

    if session.mode == "survival":
        if session.survival_level > stats.survival_best_level:
            stats.survival_best_level = session.survival_level
        if session.total_score > stats.survival_best_score:
            stats.survival_best_score = session.total_score

    if session.is_replay:
        return

    attempts = (
        db.query(DBPerceptionAttempt)
        .filter(DBPerceptionAttempt.session_id == session.id)
        .order_by(DBPerceptionAttempt.round_index.asc())
        .all()
    )
    game_scores = {a.game_id: a.raw_score for a in attempts}

    if session.mode == "daily" and session.challenge_date:
        existing_daily = (
            db.query(DBPerceptionDailyAttempt)
            .filter(
                DBPerceptionDailyAttempt.challenge_date == session.challenge_date,
                DBPerceptionDailyAttempt.player_id == session.player_id,
            )
            .first()
        )
        if not existing_daily:
            db.add(
                DBPerceptionDailyAttempt(
                    challenge_date=session.challenge_date,
                    player_id=session.player_id,
                    player_name=session.player_name,
                    session_id=session.id,
                    total_score=session.total_score,
                    average_accuracy=avg_acc,
                    total_time_ms=session.total_response_time_ms,
                    game_scores_json=json.dumps(game_scores),
                    completed_at=session.completed_at,
                )
            )
            stats.daily_completed_count += 1
            if session.total_score > stats.best_daily_score:
                stats.best_daily_score = session.total_score
            db.flush()
            cur_s, best_s = compute_daily_streaks(db, session.player_id)
            stats.daily_streak = cur_s
            stats.best_daily_streak = max(stats.best_daily_streak, best_s)

    if session.mode == "ghost" and session.ghost_code:
        existing_ghost = (
            db.query(DBPerceptionGhostAttempt)
            .filter(
                DBPerceptionGhostAttempt.ghost_code == session.ghost_code,
                DBPerceptionGhostAttempt.player_id == session.player_id,
            )
            .first()
        )
        if not existing_ghost:
            breakdown = {
                a.game_id: {"score": a.raw_score, "accuracy": round(a.accuracy, 1), "timeMs": a.response_time_ms}
                for a in attempts
            }
            db.add(
                DBPerceptionGhostAttempt(
                    ghost_code=session.ghost_code,
                    player_id=session.player_id,
                    player_name=session.player_name,
                    session_id=session.id,
                    total_score=session.total_score,
                    average_accuracy=avg_acc,
                    completion_time_ms=session.total_response_time_ms,
                    game_breakdown_json=json.dumps(breakdown),
                    completed_at=session.completed_at,
                )
            )

    if session.mode == "tournament" and session.tournament_id:
        part = (
            db.query(DBPerceptionTournamentParticipant)
            .filter(
                DBPerceptionTournamentParticipant.tournament_id == session.tournament_id,
                DBPerceptionTournamentParticipant.player_id == session.player_id,
            )
            .first()
        )
        if part:
            part.score = session.total_score
            part.accuracy = avg_acc
            part.completion_time_ms = session.total_response_time_ms
            part.completed = True
            part.session_id = session.id

    if session.mode in ("daily", "quick_play", "unlimited", "survival", "weekend", "ghost"):
        _record_leaderboard(
            db,
            session_id=session.id,
            player_id=session.player_id,
            player_name=session.player_name,
            mode=session.mode,
            game_id=session.game_id or "mixed",
            score=session.total_score,
            accuracy=avg_acc,
            level_reached=session.survival_level,
            completion_time_ms=session.total_response_time_ms,
            challenge_date=session.challenge_date,
            weekend_key=session.weekend_key,
        )


def submit_round_answer(
    db: Session,
    *,
    session_id: str,
    player_id: str,
    answer_payload: Dict[str, Any],
    client_response_time_ms: Optional[int] = None,
) -> Dict[str, Any]:
    check_rate_limit(player_id, "submit_answer", max_calls=60, window_seconds=60)

    session = db.query(DBPerceptionSession).filter(DBPerceptionSession.id == session_id).first()
    if not session:
        raise ValueError("Session not found.")
    if session.player_id != player_id:
        raise ValueError("Unauthorized submission.")
    if session.status != "in_progress":
        raise ValueError("Session is already completed.")

    rounds = json.loads(session.rounds_json)
    idx = session.current_index
    if idx >= len(rounds):
        raise ValueError("No active round remaining.")

    existing = (
        db.query(DBPerceptionAttempt)
        .filter(
            DBPerceptionAttempt.session_id == session.id,
            DBPerceptionAttempt.player_id == player_id,
            DBPerceptionAttempt.round_index == idx,
        )
        .first()
    )
    if existing:
        raise ValueError("Answer already submitted for this round.")

    round_spec = rounds[idx]
    challenge = get_challenge(round_spec["gameId"])
    if not challenge:
        raise ValueError("Unknown challenge type.")

    now = time.time()
    server_elapsed_ms = max(200, int((now - (session.round_started_at or now)) * 1000))
    if client_response_time_ms is not None and client_response_time_ms >= 0:
        rt_ms = min(server_elapsed_ms + 500, int(client_response_time_ms))
    else:
        rt_ms = server_elapsed_ms

    result = challenge.evaluate_answer(
        round_spec=round_spec,
        answer_payload=answer_payload or {},
        response_time_ms=rt_ms,
        mode=session.mode,
    )

    if not result.is_valid:
        raise ValueError(result.explanation or "Invalid answer submission.")

    # Do not award XP for replay practice of today's completed daily? Award reduced practice XP
    xp_awarded = max(2, result.xp_earned // 3) if session.is_replay else result.xp_earned

    attempt = DBPerceptionAttempt(
        session_id=session.id,
        player_id=player_id,
        game_id=result.game_id,
        round_index=idx,
        difficulty=result.difficulty,
        raw_score=result.raw_score,
        accuracy=result.accuracy,
        response_time_ms=result.response_time,
        max_score=result.max_score,
        is_valid=result.is_valid,
        xp_earned=xp_awarded,
        submitted_payload_json=json.dumps(answer_payload or {}),
        result_details_json=json.dumps(result.details),
        created_at=datetime.now(timezone.utc),
    )
    db.add(attempt)

    session.total_score += result.raw_score
    session.total_xp += xp_awarded
    session.completed_rounds += 1
    session.accuracy_sum += result.accuracy
    session.total_response_time_ms += result.response_time

    # Survival HP mechanics
    hp_delta = 0
    if session.mode == "survival":
        if result.accuracy >= 85.0:
            hp_delta = 6
        elif result.accuracy >= 65.0:
            hp_delta = 0
        elif result.accuracy >= 45.0:
            hp_delta = -18
        else:
            hp_delta = -32
        session.hp = max(0, min(session.max_hp, session.hp + hp_delta))
        if session.hp > 0:
            session.survival_level += 1

    # Update player profile stats & skill breakdown
    stats = _get_or_create_player_stats(db, player_id, session.player_name)
    skill_map = json.loads(stats.skill_stats_json or "{}")
    g_entry = skill_map.get(result.game_id, {"count": 0, "accuracy_sum": 0.0, "best_score": 0, "best_accuracy": 0.0})

    is_new_personal_best = result.raw_score > int(g_entry.get("best_score", 0))
    prev_best_score = int(g_entry.get("best_score", 0))

    g_entry["count"] = int(g_entry.get("count", 0)) + 1
    g_entry["accuracy_sum"] = float(g_entry.get("accuracy_sum", 0.0)) + result.accuracy
    g_entry["best_score"] = max(prev_best_score, result.raw_score)
    g_entry["best_accuracy"] = max(float(g_entry.get("best_accuracy", 0.0)), result.accuracy)
    skill_map[result.game_id] = g_entry

    stats.total_challenges_completed += 1
    stats.accuracy_sum += result.accuracy
    stats.total_xp += xp_awarded
    stats.level = calculate_level_from_xp(stats.total_xp)["level"]
    stats.skill_stats_json = json.dumps(skill_map)
    stats.updated_at = datetime.now(timezone.utc)

    if session.mode == "survival":
        stats.survival_best_level = max(stats.survival_best_level, session.survival_level)
        stats.survival_best_score = max(stats.survival_best_score, session.total_score)

    should_finalize = False
    if session.mode == "survival" and session.hp <= 0:
        should_finalize = True
    elif session.mode not in ("unlimited", "survival") and idx + 1 >= len(rounds):
        should_finalize = True

    if should_finalize:
        _finalize_session(db, session, stats)

    newly_unlocked = _evaluate_achievements(db, stats, skill_map, latest_result=result.to_dict())
    db.commit()

    return {
        "result": result.to_dict(),
        "xpAwarded": xp_awarded,
        "isNewPersonalBest": is_new_personal_best,
        "previousBestScore": prev_best_score,
        "hp": session.hp,
        "hpDelta": hp_delta,
        "survivalLevel": session.survival_level,
        "sessionStatus": session.status,
        "totalScore": session.total_score,
        "completedRounds": session.completed_rounds,
        "newlyUnlockedAchievements": newly_unlocked,
        "levelInfo": calculate_level_from_xp(stats.total_xp),
    }


def advance_round(db: Session, *, session_id: str, player_id: str) -> Dict[str, Any]:
    session = db.query(DBPerceptionSession).filter(DBPerceptionSession.id == session_id).first()
    if not session:
        raise ValueError("Session not found.")
    if session.player_id != player_id:
        raise ValueError("Unauthorized player.")

    if session.status != "in_progress":
        return get_session_state(db, session.id, player_id=player_id)

    rounds = json.loads(session.rounds_json)
    next_idx = session.current_index + 1

    # Dynamically append rounds for unlimited or survival modes
    if session.mode in ("unlimited", "survival") and next_idx >= len(rounds):
        rng = random.Random(int(hashlib.sha256(f"{session.seed}:{next_idx}".encode("utf-8")).hexdigest()[:16], 16))
        if session.mode == "unlimited" and session.game_id and session.game_id != "mixed":
            more_gids = [session.game_id for _ in range(8)]
        else:
            more_gids = [rng.choice(CHALLENGE_IDS) for _ in range(8)]
        more_rounds = _generate_rounds(
            seed=session.seed,
            game_ids=more_gids,
            difficulty=session.difficulty,
            escalate=True,
            start_index=len(rounds),
        )
        rounds.extend(more_rounds)
        session.rounds_json = json.dumps(rounds)

    if next_idx >= len(rounds):
        stats = _get_or_create_player_stats(db, player_id, session.player_name)
        _finalize_session(db, session, stats)
    else:
        session.current_index = next_idx
        session.round_started_at = time.time()

    db.commit()
    return get_session_state(db, session.id, player_id=player_id)


def finish_session(db: Session, *, session_id: str, player_id: str) -> Dict[str, Any]:
    session = db.query(DBPerceptionSession).filter(DBPerceptionSession.id == session_id).first()
    if not session:
        raise ValueError("Session not found.")
    if session.player_id != player_id:
        raise ValueError("Unauthorized player.")

    if session.status == "in_progress":
        stats = _get_or_create_player_stats(db, player_id, session.player_name)
        _finalize_session(db, session, stats)
        db.commit()

    return get_session_state(db, session.id, player_id=player_id)


# ==============================================================================
# GHOST CHALLENGES
# ==============================================================================


def _generate_ghost_code(db: Session) -> str:
    chars = "".join(c for c in (string.ascii_uppercase + string.digits) if c not in ("0", "O", "1", "I"))
    while True:
        code = "G-" + "".join(random.choices(chars, k=5))
        if not db.query(DBPerceptionGhostChallenge).filter(DBPerceptionGhostChallenge.ghost_code == code).first():
            return code


def create_ghost_challenge(
    db: Session,
    *,
    creator_id: str,
    creator_name: str,
    difficulty: str = "medium",
    game_ids: Optional[List[str]] = None,
) -> Dict[str, Any]:
    diff = difficulty if difficulty in DIFFICULTY_LEVELS else "medium"
    selected = [g for g in (game_ids or CHALLENGE_IDS[:4]) if get_challenge(g)]
    if not selected:
        selected = list(CHALLENGE_IDS[:4])

    code = _generate_ghost_code(db)
    seed = uuid.uuid4().hex[:16]
    rounds = _generate_rounds(seed=seed, game_ids=selected, difficulty=diff, escalate=False)
    expires_at = datetime.now(timezone.utc) + timedelta(days=7)

    ghost = DBPerceptionGhostChallenge(
        ghost_code=code,
        creator_id=creator_id,
        creator_name=creator_name or "Player",
        difficulty=diff,
        seed=seed,
        game_ids_json=json.dumps(selected),
        rounds_json=json.dumps(rounds),
        expires_at=expires_at,
        created_at=datetime.now(timezone.utc),
    )
    db.add(ghost)
    db.commit()

    return {
        "ghostCode": code,
        "creatorId": creator_id,
        "creatorName": creator_name or "Player",
        "difficulty": diff,
        "gameIds": selected,
        "expiresAt": expires_at.isoformat(),
    }


def get_ghost_challenge_info(db: Session, ghost_code: str, viewer_id: Optional[str] = None) -> Dict[str, Any]:
    code = ghost_code.upper().strip()
    ghost = db.query(DBPerceptionGhostChallenge).filter(DBPerceptionGhostChallenge.ghost_code == code).first()
    if not ghost:
        raise ValueError("Ghost Challenge not found.")

    attempts = db.query(DBPerceptionGhostAttempt).filter(DBPerceptionGhostAttempt.ghost_code == code).all()
    viewer_completed = bool(viewer_id and any(a.player_id == viewer_id for a in attempts))
    is_expired = ghost.expires_at.replace(tzinfo=timezone.utc) < datetime.now(timezone.utc)

    # Privacy protection: NEVER expose creator's scores/breakdown until viewer completes!
    comparison = compare_ghost_results(db, code) if viewer_completed else None

    return {
        "ghostCode": ghost.ghost_code,
        "creatorName": ghost.creator_name,
        "difficulty": ghost.difficulty,
        "gameIds": json.loads(ghost.game_ids_json),
        "participantCount": len(attempts),
        "viewerCompleted": viewer_completed,
        "isExpired": is_expired,
        "expiresAt": ghost.expires_at.isoformat(),
        "comparison": comparison,
    }


def compare_ghost_results(db: Session, ghost_code: str) -> Dict[str, Any]:
    code = ghost_code.upper().strip()
    ghost = db.query(DBPerceptionGhostChallenge).filter(DBPerceptionGhostChallenge.ghost_code == code).first()
    if not ghost:
        raise ValueError("Ghost Challenge not found.")

    attempts = (
        db.query(DBPerceptionGhostAttempt)
        .filter(DBPerceptionGhostAttempt.ghost_code == code)
        .order_by(DBPerceptionGhostAttempt.total_score.desc(), DBPerceptionGhostAttempt.completion_time_ms.asc())
        .all()
    )

    players = []
    for rank, att in enumerate(attempts, start=1):
        breakdown = json.loads(att.game_breakdown_json or "{}")
        best_game = None
        worst_game = None
        if breakdown:
            sorted_games = sorted(breakdown.items(), key=lambda kv: kv[1].get("accuracy", 0.0), reverse=True)
            best_game = SKILL_ATTRIBUTE_LABELS.get(sorted_games[0][0], sorted_games[0][0])
            worst_game = SKILL_ATTRIBUTE_LABELS.get(sorted_games[-1][0], sorted_games[-1][0])

        players.append(
            {
                "rank": rank,
                "playerId": att.player_id,
                "playerName": att.player_name,
                "totalScore": att.total_score,
                "averageAccuracy": round(att.average_accuracy, 1),
                "completionTimeMs": att.completion_time_ms,
                "gameBreakdown": breakdown,
                "strongestSkill": best_game,
                "weakestSkill": worst_game,
            }
        )

    return {
        "ghostCode": code,
        "difficulty": ghost.difficulty,
        "gameIds": json.loads(ghost.game_ids_json),
        "players": players,
    }


# ==============================================================================
# LEADERBOARDS (WITH PAGINATION & TIED SCORE RANKING)
# ==============================================================================


def get_leaderboard(
    db: Session,
    *,
    scope: str = "global",
    game_id: Optional[str] = None,
    challenge_date: Optional[str] = None,
    weekend_key: Optional[str] = None,
    player_ids: Optional[List[str]] = None,
    page: int = 1,
    page_size: int = 20,
) -> Dict[str, Any]:
    scope_clean = (scope or "global").lower().strip()
    now = datetime.now(timezone.utc)
    query = db.query(DBPerceptionLeaderboard)

    if scope_clean == "daily":
        target_date = challenge_date or get_utc_today_str()
        query = query.filter(
            DBPerceptionLeaderboard.mode == "daily",
            DBPerceptionLeaderboard.challenge_date == target_date,
        )
    elif scope_clean == "weekend":
        wkey = weekend_key or get_utc_weekend_key(now)
        query = query.filter(
            DBPerceptionLeaderboard.mode == "weekend",
            DBPerceptionLeaderboard.weekend_key == wkey,
        )
    elif scope_clean == "survival":
        query = query.filter(DBPerceptionLeaderboard.mode == "survival")
    elif scope_clean == "game" and game_id:
        query = query.filter(DBPerceptionLeaderboard.game_id == game_id.lower().strip())
    elif scope_clean == "weekly":
        query = query.filter(DBPerceptionLeaderboard.created_at >= now - timedelta(days=7))
    elif scope_clean == "monthly":
        query = query.filter(DBPerceptionLeaderboard.created_at >= now - timedelta(days=30))
    elif scope_clean == "friends" and player_ids:
        query = query.filter(DBPerceptionLeaderboard.player_id.in_(player_ids))

    total_count = query.count()
    offset = max(0, (page - 1) * page_size)
    rows = (
        query.order_by(
            DBPerceptionLeaderboard.score.desc(),
            DBPerceptionLeaderboard.accuracy.desc(),
            DBPerceptionLeaderboard.completion_time_ms.asc(),
        )
        .offset(offset)
        .limit(page_size)
        .all()
    )

    entries: List[Dict[str, Any]] = []
    # Standard competition ranking (1, 1, 3) for tied scores+accuracy
    last_key: Optional[Tuple[int, float]] = None
    last_rank = offset + 1
    for i, r in enumerate(rows):
        abs_pos = offset + i + 1
        tie_key = (r.score, round(r.accuracy, 2))
        if last_key is not None and tie_key == last_key:
            rank = last_rank
        else:
            rank = abs_pos
            last_rank = rank
            last_key = tie_key

        entries.append(
            {
                "rank": rank,
                "playerId": r.player_id,
                "playerName": r.player_name,
                "mode": r.mode,
                "gameId": r.game_id,
                "score": r.score,
                "accuracy": round(r.accuracy, 1),
                "levelReached": r.level_reached,
                "completionTimeMs": r.completion_time_ms,
                "challengeDate": r.challenge_date,
                "createdAt": r.created_at.isoformat() if r.created_at else "",
            }
        )

    return {
        "scope": scope_clean,
        "page": page,
        "pageSize": page_size,
        "totalEntries": total_count,
        "totalPages": max(1, (total_count + page_size - 1) // page_size),
        "entries": entries,
    }


# ==============================================================================
# TOURNAMENTS FOUNDATION
# ==============================================================================


def create_tournament(
    db: Session,
    *,
    title: str,
    created_by: str,
    format_type: str = "points",
    difficulty: str = "medium",
    game_ids: Optional[List[str]] = None,
    max_participants: int = 32,
    duration_hours: int = 48,
) -> Dict[str, Any]:
    diff = difficulty if difficulty in DIFFICULTY_LEVELS else "medium"
    fmt = format_type if format_type in ("points", "elimination") else "points"
    selected = [g for g in (game_ids or CHALLENGE_IDS[:4]) if get_challenge(g)] or list(CHALLENGE_IDS[:4])
    seed = uuid.uuid4().hex[:16]
    rounds = _generate_rounds(seed=seed, game_ids=selected, difficulty=diff)
    now = datetime.now(timezone.utc)

    t = DBPerceptionTournament(
        id=str(uuid.uuid4()),
        title=title.strip() or "Perception Open",
        format=fmt,
        difficulty=diff,
        game_ids_json=json.dumps(selected),
        seed=seed,
        rounds_json=json.dumps(rounds),
        status="open",
        max_participants=max(2, min(128, int(max_participants))),
        created_by=created_by,
        starts_at=now,
        ends_at=now + timedelta(hours=max(1, int(duration_hours))),
        created_at=now,
    )
    db.add(t)
    db.commit()
    return get_tournament_details(db, t.id)


def list_tournaments(db: Session) -> List[Dict[str, Any]]:
    rows = db.query(DBPerceptionTournament).order_by(DBPerceptionTournament.created_at.desc()).limit(20).all()
    return [get_tournament_details(db, r.id) for r in rows]


def get_tournament_details(db: Session, tournament_id: str) -> Dict[str, Any]:
    t = db.query(DBPerceptionTournament).filter(DBPerceptionTournament.id == tournament_id).first()
    if not t:
        raise ValueError("Tournament not found.")

    parts = (
        db.query(DBPerceptionTournamentParticipant)
        .filter(DBPerceptionTournamentParticipant.tournament_id == t.id)
        .order_by(
            DBPerceptionTournamentParticipant.completed.desc(),
            DBPerceptionTournamentParticipant.score.desc(),
            DBPerceptionTournamentParticipant.completion_time_ms.asc(),
        )
        .all()
    )

    standings = [
        {
            "rank": idx,
            "playerId": p.player_id,
            "playerName": p.player_name,
            "score": p.score,
            "accuracy": round(p.accuracy, 1),
            "completionTimeMs": p.completion_time_ms,
            "completed": p.completed,
        }
        for idx, p in enumerate(parts, start=1)
    ]

    return {
        "id": t.id,
        "title": t.title,
        "format": t.format,
        "difficulty": t.difficulty,
        "gameIds": json.loads(t.game_ids_json),
        "status": t.status,
        "maxParticipants": t.max_participants,
        "participantCount": len(parts),
        "endsAt": t.ends_at.isoformat(),
        "standings": standings,
    }


def register_for_tournament(db: Session, *, tournament_id: str, player_id: str, player_name: str) -> Dict[str, Any]:
    t = db.query(DBPerceptionTournament).filter(DBPerceptionTournament.id == tournament_id).first()
    if not t:
        raise ValueError("Tournament not found.")
    if t.ends_at.replace(tzinfo=timezone.utc) < datetime.now(timezone.utc):
        raise ValueError("Tournament has already ended.")

    existing = (
        db.query(DBPerceptionTournamentParticipant)
        .filter(
            DBPerceptionTournamentParticipant.tournament_id == tournament_id,
            DBPerceptionTournamentParticipant.player_id == player_id,
        )
        .first()
    )
    if not existing:
        count = (
            db.query(DBPerceptionTournamentParticipant)
            .filter(DBPerceptionTournamentParticipant.tournament_id == tournament_id)
            .count()
        )
        if count >= t.max_participants:
            raise ValueError("Tournament is full.")
        db.add(
            DBPerceptionTournamentParticipant(
                tournament_id=tournament_id,
                player_id=player_id,
                player_name=player_name or "Player",
                registered_at=datetime.now(timezone.utc),
            )
        )
        db.commit()

    return get_tournament_details(db, tournament_id)


# ==============================================================================
# MULTIPLAYER PERSISTENCE HOOK
# ==============================================================================


def persist_multiplayer_match_results(db: Session, match_state: Dict[str, Any]) -> None:
    if not match_state or match_state.get("game_id") != ARENA_CONFIG["game_id"]:
        return
    if match_state.get("status") != "finished" or match_state.get("persisted_stats"):
        return

    session_id = match_state.get("session_id") or str(uuid.uuid4())
    mode = match_state.get("mode", "duel")
    winner_id = match_state.get("winner_id")

    for entry in match_state.get("leaderboard", []):
        pid = entry["player_id"]
        pname = entry.get("player_name", "Player")
        score = int(entry.get("total_score", 0))
        avg_acc = float(entry.get("average_accuracy", 0.0))
        total_time = int(entry.get("total_time_ms", 0))

        stats = _get_or_create_player_stats(db, pid, pname)
        stats.total_games_played += 1
        stats.best_score = max(stats.best_score, score)
        if pid == winner_id:
            stats.multiplayer_wins += 1
            stats.total_xp += 60
        else:
            stats.total_xp += 25
        stats.level = calculate_level_from_xp(stats.total_xp)["level"]
        skill_map = json.loads(stats.skill_stats_json or "{}")
        _evaluate_achievements(db, stats, skill_map)

        _record_leaderboard(
            db,
            session_id=session_id,
            player_id=pid,
            player_name=pname,
            mode=mode,
            game_id="mixed",
            score=score,
            accuracy=avg_acc,
            completion_time_ms=total_time,
        )

    match_state["persisted_stats"] = True


def get_arena_catalog() -> Dict[str, Any]:
    challenges = [c.metadata() for c in list_challenges()]
    return {
        "gameId": ARENA_CONFIG["game_id"],
        "title": ARENA_CONFIG["title"],
        "tagline": ARENA_CONFIG["tagline"],
        "description": ARENA_CONFIG["description"],
        "maxScorePerGame": ARENA_CONFIG["max_score_per_game"],
        "dailyMaxScore": ARENA_CONFIG["daily_max_score"],
        "difficultyLevels": DIFFICULTY_LEVELS,
        "challenges": challenges,
        "achievements": ACHIEVEMENTS_CATALOG,
    }
