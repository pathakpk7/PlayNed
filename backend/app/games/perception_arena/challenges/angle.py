"""GAME 03 — ANGLE: Geometric Perception Challenge."""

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


def _classify_angle(deg: float) -> str:
    if abs(deg - 90.0) < 0.5:
        return "Right Angle"
    if deg < 90.0:
        return "Acute Angle"
    if abs(deg - 180.0) < 0.5:
        return "Straight Angle"
    if deg < 180.0:
        return "Obtuse Angle"
    return "Reflex Angle"


class AngleChallenge(BasePerceptionChallenge):
    id = "angle"
    name = "Angle"
    description = "Estimate the degree measure of an angle or construct a requested target angle."
    category = "Geometric Perception"
    skill_key = "angle"

    def generate_round(self, seed: str, difficulty: str, round_index: int = 0) -> Dict[str, Any]:
        diff = difficulty if difficulty in self.difficulty_levels else "medium"
        rng = _seeded_rng(seed, self.id, round_index)

        sub_mode = "estimate" if (round_index % 2 == 0) else "construct"

        angle_types = ["acute", "right", "obtuse", "reflex"]
        chosen_type = angle_types[(round_index + rng.randint(0, 3)) % len(angle_types)]

        if diff == "easy":
            if chosen_type == "right":
                target_deg = 90
            elif chosen_type == "acute":
                target_deg = rng.choice([20, 30, 35, 45, 55, 60, 75])
            elif chosen_type == "obtuse":
                target_deg = rng.choice([105, 115, 120, 135, 150, 165])
            else:
                target_deg = rng.choice([210, 225, 240, 270, 300, 315])
            base_rotation = 0 if diff == "easy" else rng.randint(0, 359)
        else:
            if chosen_type == "right":
                target_deg = 90 if diff == "medium" else rng.randint(86, 94)
            elif chosen_type == "acute":
                target_deg = rng.randint(14, 84)
            elif chosen_type == "obtuse":
                target_deg = rng.randint(96, 174)
            else:
                target_deg = rng.randint(188, 342)
            base_rotation = rng.randint(0, 359)

        angle_label = _classify_angle(float(target_deg))

        return {
            "gameId": self.id,
            "difficulty": diff,
            "roundIndex": round_index,
            "subMode": sub_mode,  # estimate | construct
            "baseRotationDeg": base_rotation,
            "angleType": angle_label,
            "targetPromptDeg": target_deg if sub_mode == "construct" else None,
            "displayAngleDeg": target_deg if sub_mode == "estimate" else None,
            "truth": {
                "targetDegrees": float(target_deg),
            },
        }

    def sanitize_round_for_client(self, round_spec: Dict[str, Any]) -> Dict[str, Any]:
        return {
            "gameId": round_spec["gameId"],
            "difficulty": round_spec["difficulty"],
            "roundIndex": round_spec["roundIndex"],
            "subMode": round_spec["subMode"],
            "baseRotationDeg": round_spec["baseRotationDeg"],
            "angleType": round_spec["angleType"] if round_spec["subMode"] == "construct" else None,
            "targetPromptDeg": round_spec["targetPromptDeg"],
            "displayAngleDeg": round_spec["displayAngleDeg"],
            "targetTimeMs": 9000,
        }

    def evaluate_answer(
        self,
        round_spec: Dict[str, Any],
        answer_payload: Dict[str, Any],
        response_time_ms: int,
        mode: str = "quick_play",
    ) -> StandardizedChallengeResult:
        try:
            submitted = float(answer_payload.get("degrees"))
        except (TypeError, ValueError):
            return compute_standardized_score(
                game_id=self.id,
                accuracy=0.0,
                response_time_ms=response_time_ms,
                target_time_ms=9000,
                difficulty=round_spec["difficulty"],
                mode=mode,
                is_valid=False,
                explanation="Submitted angle must be a number in degrees.",
            )

        if math.isnan(submitted) or submitted < 0 or submitted > 360:
            return compute_standardized_score(
                game_id=self.id,
                accuracy=0.0,
                response_time_ms=response_time_ms,
                target_time_ms=9000,
                difficulty=round_spec["difficulty"],
                mode=mode,
                is_valid=False,
                explanation="Submitted angle must be between 0° and 360°.",
            )

        target = float(round_spec["truth"]["targetDegrees"])
        # Direct difference (handles reflex vs acute distinction properly!)
        diff_deg = abs(submitted - target)
        tolerance = {"easy": 45.0, "medium": 40.0, "hard": 34.0, "expert": 28.0}.get(
            round_spec["difficulty"], 40.0
        )
        accuracy = max(0.0, 100.0 * (1.0 - diff_deg / tolerance))
        if diff_deg <= 0.5:
            accuracy = 100.0

        explanation = (
            f"Spot on! Target was {int(round(target))}° ({round_spec['angleType']})."
            if diff_deg <= 1.0
            else f"Target angle was {int(round(target))}° ({round_spec['angleType']}); your {round(submitted, 1)}° was off by {round(diff_deg, 1)}°."
        )

        return compute_standardized_score(
            game_id=self.id,
            accuracy=accuracy,
            response_time_ms=response_time_ms,
            target_time_ms=9000,
            difficulty=round_spec["difficulty"],
            mode=mode,
            is_valid=True,
            explanation=explanation,
            details={
                "targetDegrees": target,
                "submittedDegrees": round(submitted, 1),
                "degreeError": round(diff_deg, 1),
                "angleType": round_spec["angleType"],
            },
        )
