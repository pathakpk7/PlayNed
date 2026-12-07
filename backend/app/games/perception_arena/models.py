"""SQLAlchemy persistent models for Perception Arena."""

import uuid
from datetime import datetime, timezone
from sqlalchemy import (
    Boolean,
    Column,
    DateTime,
    Float,
    Index,
    Integer,
    String,
    Text,
    UniqueConstraint,
)
from backend.app.database import Base


class DBPerceptionSession(Base):
    """Persists solo, daily, survival, weekend, and ghost challenge sessions."""

    __tablename__ = "perception_sessions"

    id = Column(String, primary_key=True, default=lambda: str(uuid.uuid4()))
    mode = Column(String, nullable=False, index=True)  # daily, quick_play, unlimited, skill_training, survival, ghost, weekend, tournament
    game_id = Column(String, nullable=True, index=True)  # specific game or 'mixed'
    difficulty = Column(String, nullable=False, default="medium")
    seed = Column(String, nullable=False)
    rounds_json = Column(Text, nullable=False)  # JSON list of server-generated round specs (includes hidden truth)
    player_id = Column(String, nullable=False, index=True)
    player_name = Column(String, nullable=False, default="Player")
    challenge_date = Column(String, nullable=True, index=True)
    weekend_key = Column(String, nullable=True, index=True)
    ghost_code = Column(String, nullable=True, index=True)
    tournament_id = Column(String, nullable=True, index=True)
    is_replay = Column(Boolean, default=False)
    current_index = Column(Integer, default=0)
    round_started_at = Column(Float, nullable=True)
    status = Column(String, nullable=False, default="in_progress", index=True)  # in_progress, completed
    hp = Column(Integer, default=100)
    max_hp = Column(Integer, default=100)
    survival_level = Column(Integer, default=1)
    total_score = Column(Integer, default=0)
    total_xp = Column(Integer, default=0)
    completed_rounds = Column(Integer, default=0)
    accuracy_sum = Column(Float, default=0.0)
    total_response_time_ms = Column(Integer, default=0)
    started_at = Column(DateTime, default=lambda: datetime.now(timezone.utc))
    completed_at = Column(DateTime, nullable=True)


class DBPerceptionAttempt(Base):
    """Persists individual round submissions with server-authoritative evaluation."""

    __tablename__ = "perception_attempts"
    __table_args__ = (
        UniqueConstraint("session_id", "player_id", "round_index", name="uq_perception_session_player_round"),
    )

    id = Column(String, primary_key=True, default=lambda: str(uuid.uuid4()))
    session_id = Column(String, nullable=False, index=True)
    player_id = Column(String, nullable=False, index=True)
    game_id = Column(String, nullable=False, index=True)
    round_index = Column(Integer, nullable=False)
    difficulty = Column(String, nullable=False, default="medium")
    raw_score = Column(Integer, nullable=False, default=0)
    accuracy = Column(Float, nullable=False, default=0.0)
    response_time_ms = Column(Integer, nullable=False, default=0)
    max_score = Column(Integer, nullable=False, default=1000)
    is_valid = Column(Boolean, nullable=False, default=True)
    xp_earned = Column(Integer, nullable=False, default=0)
    submitted_payload_json = Column(Text, nullable=False, default="{}")
    result_details_json = Column(Text, nullable=False, default="{}")
    created_at = Column(DateTime, default=lambda: datetime.now(timezone.utc))


class DBPerceptionDailyChallenge(Base):
    """Deterministic UTC daily 8-game challenge manifest."""

    __tablename__ = "perception_daily_challenges"

    challenge_date = Column(String, primary_key=True)  # UTC YYYY-MM-DD
    seed = Column(String, nullable=False)
    rounds_json = Column(Text, nullable=False)
    created_at = Column(DateTime, default=lambda: datetime.now(timezone.utc))


class DBPerceptionDailyAttempt(Base):
    """Prevents duplicate official daily leaderboard submissions."""

    __tablename__ = "perception_daily_attempts"
    __table_args__ = (
        UniqueConstraint("challenge_date", "player_id", name="uq_perception_daily_player"),
    )

    id = Column(String, primary_key=True, default=lambda: str(uuid.uuid4()))
    challenge_date = Column(String, nullable=False, index=True)
    player_id = Column(String, nullable=False, index=True)
    player_name = Column(String, nullable=False, default="Player")
    session_id = Column(String, nullable=False)
    total_score = Column(Integer, nullable=False, default=0)
    average_accuracy = Column(Float, nullable=False, default=0.0)
    total_time_ms = Column(Integer, nullable=False, default=0)
    game_scores_json = Column(Text, nullable=False, default="{}")
    completed_at = Column(DateTime, default=lambda: datetime.now(timezone.utc))


class DBPerceptionPlayerStats(Base):
    """Persistent Perception Arena player profile, XP, and 8-skill radar metrics."""

    __tablename__ = "perception_player_stats"

    player_id = Column(String, primary_key=True)
    player_name = Column(String, nullable=False, default="Player")
    total_games_played = Column(Integer, default=0)
    total_challenges_completed = Column(Integer, default=0)
    accuracy_sum = Column(Float, default=0.0)
    best_score = Column(Integer, default=0)
    best_daily_score = Column(Integer, default=0)
    daily_completed_count = Column(Integer, default=0)
    daily_streak = Column(Integer, default=0)
    best_daily_streak = Column(Integer, default=0)
    survival_best_level = Column(Integer, default=0)
    survival_best_score = Column(Integer, default=0)
    multiplayer_wins = Column(Integer, default=0)
    total_xp = Column(Integer, default=0)
    level = Column(Integer, default=1)
    skill_stats_json = Column(Text, nullable=False, default="{}")  # per-game count, accuracy_sum, best_score, best_accuracy
    updated_at = Column(DateTime, default=lambda: datetime.now(timezone.utc))


