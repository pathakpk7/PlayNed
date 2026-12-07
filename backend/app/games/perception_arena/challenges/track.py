"""GAME 02 — TRACK: Spatial Prediction Challenge."""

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


class TrackChallenge(BasePerceptionChallenge):
    id = "track"
    name = "Track"
    description = "Predict the exact landing point of a moving projectile after its trajectory fades."
    category = "Spatial Prediction"
    skill_key = "track"

    def generate_round(self, seed: str, difficulty: str, round_index: int = 0) -> Dict[str, Any]:
        diff = difficulty if difficulty in self.difficulty_levels else "medium"
        rng = _seeded_rng(seed, self.id, round_index)

        # Normalized arena: width 1.0, height 0.62, floor at y=0.56
        floor_y = 0.56
        start_x = rng.uniform(0.08, 0.16)
        start_y = rng.uniform(0.32, 0.48) if diff in ("easy", "medium") else rng.uniform(0.18, 0.46)

        angle_deg = rng.uniform(28.0, 62.0)
        speed = {
            "easy": rng.uniform(0.55, 0.72),
            "medium": rng.uniform(0.62, 0.85),
            "hard": rng.uniform(0.68, 0.94),
            "expert": rng.uniform(0.72, 1.02),
        }[diff]
        gravity = {"easy": 0.62, "medium": 0.68, "hard": 0.74, "expert": 0.80}[diff]
        wind_ax = 0.0
        if diff == "hard":
            wind_ax = rng.choice([-0.14, 0.14])
        elif diff == "expert":
            wind_ax = rng.uniform(-0.22, 0.22)

        vx = speed * math.cos(math.radians(angle_deg))
        vy = -speed * math.sin(math.radians(angle_deg))

        obstacles: List[Dict[str, float]] = []
        if diff in ("hard", "expert"):
            obs_count = 1 if diff == "hard" else 2
            for idx in range(obs_count):
                ox = rng.uniform(0.34 + idx * 0.20, 0.48 + idx * 0.22)
                oy = rng.uniform(0.24, 0.42)
                obstacles.append(
                    {
                        "x": round(ox, 4),
                        "y": round(oy, 4),
                        "w": 0.045,
                        "h": 0.09,
                    }
                )

        # Simulate deterministic trajectory
        dt = 0.008
        x, y = start_x, start_y
        cvx, cvy = vx, vy
        path: List[Dict[str, float]] = [{"x": round(x, 4), "y": round(y, 4), "t": 0.0}]
        t = 0.0
        bounced = False
        for _ in range(600):
            t += dt
            cvx += wind_ax * dt
            cvy += gravity * dt
            nx = x + cvx * dt
            ny = y + cvy * dt

            # Check simple elastic deflection off obstacles
            for obs in obstacles:
                if obs["x"] <= nx <= obs["x"] + obs["w"] and obs["y"] <= ny <= obs["y"] + obs["h"]:
                    if x < obs["x"] or x > obs["x"] + obs["w"]:
                        cvx = -cvx * 0.78
                    else:
                        cvy = -cvy * 0.78
                    nx = x + cvx * dt
                    ny = y + cvy * dt
                    bounced = True
                    break

            # Wall bounce on right edge if ever reached
            if nx > 0.94:
                nx = 0.94
                cvx = -abs(cvx) * 0.75
            if nx < 0.04:
                nx = 0.04
                cvx = abs(cvx) * 0.75

            x, y = nx, ny
            path.append({"x": round(x, 4), "y": round(y, 4), "t": round(t, 3)})
            if y >= floor_y:
                y = floor_y
                path[-1]["y"] = round(floor_y, 4)
                break

        hide_ratio = {"easy": 0.62, "medium": 0.50, "hard": 0.40, "expert": 0.30}[diff]
        visible_count = max(8, int(len(path) * hide_ratio))
        visible_path = path[:visible_count]

        return {
            "gameId": self.id,
            "difficulty": diff,
            "roundIndex": round_index,
            "arenaWidth": 1.0,
            "arenaHeight": 0.62,
            "floorY": floor_y,
            "startPos": {"x": round(start_x, 4), "y": round(start_y, 4)},
            "windAx": round(wind_ax, 3),
            "obstacles": obstacles,
            "hideRatio": hide_ratio,
            "visiblePath": visible_path,
            "durationMs": int(t * 1000),
            "bounced": bounced,
            "truth": {
                "landingX": round(path[-1]["x"], 4),
                "landingY": round(floor_y, 4),
                "fullPath": path[::3] + [path[-1]],
            },
        }

    def sanitize_round_for_client(self, round_spec: Dict[str, Any]) -> Dict[str, Any]:
        return {
            "gameId": round_spec["gameId"],
            "difficulty": round_spec["difficulty"],
            "roundIndex": round_spec["roundIndex"],
            "arenaWidth": round_spec["arenaWidth"],
            "arenaHeight": round_spec["arenaHeight"],
            "floorY": round_spec["floorY"],
            "startPos": round_spec["startPos"],
            "windAx": round_spec["windAx"],
            "obstacles": round_spec["obstacles"],
            "visiblePath": round_spec["visiblePath"],
            "durationMs": round_spec["durationMs"],
            "targetTimeMs": 10000,
        }

    def evaluate_answer(
        self,
        round_spec: Dict[str, Any],
        answer_payload: Dict[str, Any],
        response_time_ms: int,
        mode: str = "quick_play",
    ) -> StandardizedChallengeResult:
        try:
            pred_x = float(answer_payload.get("predictedX"))
        except (TypeError, ValueError):
            return compute_standardized_score(
                game_id=self.id,
                accuracy=0.0,
                response_time_ms=response_time_ms,
                target_time_ms=10000,
                difficulty=round_spec["difficulty"],
                mode=mode,
                is_valid=False,
                explanation="Predicted landing position is required.",
            )

        if not (0.0 <= pred_x <= 1.0) or math.isnan(pred_x):
            return compute_standardized_score(
                game_id=self.id,
                accuracy=0.0,
                response_time_ms=response_time_ms,
                target_time_ms=10000,
                difficulty=round_spec["difficulty"],
                mode=mode,
                is_valid=False,
                explanation="Predicted X coordinate must be within [0.0, 1.0].",
            )

        pred_y = float(answer_payload.get("predictedY", round_spec["floorY"]))
        target_x = float(round_spec["truth"]["landingX"])
        target_y = float(round_spec["truth"]["landingY"])

        # Horizontal landing precision primarily determines accuracy
        dx = abs(pred_x - target_x)
        dy = abs(pred_y - target_y) * 0.25
        error_dist = math.hypot(dx, dy)
        # 0 error -> 100%, 0.25 arena width error -> 0%
        accuracy = max(0.0, 100.0 * (1.0 - error_dist / 0.24))

        explanation = (
            f"Target landed at {round(target_x * 100, 1)}% across the floor; "
            f"your marker at {round(pred_x * 100, 1)}% was {round(dx * 100, 1)}% off."
        )

        return compute_standardized_score(
            game_id=self.id,
            accuracy=accuracy,
            response_time_ms=response_time_ms,
            target_time_ms=10000,
            difficulty=round_spec["difficulty"],
            mode=mode,
            is_valid=True,
            explanation=explanation,
            details={
                "predictedX": round(pred_x, 4),
                "targetX": target_x,
                "targetY": target_y,
                "errorDistance": round(error_dist, 4),
                "fullPath": round_spec["truth"]["fullPath"],
            },
        )
