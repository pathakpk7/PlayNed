"""GAME 07 — SHAPE BALANCE: Deterministic Torque & Spatial Reasoning Challenge."""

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


SLOTS = [-5, -4, -3, -2, -1, 1, 2, 3, 4, 5]


def compute_net_torque(items: List[Dict[str, Any]]) -> int:
    """Deterministic beam torque: sum(weight * slot). 0 means perfectly balanced."""
    return sum(int(obj["weight"]) * int(obj["slot"]) for obj in items)


class ShapeBalanceChallenge(BasePerceptionChallenge):
    id = "shape_balance"
    name = "Shape Balance"
    description = "Analyze beam torque to judge balance or place weights to restore equilibrium."
    category = "Spatial and Visual Reasoning"
    skill_key = "shape_balance"

    def generate_round(self, seed: str, difficulty: str, round_index: int = 0) -> Dict[str, Any]:
        diff = difficulty if difficulty in self.difficulty_levels else "medium"
        rng = _seeded_rng(seed, self.id, round_index)

        # Easy & even-indexed Medium rounds use 'identify'; Hard/Expert & odd Medium use 'solve'
        sub_mode = "identify" if (diff == "easy" or (diff == "medium" and round_index % 2 == 0)) else "solve"
        shapes = ["cube", "sphere", "prism", "hex"]

        if sub_mode == "identify":
            num_pairs = {"easy": 1, "medium": 2, "hard": 3, "expert": 3}[diff]
            make_balanced = rng.choice([True, False, True])
            items: List[Dict[str, Any]] = []
            used_slots: set[int] = set()

            for i in range(num_pairs):
                left_slot = rng.choice([s for s in [-5, -4, -3, -2, -1] if s not in used_slots])
                used_slots.add(left_slot)
                w_left = rng.randint(2, 8)
                items.append({"slot": left_slot, "weight": w_left, "shape": shapes[i % len(shapes)]})

                if make_balanced:
                    # Sometimes asymmetrical torque equality (e.g. w1*d1 == w2*d2) on medium+
                    if diff != "easy":
                        target_t = abs(w_left * left_slot)
                        candidates = [
                            (s, target_t // s)
                            for s in [1, 2, 3, 4, 5]
                            if s not in used_slots and target_t % s == 0 and 1 <= (target_t // s) <= 12
                        ]
                        if candidates:
                            r_slot, w_right = rng.choice(candidates)
                        else:
                            r_slot, w_right = -left_slot, w_left
                    else:
                        r_slot, w_right = -left_slot, w_left
                else:
                    avail_right = [s for s in [1, 2, 3, 4, 5] if s not in used_slots]
                    r_slot = rng.choice(avail_right)
                    w_right = rng.randint(1, 9)

                used_slots.add(r_slot)
                items.append({"slot": r_slot, "weight": w_right, "shape": shapes[(i + 1) % len(shapes)]})

            torque = compute_net_torque(items)
            if torque == 0:
                truth_state = "balanced"
            elif torque < 0:
                truth_state = "left"
            else:
                truth_state = "right"

            return {
                "gameId": self.id,
                "difficulty": diff,
                "roundIndex": round_index,
                "subMode": "identify",
                "items": items,
                "spareWeight": None,
                "prompt": "Determine whether the beam tilts Left, stays Balanced, or tilts Right.",
                "truth": {
                    "netTorque": torque,
                    "answer": truth_state,
                },
            }

        # Solve mode: guarantee an exact unique integer slot solution for spareWeight
        for _ in range(40):
            target_slot = rng.choice(SLOTS)
            spare_weight = rng.randint(2, 6)
            needed_existing_torque = -(spare_weight * target_slot)

            # Build 2 to 4 existing objects whose net torque == needed_existing_torque
            used = {target_slot}
            base_items: List[Dict[str, Any]] = []
            num_existing = 2 if diff in ("medium", "hard") else 3

            # Place (num_existing - 1) random objects, then try to satisfy remainder with final object
            for i in range(num_existing - 1):
                slot_cand = rng.choice([s for s in SLOTS if s not in used])
                used.add(slot_cand)
                base_items.append({"slot": slot_cand, "weight": rng.randint(1, 6), "shape": shapes[i % len(shapes)]})

            rem_torque = needed_existing_torque - compute_net_torque(base_items)
            valid_last = [
                (s, rem_torque // s)
                for s in SLOTS
                if s not in used and rem_torque % s == 0 and 1 <= (rem_torque // s) <= 10
            ]
            if valid_last:
                last_slot, last_weight = rng.choice(valid_last)
                base_items.append({"slot": last_slot, "weight": last_weight, "shape": shapes[num_existing % len(shapes)]})
                break
        else:
            # Deterministic fallback puzzle guaranteed solvable
            target_slot = 4
            spare_weight = 3
            base_items = [
                {"slot": -3, "weight": 4, "shape": "cube"},
            ]

        return {
            "gameId": self.id,
            "difficulty": diff,
            "roundIndex": round_index,
            "subMode": "solve",
            "items": base_items,
            "spareWeight": spare_weight,
            "availableSlots": [s for s in SLOTS if s not in {it["slot"] for it in base_items}],
            "prompt": f"Place the {spare_weight} kg weight on an open slot so the beam balances at zero torque.",
            "truth": {
                "targetSlot": target_slot,
                "spareWeight": spare_weight,
                "existingTorque": compute_net_torque(base_items),
            },
        }

    def sanitize_round_for_client(self, round_spec: Dict[str, Any]) -> Dict[str, Any]:
        return {
            "gameId": round_spec["gameId"],
            "difficulty": round_spec["difficulty"],
            "roundIndex": round_spec["roundIndex"],
            "subMode": round_spec["subMode"],
            "items": round_spec["items"],
            "spareWeight": round_spec.get("spareWeight"),
            "availableSlots": round_spec.get("availableSlots"),
            "prompt": round_spec["prompt"],
            "targetTimeMs": 12000,
        }

    def evaluate_answer(
        self,
        round_spec: Dict[str, Any],
        answer_payload: Dict[str, Any],
        response_time_ms: int,
        mode: str = "quick_play",
    ) -> StandardizedChallengeResult:
        sub = round_spec["subMode"]
        diff = round_spec["difficulty"]

        if sub == "identify":
            choice = str(answer_payload.get("choice", "")).lower().strip()
            if choice not in ("left", "balanced", "right"):
                return compute_standardized_score(
                    game_id=self.id,
                    accuracy=0.0,
                    response_time_ms=response_time_ms,
                    target_time_ms=12000,
                    difficulty=diff,
                    mode=mode,
                    is_valid=False,
                    explanation="Choice must be 'left', 'balanced', or 'right'.",
                )

            actual = round_spec["truth"]["answer"]
            torque = round_spec["truth"]["netTorque"]
            is_correct = choice == actual
            accuracy = 100.0 if is_correct else 0.0
            explanation = (
                f"Correct! Net torque is {torque:+d} ({actual})."
                if is_correct
                else f"Net torque is {torque:+d}, so the beam is '{actual}' (you chose '{choice}')."
            )
            return compute_standardized_score(
                game_id=self.id,
                accuracy=accuracy,
                response_time_ms=response_time_ms,
                target_time_ms=12000,
                difficulty=diff,
                mode=mode,
                is_valid=True,
                explanation=explanation,
                details={
                    "subMode": sub,
                    "netTorque": torque,
                    "correctAnswer": actual,
                    "submittedChoice": choice,
                },
            )

        # solve mode
        try:
            slot = int(answer_payload.get("slot"))
        except (TypeError, ValueError):
            return compute_standardized_score(
                game_id=self.id,
                accuracy=0.0,
                response_time_ms=response_time_ms,
                target_time_ms=12000,
                difficulty=diff,
                mode=mode,
                is_valid=False,
                explanation="Slot must be an integer.",
            )

        available = round_spec.get("availableSlots", SLOTS)
        if slot not in available:
            return compute_standardized_score(
                game_id=self.id,
                accuracy=0.0,
                response_time_ms=response_time_ms,
                target_time_ms=12000,
                difficulty=diff,
                mode=mode,
                is_valid=False,
                explanation="Selected slot is occupied or invalid.",
            )

        spare_weight = int(round_spec["truth"]["spareWeight"])
        existing_torque = int(round_spec["truth"]["existingTorque"])
        resulting_torque = existing_torque + spare_weight * slot
        target_slot = int(round_spec["truth"]["targetSlot"])

        if resulting_torque == 0:
            accuracy = 100.0
            explanation = f"Perfect equilibrium! Placing {spare_weight} kg at slot {slot:+d} zeroes the net torque."
        else:
            slot_err = abs(slot - target_slot)
            accuracy = max(0.0, 75.0 - slot_err * 22.0)
            explanation = (
                f"Slot {slot:+d} gave net torque {resulting_torque:+d}; "
                f"slot {target_slot:+d} balances the beam at 0."
            )

        return compute_standardized_score(
            game_id=self.id,
            accuracy=accuracy,
            response_time_ms=response_time_ms,
            target_time_ms=12000,
            difficulty=diff,
            mode=mode,
            is_valid=True,
            explanation=explanation,
            details={
                "subMode": sub,
                "submittedSlot": slot,
                "targetSlot": target_slot,
                "resultingTorque": resulting_torque,
            },
        )
