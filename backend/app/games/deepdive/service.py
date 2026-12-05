"""Service layer for DeepDive solo modes, daily challenge, persistence, and multiplayer stats sync."""

import json
import time
import uuid
from datetime import datetime, timezone
from typing import Any, Dict, List, Optional
from sqlalchemy.orm import Session

from backend.app.games.deepdive.answer_validator import validate_answer_async
from backend.app.games.deepdive.models import (
    DBDeepDiveAnswerStat,
    DBDeepDiveDailyAttempt,
    DBDeepDiveDailyChallenge,
    DBDeepDiveLeaderboardEntry,
    DBDeepDivePlayerAnswer,
    DBDeepDiveSession,
)
from backend.app.games.deepdive.question_bank import (
    DEEPDIVE_CATEGORIES,
    get_all_questions,
    get_daily_question_ids,
    get_question_by_id,
    get_utc_today_str,
    select_questions,
)
from backend.app.games.deepdive.rarity_engine import evaluate_and_record_historical_rarity
from backend.app.games.deepdive.schemas import GameModeInfo
from backend.app.games.deepdive.scoring import (
    compute_daily_streaks,
    get_leaderboard,
    record_leaderboard_entry,
)

TIMING_GRACE_SECONDS = 2.0

GAME_MODES: List[GameModeInfo] = [
    GameModeInfo(
        id="daily",
        name="Solo Daily Dive",
        description="Seven daily questions synchronized worldwide (UTC). One attempt per day for the Daily Leaderboard.",
        min_players=1,
        max_players=1,
        default_questions=7,
        default_timer_seconds=25,
        is_multiplayer=False,
    ),
    GameModeInfo(
        id="quick",
        name="Quick Dive",
        description="Instant 7-question solo run across random categories with historical rarity scoring.",
        min_players=1,
        max_players=1,
        default_questions=7,
        default_timer_seconds=25,
        is_multiplayer=False,
    ),
    GameModeInfo(
        id="category",
        name="Category Challenge",
        description="Focus on a single category out of 15 curated domains and prove your depth of knowledge.",
        min_players=1,
        max_players=1,
        default_questions=7,
        default_timer_seconds=25,
        is_multiplayer=False,
    ),
    GameModeInfo(
        id="endless",
        name="Endless Dive",
        description="Keep answering until you make a mistake or choose to bank your streak and stop.",
        min_players=1,
        max_players=1,
        default_questions=None,
        default_timer_seconds=25,
        is_multiplayer=False,
    ),
    GameModeInfo(
        id="friend_challenge",
        name="Friend Challenge",
        description="Private 2–8 player room with configurable questions, categories, difficulty, and live group rarity.",
        min_players=2,
        max_players=8,
        default_questions=7,
        default_timer_seconds=25,
        is_multiplayer=True,
    ),
    GameModeInfo(
        id="party",
        name="Multiplayer Party",
        description="Fast-paced 2–8 player arena with 7 randomized questions, 20s timers, and live round scoreboards.",
        min_players=2,
        max_players=8,
        default_questions=7,
        default_timer_seconds=20,
        is_multiplayer=True,
    ),
]


def get_or_create_daily_challenge(db: Session, utc_date: Optional[str] = None) -> DBDeepDiveDailyChallenge:
    date_str = utc_date or get_utc_today_str()
    existing = (
        db.query(DBDeepDiveDailyChallenge)
        .filter(DBDeepDiveDailyChallenge.challenge_date == date_str)
        .first()
    )
    if existing:
        return existing

    q_ids = get_daily_question_ids(date_str, count=7)
    challenge = DBDeepDiveDailyChallenge(
        challenge_date=date_str,
        question_set_id=f"daily_{date_str}",
        question_ids_json=json.dumps(q_ids),
        status="active",
        created_at=datetime.now(timezone.utc),
    )
    db.add(challenge)
    db.commit()
    db.refresh(challenge)
    return challenge


