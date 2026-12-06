import random
import time
from typing import Dict, Any, List, Optional, Tuple
from backend.app.platform.game_definition import BaseGameEngine, GameMetadata

BINGO_METADATA = GameMetadata(
    id="bingo",
    name="Bingo",
    tagline="Fill 1–25 once. Take turns calling. Cross off 5 in a row and shout Bingo!",
    description=(
        "Classic 1–25 paper-and-pencil Bingo on a 5x5 grid. Every number from 1 to 25 "
        "appears exactly once on each player's card with no repeats. Take turns calling "
        "numbers, cross them off across all boards, complete 5 in a row, and shout Bingo!"
    ),
    category="Casual / Luck / Puzzle",
    min_players=1,
    max_players=2,
    supports_local=True,
    supports_online=True,
    supports_teams=False,
    supports_ai=True,
    estimated_duration_minutes=5,
    accent_color_hex="#F59E0B",
    bg_color_hex="#16140E",
    icon_name="grid_on",
    rules_summary=[
        "Draw a 5x5 grid (5 rows by 5 columns).",
        "Fill the grid with every number from 1 to 25 in any order—each number appears once with no repeats.",
        "Players take turns calling out an uncrossed number (1–25) from their grid.",
        "Everyone crosses off that called number on their own 5x5 grid.",
        "Complete 5 crossed-out numbers in a row—horizontally, vertically, or diagonally—and shout Bingo!",
    ],
)

COLUMN_LETTERS = ["B", "I", "N", "G", "O"]


