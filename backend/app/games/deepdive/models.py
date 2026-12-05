"""SQLAlchemy persistent models for DeepDive."""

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


class DBDeepDiveSession(Base):
    """Persists solo and multiplayer DeepDive game sessions."""

    __tablename__ = "deepdive_sessions"

    id = Column(String, primary_key=True, default=lambda: str(uuid.uuid4()))
    mode = Column(String, nullable=False, index=True)  # daily, quick, category, endless, friend_challenge, party
    category = Column(String, nullable=True)
    difficulty = Column(String, nullable=True)
    question_set_id = Column(String, nullable=False, index=True)
    question_ids_json = Column(Text, nullable=False)  # JSON list of question IDs
    player_id = Column(String, nullable=False, index=True)
    player_name = Column(String, nullable=False, default="Player")
    room_code = Column(String, nullable=True, index=True)
    challenge_date = Column(String, nullable=True, index=True)  # UTC YYYY-MM-DD for daily mode
    is_replay = Column(Boolean, default=False)
    answer_timer = Column(Integer, default=25)
    current_index = Column(Integer, default=0)
    current_question_started_at = Column(Float, nullable=True)
    current_question_deadline_at = Column(Float, nullable=True)
    status = Column(String, nullable=False, default="in_progress", index=True)  # in_progress, completed, ended
    total_score = Column(Integer, default=0)
    correct_answers = Column(Integer, default=0)
    incorrect_answers = Column(Integer, default=0)
    unique_canonical_count = Column(Integer, default=0)
    rarest_answer = Column(String, nullable=True)
    rarest_score = Column(Integer, default=0)
    completion_time_seconds = Column(Float, default=0.0)
    started_at = Column(DateTime, default=lambda: datetime.now(timezone.utc))
    completed_at = Column(DateTime, nullable=True)


class DBDeepDivePlayerAnswer(Base):
    """Persists individual submitted answers for validation, auditability, and duplicate protection."""

    __tablename__ = "deepdive_player_answers"
    __table_args__ = (
        UniqueConstraint("session_id", "player_id", "question_id", name="uq_deepdive_session_player_question"),
    )

    id = Column(String, primary_key=True, default=lambda: str(uuid.uuid4()))
    session_id = Column(String, nullable=False, index=True)
    player_id = Column(String, nullable=False, index=True)
    question_id = Column(String, nullable=False, index=True)
    question_index = Column(Integer, nullable=False, default=0)
    submitted_answer = Column(String, nullable=False, default="")
    canonical_answer = Column(String, nullable=True)
    is_valid = Column(Boolean, nullable=False, default=False)
    match_method = Column(String, nullable=False, default="none")  # exact, alias, fuzzy, semantic, invalid, timeout
    confidence = Column(Float, nullable=False, default=0.0)
    rarity_score = Column(Integer, nullable=False, default=0)
    rarity_source = Column(String, nullable=False, default="historical")  # live_group, historical, baseline_limited_data
    explanation = Column(Text, nullable=True)
    submitted_at = Column(DateTime, default=lambda: datetime.now(timezone.utc))


class DBDeepDiveAnswerStat(Base):
    """Tracks real historical canonical answer frequency per question."""

    __tablename__ = "deepdive_answer_stats"
    __table_args__ = (
        UniqueConstraint("question_id", "canonical_answer", name="uq_deepdive_question_canonical"),
        Index("ix_deepdive_answer_stats_qid", "question_id"),
    )

    id = Column(String, primary_key=True, default=lambda: str(uuid.uuid4()))
    question_id = Column(String, nullable=False)
    canonical_answer = Column(String, nullable=False)
    valid_submission_count = Column(Integer, nullable=False, default=0)
    updated_at = Column(DateTime, default=lambda: datetime.now(timezone.utc))


class DBDeepDiveDailyChallenge(Base):
    """Stores deterministic UTC daily question sets."""

    __tablename__ = "deepdive_daily_challenges"

    challenge_date = Column(String, primary_key=True)  # UTC YYYY-MM-DD
    question_set_id = Column(String, nullable=False, unique=True)
    question_ids_json = Column(Text, nullable=False)
    status = Column(String, nullable=False, default="active")
    created_at = Column(DateTime, default=lambda: datetime.now(timezone.utc))


class DBDeepDiveDailyAttempt(Base):
    """Prevents duplicate leaderboard attempts on the same UTC date."""

    __tablename__ = "deepdive_daily_attempts"
    __table_args__ = (
        UniqueConstraint("challenge_date", "player_id", name="uq_deepdive_daily_player"),
    )

    id = Column(String, primary_key=True, default=lambda: str(uuid.uuid4()))
    challenge_date = Column(String, nullable=False, index=True)
    player_id = Column(String, nullable=False, index=True)
    session_id = Column(String, nullable=False)
    total_score = Column(Integer, nullable=False, default=0)
    correct_answers = Column(Integer, nullable=False, default=0)
    completion_time_seconds = Column(Float, nullable=False, default=0.0)
    completed_at = Column(DateTime, default=lambda: datetime.now(timezone.utc))


class DBDeepDiveLeaderboardEntry(Base):
    """Server-authoritative leaderboard entries across modes."""

    __tablename__ = "deepdive_leaderboard"
    __table_args__ = (
        UniqueConstraint("session_id", "player_id", name="uq_deepdive_lb_session_player"),
        Index("ix_deepdive_lb_mode_date", "mode", "challenge_date"),
    )

    id = Column(String, primary_key=True, default=lambda: str(uuid.uuid4()))
    session_id = Column(String, nullable=False)
    player_id = Column(String, nullable=False, index=True)
    player_name = Column(String, nullable=False)
    mode = Column(String, nullable=False, index=True)  # daily, quick, category, endless, friend_challenge, party
    challenge_date = Column(String, nullable=True)  # UTC YYYY-MM-DD
    total_score = Column(Integer, nullable=False, default=0)
    correct_answers = Column(Integer, nullable=False, default=0)
    unique_canonical_count = Column(Integer, nullable=False, default=0)
    completion_time_seconds = Column(Float, nullable=False, default=0.0)
    rarest_answer = Column(String, nullable=True)
    rarest_score = Column(Integer, nullable=False, default=0)
    created_at = Column(DateTime, default=lambda: datetime.now(timezone.utc), index=True)


class DBDeepDiveSemanticCache(Base):
    """Caches optional AI semantic review outcomes by (question_id, normalized_answer)."""

    __tablename__ = "deepdive_semantic_cache"
    __table_args__ = (
        UniqueConstraint("question_id", "normalized_answer", name="uq_deepdive_semantic_cache"),
    )

    id = Column(String, primary_key=True, default=lambda: str(uuid.uuid4()))
    question_id = Column(String, nullable=False, index=True)
    normalized_answer = Column(String, nullable=False)
    is_valid = Column(Boolean, nullable=False, default=False)
    canonical_answer = Column(String, nullable=True)
    confidence = Column(Float, nullable=False, default=0.0)
    reason = Column(Text, nullable=True)
    created_at = Column(DateTime, default=lambda: datetime.now(timezone.utc))