def get_daily_overview(db: Session, player_id: Optional[str] = None, utc_date: Optional[str] = None) -> Dict[str, Any]:
    date_str = utc_date or get_utc_today_str()
    challenge = get_or_create_daily_challenge(db, date_str)
    q_ids = json.loads(challenge.question_ids_json)

    attempt = None
    personal_best = 0
    current_streak = 0
    best_streak = 0

    if player_id:
        attempt = (
            db.query(DBDeepDiveDailyAttempt)
            .filter(
                DBDeepDiveDailyAttempt.challenge_date == date_str,
                DBDeepDiveDailyAttempt.player_id == player_id,
            )
            .first()
        )
        all_attempts = (
            db.query(DBDeepDiveDailyAttempt)
            .filter(DBDeepDiveDailyAttempt.player_id == player_id)
            .all()
        )
        personal_best = max([a.total_score for a in all_attempts], default=0)
        current_streak, best_streak = compute_daily_streaks(db, player_id)

    lb = get_leaderboard(db, scope="daily", challenge_date=date_str, limit=15)

    return {
        "challenge_date": date_str,
        "question_set_id": challenge.question_set_id,
        "total_questions": len(q_ids),
        "answer_timer": 25,
        "completed": attempt is not None,
        "can_play_for_leaderboard": attempt is None,
        "previous_score": attempt.total_score if attempt else None,
        "previous_correct": attempt.correct_answers if attempt else None,
        "current_streak": current_streak,
        "best_streak": best_streak,
        "personal_best": personal_best,
        "leaderboard": lb,
    }


def _recent_question_ids_for_player(db: Session, player_id: str, limit: int = 35) -> List[str]:
    rows = (
        db.query(DBDeepDivePlayerAnswer.question_id)
        .filter(DBDeepDivePlayerAnswer.player_id == player_id)
        .order_by(DBDeepDivePlayerAnswer.submitted_at.desc())
        .limit(limit)
        .all()
    )
    return [r[0] for r in rows]


def _build_public_question(
    q: Dict[str, Any],
    index: int,
    total: Optional[int],
    answer_timer: int,
    deadline_at: Optional[float],
) -> Dict[str, Any]:
    now = time.time()
    rem = max(0.0, round(deadline_at - now, 1)) if deadline_at else float(answer_timer)
    return {
        "id": q["id"],
        "question_text": q["question_text"],
        "category": q["category"],
        "difficulty": q["difficulty"],
        "answer_timer": answer_timer,
        "question_number": index + 1,
        "total_questions": total,
        "deadline_at": deadline_at,
        "remaining_seconds": rem,
    }


def start_solo_session(
    db: Session,
    mode: str,
    player_id: str,
    player_name: str = "Player",
    category: Optional[str] = None,
    difficulty: Optional[str] = None,
    num_questions: int = 7,
    answer_timer: int = 25,
    replay: bool = False,
    challenge_date: Optional[str] = None,
) -> Dict[str, Any]:
    mode_clean = mode.lower().strip()
    if mode_clean not in ("daily", "quick", "category", "endless"):
        raise ValueError(f"Unsupported solo mode '{mode}'.")

    if not player_id or not player_id.strip():
        raise ValueError("Valid player_id is required.")

    is_replay = False
    target_date = None
    question_set_id = f"{mode_clean}_{uuid.uuid4().hex[:10]}"

    if mode_clean == "daily":
        target_date = challenge_date or get_utc_today_str()
        challenge = get_or_create_daily_challenge(db, target_date)
        question_set_id = challenge.question_set_id
        existing_attempt = (
            db.query(DBDeepDiveDailyAttempt)
            .filter(
                DBDeepDiveDailyAttempt.challenge_date == target_date,
                DBDeepDiveDailyAttempt.player_id == player_id,
            )
            .first()
        )
        if existing_attempt and not replay:
            raise ValueError("You have already completed today's Daily Dive. Replay mode is available for practice.")
        if existing_attempt or target_date != get_utc_today_str():
            is_replay = True
        q_ids = json.loads(challenge.question_ids_json)
        answer_timer = 25
    elif mode_clean == "category":
        if not category or category not in DEEPDIVE_CATEGORIES:
            raise ValueError("Please choose a valid DeepDive category.")
        exclude = _recent_question_ids_for_player(db, player_id, limit=20)
        selected = select_questions(
            num_questions=num_questions,
            categories=[category],
            difficulty=difficulty,
            exclude_ids=exclude,
        )
        q_ids = [q["id"] for q in selected]
    elif mode_clean == "endless":
        exclude = _recent_question_ids_for_player(db, player_id, limit=20)
        selected = select_questions(
            num_questions=25,
            categories=[category] if category else None,
            difficulty=difficulty,
            exclude_ids=exclude,
        )
        q_ids = [q["id"] for q in selected]
    else:  # quick
        exclude = _recent_question_ids_for_player(db, player_id, limit=30)
        selected = select_questions(
            num_questions=num_questions,
            difficulty=difficulty,
            exclude_ids=exclude,
        )
        q_ids = [q["id"] for q in selected]

    now = time.time()
    session = DBDeepDiveSession(
        id=str(uuid.uuid4()),
        mode=mode_clean,
        category=category,
        difficulty=difficulty,
        question_set_id=question_set_id,
        question_ids_json=json.dumps(q_ids),
        player_id=player_id,
        player_name=player_name.strip() or "Player",
        challenge_date=target_date,
        is_replay=is_replay,
        answer_timer=answer_timer,
        current_index=0,
        current_question_started_at=now,
        current_question_deadline_at=now + answer_timer,
        status="in_progress",
        started_at=datetime.now(timezone.utc),
    )
    db.add(session)
    db.commit()
    db.refresh(session)
    return get_solo_session_state(db, session.id, player_id)


