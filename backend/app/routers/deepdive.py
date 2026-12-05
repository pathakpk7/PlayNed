"""REST API router for DeepDive game modes, solo sessions, daily dive, leaderboards, and stats."""

from typing import List, Optional
from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.orm import Session

from backend.app.database import get_db
from backend.app.games.deepdive.schemas import (
    AnswerRevealPayload,
    DailyChallengeOverviewResponse,
    FinishEndlessRequest,
    GameModeInfo,
    LeaderboardResponse,
    PlayerStatsResponse,
    SoloSessionStateResponse,
    StartSoloSessionRequest,
    SubmitSoloAnswerRequest,
)
from backend.app.games.deepdive.service import (
    GAME_MODES,
    advance_solo_question,
    finish_endless_session,
    get_daily_overview,
    get_solo_session_state,
    list_categories_with_counts,
    start_solo_session,
    submit_solo_answer,
)
from backend.app.games.deepdive.scoring import get_leaderboard, get_player_statistics

router = APIRouter(prefix="/deepdive", tags=["DeepDive Trivia"])


@router.get("/modes", response_model=List[GameModeInfo])
def get_modes():
    """Returns all supported DeepDive gameplay modes."""
    return GAME_MODES


@router.get("/categories")
def get_categories():
    """Returns all 15 DeepDive question categories and verified counts."""
    return {"categories": list_categories_with_counts()}


@router.get("/daily", response_model=DailyChallengeOverviewResponse)
def get_daily_challenge(
    player_id: Optional[str] = Query(default=None),
    challenge_date: Optional[str] = Query(default=None),
    db: Session = Depends(get_db),
):
    """Returns today's UTC Daily Dive metadata, completion status, streaks, and leaderboard."""
    return get_daily_overview(db, player_id=player_id, utc_date=challenge_date)


@router.post("/sessions/start", response_model=SoloSessionStateResponse)
def start_session(req: StartSoloSessionRequest, db: Session = Depends(get_db)):
    """Starts a Solo DeepDive session (daily, quick, category, or endless)."""
    try:
        return start_solo_session(
            db=db,
            mode=req.mode,
            player_id=req.player_id,
            player_name=req.player_name,
            category=req.category,
            difficulty=req.difficulty,
            num_questions=req.num_questions,
            answer_timer=req.answer_timer,
            replay=req.replay,
            challenge_date=req.challenge_date,
        )
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc))


@router.get("/sessions/{session_id}", response_model=SoloSessionStateResponse)
def get_session(
    session_id: str,
    player_id: Optional[str] = Query(default=None),
    db: Session = Depends(get_db),
):
    """Retrieves sanitized solo session state (never leaks future questions or accepted answers)."""
    try:
        return get_solo_session_state(db, session_id=session_id, player_id=player_id)
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=str(exc))


@router.post("/sessions/{session_id}/answer", response_model=AnswerRevealPayload)
async def submit_answer(
    session_id: str,
    req: SubmitSoloAnswerRequest,
    db: Session = Depends(get_db),
):
    """Validates a solo answer, calculates historical rarity, updates scores, and returns reveal data."""
    try:
        return await submit_solo_answer(
            db=db,
            session_id=session_id,
            player_id=req.player_id,
            answer=req.answer,
            timed_out=req.timed_out,
        )
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc))


@router.post("/sessions/{session_id}/next", response_model=SoloSessionStateResponse)
def next_question(
    session_id: str,
    req: FinishEndlessRequest,
    db: Session = Depends(get_db),
):
    """Advances a solo session to the next question."""
    try:
        return advance_solo_question(db=db, session_id=session_id, player_id=req.player_id)
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc))


@router.post("/sessions/{session_id}/finish", response_model=SoloSessionStateResponse)
def finish_endless(
    session_id: str,
    req: FinishEndlessRequest,
    db: Session = Depends(get_db),
):
    """Voluntarily stops an Endless Dive run and banks the accumulated score."""
    try:
        return finish_endless_session(db=db, session_id=session_id, player_id=req.player_id)
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc))


@router.get("/leaderboard", response_model=LeaderboardResponse)
def get_deepdive_leaderboard(
    scope: str = Query(default="daily", description="daily, weekly, monthly, all_time, endless, friends"),
    challenge_date: Optional[str] = Query(default=None),
    player_ids: Optional[str] = Query(default=None, description="Comma-separated player IDs for friends scope"),
    limit: int = Query(default=25, ge=1, le=100),
    db: Session = Depends(get_db),
):
    """Returns server-authoritative DeepDive leaderboards."""
    pid_list = [p.strip() for p in player_ids.split(",") if p.strip()] if player_ids else None
    entries = get_leaderboard(
        db=db,
        scope=scope,
        challenge_date=challenge_date,
        player_ids=pid_list,
        limit=limit,
    )
    return {"scope": scope, "entries": entries}


@router.get("/stats/{player_id}", response_model=PlayerStatsResponse)
def get_deepdive_stats(player_id: str, db: Session = Depends(get_db)):
    """Returns persistent DeepDive player statistics."""
    return get_player_statistics(db=db, player_id=player_id)
