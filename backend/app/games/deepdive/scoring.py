"""Server-authoritative scoring, leaderboard queries, and player statistics for DeepDive."""

from datetime import datetime, timedelta, timezone
from typing import Any, Dict, List, Optional
from sqlalchemy.orm import Session

from backend.app.games.deepdive.models import (
    DBDeepDiveDailyAttempt,
    DBDeepDiveLeaderboardEntry,
    DBDeepDivePlayerAnswer,
    DBDeepDiveSession,
)
from backend.app.games.deepdive.question_bank import get_question_by_id, get_utc_today_str


def record_leaderboard_entry(
    db: Session,
    session_id: str,
    player_id: str,
    player_name: str,
    mode: str,
    total_score: int,
    correct_answers: int,
    unique_canonical_count: int,
    completion_time_seconds: float,
    rarest_answer: Optional[str] = None,
    rarest_score: int = 0,
    challenge_date: Optional[str] = None,
) -> DBDeepDiveLeaderboardEntry:
    """
    Inserts a leaderboard entry with duplicate protection (unique `(session_id, player_id)`).
    """
    existing = (
        db.query(DBDeepDiveLeaderboardEntry)
        .filter(
            DBDeepDiveLeaderboardEntry.session_id == session_id,
            DBDeepDiveLeaderboardEntry.player_id == player_id,
        )
        .first()
    )
    if existing:
        return existing

    entry = DBDeepDiveLeaderboardEntry(
        session_id=session_id,
        player_id=player_id,
        player_name=player_name or "Player",
        mode=mode,
        challenge_date=challenge_date,
        total_score=int(total_score),
        correct_answers=int(correct_answers),
        unique_canonical_count=int(unique_canonical_count),
        completion_time_seconds=round(float(completion_time_seconds), 2),
        rarest_answer=rarest_answer,
        rarest_score=int(rarest_score or 0),
        created_at=datetime.now(timezone.utc),
    )
    db.add(entry)
    db.commit()
    db.refresh(entry)
    return entry


def get_leaderboard(
    db: Session,
    scope: str = "daily",
    challenge_date: Optional[str] = None,
    player_ids: Optional[List[str]] = None,
    limit: int = 25,
) -> List[Dict[str, Any]]:
    """
    Queries server-authoritative leaderboards with strict tie-breakers:
    1. Highest total_score
    2. Higher correct_answers
    3. Higher unique_canonical_count
    4. Faster completion_time_seconds
    """
    scope_clean = (scope or "daily").lower().strip()
    now = datetime.now(timezone.utc)
    query = db.query(DBDeepDiveLeaderboardEntry)

    if scope_clean == "daily":
        target_date = challenge_date or get_utc_today_str()
        query = query.filter(
            DBDeepDiveLeaderboardEntry.mode == "daily",
            DBDeepDiveLeaderboardEntry.challenge_date == target_date,
        )
    elif scope_clean == "endless":
        query = query.filter(DBDeepDiveLeaderboardEntry.mode == "endless")
    else:
        # Keep endless runs separate from standard global/weekly/monthly 7-question rankings
        query = query.filter(DBDeepDiveLeaderboardEntry.mode != "endless")
        if scope_clean == "weekly":
            since = now - timedelta(days=7)
            query = query.filter(DBDeepDiveLeaderboardEntry.created_at >= since)
        elif scope_clean == "monthly":
            since = now - timedelta(days=30)
            query = query.filter(DBDeepDiveLeaderboardEntry.created_at >= since)
        elif scope_clean == "friends" and player_ids:
            query = query.filter(DBDeepDiveLeaderboardEntry.player_id.in_(player_ids))

    rows = (
        query.order_by(
            DBDeepDiveLeaderboardEntry.total_score.desc(),
            DBDeepDiveLeaderboardEntry.correct_answers.desc(),
            DBDeepDiveLeaderboardEntry.unique_canonical_count.desc(),
            DBDeepDiveLeaderboardEntry.completion_time_seconds.asc(),
        )
        .limit(limit)
        .all()
    )

    results: List[Dict[str, Any]] = []
    for idx, r in enumerate(rows, start=1):
        results.append(
            {
                "rank": idx,
                "player_id": r.player_id,
                "player_name": r.player_name,
                "mode": r.mode,
                "total_score": r.total_score,
                "correct_answers": r.correct_answers,
                "unique_canonical_count": r.unique_canonical_count,
                "completion_time_seconds": r.completion_time_seconds,
                "rarest_answer": r.rarest_answer,
                "rarest_score": r.rarest_score,
                "challenge_date": r.challenge_date,
                "created_at": r.created_at.isoformat() if r.created_at else "",
            }
        )
    return results


