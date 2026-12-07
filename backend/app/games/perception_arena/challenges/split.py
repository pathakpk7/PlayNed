"""GAME 05 — SPLIT: Proportional Estimation Challenge."""

import hashlib
import math
import random
from typing import Any, Dict

from backend.app.games.perception_arena.challenges.base import BasePerceptionChallenge
from backend.app.games.perception_arena.scoring_engine import (
    StandardizedChallengeResult,
    compute_standardized_score,
)


def _seeded_rng(seed: str, game_id: str, round_index: int) -> random.Random:
    digest = hashlib.sha256(f"{seed}:{game_id}:{round_index}".encode("utf-8")).hexdigest()
    return random.Random(int(digest[:16], 16))


class SplitChallenge(BasePerceptionChallenge):
    id = "split"
    name = "Split"
    description = "Place a marker at the requested percentage or fraction along a line."
    category = "Proportional Estimation"
    skill_key = "split"

    def generate_round(self, seed: str, difficulty: str, round_index: int = 0) -> Dict[str, Any]:
        diff = difficulty if difficulty in self.difficulty_levels else "medium"
        rng = _seeded_rng(seed, self.id, round_index)

        if diff == "easy":
            target_pct = rng.choice([20, 25, 30, 40, 50, 60, 70, 75, 80])
            orientation_deg = 0
            label = f"{target_pct}%"
        elif diff == "medium":
            target_pct = rng.randrange(10, 91, 5)
            orientation_deg = rng.choice([0, 0, 90])
            label = f"{target_pct}%"
        elif diff == "hard":
            target_pct = rng.randint(6, 94)
            orientation_deg = rng.choice([0, 22, -22, 45, 90])
            use_fraction = round_index % 3 == 1
            if use_fraction:
                denom = rng.choice([3, 5, 6, 7, 8, 9])
                num = rng.randint(1, denom - 1)
                target_pct = round((num / denom) * 100.0, 2)
                label = f"{num}/{denom} ({round(target_pct)}%)"
            else:
                label = f"{target_pct}%"
        else:
            target_pct = round(rng.uniform(4.0, 96.0), 1)
            orientation_deg = rng.choice([-45, -30, 18, 35, 65, 90, 180])
            label = f"{target_pct}%"

        return {
            "gameId": self.id,
            "difficulty": diff,
            "roundIndex": round_index,
            "targetLabel": label,
            "orientationDeg": orientation_deg,
            "truth": {
                "targetPercent": float(target_pct),
            },
        }

    def sanitize_round_for_client(self, round_spec: Dict[str, Any]) -> Dict[str, Any]:
        return {
            "gameId": round_spec["gameId"],
            "difficulty": round_spec["difficulty"],
            "roundIndex": round_spec["roundIndex"],
            "targetLabel": round_spec["targetLabel"],
            "orientationDeg": round_spec["orientationDeg"],
            "targetTimeMs": 7500,
        }

    def evaluate_answer(
        self,
        round_spec: Dict[str, Any],
        answer_payload: Dict[str, Any],
        response_time_ms: int,
        mode: str = "quick_play",
    ) -> StandardizedChallengeResult:
        try:
            ratio = float(answer_payload.get("position"))
        except (TypeError, ValueError):
            return compute_standardized_score(
                game_id=self.id,
                accuracy=0.0,
                response_time_ms=response_time_ms,
                target_time_ms=7500,
                difficulty=round_spec["difficulty"],
                mode=mode,
                is_valid=False,
                explanation="Marker position ratio in [0.0, 1.0] is required.",
            )

        if math.isnan(ratio) or ratio < 0.0 or ratio > 1.0:
            return compute_standardized_score(
                game_id=self.id,
                accuracy=0.0,
                response_time_ms=response_time_ms,
                target_time_ms=7500,
                difficulty=round_spec["difficulty"],
                mode=mode,
                is_valid=False,
                explanation="Position must be between 0.0 and 1.0.",
            )

        pred_pct = ratio * 100.0
        target_pct = float(round_spec["truth"]["targetPercent"])
        pp_error = abs(pred_pct - target_pct)
        accuracy = max(0.0, 100.0 - pp_error * 2.5)

        explanation = (
            f"Exact split at {round(target_pct, 1)}%!"
            if pp_error <= 0.6
            else f"Target was {round(target_pct, 1)}%; your marker at {round(pred_pct, 1)}% had a {round(pp_error, 1)} percentage-point error."
        )

        return compute_standardized_score(
            game_id=self.id,
            accuracy=accuracy,
            response_time_ms=response_time_ms,
            target_time_ms=7500,
            difficulty=round_spec["difficulty"],
            mode=mode,
            is_valid=True,
            explanation=explanation,
            details={
                "targetPercent": target_pct,
                "predictedPercent": round(pred_pct, 1),
                "percentagePointError": round(pp_error, 2),
            },
        )