def get_solo_session_state(db: Session, session_id: str, player_id: Optional[str] = None) -> Dict[str, Any]:
    session = db.query(DBDeepDiveSession).filter(DBDeepDiveSession.id == session_id).first()
    if not session:
        raise ValueError("Session not found.")
    if player_id and session.player_id != player_id:
        raise ValueError("Unauthorized access to session.")

    q_ids = json.loads(session.question_ids_json)
    answers = (
        db.query(DBDeepDivePlayerAnswer)
        .filter(DBDeepDivePlayerAnswer.session_id == session.id)
        .order_by(DBDeepDivePlayerAnswer.question_index.asc())
        .all()
    )
    answered_indices = {a.question_index for a in answers}

    current_q_view = None
    if session.status == "in_progress" and session.current_index < len(q_ids):
        # Only expose active question if not already answered (if answered, client is on reveal waiting for next)
        if session.current_index not in answered_indices:
            q = get_question_by_id(q_ids[session.current_index])
            if q:
                total_q = None if session.mode == "endless" else len(q_ids)
                current_q_view = _build_public_question(
                    q,
                    session.current_index,
                    total_q,
                    session.answer_timer,
                    session.current_question_deadline_at,
                )

    history = [
        {
            "question_index": a.question_index,
            "question_id": a.question_id,
            "submitted_answer": a.submitted_answer,
            "canonical_answer": a.canonical_answer,
            "is_valid": a.is_valid,
            "rarity_score": a.rarity_score,
            "rarity_source": a.rarity_source,
            "explanation": a.explanation,
        }
        for a in answers
    ]

    valid_scores = [a.rarity_score for a in answers if a.is_valid]
    avg_rarity = round(sum(valid_scores) / len(valid_scores), 1) if valid_scores else 0.0

    return {
        "session_id": session.id,
        "mode": session.mode,
        "status": session.status,
        "is_replay": session.is_replay,
        "challenge_date": session.challenge_date,
        "category": session.category,
        "difficulty": session.difficulty,
        "answer_timer": session.answer_timer,
        "current_index": session.current_index,
        "total_questions": None if session.mode == "endless" else len(q_ids),
        "total_score": session.total_score,
        "correct_answers": session.correct_answers,
        "incorrect_answers": session.incorrect_answers,
        "rarest_answer": session.rarest_answer,
        "rarest_score": session.rarest_score,
        "average_rarity": avg_rarity,
        "completion_time_seconds": round(session.completion_time_seconds, 2),
        "current_question": current_q_view,
        "history": history,
    }


def _finalize_solo_session(db: Session, session: DBDeepDiveSession) -> None:
    session.status = "completed"
    session.completed_at = datetime.now(timezone.utc)
    db.flush()

    if session.is_replay:
        return

    # Anti-replay recording for Daily Dive
    if session.mode == "daily" and session.challenge_date:
        existing_daily = (
            db.query(DBDeepDiveDailyAttempt)
            .filter(
                DBDeepDiveDailyAttempt.challenge_date == session.challenge_date,
                DBDeepDiveDailyAttempt.player_id == session.player_id,
            )
            .first()
        )
        if existing_daily:
            return
        db.add(
            DBDeepDiveDailyAttempt(
                challenge_date=session.challenge_date,
                player_id=session.player_id,
                session_id=session.id,
                total_score=session.total_score,
                correct_answers=session.correct_answers,
                completion_time_seconds=session.completion_time_seconds,
                completed_at=session.completed_at,
            )
        )

    record_leaderboard_entry(
        db=db,
        session_id=session.id,
        player_id=session.player_id,
        player_name=session.player_name,
        mode=session.mode,
        total_score=session.total_score,
        correct_answers=session.correct_answers,
        unique_canonical_count=session.unique_canonical_count,
        completion_time_seconds=session.completion_time_seconds,
        rarest_answer=session.rarest_answer,
        rarest_score=session.rarest_score,
        challenge_date=session.challenge_date,
    )


