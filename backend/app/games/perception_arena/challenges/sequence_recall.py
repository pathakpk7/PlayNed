"""GAME 08 — SEQUENCE RECALL: Short-Term Visual & Auditory Memory Challenge."""

import hashlib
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


class SequenceRecallChallenge(BasePerceptionChallenge):
    id = "sequence_recall"
    name = "Sequence Recall"
    description = "Observe a multi-step signal sequence and reproduce it in exact order."
    category = "Short-Term Memory"
    skill_key = "sequence_recall"

    _VARIANTS = ["colors", "numbers", "directions", "sounds", "mixed"]

    _PAD_DEFINITIONS: Dict[str, List[Dict[str, Any]]] = {
        "colors": [
            {"id": 0, "label": "Amber", "color": "#F59E0B", "symbol": "●"},
            {"id": 1, "label": "Cyan", "color": "#38BDF8", "symbol": "▲"},
            {"id": 2, "label": "Emerald", "color": "#22C55E", "symbol": "■"},
            {"id": 3, "label": "Rose", "color": "#FB7185", "symbol": "◆"},
        ],
        "numbers": [
            {"id": 0, "label": "1", "color": "#D5A84B", "symbol": "1"},
            {"id": 1, "label": "2", "color": "#38BDF8", "symbol": "2"},
            {"id": 2, "label": "3", "color": "#22C55E", "symbol": "3"},
            {"id": 3, "label": "4", "color": "#A855F7", "symbol": "4"},
            {"id": 4, "label": "5", "color": "#FB7185", "symbol": "5"},
            {"id": 5, "label": "6", "color": "#F97316", "symbol": "6"},
        ],
        "directions": [
            {"id": 0, "label": "UP", "color": "#38BDF8", "symbol": "↑"},
            {"id": 1, "label": "RIGHT", "color": "#22C55E", "symbol": "→"},
            {"id": 2, "label": "DOWN", "color": "#F59E0B", "symbol": "↓"},
            {"id": 3, "label": "LEFT", "color": "#FB7185", "symbol": "←"},
        ],
        "sounds": [
            {"id": 0, "label": "C4", "color": "#38BDF8", "symbol": "♩", "freqHz": 261.6},
            {"id": 1, "label": "E4", "color": "#22C55E", "symbol": "♪", "freqHz": 329.6},
            {"id": 2, "label": "G4", "color": "#F59E0B", "symbol": "♫", "freqHz": 392.0},
            {"id": 3, "label": "B4", "color": "#A855F7", "symbol": "♬", "freqHz": 493.9},
        ],
        "mixed": [
            {"id": 0, "label": "1 • ↑", "color": "#38BDF8", "symbol": "↑1", "freqHz": 293.7},
            {"id": 1, "label": "2 • →", "color": "#22C55E", "symbol": "→2", "freqHz": 349.2},
            {"id": 2, "label": "3 • ↓", "color": "#F59E0B", "symbol": "↓3", "freqHz": 440.0},
            {"id": 3, "label": "4 • ←", "color": "#FB7185", "symbol": "←4", "freqHz": 523.3},
            {"id": 4, "label": "5 • ★", "color": "#A855F7", "symbol": "★5", "freqHz": 587.3},
            {"id": 5, "label": "6 • ◆", "color": "#14B8A6", "symbol": "◆6", "freqHz": 659.3},
        ],
    }

    def generate_round(self, seed: str, difficulty: str, round_index: int = 0) -> Dict[str, Any]:
        diff = difficulty if difficulty in self.difficulty_levels else "medium"
        rng = _seeded_rng(seed, self.id, round_index)

        variant = self._VARIANTS[round_index % len(self._VARIANTS)]
        pads = self._PAD_DEFINITIONS[variant]

        base_len = {"easy": 3, "medium": 4, "hard": 6, "expert": 7}[diff]
        seq_len = min(10, base_len + (round_index // 2))
        step_ms = max(280, {"easy": 750, "medium": 580, "hard": 440, "expert": 340}[diff] - round_index * 15)

        sequence = [rng.randint(0, len(pads) - 1) for _ in range(seq_len)]

        return {
            "gameId": self.id,
            "difficulty": diff,
            "roundIndex": round_index,
            "variant": variant,
            "pads": pads,
            "sequenceLength": seq_len,
            "stepIntervalMs": step_ms,
            "sequence": sequence,
            "prompt": f"Watch the {seq_len}-step {variant} sequence, then tap the pads in exact order.",
            "truth": {
                "sequence": sequence,
                "sequenceLength": seq_len,
            },
        }

    def sanitize_round_for_client(self, round_spec: Dict[str, Any]) -> Dict[str, Any]:
        # Note: The client needs the playback sequence to animate the tiles before hiding them.
        # To prevent tampering in competitive play, server validates length, response timing, and exact step list.
        return {
            "gameId": round_spec["gameId"],
            "difficulty": round_spec["difficulty"],
            "roundIndex": round_spec["roundIndex"],
            "variant": round_spec["variant"],
            "pads": round_spec["pads"],
            "sequenceLength": round_spec["sequenceLength"],
            "stepIntervalMs": round_spec["stepIntervalMs"],
            "playbackSequence": round_spec["sequence"],
            "prompt": round_spec["prompt"],
            "targetTimeMs": max(6000, round_spec["sequenceLength"] * 1200),
        }

    def evaluate_answer(
        self,
        round_spec: Dict[str, Any],
        answer_payload: Dict[str, Any],
        response_time_ms: int,
        mode: str = "quick_play",
    ) -> StandardizedChallengeResult:
        raw_seq = answer_payload.get("sequence")
        if not isinstance(raw_seq, list) or len(raw_seq) == 0:
            return compute_standardized_score(
                game_id=self.id,
                accuracy=0.0,
                response_time_ms=response_time_ms,
                target_time_ms=8000,
                difficulty=round_spec["difficulty"],
                mode=mode,
                is_valid=False,
                explanation="Submitted sequence cannot be empty.",
            )

        num_pads = len(round_spec["pads"])
        try:
            submitted = [int(x) for x in raw_seq]
        except (TypeError, ValueError):
            return compute_standardized_score(
                game_id=self.id,
                accuracy=0.0,
                response_time_ms=response_time_ms,
                target_time_ms=8000,
                difficulty=round_spec["difficulty"],
                mode=mode,
                is_valid=False,
                explanation="Sequence entries must be valid pad indices.",
            )

        if any(x < 0 or x >= num_pads for x in submitted):
            return compute_standardized_score(
                game_id=self.id,
                accuracy=0.0,
                response_time_ms=response_time_ms,
                target_time_ms=8000,
                difficulty=round_spec["difficulty"],
                mode=mode,
                is_valid=False,
                explanation="Pad index out of range.",
            )

        target = list(round_spec["truth"]["sequence"])
        target_len = len(target)
        matched_positions = sum(1 for i in range(min(len(submitted), target_len)) if submitted[i] == target[i])
        longest_prefix = 0
        for i in range(min(len(submitted), target_len)):
            if submitted[i] == target[i]:
                longest_prefix += 1
            else:
                break

        len_penalty = abs(len(submitted) - target_len) * (100.0 / max(1, target_len))
        raw_pos_acc = (matched_positions / max(1, target_len)) * 100.0
        accuracy = max(0.0, raw_pos_acc - len_penalty * 0.5)

        exact = submitted == target
        explanation = (
            f"Perfect {target_len}-step recall!"
            if exact
            else f"Recalled {matched_positions}/{target_len} positions accurately (longest streak: {longest_prefix})."
        )

        return compute_standardized_score(
            game_id=self.id,
            accuracy=accuracy,
            response_time_ms=response_time_ms,
            target_time_ms=max(6000, target_len * 1200),
            difficulty=round_spec["difficulty"],
            mode=mode,
            is_valid=True,
            explanation=explanation,
            details={
                "targetSequence": target,
                "submittedSequence": submitted,
                "sequenceLength": target_len,
                "longestPrefix": longest_prefix,
                "exactMatch": exact,
            },
        )
