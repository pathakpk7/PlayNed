"""GAME 01 — COUNT: Visual Estimation Challenge."""

import hashlib
import math
import random
from typing import Any, Dict, List

from backend.app.games.perception_arena.challenges.base import BasePerceptionChallenge
from backend.app.games.perception_arena.scoring_engine import (
    StandardizedChallengeResult,
    compute_standardized_score,
)


def _seeded_rng(seed: str, game_id: str, round_index: int) -> random.Random:
    digest = hashlib.sha256(f"{seed}:{game_id}:{round_index}".encode("utf-8")).hexdigest()
    return random.Random(int(digest[:16], 16))


class CountChallenge(BasePerceptionChallenge):
    id = "count"
    name = "Count"
    description = "Estimate the number of target objects flashed briefly on screen."
    category = "Visual Estimation"
    skill_key = "count"

    _COUNT_RANGES = {
        "easy": (5, 15),
        "medium": (15, 35),
        "hard": (35, 70),
        "expert": (70, 120),
    }

    _EXPOSURE_MS = {
        "easy": 2200,
        "medium": 1700,
        "hard": 1300,
        "expert": 950,
    }

    def generate_round(self, seed: str, difficulty: str, round_index: int = 0) -> Dict[str, Any]:
        diff = difficulty if difficulty in self._COUNT_RANGES else "medium"
        rng = _seeded_rng(seed, self.id, round_index)

        low, high = self._COUNT_RANGES[diff]
        target_count = rng.randint(low, high)
        exposure_ms = max(650, self._EXPOSURE_MS[diff] - min(250, round_index * 20))

        distractor_count = 0
        if diff == "hard":
            distractor_count = rng.randint(5, 12)
        elif diff == "expert":
            distractor_count = rng.randint(10, 22)

        color_palette_count = {"easy": 1, "medium": 3, "hard": 4, "expert": 5}[diff]
        shapes = ["circle"] if diff == "easy" else ["circle", "rounded_square"]

        items: List[Dict[str, Any]] = []
        placed: List[tuple[float, float, float]] = []

        def _place_item(is_distractor: bool) -> None:
            radius = rng.uniform(0.022, 0.036) if diff in ("easy", "medium") else rng.uniform(0.015, 0.027)
            best_x, best_y = rng.uniform(0.08, 0.92), rng.uniform(0.09, 0.91)
            for _ in range(35):
                cx = rng.uniform(0.07, 0.93)
                cy = rng.uniform(0.08, 0.92)
                if all(math.hypot(cx - px, cy - py) >= (radius + pr + 0.008) for px, py, pr in placed):
                    best_x, best_y = cx, cy
                    break
            placed.append((best_x, best_y, radius))
            items.append(
                {
                    "x": round(best_x, 4),
                    "y": round(best_y, 4),
                    "size": round(radius * 2, 4),
                    "colorIndex": rng.randint(0, color_palette_count - 1),
                    "shape": "diamond_outline" if is_distractor else rng.choice(shapes),
                    "isDistractor": is_distractor,
                }
            )

        for _ in range(target_count):
            _place_item(is_distractor=False)
        for _ in range(distractor_count):
            _place_item(is_distractor=True)

        rng.shuffle(items)

        prompt = (
            "Count every glowing solid shape. Ignore hollow diamond outlines!"
            if distractor_count > 0
            else "Estimate the total number of objects shown before they vanish."
        )

        return {
            "gameId": self.id,
            "difficulty": diff,
            "roundIndex": round_index,
            "exposureMs": exposure_ms,
            "prompt": prompt,
            "hasDistractors": distractor_count > 0,
            "items": items,
            "truth": {
                "targetCount": target_count,
                "distractorCount": distractor_count,
            },
        }

    def sanitize_round_for_client(self, round_spec: Dict[str, Any]) -> Dict[str, Any]:
        return {
            "gameId": round_spec["gameId"],
            "difficulty": round_spec["difficulty"],
            "roundIndex": round_spec["roundIndex"],
            "exposureMs": round_spec["exposureMs"],
            "prompt": round_spec["prompt"],
            "hasDistractors": round_spec["hasDistractors"],
            "items": round_spec["items"],
            "targetTimeMs": 9000,
        }

    def evaluate_answer(
        self,
        round_spec: Dict[str, Any],
        answer_payload: Dict[str, Any],
        response_time_ms: int,
        mode: str = "quick_play",
    ) -> StandardizedChallengeResult:
        raw_est = answer_payload.get("estimate")
        try:
            estimate = int(raw_est)
        except (TypeError, ValueError):
            return compute_standardized_score(
                game_id=self.id,
                accuracy=0.0,
                response_time_ms=response_time_ms,
                target_time_ms=9000,
                difficulty=round_spec["difficulty"],
                mode=mode,
                is_valid=False,
                explanation="Estimate must be a valid integer.",
            )

        if estimate < 0 or estimate > 500:
            return compute_standardized_score(
                game_id=self.id,
                accuracy=0.0,
                response_time_ms=response_time_ms,
                target_time_ms=9000,
                difficulty=round_spec["difficulty"],
                mode=mode,
                is_valid=False,
                explanation="Estimate must be between 0 and 500.",
            )

        actual = int(round_spec["truth"]["targetCount"])
        abs_error = abs(estimate - actual)
        rel_error = abs_error / max(1, actual)
        accuracy = max(0.0, 100.0 * (1.0 - rel_error * 1.15))
        if abs_error == 0:
            accuracy = 100.0

        explanation = (
            f"Exact match! There were {actual} target objects."
            if abs_error == 0
            else f"Actual count was {actual}; your estimate of {estimate} was off by {abs_error} ({round(rel_error * 100, 1)}%)."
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
                "actualCount": actual,
                "estimatedCount": estimate,
                "absoluteError": abs_error,
            },
        )
