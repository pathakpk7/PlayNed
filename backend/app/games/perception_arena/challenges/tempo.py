"""GAME 04 — TEMPO: Auditory & Visual Rhythm Perception Challenge."""

import hashlib
import math
import random
import statistics
from typing import Any, Dict, List

from backend.app.games.perception_arena.challenges.base import BasePerceptionChallenge
from backend.app.games.perception_arena.scoring_engine import (
    StandardizedChallengeResult,
    compute_standardized_score,
)


def _seeded_rng(seed: str, game_id: str, round_index: int) -> random.Random:
    digest = hashlib.sha256(f"{seed}:{game_id}:{round_index}".encode("utf-8")).hexdigest()
    return random.Random(int(digest[:16], 16))


class TempoChallenge(BasePerceptionChallenge):
    id = "tempo"
    name = "Tempo"
    description = "Listen to (or watch) a beat sequence and reproduce its rhythm by tapping."
    category = "Auditory Perception"
    skill_key = "tempo"

    def generate_round(self, seed: str, difficulty: str, round_index: int = 0) -> Dict[str, Any]:
        diff = difficulty if difficulty in self.difficulty_levels else "medium"
        rng = _seeded_rng(seed, self.id, round_index)

        if diff == "easy":
            # Slow steady beats (4 beats -> 3 intervals)
            base = rng.choice([550, 620, 700])
            intervals = [base, base, base]
            rhythm_style = "Steady Pulse"
        elif diff == "medium":
            # Fast or alternating 5 beats -> 4 intervals
            base = rng.choice([340, 420, 500])
            pattern = rng.choice([[1, 1, 1, 1], [1, 1, 1.5, 1], [1, 0.75, 1, 1]])
            intervals = [int(round(base * m)) for m in pattern]
            rhythm_style = "Upbeat Cadence"
        elif diff == "hard":
            # Syncopated / mixed 6 beats -> 5 intervals
            base = rng.choice([300, 360, 430])
            pattern = rng.choice([[1, 0.5, 1, 1.5, 1], [1, 1.5, 0.75, 0.75, 1.5], [0.75, 0.75, 1.5, 1, 1]])
            intervals = [int(round(base * m)) for m in pattern]
            rhythm_style = "Syncopated Groove"
        else:
            # Expert irregular 7-8 beats -> 6-7 intervals
            base = rng.choice([260, 310, 370])
            n_intervals = rng.choice([6, 7])
            mults = [rng.choice([0.65, 0.85, 1.0, 1.35, 1.65]) for _ in range(n_intervals)]
            intervals = [int(round(base * m)) for m in mults]
            rhythm_style = "Irregular Polyrhythm"

        beat_count = len(intervals) + 1
        beat_offsets_ms = [0]
        acc = 0
        for iv in intervals:
            acc += iv
            beat_offsets_ms.append(acc)

        return {
            "gameId": self.id,
            "difficulty": diff,
            "roundIndex": round_index,
            "beatCount": beat_count,
            "intervalsMs": intervals,
            "beatOffsetsMs": beat_offsets_ms,
            "rhythmStyle": rhythm_style,
            "visualFallbackSupported": True,
            "truth": {
                "intervalsMs": intervals,
                "beatCount": beat_count,
            },
        }

    def sanitize_round_for_client(self, round_spec: Dict[str, Any]) -> Dict[str, Any]:
        return {
            "gameId": round_spec["gameId"],
            "difficulty": round_spec["difficulty"],
            "roundIndex": round_spec["roundIndex"],
            "beatCount": round_spec["beatCount"],
            "intervalsMs": round_spec["intervalsMs"],
            "beatOffsetsMs": round_spec["beatOffsetsMs"],
            "rhythmStyle": round_spec["rhythmStyle"],
            "visualFallbackSupported": True,
            "targetTimeMs": max(5000, sum(round_spec["intervalsMs"]) + 4000),
        }

    def evaluate_answer(
        self,
        round_spec: Dict[str, Any],
        answer_payload: Dict[str, Any],
        response_time_ms: int,
        mode: str = "quick_play",
    ) -> StandardizedChallengeResult:
        raw_intervals = answer_payload.get("tapIntervalsMs")
        if raw_intervals is None and isinstance(answer_payload.get("tapTimestampsMs"), list):
            stamps = [float(x) for x in answer_payload["tapTimestampsMs"]]
            raw_intervals = [stamps[i] - stamps[i - 1] for i in range(1, len(stamps))]

        if not isinstance(raw_intervals, list) or len(raw_intervals) == 0:
            return compute_standardized_score(
                game_id=self.id,
                accuracy=0.0,
                response_time_ms=response_time_ms,
                target_time_ms=8000,
                difficulty=round_spec["difficulty"],
                mode=mode,
                is_valid=False,
                explanation="At least two taps are required to measure rhythm.",
            )

        try:
            taps = [float(x) for x in raw_intervals]
        except (TypeError, ValueError):
            return compute_standardized_score(
                game_id=self.id,
                accuracy=0.0,
                response_time_ms=response_time_ms,
                target_time_ms=8000,
                difficulty=round_spec["difficulty"],
                mode=mode,
                is_valid=False,
                explanation="Invalid tap interval values.",
            )

        if any(math.isnan(t) or t <= 10 or t > 10000 for t in taps):
            return compute_standardized_score(
                game_id=self.id,
                accuracy=0.0,
                response_time_ms=response_time_ms,
                target_time_ms=8000,
                difficulty=round_spec["difficulty"],
                mode=mode,
                is_valid=False,
                explanation="Tap intervals must be realistic (>10ms and <=10s).",
            )

        expected = [float(x) for x in round_spec["truth"]["intervalsMs"]]
        expected_beats = int(round_spec["truth"]["beatCount"])
        actual_beats = len(taps) + 1
        missed_beats = abs(expected_beats - actual_beats)

        paired = min(len(taps), len(expected))
        abs_errors = [abs(taps[i] - expected[i]) for i in range(paired)]
        rel_errors = [abs(taps[i] - expected[i]) / max(1.0, expected[i]) for i in range(paired)]

        mean_error_ms = sum(abs_errors) / max(1, paired)
        mean_rel_error = sum(rel_errors) / max(1, paired)
        consistency = 100.0
        if len(rel_errors) >= 2:
            consistency = max(0.0, 100.0 * (1.0 - statistics.pstdev(rel_errors) * 2.2))

        beat_penalty = missed_beats * (100.0 / max(2, expected_beats))
        timing_accuracy = max(0.0, 100.0 * (1.0 - mean_rel_error * 1.45))
        rhythm_accuracy = max(0.0, (timing_accuracy * 0.78 + consistency * 0.22) - beat_penalty)

        explanation = (
            f"Mean timing error: {int(round(mean_error_ms))} ms • Consistency: {round(consistency, 1)}% • "
            f"Missed/extra beats: {missed_beats}."
        )

        return compute_standardized_score(
            game_id=self.id,
            accuracy=rhythm_accuracy,
            response_time_ms=response_time_ms,
            target_time_ms=max(5000, int(sum(expected)) + 3000),
            difficulty=round_spec["difficulty"],
            mode=mode,
            is_valid=True,
            explanation=explanation,
            details={
                "expectedIntervalsMs": expected,
                "submittedIntervalsMs": [round(t, 1) for t in taps],
                "meanErrorMs": round(mean_error_ms, 1),
                "consistency": round(consistency, 1),
                "missedBeats": missed_beats,
            },
        )
