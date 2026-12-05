"""Pydantic request and response schemas for DeepDive."""

from typing import Any, Dict, List, Optional
from pydantic import BaseModel, Field


class GameModeInfo(BaseModel):
    id: str
    name: str
    description: str
    min_players: int
    max_players: int
    default_questions: Optional[int] = 7
    default_timer_seconds: int = 25
    is_multiplayer: bool = False


class PublicQuestionView(BaseModel):
    """Question payload sent to clients — never leaks accepted_answers."""

    id: str
    question_text: str
    category: str
    difficulty: str
    answer_timer: int = 25
    question_number: int = 1
    total_questions: Optional[int] = 7
    deadline_at: Optional[float] = None
    remaining_seconds: Optional[float] = None


class RarityBreakdownItem(BaseModel):
    canonical_answer: str
    count: int
    percentage: float
    rarity_score: int
    is_player_choice: bool = False
    players: List[str] = Field(default_factory=list)


class AnswerRevealPayload(BaseModel):
    question_id: str
    question_text: str
    submitted_answer: str
    canonical_answer: Optional[str] = None
    is_valid: bool
    match_method: str
    confidence: float
    rarity_score: int
    rarity_source: str  # live_group | historical | baseline_limited_data
    has_sufficient_historical_data: bool = True
    total_valid_submissions: int = 0
    explanation: str
    distribution: List[RarityBreakdownItem] = Field(default_factory=list)
    total_score: int = 0
    correct_answers: int = 0
    incorrect_answers: int = 0
    session_status: str = "in_progress"
    endless_eliminated: bool = False


class StartSoloSessionRequest(BaseModel):
    mode: str = Field(..., description="daily, quick, category, endless")
    player_id: str
    player_name: str = "Player"
    category: Optional[str] = None
    difficulty: Optional[str] = None
    num_questions: int = Field(default=7, ge=1, le=20)
    answer_timer: int = Field(default=25, ge=10, le=90)
    replay: bool = False
    challenge_date: Optional[str] = None


class SubmitSoloAnswerRequest(BaseModel):
    player_id: str
    answer: str = ""
    timed_out: bool = False


class FinishEndlessRequest(BaseModel):
    player_id: str


class SoloSessionStateResponse(BaseModel):
    session_id: str
    mode: str
    status: str
    is_replay: bool = False
    challenge_date: Optional[str] = None
    category: Optional[str] = None
    difficulty: Optional[str] = None
    answer_timer: int = 25
    current_index: int = 0
    total_questions: Optional[int] = 7
    total_score: int = 0
    correct_answers: int = 0
    incorrect_answers: int = 0
    rarest_answer: Optional[str] = None
    rarest_score: int = 0
    average_rarity: float = 0.0
    completion_time_seconds: float = 0.0
    current_question: Optional[PublicQuestionView] = None
    history: List[Dict[str, Any]] = Field(default_factory=list)


class DailyChallengeOverviewResponse(BaseModel):
    challenge_date: str
    question_set_id: str
    total_questions: int = 7
    answer_timer: int = 25
    completed: bool = False
    can_play_for_leaderboard: bool = True
    previous_score: Optional[int] = None
    previous_correct: Optional[int] = None
    current_streak: int = 0
    best_streak: int = 0
    personal_best: int = 0
    leaderboard: List[Dict[str, Any]] = Field(default_factory=list)


class LeaderboardEntryView(BaseModel):
    rank: int
    player_id: str
    player_name: str
    mode: str
    total_score: int
    correct_answers: int
    unique_canonical_count: int
    completion_time_seconds: float
    rarest_answer: Optional[str] = None
    rarest_score: int = 0
    challenge_date: Optional[str] = None
    created_at: str


class LeaderboardResponse(BaseModel):
    scope: str
    entries: List[LeaderboardEntryView]


class PlayerStatsResponse(BaseModel):
    player_id: str
    player_name: str
    games_played: int = 0
    average_score: float = 0.0
    best_score: int = 0
    endless_best_score: int = 0
    endless_best_streak: int = 0
    daily_streak: int = 0
    best_daily_streak: int = 0
    most_successful_category: Optional[str] = None
    rarest_answer_ever: Optional[str] = None
    rarest_answer_score: int = 0
    total_correct_answers: int = 0
    recent_sessions: List[Dict[str, Any]] = Field(default_factory=list)