async def submit_solo_answer(
    db: Session,
    session_id: str,
    player_id: str,
    answer: str,
    timed_out: bool = False,
) -> Dict[str, Any]:
    session = db.query(DBDeepDiveSession).filter(DBDeepDiveSession.id == session_id).first()
    if not session:
        raise ValueError("Session not found.")
    if session.player_id != player_id:
        raise ValueError("Unauthorized player submission.")
    if session.status != "in_progress":
        raise ValueError("Session is already completed.")

    q_ids = json.loads(session.question_ids_json)
    idx = session.current_index
    if idx >= len(q_ids):
        raise ValueError("No active question remaining.")

    question = get_question_by_id(q_ids[idx])
    if not question:
        raise ValueError("Question not found.")

    # Duplicate submission guard
    existing_ans = (
        db.query(DBDeepDivePlayerAnswer)
        .filter(
            DBDeepDivePlayerAnswer.session_id == session.id,
            DBDeepDivePlayerAnswer.player_id == player_id,
            DBDeepDivePlayerAnswer.question_id == question["id"],
        )
        .first()
    )
    if existing_ans:
        raise ValueError("Answer already submitted for this question.")

    now = time.time()
    deadline = session.current_question_deadline_at or (now + session.answer_timer)
    started_at = session.current_question_started_at or now
    server_timed_out = timed_out or (now > deadline + TIMING_GRACE_SECONDS)
    raw_text = "" if server_timed_out else (answer or "").strip()

    elapsed = min(float(session.answer_timer), max(0.0, now - started_at))
    session.completion_time_seconds = round(session.completion_time_seconds + elapsed, 2)

    if server_timed_out and not raw_text:
        is_valid = False
        canonical = None
        match_method = "timeout"
        confidence = 0.0
        explanation = question.get("explanation", "")
    else:
        val_res = await validate_answer_async(question, raw_text, db=db)
        is_valid = val_res.is_valid
        canonical = val_res.canonical_answer
        match_method = val_res.match_method
        confidence = val_res.confidence
        explanation = val_res.explanation

    rarity_info = evaluate_and_record_historical_rarity(
        db=db if not session.is_replay else None,
        question=question,
        canonical_answer=canonical,
        is_valid=is_valid,
    )
    rarity_score = int(rarity_info["rarity_score"]) if is_valid else 0

    ans_row = DBDeepDivePlayerAnswer(
        session_id=session.id,
        player_id=player_id,
        question_id=question["id"],
        question_index=idx,
        submitted_answer=raw_text,
        canonical_answer=canonical,
        is_valid=is_valid,
        match_method=match_method,
        confidence=confidence,
        rarity_score=rarity_score,
        rarity_source=rarity_info["rarity_source"],
        explanation=explanation,
        submitted_at=datetime.now(timezone.utc),
    )
    db.add(ans_row)

    if is_valid and canonical:
        session.total_score += rarity_score
        session.correct_answers += 1
        # Track unique canonical answers count
        prev_canons = {
            a.canonical_answer
            for a in db.query(DBDeepDivePlayerAnswer)
            .filter(DBDeepDivePlayerAnswer.session_id == session.id, DBDeepDivePlayerAnswer.is_valid.is_(True))
            .all()
            if a.canonical_answer
        }
        prev_canons.add(canonical)
        session.unique_canonical_count = len(prev_canons)
        if rarity_score >= session.rarest_score:
            session.rarest_score = rarity_score
            session.rarest_answer = canonical
    else:
        session.incorrect_answers += 1

    endless_eliminated = False
    if session.mode == "endless" and not is_valid:
        endless_eliminated = True
        _finalize_solo_session(db, session)
    elif session.mode != "endless" and idx + 1 >= len(q_ids):
        _finalize_solo_session(db, session)

    db.commit()

    return {
        "question_id": question["id"],
        "question_text": question["question_text"],
        "submitted_answer": raw_text,
        "canonical_answer": canonical,
        "is_valid": is_valid,
        "match_method": match_method,
        "confidence": confidence,
        "rarity_score": rarity_score,
        "rarity_source": rarity_info["rarity_source"],
        "has_sufficient_historical_data": rarity_info["has_sufficient_historical_data"],
        "total_valid_submissions": rarity_info["total_valid_submissions"],
        "explanation": explanation,
        "distribution": rarity_info["distribution"],
        "total_score": session.total_score,
        "correct_answers": session.correct_answers,
        "incorrect_answers": session.incorrect_answers,
        "session_status": session.status,
        "endless_eliminated": endless_eliminated,
    }


