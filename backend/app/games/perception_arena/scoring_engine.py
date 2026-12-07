"""Centralized, reproducible scoring engine for Perception Arena."""

from dataclasses import dataclass, field
from typing import Any, Dict

from backend.app.games.perception_arena.config import (
    ARENA_CONFIG,
    DIFFICULTY_LEVELS,
    DIFFICULTY_MULTIPLIERS,
    XP_MODE_BONUS,
)


@dataclass
class StandardizedChallengeResult:
    """Common result structure shared across all perception challenges."""

    game_id: str
    raw_score: int
    accuracy: float
    response_time: int
    difficulty: str
    max_score: int = int(ARENA_CONFIG["max_score_per_game"])
    is_valid: bool = True
    xp_earned: int = 0
    explanation: str = ""
    details: Dict[str, Any] = field(default_factory=dict)

    def to_dict(self) -> Dict[str, Any]:
        return {
            "gameId": self.game_id,
            "rawScore": self.raw_score,
            "accuracy": round(self.accuracy, 2),
            "responseTime": self.response_time,
            "difficulty": self.difficulty,
            "maxScore": self.max_score,
            "isValid": self.is_valid,
            "xpEarned": self.xp_earned,
            "explanation": self.explanation,
            "details": self.details,
        }


def compute_standardized_score(
    *,
    game_id: str,
    accuracy: float,
    response_time_ms: int,
    target_time_ms: int,
    difficulty: str,
    mode: str = "quick_play",
    is_valid: bool = True,
    explanation: str = "",
    details: Dict[str, Any] | None = None,
) -> StandardizedChallengeResult:
    """Computes standardized 0..1000 score prioritizing accuracy over speed."""
    max_score = int(ARENA_CONFIG["max_score_per_game"])
    diff_clean = difficulty.lower().strip()
    if diff_clean not in DIFFICULTY_LEVELS:
        diff_clean = "medium"

    if not is_valid:
        return StandardizedChallengeResult(
            game_id=game_id,
            raw_score=0,
            accuracy=0.0,
            response_time=max(0, int(response_time_ms)),
            difficulty=diff_clean,
            max_score=max_score,
            is_valid=False,
            xp_earned=0,
            explanation=explanation or "Invalid submission rejected.",
            details=details or {},
        )

    clamped_acc = max(0.0, min(100.0, float(accuracy)))
    rt = int(response_time_ms)
    target_rt = max(1000, int(target_time_ms))

    if rt < 0 or rt > int(ARENA_CONFIG["max_valid_response_ms"]):
        return StandardizedChallengeResult(
            game_id=game_id,
            raw_score=0,
            accuracy=0.0,
            response_time=max(0, rt),
            difficulty=diff_clean,
            max_score=max_score,
            is_valid=False,
            xp_earned=0,
            explanation="Response time out of acceptable bounds.",
            details=details or {},
        )

    acc_weight = float(ARENA_CONFIG["accuracy_weight"])
    speed_weight = float(ARENA_CONFIG["speed_bonus_weight"])
    min_acc_speed = float(ARENA_CONFIG["min_accuracy_for_speed_bonus"])

    # Accuracy component (0..1)
    acc_factor = clamped_acc / 100.0

    # Speed component only rewards fast responses when accuracy clears threshold
    if clamped_acc >= min_acc_speed:
        speed_ratio = max(0.0, min(1.0, (target_rt * 1.5 - rt) / (target_rt * 1.25)))
        speed_factor = speed_ratio * acc_factor
    else:
        speed_factor = 0.0

    diff_mult = DIFFICULTY_MULTIPLIERS.get(diff_clean, 0.92)
    combined = (acc_factor * acc_weight) + (speed_factor * speed_weight)
    raw_score = int(round(max_score * combined * diff_mult))
    raw_score = max(0, min(max_score, raw_score))

    # Anti-farming XP: require meaningful accuracy (>= 20%) and valid response time
    if clamped_acc < 20.0 or rt < int(ARENA_CONFIG["min_valid_response_ms"]):
        xp_earned = 4 if clamped_acc >= 20.0 else 2
    else:
        base_xp = XP_MODE_BONUS.get(mode, 15)
        xp_earned = int(round(base_xp * (0.4 + 0.6 * acc_factor) * (0.85 + 0.3 * diff_mult)))

    return StandardizedChallengeResult(
        game_id=game_id,
        raw_score=raw_score,
        accuracy=round(clamped_acc, 2),
        response_time=rt,
        difficulty=diff_clean,
        max_score=max_score,
        is_valid=True,
        xp_earned=xp_earned,
        explanation=explanation,
        details=details or {},
    )