def compute_daily_streaks(db: Session, player_id: str) -> tuple[int, int]:
    """Computes (current_streak, best_streak) across UTC daily challenge attempts."""
    attempts = (
        db.query(DBDeepDiveDailyAttempt)
        .filter(DBDeepDiveDailyAttempt.player_id == player_id)
        .order_by(DBDeepDiveDailyAttempt.challenge_date.desc())
        .all()
    )
    if not attempts:
        return 0, 0

    dates = sorted({a.challenge_date for a in attempts}, reverse=True)
    today = datetime.now(timezone.utc).date()
    parsed = [datetime.strptime(d, "%Y-%m-%d").date() for d in dates]

    # Best streak
    best = 1
    run = 1
    for i in range(1, len(parsed)):
        if (parsed[i - 1] - parsed[i]).days == 1:
            run += 1
            best = max(best, run)
        else:
            run = 1

    # Current streak (active if played today or yesterday in UTC)
    current = 0
    if (today - parsed[0]).days <= 1:
        current = 1
        for i in range(1, len(parsed)):
            if (parsed[i - 1] - parsed[i]).days == 1:
                current += 1
            else:
                break

    return current, best


def get_player_statistics(db: Session, player_id: str) -> Dict[str, Any]:
    """Aggregates persistent DeepDive statistics for a player."""
    sessions = (
        db.query(DBDeepDiveSession)
        .filter(
            DBDeepDiveSession.player_id == player_id,
            DBDeepDiveSession.status == "completed",
        )
        .order_by(DBDeepDiveSession.completed_at.desc())
        .all()
    )

    lb_rows = (
        db.query(DBDeepDiveLeaderboardEntry)
        .filter(DBDeepDiveLeaderboardEntry.player_id == player_id)
        .order_by(DBDeepDiveLeaderboardEntry.created_at.desc())
        .all()
    )

    answers = (
        db.query(DBDeepDivePlayerAnswer)
        .filter(DBDeepDivePlayerAnswer.player_id == player_id)
        .all()
    )

    player_name = "Player"
    if sessions:
        player_name = sessions[0].player_name
    elif lb_rows:
        player_name = lb_rows[0].player_name

    # Combine solo completed sessions and multiplayer leaderboard entries
    standard_scores: List[int] = [s.total_score for s in sessions if s.mode != "endless"]
    session_ids_seen = {s.id for s in sessions}
    for lb in lb_rows:
        if lb.session_id not in session_ids_seen and lb.mode != "endless":
            standard_scores.append(lb.total_score)

    endless_sessions = [s for s in sessions if s.mode == "endless"]
    endless_best_score = max([s.total_score for s in endless_sessions], default=0)
    endless_best_streak = max([s.correct_answers for s in endless_sessions], default=0)

    games_played = len(standard_scores) + len(endless_sessions)
    avg_score = round(sum(standard_scores) / len(standard_scores), 1) if standard_scores else 0.0
    best_score = max(standard_scores, default=0)

    # Rarest answer & best category
    rarest_answer_ever: Optional[str] = None
    rarest_answer_score = 0
    total_correct = 0
    cat_stats: Dict[str, List[int]] = {}

    for ans in answers:
        if ans.is_valid:
            total_correct += 1
            if ans.rarity_score >= rarest_answer_score and ans.canonical_answer:
                rarest_answer_score = ans.rarity_score
                rarest_answer_ever = ans.canonical_answer
            q = get_question_by_id(ans.question_id)
            if q:
                cat_stats.setdefault(q["category"], []).append(ans.rarity_score)

    most_successful_category: Optional[str] = None
    if cat_stats:
        most_successful_category = max(
            cat_stats.items(),
            key=lambda kv: (len(kv[1]), sum(kv[1]) / len(kv[1])),
        )[0]

    current_streak, best_streak = compute_daily_streaks(db, player_id)

    recent = []
    for s in sessions[:10]:
        recent.append(
            {
                "session_id": s.id,
                "mode": s.mode,
                "category": s.category,
                "total_score": s.total_score,
                "correct_answers": s.correct_answers,
                "rarest_answer": s.rarest_answer,
                "rarest_score": s.rarest_score,
                "completed_at": s.completed_at.isoformat() if s.completed_at else "",
            }
        )

    return {
        "player_id": player_id,
        "player_name": player_name,
        "games_played": games_played,
        "average_score": avg_score,
        "best_score": best_score,
        "endless_best_score": endless_best_score,
        "endless_best_streak": endless_best_streak,
        "daily_streak": current_streak,
        "best_daily_streak": best_streak,
        "most_successful_category": most_successful_category,
        "rarest_answer_ever": rarest_answer_ever,
        "rarest_answer_score": rarest_answer_score,
        "total_correct_answers": total_correct,
        "recent_sessions": recent,
    }