def advance_solo_question(db: Session, session_id: str, player_id: str) -> Dict[str, Any]:
    session = db.query(DBDeepDiveSession).filter(DBDeepDiveSession.id == session_id).first()
    if not session:
        raise ValueError("Session not found.")
    if session.player_id != player_id:
        raise ValueError("Unauthorized player.")

    if session.status != "in_progress":
        return get_solo_session_state(db, session.id, player_id)

    q_ids = json.loads(session.question_ids_json)
    next_idx = session.current_index + 1

    # Endless Dive: dynamically append fresh questions when reaching end of buffer
    if session.mode == "endless" and next_idx >= len(q_ids):
        more = select_questions(
            num_questions=20,
            categories=[session.category] if session.category else None,
            difficulty=session.difficulty,
            exclude_ids=q_ids,
        )
        if not more:
            more = select_questions(num_questions=20)
        q_ids.extend([q["id"] for q in more])
        session.question_ids_json = json.dumps(q_ids)

    if next_idx >= len(q_ids):
        _finalize_solo_session(db, session)
    else:
        now = time.time()
        session.current_index = next_idx
        session.current_question_started_at = now
        session.current_question_deadline_at = now + session.answer_timer

    db.commit()
    return get_solo_session_state(db, session.id, player_id)


def finish_endless_session(db: Session, session_id: str, player_id: str) -> Dict[str, Any]:
    session = db.query(DBDeepDiveSession).filter(DBDeepDiveSession.id == session_id).first()
    if not session:
        raise ValueError("Session not found.")
    if session.player_id != player_id:
        raise ValueError("Unauthorized player.")
    if session.mode != "endless":
        raise ValueError("Only Endless Dive sessions can be ended manually.")
    if session.status == "in_progress":
        _finalize_solo_session(db, session)
        db.commit()
    return get_solo_session_state(db, session.id, player_id)


def persist_multiplayer_match_results(db: Session, match_state: Dict[str, Any]) -> None:
    """
    Records finished multiplayer match results into historical answer stats and leaderboard,
    guarded against duplicate persistence.
    """
    if not match_state or match_state.get("game_id") != "deepdive":
        return
    if match_state.get("status") != "finished" or match_state.get("persisted_stats"):
        return

    session_id = match_state.get("session_id") or str(uuid.uuid4())
    mode = match_state.get("mode", "friend_challenge")

    # Aggregate valid canonical answer counts before writing to DB to avoid duplicate inserts
    stat_increments: Dict[tuple[str, str], int] = {}
    for _, q_res in match_state.get("question_results", {}).items():
        q_id = q_res.get("question_id")
        if not q_id:
            continue
        for p_res in q_res.get("player_results", []):
            if p_res.get("is_valid") and p_res.get("canonical_answer"):
                key = (q_id, p_res["canonical_answer"])
                stat_increments[key] = stat_increments.get(key, 0) + 1

    for (q_id, canon), inc in stat_increments.items():
        row = (
            db.query(DBDeepDiveAnswerStat)
            .filter(
                DBDeepDiveAnswerStat.question_id == q_id,
                DBDeepDiveAnswerStat.canonical_answer == canon,
            )
            .first()
        )
        if row:
            row.valid_submission_count += inc
            row.updated_at = datetime.now(timezone.utc)
        else:
            db.add(
                DBDeepDiveAnswerStat(
                    question_id=q_id,
                    canonical_answer=canon,
                    valid_submission_count=inc,
                    updated_at=datetime.now(timezone.utc),
                )
            )
    db.flush()

    # Record leaderboard entries for all players in the match
    for entry in match_state.get("leaderboard", []):
        record_leaderboard_entry(
            db=db,
            session_id=session_id,
            player_id=entry["player_id"],
            player_name=entry.get("player_name", "Player"),
            mode=mode,
            total_score=entry.get("total_score", 0),
            correct_answers=entry.get("correct_answers", 0),
            unique_canonical_count=entry.get("unique_canonical_count", 0),
            completion_time_seconds=entry.get("completion_time_seconds", 0.0),
            rarest_answer=entry.get("rarest_answer"),
            rarest_score=entry.get("rarest_score", 0),
            challenge_date=None,
        )

    match_state["persisted_stats"] = True


def list_categories_with_counts() -> List[Dict[str, Any]]:
    all_q = get_all_questions(active_only=True)
    counts: Dict[str, int] = {cat: 0 for cat in DEEPDIVE_CATEGORIES}
    for q in all_q:
        counts[q["category"]] = counts.get(q["category"], 0) + 1
    return [{"name": cat, "question_count": counts.get(cat, 0)} for cat in DEEPDIVE_CATEGORIES]
