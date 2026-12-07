"""FastAPI REST router for Perception Arena challenges, modes, progression, ghost, leaderboards, and tournaments."""

from typing import Any, Dict, List, Optional
from fastapi import APIRouter, Depends, HTTPException, Query, status
from pydantic import BaseModel, Field
from sqlalchemy.orm import Session

from backend.app.database import get_db
from backend.app.games.perception_arena.service import (
    advance_round,
    compare_ghost_results,
    create_ghost_challenge,
    create_tournament,
    finish_session,
    get_arena_catalog,
    get_daily_overview,
    get_ghost_challenge_info,
    get_leaderboard,
    get_player_profile,
    get_session_state,
    get_tournament_details,
    get_weekend_overview,
    list_tournaments,
    register_for_tournament,
    start_session,
    submit_round_answer,
)

router = APIRouter(prefix="/perception", tags=["Perception Arena"])


class StartPerceptionSessionRequest(BaseModel):
    mode: str = "quick_play"
    player_id: str
    player_name: str = "Player"
    game_id: Optional[str] = None
    difficulty: str = "medium"
    num_rounds: int = 3
    replay: bool = False
    challenge_date: Optional[str] = None
    ghost_code: Optional[str] = None
    tournament_id: Optional[str] = None


class SubmitPerceptionAnswerRequest(BaseModel):
    player_id: str
    answer: Dict[str, Any] = Field(default_factory=dict)
    response_time_ms: Optional[int] = None


class PlayerActionRequest(BaseModel):
    player_id: str


class CreateGhostRequest(BaseModel):
    player_id: str
    player_name: str = "Player"
    difficulty: str = "medium"
    game_ids: Optional[List[str]] = None


class CreateTournamentRequest(BaseModel):
    title: str = "Perception Open"
    created_by: str
    format: str = "points"
    difficulty: str = "medium"
    game_ids: Optional[List[str]] = None
    max_participants: int = 32
    duration_hours: int = 48


class RegisterTournamentRequest(BaseModel):
    player_id: str
    player_name: str = "Player"


@router.get("/config")
def get_perception_config():
    """Returns configurable Perception Arena title, 8 challenges catalog, and achievements."""
    return get_arena_catalog()


@router.get("/daily")
def get_perception_daily(
    player_id: Optional[str] = Query(default=None),
    challenge_date: Optional[str] = Query(default=None),
    db: Session = Depends(get_db),
):
    return get_daily_overview(db, player_id=player_id, utc_date=challenge_date)


@router.get("/weekend")
def get_perception_weekend(
    player_id: Optional[str] = Query(default=None),
    db: Session = Depends(get_db),
):
    return get_weekend_overview(db, player_id=player_id)


@router.post("/sessions/start")
def start_perception_session(req: StartPerceptionSessionRequest, db: Session = Depends(get_db)):
    try:
        return start_session(
            db,
            mode=req.mode,
            player_id=req.player_id,
            player_name=req.player_name,
            game_id=req.game_id,
            difficulty=req.difficulty,
            num_rounds=req.num_rounds,
            replay=req.replay,
            challenge_date=req.challenge_date,
            ghost_code=req.ghost_code,
            tournament_id=req.tournament_id,
        )
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc))


@router.get("/sessions/{session_id}")
def get_perception_session(
    session_id: str,
    player_id: Optional[str] = Query(default=None),
    db: Session = Depends(get_db),
):
    try:
        return get_session_state(db, session_id=session_id, player_id=player_id)
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=str(exc))


@router.post("/sessions/{session_id}/submit")
def submit_perception_answer(
    session_id: str,
    req: SubmitPerceptionAnswerRequest,
    db: Session = Depends(get_db),
):
    try:
        return submit_round_answer(
            db,
            session_id=session_id,
            player_id=req.player_id,
            answer_payload=req.answer,
            client_response_time_ms=req.response_time_ms,
        )
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc))


@router.post("/sessions/{session_id}/next")
def next_perception_round(
    session_id: str,
    req: PlayerActionRequest,
    db: Session = Depends(get_db),
):
    try:
        return advance_round(db, session_id=session_id, player_id=req.player_id)
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc))


@router.post("/sessions/{session_id}/finish")
def finish_perception_session(
    session_id: str,
    req: PlayerActionRequest,
    db: Session = Depends(get_db),
):
    try:
        return finish_session(db, session_id=session_id, player_id=req.player_id)
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc))


@router.get("/profile/{player_id}")
def get_perception_profile(player_id: str, db: Session = Depends(get_db)):
    return get_player_profile(db, player_id)


@router.get("/leaderboards")
def get_perception_leaderboards(
    scope: str = Query(default="global"),
    game_id: Optional[str] = Query(default=None),
    challenge_date: Optional[str] = Query(default=None),
    weekend_key: Optional[str] = Query(default=None),
    player_ids: Optional[str] = Query(default=None),
    page: int = Query(default=1, ge=1),
    page_size: int = Query(default=20, ge=1, le=100),
    db: Session = Depends(get_db),
):
    pid_list = [p.strip() for p in player_ids.split(",") if p.strip()] if player_ids else None
    return get_leaderboard(
        db,
        scope=scope,
        game_id=game_id,
        challenge_date=challenge_date,
        weekend_key=weekend_key,
        player_ids=pid_list,
        page=page,
        page_size=page_size,
    )


@router.post("/ghost/create")
def create_ghost(req: CreateGhostRequest, db: Session = Depends(get_db)):
    return create_ghost_challenge(
        db,
        creator_id=req.player_id,
        creator_name=req.player_name,
        difficulty=req.difficulty,
        game_ids=req.game_ids,
    )


@router.get("/ghost/{ghost_code}")
def get_ghost(
    ghost_code: str,
    player_id: Optional[str] = Query(default=None),
    db: Session = Depends(get_db),
):
    try:
        return get_ghost_challenge_info(db, ghost_code, viewer_id=player_id)
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=str(exc))


@router.get("/ghost/{ghost_code}/compare")
def compare_ghost(
    ghost_code: str,
    player_id: Optional[str] = Query(default=None),
    db: Session = Depends(get_db),
):
    try:
        info = get_ghost_challenge_info(db, ghost_code, viewer_id=player_id)
        if player_id and not info["viewerCompleted"]:
            raise ValueError("Complete your attempt first before viewing your opponent's breakdown.")
        return compare_ghost_results(db, ghost_code)
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc))


@router.get("/tournaments")
def get_tournaments_list(db: Session = Depends(get_db)):
    return {"tournaments": list_tournaments(db)}


@router.post("/tournaments")
def create_perception_tournament(req: CreateTournamentRequest, db: Session = Depends(get_db)):
    return create_tournament(
        db,
        title=req.title,
        created_by=req.created_by,
        format_type=req.format,
        difficulty=req.difficulty,
        game_ids=req.game_ids,
        max_participants=req.max_participants,
        duration_hours=req.duration_hours,
    )


@router.get("/tournaments/{tournament_id}")
def get_perception_tournament(tournament_id: str, db: Session = Depends(get_db)):
    try:
        return get_tournament_details(db, tournament_id)
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=str(exc))


@router.post("/tournaments/{tournament_id}/register")
def register_perception_tournament(
    tournament_id: str,
    req: RegisterTournamentRequest,
    db: Session = Depends(get_db),
):
    try:
        return register_for_tournament(
            db,
            tournament_id=tournament_id,
            player_id=req.player_id,
            player_name=req.player_name,
        )
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc))