class DBPerceptionAchievement(Base):
    """Unlocked Perception Arena achievements per player."""

    __tablename__ = "perception_achievements"
    __table_args__ = (
        UniqueConstraint("player_id", "achievement_id", name="uq_perception_player_achievement"),
    )

    id = Column(String, primary_key=True, default=lambda: str(uuid.uuid4()))
    player_id = Column(String, nullable=False, index=True)
    achievement_id = Column(String, nullable=False, index=True)
    unlocked_at = Column(DateTime, default=lambda: datetime.now(timezone.utc))


class DBPerceptionLeaderboard(Base):
    """Server-authoritative leaderboards across modes and scopes."""

    __tablename__ = "perception_leaderboard"
    __table_args__ = (
        UniqueConstraint("session_id", "player_id", name="uq_perception_lb_session_player"),
        Index("ix_perception_lb_mode_date", "mode", "challenge_date"),
    )

    id = Column(String, primary_key=True, default=lambda: str(uuid.uuid4()))
    session_id = Column(String, nullable=False)
    player_id = Column(String, nullable=False, index=True)
    player_name = Column(String, nullable=False)
    mode = Column(String, nullable=False, index=True)  # daily, quick_play, unlimited, survival, weekend, duel, party, ghost
    game_id = Column(String, nullable=False, default="mixed", index=True)
    challenge_date = Column(String, nullable=True, index=True)
    weekend_key = Column(String, nullable=True, index=True)
    score = Column(Integer, nullable=False, default=0)
    accuracy = Column(Float, nullable=False, default=0.0)
    level_reached = Column(Integer, nullable=False, default=1)
    completion_time_ms = Column(Integer, nullable=False, default=0)
    created_at = Column(DateTime, default=lambda: datetime.now(timezone.utc), index=True)


class DBPerceptionGhostChallenge(Base):
    """Asynchronous friend challenge with shared deterministic seed and hidden creator answers."""

    __tablename__ = "perception_ghost_challenges"

    ghost_code = Column(String, primary_key=True)
    creator_id = Column(String, nullable=False, index=True)
    creator_name = Column(String, nullable=False)
    difficulty = Column(String, nullable=False, default="medium")
    seed = Column(String, nullable=False)
    game_ids_json = Column(Text, nullable=False)
    rounds_json = Column(Text, nullable=False)
    expires_at = Column(DateTime, nullable=False)
    created_at = Column(DateTime, default=lambda: datetime.now(timezone.utc))


class DBPerceptionGhostAttempt(Base):
    """Completed attempt on a Ghost Challenge (one per player per ghost_code)."""

    __tablename__ = "perception_ghost_attempts"
    __table_args__ = (
        UniqueConstraint("ghost_code", "player_id", name="uq_perception_ghost_player"),
    )

    id = Column(String, primary_key=True, default=lambda: str(uuid.uuid4()))
    ghost_code = Column(String, nullable=False, index=True)
    player_id = Column(String, nullable=False, index=True)
    player_name = Column(String, nullable=False)
    session_id = Column(String, nullable=False)
    total_score = Column(Integer, nullable=False, default=0)
    average_accuracy = Column(Float, nullable=False, default=0.0)
    completion_time_ms = Column(Integer, nullable=False, default=0)
    game_breakdown_json = Column(Text, nullable=False, default="{}")
    completed_at = Column(DateTime, default=lambda: datetime.now(timezone.utc))


class DBPerceptionTournament(Base):
    """Tournament foundation supporting scheduled or open points-based events."""

    __tablename__ = "perception_tournaments"

    id = Column(String, primary_key=True, default=lambda: str(uuid.uuid4()))
    title = Column(String, nullable=False)
    format = Column(String, nullable=False, default="points")  # points | elimination
    difficulty = Column(String, nullable=False, default="medium")
    game_ids_json = Column(Text, nullable=False)
    seed = Column(String, nullable=False)
    rounds_json = Column(Text, nullable=False)
    status = Column(String, nullable=False, default="open")  # open | active | completed
    max_participants = Column(Integer, default=32)
    created_by = Column(String, nullable=False)
    starts_at = Column(DateTime, default=lambda: datetime.now(timezone.utc))
    ends_at = Column(DateTime, nullable=False)
    created_at = Column(DateTime, default=lambda: datetime.now(timezone.utc))


class DBPerceptionTournamentParticipant(Base):
    """Tournament registration and standings."""

    __tablename__ = "perception_tournament_participants"
    __table_args__ = (
        UniqueConstraint("tournament_id", "player_id", name="uq_perception_tournament_player"),
    )

    id = Column(String, primary_key=True, default=lambda: str(uuid.uuid4()))
    tournament_id = Column(String, nullable=False, index=True)
    player_id = Column(String, nullable=False, index=True)
    player_name = Column(String, nullable=False)
    score = Column(Integer, nullable=False, default=0)
    accuracy = Column(Float, nullable=False, default=0.0)
    completion_time_ms = Column(Integer, nullable=False, default=0)
    completed = Column(Boolean, default=False)
    session_id = Column(String, nullable=True)
    registered_at = Column(DateTime, default=lambda: datetime.now(timezone.utc))
