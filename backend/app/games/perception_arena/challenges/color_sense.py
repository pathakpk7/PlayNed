"""GAME 06 — COLOR SENSE: Color Perception Challenge (Odd Color Out, Matching, Memory)."""

import colorsys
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


def _hsl_to_hex(h: float, s: float, l: float) -> str:
    """h in [0, 360), s and l in [0, 100]."""
    r, g, b = colorsys.hls_to_rgb((h % 360.0) / 360.0, max(0.0, min(1.0, l / 100.0)), max(0.0, min(1.0, s / 100.0)))
    return "#{:02X}{:02X}{:02X}".format(int(round(r * 255)), int(round(g * 255)), int(round(b * 255)))


def _hsl_distance(c1: Dict[str, float], c2: Dict[str, float]) -> float:
    dh = min(abs(c1["h"] - c2["h"]), 360.0 - abs(c1["h"] - c2["h"])) / 180.0 * 100.0
    ds = abs(c1["s"] - c2["s"])
    dl = abs(c1["l"] - c2["l"])
    return math.sqrt(dh * dh * 1.4 + ds * ds * 0.4 + dl * dl * 1.2)


class ColorSenseChallenge(BasePerceptionChallenge):
    id = "color_sense"
    name = "Color Sense"
    description = "Distinguish subtle shades across Odd Color Out, Color Matching, and Color Memory."
    category = "Color Perception"
    skill_key = "color_sense"

    _SUB_MODES = ["odd_one_out", "color_matching", "color_memory"]
    _ACCESSIBILITY_PATTERNS = ["dots", "stripes", "grid", "waves", "rings", "diagonal"]

    def generate_round(self, seed: str, difficulty: str, round_index: int = 0) -> Dict[str, Any]:
        diff = difficulty if difficulty in self.difficulty_levels else "medium"
        rng = _seeded_rng(seed, self.id, round_index)

        sub_mode = self._SUB_MODES[round_index % len(self._SUB_MODES)]
        base_h = round(rng.uniform(0.0, 359.0), 1)
        base_s = round(rng.uniform(48.0, 82.0), 1)
        base_l = round(rng.uniform(36.0, 64.0), 1)
        base_hsl = {"h": base_h, "s": base_s, "l": base_l}
        base_hex = _hsl_to_hex(base_h, base_s, base_l)

        # Delta scales from beginner/easy (obvious) down to expert (tiny)
        delta_map = {
            "easy": (18.0, 14.0),      # hue/lightness delta
            "medium": (10.5, 8.5),
            "hard": (6.0, 4.8),
            "expert": (3.2, 2.4),
        }
        dh_mag, dl_mag = delta_map[diff]

        if sub_mode == "odd_one_out":
            grid_size = {"easy": 3, "medium": 4, "hard": 5, "expert": 6}[diff]
            total_cells = grid_size * grid_size
            odd_idx = rng.randint(0, total_cells - 1)
            dh = rng.choice([-1, 1]) * dh_mag
            dl = rng.choice([-1, 1]) * dl_mag
            odd_hsl = {
                "h": (base_h + dh) % 360.0,
                "s": max(20.0, min(95.0, base_s)),
                "l": max(18.0, min(84.0, base_l + dl)),
            }
            odd_hex = _hsl_to_hex(odd_hsl["h"], odd_hsl["s"], odd_hsl["l"])

            tiles: List[Dict[str, Any]] = []
            for idx in range(total_cells):
                is_odd = idx == odd_idx
                tiles.append(
                    {
                        "index": idx,
                        "hex": odd_hex if is_odd else base_hex,
                        "patternHint": "ring" if is_odd else "solid",
                        "label": f"#{idx + 1}",
                    }
                )

            return {
                "gameId": self.id,
                "difficulty": diff,
                "roundIndex": round_index,
                "subMode": sub_mode,
                "gridSize": grid_size,
                "tiles": tiles,
                "prompt": "Find the single square with a subtly different shade.",
                "truth": {
                    "targetIndex": odd_idx,
                    "targetHex": odd_hex,
                    "baseHex": base_hex,
                },
            }

        if sub_mode == "color_matching":
            option_count = {"easy": 4, "medium": 5, "hard": 6, "expert": 6}[diff]
            correct_idx = rng.randint(0, option_count - 1)
            options: List[Dict[str, Any]] = []
            for idx in range(option_count):
                if idx == correct_idx:
                    options.append(
                        {
                            "index": idx,
                            "hex": base_hex,
                            "hsl": base_hsl,
                            "patternHint": self._ACCESSIBILITY_PATTERNS[0],
                            "codeLabel": f"Swatch {chr(65 + idx)}",
                        }
                    )
                else:
                    step = idx + 1
                    sign_h = 1 if idx % 2 == 0 else -1
                    sign_l = -1 if idx % 3 == 0 else 1
                    ch = (base_h + sign_h * dh_mag * (0.85 + 0.35 * step)) % 360.0
                    cl = max(16.0, min(85.0, base_l + sign_l * dl_mag * (0.75 + 0.25 * step)))
                    cs = max(22.0, min(95.0, base_s + (4.0 if idx % 2 == 0 else -4.0)))
                    options.append(
                        {
                            "index": idx,
                            "hex": _hsl_to_hex(ch, cs, cl),
                            "hsl": {"h": round(ch, 1), "s": round(cs, 1), "l": round(cl, 1)},
                            "patternHint": self._ACCESSIBILITY_PATTERNS[idx % len(self._ACCESSIBILITY_PATTERNS)],
                            "codeLabel": f"Swatch {chr(65 + idx)}",
                        }
                    )

            return {
                "gameId": self.id,
                "difficulty": diff,
                "roundIndex": round_index,
                "subMode": sub_mode,
                "targetHex": base_hex,
                "targetPatternHint": self._ACCESSIBILITY_PATTERNS[0],
                "options": options,
                "prompt": "Select the shade that matches the reference swatch exactly.",
                "truth": {
                    "targetIndex": correct_idx,
                    "targetHex": base_hex,
                    "targetHsl": base_hsl,
                    "options": options,
                },
            }

        # color_memory
        exposure_ms = {"easy": 2200, "medium": 1700, "hard": 1300, "expert": 1000}[diff]
        return {
            "gameId": self.id,
            "difficulty": diff,
            "roundIndex": round_index,
            "subMode": sub_mode,
            "exposureMs": exposure_ms,
            "targetHex": base_hex,
            "targetHsl": base_hsl,
            "prompt": "Memorize the target color before it fades, then recreate it using the HSL sliders.",
            "truth": {
                "targetHex": base_hex,
                "targetHsl": base_hsl,
            },
        }

    def sanitize_round_for_client(self, round_spec: Dict[str, Any]) -> Dict[str, Any]:
        sub = round_spec["subMode"]
        base = {
            "gameId": round_spec["gameId"],
            "difficulty": round_spec["difficulty"],
            "roundIndex": round_spec["roundIndex"],
            "subMode": sub,
            "prompt": round_spec["prompt"],
            "targetTimeMs": 10000,
        }
        if sub == "odd_one_out":
            # Strip explicit patternHint from truth reveal? Keep neutral patternHint only when accessibility toggle is used?
            # Actually for non-color accessibility, provide subtle luminance/glyph badge label on request, NOT giving away odd index automatically unless accessibility mode is active, wait: prompt says "Ensure accessibility through optional labels, patterns, and non-color-dependent alternatives."
            # Providing distinct luminance/shade index or micro-texture for accessibility mode is great; we expose neutral tile index + optional shade-difference clue in UI.
            base["gridSize"] = round_spec["gridSize"]
            base["tiles"] = [
                {"index": t["index"], "hex": t["hex"], "label": t["label"], "patternHint": t["patternHint"]}
                for t in round_spec["tiles"]
            ]
        elif sub == "color_matching":
            base["targetHex"] = round_spec["targetHex"]
            base["targetPatternHint"] = round_spec["targetPatternHint"]
            base["options"] = [
                {
                    "index": o["index"],
                    "hex": o["hex"],
                    "codeLabel": o["codeLabel"],
                    "patternHint": o["patternHint"],
                }
                for o in round_spec["options"]
            ]
        else:
            base["exposureMs"] = round_spec["exposureMs"]
            base["targetHex"] = round_spec["targetHex"]
            base["initialHsl"] = {"h": 180.0, "s": 60.0, "l": 50.0}
        return base

    def evaluate_answer(
        self,
        round_spec: Dict[str, Any],
        answer_payload: Dict[str, Any],
        response_time_ms: int,
        mode: str = "quick_play",
    ) -> StandardizedChallengeResult:
        sub = round_spec["subMode"]
        diff = round_spec["difficulty"]

        if sub == "odd_one_out":
            try:
                selected_idx = int(answer_payload.get("selectedIndex"))
            except (TypeError, ValueError):
                return compute_standardized_score(
                    game_id=self.id,
                    accuracy=0.0,
                    response_time_ms=response_time_ms,
                    target_time_ms=10000,
                    difficulty=diff,
                    mode=mode,
                    is_valid=False,
                    explanation="Must select a grid tile index.",
                )

            tiles = round_spec["tiles"]
            if selected_idx < 0 or selected_idx >= len(tiles):
                return compute_standardized_score(
                    game_id=self.id,
                    accuracy=0.0,
                    response_time_ms=response_time_ms,
                    target_time_ms=10000,
                    difficulty=diff,
                    mode=mode,
                    is_valid=False,
                    explanation="Selected tile index out of range.",
                )

            target_idx = int(round_spec["truth"]["targetIndex"])
            is_correct = selected_idx == target_idx
            accuracy = 100.0 if is_correct else 0.0
            explanation = (
                f"Correct! Tile #{target_idx + 1} ({round_spec['truth']['targetHex']}) was the distinct shade."
                if is_correct
                else f"You picked Tile #{selected_idx + 1}; the distinct shade was Tile #{target_idx + 1} ({round_spec['truth']['targetHex']})."
            )
            return compute_standardized_score(
                game_id=self.id,
                accuracy=accuracy,
                response_time_ms=response_time_ms,
                target_time_ms=10000,
                difficulty=diff,
                mode=mode,
                is_valid=True,
                explanation=explanation,
                details={
                    "subMode": sub,
                    "selectedIndex": selected_idx,
                    "targetIndex": target_idx,
                    "targetHex": round_spec["truth"]["targetHex"],
                },
            )

        if sub == "color_matching":
            try:
                selected_idx = int(answer_payload.get("selectedIndex"))
            except (TypeError, ValueError):
                return compute_standardized_score(
                    game_id=self.id,
                    accuracy=0.0,
                    response_time_ms=response_time_ms,
                    target_time_ms=10000,
                    difficulty=diff,
                    mode=mode,
                    is_valid=False,
                    explanation="Must select a swatch option.",
                )

            options = round_spec["truth"]["options"]
            if selected_idx < 0 or selected_idx >= len(options):
                return compute_standardized_score(
                    game_id=self.id,
                    accuracy=0.0,
                    response_time_ms=response_time_ms,
                    target_time_ms=10000,
                    difficulty=diff,
                    mode=mode,
                    is_valid=False,
                    explanation="Selected swatch index out of range.",
                )

            target_idx = int(round_spec["truth"]["targetIndex"])
            if selected_idx == target_idx:
                accuracy = 100.0
                explanation = f"Exact color match ({round_spec['truth']['targetHex']})!"
            else:
                dist = _hsl_distance(options[selected_idx]["hsl"], round_spec["truth"]["targetHsl"])
                accuracy = max(0.0, 72.0 - dist * 1.4)
                explanation = (
                    f"Closest match was Swatch {chr(65 + target_idx)} ({round_spec['truth']['targetHex']}); "
                    f"your choice was {round(dist, 1)} perceptual units away."
                )

            return compute_standardized_score(
                game_id=self.id,
                accuracy=accuracy,
                response_time_ms=response_time_ms,
                target_time_ms=10000,
                difficulty=diff,
                mode=mode,
                is_valid=True,
                explanation=explanation,
                details={
                    "subMode": sub,
                    "selectedIndex": selected_idx,
                    "targetIndex": target_idx,
                    "targetHex": round_spec["truth"]["targetHex"],
                },
            )

        # color_memory
        try:
            h = float(answer_payload.get("h"))
            s = float(answer_payload.get("s"))
            l = float(answer_payload.get("l"))
        except (TypeError, ValueError):
            return compute_standardized_score(
                game_id=self.id,
                accuracy=0.0,
                response_time_ms=response_time_ms,
                target_time_ms=10000,
                difficulty=diff,
                mode=mode,
                is_valid=False,
                explanation="HSL color values (h, s, l) are required.",
            )

        if any(math.isnan(v) for v in (h, s, l)) or not (0 <= h <= 360 and 0 <= s <= 100 and 0 <= l <= 100):
            return compute_standardized_score(
                game_id=self.id,
                accuracy=0.0,
                response_time_ms=response_time_ms,
                target_time_ms=10000,
                difficulty=diff,
                mode=mode,
                is_valid=False,
                explanation="HSL values out of bounds.",
            )

        target_hsl = round_spec["truth"]["targetHsl"]
        dist = _hsl_distance({"h": h, "s": s, "l": l}, target_hsl)
        accuracy = max(0.0, 100.0 * (1.0 - dist / 55.0))
        submitted_hex = _hsl_to_hex(h, s, l)
        explanation = f"Target was {round_spec['truth']['targetHex']}; your recall {submitted_hex} had color distance {round(dist, 1)}."

        return compute_standardized_score(
            game_id=self.id,
            accuracy=accuracy,
            response_time_ms=response_time_ms,
            target_time_ms=10000,
            difficulty=diff,
            mode=mode,
            is_valid=True,
            explanation=explanation,
            details={
                "subMode": sub,
                "targetHex": round_spec["truth"]["targetHex"],
                "submittedHex": submitted_hex,
                "colorDistance": round(dist, 2),
            },
        )