class BingoEngine(BaseGameEngine):
    @staticmethod
    def get_column_letter(number: int) -> str:
        """Legacy helper retained for compatibility; maps column index or returns empty for 1-25."""
        if 1 <= number <= 25:
            return ""
        return ""

    @staticmethod
    def is_valid_1_to_25_card(cells: List[int]) -> bool:
        """Validates that cells has length 25 and contains each integer 1..25 exactly once."""
        if not isinstance(cells, list) or len(cells) != 25:
            return False
        if not all(isinstance(n, int) and not isinstance(n, bool) for n in cells):
            return False
        return set(cells) == set(range(1, 26))

    @staticmethod
    def generate_card(custom_cells: Optional[List[int]] = None) -> Dict[str, Any]:
        """
        Generates a 5x5 Bingo card containing each number 1..25 exactly once.
        No duplicates and no FREE center space.
        """
        if custom_cells is not None and BingoEngine.is_valid_1_to_25_card(custom_cells):
            cells = list(custom_cells)
        else:
            cells = list(range(1, 26))
            random.shuffle(cells)

        return {
            "cells": cells,
            "marked": [False] * 25,
        }

    @staticmethod
    def check_winner(card: Dict[str, Any], pattern: str = "CLASSIC") -> Dict[str, Any]:
        """
        Validates whether the card satisfies the specified pattern.
        Returns:
            {
                "winner": bool,
                "pattern": Optional[str],
                "winning_cells": List[int]
            }
        """
        marked = card.get("marked", [False] * 25)
        pattern_upper = (pattern or "CLASSIC").upper()

        if pattern_upper == "FOUR_CORNERS":
            corners = [0, 4, 20, 24]
            if all(marked[c] for c in corners):
                return {
                    "winner": True,
                    "pattern": "FOUR_CORNERS",
                    "winning_cells": sorted(corners),
                }

        elif pattern_upper == "X":
            x_cells = [0, 6, 12, 18, 24, 4, 8, 16, 20]
            if all(marked[c] for c in x_cells):
                return {
                    "winner": True,
                    "pattern": "X",
                    "winning_cells": sorted(list(set(x_cells))),
                }

        elif pattern_upper == "BLACKOUT":
            if all(marked):
                return {
                    "winner": True,
                    "pattern": "BLACKOUT",
                    "winning_cells": list(range(25)),
                }

        else:
            # CLASSIC: Any complete row, column, or diagonal (5 crossed-out in a row)
            for r in range(5):
                row_cells = [r * 5 + c for c in range(5)]
                if all(marked[c] for c in row_cells):
                    return {
                        "winner": True,
                        "pattern": f"ROW_{r + 1}",
                        "winning_cells": row_cells,
                    }

            for c in range(5):
                col_cells = [r * 5 + c for r in range(5)]
                if all(marked[c] for c in col_cells):
                    return {
                        "winner": True,
                        "pattern": f"COLUMN_{c + 1}",
                        "winning_cells": col_cells,
                    }

            main_diag = [0, 6, 12, 18, 24]
            if all(marked[c] for c in main_diag):
                return {
                    "winner": True,
                    "pattern": "DIAGONAL_MAIN",
                    "winning_cells": main_diag,
                }

            anti_diag = [4, 8, 12, 16, 20]
            if all(marked[c] for c in anti_diag):
                return {
                    "winner": True,
                    "pattern": "DIAGONAL_ANTI",
                    "winning_cells": anti_diag,
                }

        return {
            "winner": False,
            "pattern": None,
            "winning_cells": [],
        }

    def create_initial_state(
        self,
        player_ids: List[str],
        player_names: Dict[str, str],
        options: Optional[Dict[str, Any]] = None,
    ) -> Dict[str, Any]:
        options = options or {}
        pattern = options.get("pattern", "CLASSIC").upper()
        if pattern not in ("CLASSIC", "FOUR_CORNERS", "X", "BLACKOUT"):
            pattern = "CLASSIC"

        player_ids = player_ids if player_ids else ["p1"]
        cards = {pid: self.generate_card() for pid in player_ids}
        remaining = list(range(1, 26))

        return {
            "game_id": "bingo",
            "pattern": pattern,
            "player_ids": player_ids,
            "player_names": player_names,
            "cards": cards,
            "draw_pool": remaining,
            "drawn_numbers": [],
            "current_number": None,
            "current_letter": None,
            "draw_index": 0,
            "total_numbers_to_draw": 25,
            "turn_index": 0,
            "current_turn_player_id": player_ids[0],
            "eligible_bingo_players": [],
            "status": "in_progress",  # in_progress, finished, draw
            "winner_id": None,
            "winner_name": None,
            "winning_pattern": None,
            "winning_cells": [],
            "last_action": f"Classic 1–25 Bingo started ({pattern}). {player_names.get(player_ids[0], player_ids[0])}'s turn to call.",
            "started_at": time.time(),
            "ended_at": None,
        }

    def validate_move(
        self, state: Dict[str, Any], player_id: str, move: Dict[str, Any]
    ) -> Tuple[bool, Optional[str]]:
        if state.get("status") != "in_progress":
            return False, "Match is already concluded."

        if player_id not in state.get("player_ids", []):
            return False, "You are not a player in this match."

        action = move.get("action")
        if action == "set_card":
            if state.get("drawn_numbers"):
                return False, "Cannot rearrange card after numbers have been called."
            cells = move.get("cells")
            if not self.is_valid_1_to_25_card(cells):
                return False, "Grid must contain each number from 1 to 25 exactly once."
            return True, None

        if action == "call_number":
            turn_pid = state.get("current_turn_player_id")
            if turn_pid and player_id != turn_pid:
                return False, "Not your turn to call a number."
            number = move.get("number")
            if not isinstance(number, int) or isinstance(number, bool) or not (1 <= number <= 25):
                return False, "Called number must be between 1 and 25."
            if number in state.get("drawn_numbers", []):
                return False, f"Number {number} has already been called."
            return True, None

        if action == "call_bingo":
            cards = state.get("cards", {})
            user_card = cards.get(player_id)
            if not user_card:
                return False, "Player card not found."
            pattern = state.get("pattern", "CLASSIC")
            win_check = self.check_winner(user_card, pattern)
            if not win_check.get("winner"):
                return False, "Invalid Bingo claim. Complete 5 in a row first!"
            return True, None

        return False, f"Unknown action '{action}'."

    def apply_move(
        self, state: Dict[str, Any], player_id: str, move: Dict[str, Any]
    ) -> Dict[str, Any]:
        action = move.get("action")
        pattern = state.get("pattern", "CLASSIC")
        cards = state.get("cards", {})
        player_ids = state.get("player_ids", [])
        player_names = state.get("player_names", {})

        if action == "set_card":
            cards[player_id] = self.generate_card(move.get("cells"))
            state["last_action"] = f"{player_names.get(player_id, player_id)} arranged their 1–25 grid."
            return state

        if action == "call_number":
            number = move["number"]
            drawn_numbers = state.get("drawn_numbers", [])
            draw_pool = state.get("draw_pool", [])

            if number in draw_pool:
                draw_pool.remove(number)
            drawn_numbers.append(number)

            state["current_number"] = number
            state["current_letter"] = None
            state["draw_index"] = len(drawn_numbers)

            # Everyone crosses off the called number on their own 5x5 grid
            for card in cards.values():
                cells = card.get("cells", [])
                marked = card.get("marked", [])
                for idx, cell_num in enumerate(cells):
                    if cell_num == number:
                        marked[idx] = True

            # Determine players ready to shout Bingo
            eligible = []
            for pid in player_ids:
                card = cards.get(pid)
                if card and self.check_winner(card, pattern).get("winner"):
                    eligible.append(pid)
            state["eligible_bingo_players"] = eligible

            # Advance turn to next player
            if player_ids:
                next_turn_index = (state.get("turn_index", 0) + 1) % len(player_ids)
                state["turn_index"] = next_turn_index
                state["current_turn_player_id"] = player_ids[next_turn_index]

            caller_name = player_names.get(player_id, player_id)
            state["last_action"] = f"{caller_name} called {number} — crossed off on all grids!"

            if not draw_pool and not eligible:
                state["status"] = "finished"
                state["ended_at"] = time.time()
                state["last_action"] = "All 25 numbers called without a Bingo claim."

        elif action == "call_bingo":
            user_card = cards.get(player_id)
            win_check = self.check_winner(user_card, pattern)
            if win_check.get("winner"):
                state["status"] = "finished"
                state["ended_at"] = time.time()
                wname = player_names.get(player_id, player_id)
                state["winner_id"] = player_id
                state["winner_name"] = wname
                state["winning_pattern"] = win_check.get("pattern")
                state["winning_cells"] = win_check.get("winning_cells")
                state["last_action"] = f"BINGO! {wname} completed {win_check.get('pattern')} and shouted Bingo!"

        return state

    def get_available_moves(self, state: Dict[str, Any], player_id: str) -> List[Dict[str, Any]]:
        if state.get("status") != "in_progress":
            return []
        moves = []
        cards = state.get("cards", {})
        user_card = cards.get(player_id)
        if user_card and self.check_winner(user_card, state.get("pattern", "CLASSIC")).get("winner"):
            moves.append({"action": "call_bingo"})
        if state.get("current_turn_player_id") == player_id:
            for n in state.get("draw_pool", []):
                moves.append({"action": "call_number", "number": n})
        return moves
