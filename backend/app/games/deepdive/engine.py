"""Server-authoritative DeepDive game engine for PlayNed multiplayer rooms."""

import time
import uuid
from typing import Any, Dict, List, Optional, Tuple

from backend.app.platform.game_definition import BaseGameEngine, GameMetadata
from backend.app.games.deepdive.answer_validator import validate_deterministic
from backend.app.games.deepdive.question_bank import select_questions
from backend.app.games.deepdive.rarity_engine import compute_live_group_rarity

DEEPDIVE_METADATA = GameMetadata(
    id="deepdive",
    name="DeepDive",
    tagline="Think deeper. Answer smarter. Score higher.",
    description=(
        "An original rare-answer trivia game where the smartest answer isn't always the most obvious one. "
        "Submit factually valid answers that fewer players pick to earn up to 100 rarity points per question!"
    ),
    category="Trivia / Strategy",
    min_players=2,
    max_players=8,
    supports_local=True,
    supports_online=True,
    supports_teams=False,
    supports_ai=False,
    estimated_duration_minutes=5,
    accent_color_hex="#0EA5E9",
    bg_color_hex="#0B131E",
    icon_name="waves",
    rules_summary=[
        "Each standard match consists of 7 questions across 15 curated categories.",
        "Submit one free-text answer per question before the countdown expires.",
        "Every answer is validated for factual accuracy—wrong or blank answers always earn 0 points.",
        "Rarity Scoring: Score = 100 × (1 − n/N), where n is matching answers and N is valid answers.",
        "Less common valid answers earn higher rarity points; unanimous answers earn 0.",
        "In multiplayer, all answers remain strictly hidden until everyone locks in or time runs out.",
    ],
)


def _rank_leaderboard(state: Dict[str, Any]) -> List[Dict[str, Any]]:
    player_ids = state.get("player_ids", [])
    player_names = state.get("player_names", {})
    scores = state.get("scores", {})
    correct = state.get("correct_counts", {})
    uniques = state.get("unique_canonical_answers", {})
    times = state.get("completion_times", {})
    rarest = state.get("rarest_answers", {})

    rows = []
    for pid in player_ids:
        rows.append(
            {
                "player_id": pid,
                "player_name": player_names.get(pid, pid),
                "total_score": int(scores.get(pid, 0)),
                "correct_answers": int(correct.get(pid, 0)),
                "unique_canonical_count": len(set(uniques.get(pid, []))),
                "completion_time_seconds": round(float(times.get(pid, 0.0)), 2),
                "rarest_answer": (rarest.get(pid) or {}).get("answer"),
                "rarest_score": int((rarest.get(pid) or {}).get("score", 0)),
            }
        )

    rows.sort(
        key=lambda r: (
            -r["total_score"],
            -r["correct_answers"],
            -r["unique_canonical_count"],
            r["completion_time_seconds"],
        )
    )
    for idx, r in enumerate(rows, start=1):
        r["rank"] = idx
    return rows


class DeepDiveEngine(BaseGameEngine):
    """Deterministic, privacy-preserving, server-authoritative multiplayer engine for DeepDive."""

    TIMING_GRACE_SECONDS = 1.5

    def create_initial_state(
        self,
        player_ids: List[str],
        player_names: Dict[str, str],
        options: Optional[Dict[str, Any]] = None,
    ) -> Dict[str, Any]:
        opts = options or {}
        pids = list(player_ids)
        if len(pids) < 2 or len(pids) > 8:
            raise ValueError(f"DeepDive multiplayer requires 2 to 8 players (got {len(pids)}).")

        mode = str(opts.get("mode", "friend_challenge")).lower().strip()
        if mode not in ("friend_challenge", "party"):
            mode = "friend_challenge"

        num_questions = int(opts.get("num_questions", 7))
        num_questions = max(1, min(15, num_questions))

        default_timer = 20 if mode == "party" else 25
        answer_timer = int(opts.get("answer_timer", default_timer))
        answer_timer = max(10, min(90, answer_timer))

        raw_cats = opts.get("categories")
        categories: Optional[List[str]] = None
        if isinstance(raw_cats, str) and raw_cats.strip():
            categories = [c.strip() for c in raw_cats.split(",") if c.strip()]
        elif isinstance(raw_cats, list):
            categories = [str(c).strip() for c in raw_cats if str(c).strip()]

        difficulty = opts.get("difficulty")
        question_ids = opts.get("question_ids")
        seed = opts.get("seed")

        questions = select_questions(
            num_questions=num_questions,
            categories=categories,
            difficulty=difficulty,
            seed=seed,
            question_ids=question_ids,
        )

        now = time.time()
        return {
            "game_id": "deepdive",
            "session_id": str(uuid.uuid4()),
            "mode": mode,
            "player_ids": pids,
            "player_names": dict(player_names),
            "host_player_id": pids[0],
            "phase": "QUESTION_ACTIVE",  # QUESTION_ACTIVE | ANSWER_REVEAL | MATCH_RESULTS
            "status": "in_progress",  # in_progress | finished
            "current_index": 0,
            "total_questions": len(questions),
            "answer_timer": answer_timer,
            "question_started_at": now,
            "question_deadline_at": now + answer_timer,
            "questions": questions,
            "submissions": {},  # {str(idx): {pid: {...}}}
            "question_results": {},  # {str(idx): {...}}
            "scores": {pid: 0 for pid in pids},
            "correct_counts": {pid: 0 for pid in pids},
            "incorrect_counts": {pid: 0 for pid in pids},
            "unique_canonical_answers": {pid: [] for pid in pids},
            "rarest_answers": {pid: None for pid in pids},
            "completion_times": {pid: 0.0 for pid in pids},
            "leaderboard": [],
            "winner_id": None,
            "persisted_stats": False,
            "created_at": now,
            "updated_at": now,
        }

    def validate_move(
        self, state: Dict[str, Any], player_id: str, move: Dict[str, Any]
    ) -> Tuple[bool, Optional[str]]:
        if state.get("status") == "finished" or state.get("phase") == "MATCH_RESULTS":
            return False, "Match has already finished."

        if player_id not in state.get("player_ids", []):
            return False, "Player is not a member of this room."

        action = str(move.get("action", "")).lower().strip()
        phase = state.get("phase")
        idx_key = str(state.get("current_index", 0))

        if action == "submit_answer":
            if phase != "QUESTION_ACTIVE":
                return False, "Answers can only be submitted while a question is active."
            round_subs = state.get("submissions", {}).get(idx_key, {})
            if player_id in round_subs:
                return False, "You have already submitted an answer for this question."
            return True, None

        if action == "resolve_timeout":
            if phase != "QUESTION_ACTIVE":
                return False, "No active question to lock."
            deadline = float(state.get("question_deadline_at", 0))
            if time.time() < deadline:
                return False, "Question timer has not expired yet."
            return True, None

        if action == "next_question":
            if phase != "ANSWER_REVEAL":
                return False, "Can only advance after answers are revealed."
            host_id = state.get("host_player_id")
            if host_id and player_id != host_id and host_id in state.get("player_ids", []):
                return False, "Only the room host can advance to the next question."
            return True, None

        return False, f"Unknown DeepDive action '{action}'."

    def apply_move(
        self, state: Dict[str, Any], player_id: str, move: Dict[str, Any]
    ) -> Dict[str, Any]:
        is_valid, err = self.validate_move(state, player_id, move)
        if not is_valid:
            raise ValueError(err or "Invalid move.")

        new_state = {
            **state,
            "submissions": {k: dict(v) for k, v in state.get("submissions", {}).items()},
            "question_results": dict(state.get("question_results", {})),
            "scores": dict(state.get("scores", {})),
            "correct_counts": dict(state.get("correct_counts", {})),
            "incorrect_counts": dict(state.get("incorrect_counts", {})),
            "unique_canonical_answers": {
                k: list(v) for k, v in state.get("unique_canonical_answers", {}).items()
            },
            "rarest_answers": dict(state.get("rarest_answers", {})),
            "completion_times": dict(state.get("completion_times", {})),
        }

        action = str(move.get("action", "")).lower().strip()
        idx = int(new_state.get("current_index", 0))
        idx_key = str(idx)
        now = time.time()

        if action == "submit_answer":
            deadline = float(new_state.get("question_deadline_at", now))
            started_at = float(new_state.get("question_started_at", now))
            timed_out = bool(move.get("timed_out", False)) or (now > deadline + self.TIMING_GRACE_SECONDS)
            raw_answer = "" if timed_out else str(move.get("answer", "") or "").strip()

            elapsed = min(float(new_state.get("answer_timer", 25)), max(0.0, now - started_at))
            new_state["completion_times"][player_id] = round(
                new_state["completion_times"].get(player_id, 0.0) + elapsed, 2
            )

            round_subs = new_state["submissions"].setdefault(idx_key, {})
            round_subs[player_id] = {
                "submitted_answer": raw_answer,
                "timed_out": timed_out,
                "submitted_at": now,
            }

            # If all players in room have submitted, resolve immediately
            if len(round_subs) >= len(new_state["player_ids"]):
                new_state = self._resolve_current_question(new_state)

        elif action == "resolve_timeout":
            new_state = self._resolve_current_question(new_state)

        elif action == "next_question":
            next_idx = idx + 1
            total = int(new_state.get("total_questions", len(new_state.get("questions", []))))
            if next_idx >= total:
                new_state["phase"] = "MATCH_RESULTS"
                new_state["status"] = "finished"
                lb = _rank_leaderboard(new_state)
                new_state["leaderboard"] = lb
                new_state["winner_id"] = lb[0]["player_id"] if lb else None
            else:
                new_state["current_index"] = next_idx
                new_state["phase"] = "QUESTION_ACTIVE"
                new_state["question_started_at"] = now
                new_state["question_deadline_at"] = now + int(new_state.get("answer_timer", 25))

        new_state["updated_at"] = now
        return new_state

    def _resolve_current_question(self, state: Dict[str, Any]) -> Dict[str, Any]:
        idx = int(state.get("current_index", 0))
        idx_key = str(idx)
        question = state["questions"][idx]
        round_subs = state["submissions"].setdefault(idx_key, {})
        player_names = state.get("player_names", {})

        validated_list: List[Dict[str, Any]] = []
        for pid in state["player_ids"]:
            sub = round_subs.get(pid)
            if sub is None:
                # Timed out without submitting
                raw_ans = ""
                timed_out = True
                state["completion_times"][pid] = round(
                    state["completion_times"].get(pid, 0.0) + float(state.get("answer_timer", 25)), 2
                )
            else:
                raw_ans = sub.get("submitted_answer", "")
                timed_out = bool(sub.get("timed_out", False))

            if timed_out and not raw_ans:
                validated_list.append(
                    {
                        "player_id": pid,
                        "player_name": player_names.get(pid, pid),
                        "submitted_answer": "",
                        "canonical_answer": None,
                        "is_valid": False,
                        "match_method": "timeout",
                        "confidence": 0.0,
                        "explanation": question.get("explanation", ""),
                    }
                )
            else:
                res = validate_deterministic(question, raw_ans)
                validated_list.append(
                    {
                        "player_id": pid,
                        "player_name": player_names.get(pid, pid),
                        "submitted_answer": res.submitted_answer,
                        "canonical_answer": res.canonical_answer,
                        "is_valid": res.is_valid,
                        "match_method": res.match_method,
                        "confidence": res.confidence,
                        "explanation": res.explanation,
                    }
                )

        scored_players, distribution = compute_live_group_rarity(validated_list)

        # Update cumulative player metrics
        for p_res in scored_players:
            pid = p_res["player_id"]
            pts = int(p_res["rarity_score"])
            if p_res["is_valid"] and p_res["canonical_answer"]:
                state["scores"][pid] = state["scores"].get(pid, 0) + pts
                state["correct_counts"][pid] = state["correct_counts"].get(pid, 0) + 1
                canon = p_res["canonical_answer"]
                if canon not in state["unique_canonical_answers"].get(pid, []):
                    state["unique_canonical_answers"].setdefault(pid, []).append(canon)
                prev_rarest = state["rarest_answers"].get(pid)
                if prev_rarest is None or pts >= prev_rarest.get("score", 0):
                    state["rarest_answers"][pid] = {"answer": canon, "score": pts}
            else:
                state["incorrect_counts"][pid] = state["incorrect_counts"].get(pid, 0) + 1

        state["question_results"][idx_key] = {
            "question_index": idx,
            "question_id": question["id"],
            "question_text": question["question_text"],
            "category": question["category"],
            "difficulty": question["difficulty"],
            "explanation": question.get("explanation", ""),
            "player_results": scored_players,
            "distribution": distribution,
            "total_valid_submissions": sum(1 for p in scored_players if p["is_valid"]),
        }

        state["leaderboard"] = _rank_leaderboard(state)
        state["phase"] = "ANSWER_REVEAL"
        return state

    def get_available_moves(self, state: Dict[str, Any], player_id: str) -> List[Dict[str, Any]]:
        if player_id not in state.get("player_ids", []):
            return []
        phase = state.get("phase")
        idx_key = str(state.get("current_index", 0))
        if phase == "QUESTION_ACTIVE":
            if player_id not in state.get("submissions", {}).get(idx_key, {}):
                return [{"action": "submit_answer"}]
            return []
        if phase == "ANSWER_REVEAL":
            if player_id == state.get("host_player_id"):
                return [{"action": "next_question"}]
            return []
        return []

    def filter_state_for_player(
        self, state: Dict[str, Any], player_id: Optional[str]
    ) -> Dict[str, Any]:
        """
        Strict privacy masking:
        - NEVER expose accepted_answers or future questions.
        - During QUESTION_ACTIVE: hide all other players' submitted answers; only reveal
          `submitted_player_ids` and the requesting player's own locked status/text.
        - During ANSWER_REVEAL / MATCH_RESULTS: expose the resolved reveal & distribution.
        """
        idx = int(state.get("current_index", 0))
        idx_key = str(idx)
        questions = state.get("questions", [])
        current_q = questions[idx] if 0 <= idx < len(questions) else None
        phase = state.get("phase")
        now = time.time()

        masked: Dict[str, Any] = {
            "game_id": state.get("game_id", "deepdive"),
            "session_id": state.get("session_id"),
            "mode": state.get("mode"),
            "player_ids": list(state.get("player_ids", [])),
            "player_names": dict(state.get("player_names", {})),
            "host_player_id": state.get("host_player_id"),
            "phase": phase,
            "status": state.get("status"),
            "current_index": idx,
            "total_questions": state.get("total_questions", len(questions)),
            "answer_timer": state.get("answer_timer", 25),
            "question_started_at": state.get("question_started_at"),
            "question_deadline_at": state.get("question_deadline_at"),
            "remaining_seconds": max(
                0.0, round(float(state.get("question_deadline_at", now)) - now, 1)
            ),
            "scores": dict(state.get("scores", {})),
            "correct_counts": dict(state.get("correct_counts", {})),
            "incorrect_counts": dict(state.get("incorrect_counts", {})),
            "rarest_answers": dict(state.get("rarest_answers", {})),
            "completion_times": dict(state.get("completion_times", {})),
            "leaderboard": list(state.get("leaderboard", [])),
            "winner_id": state.get("winner_id"),
        }

        if current_q:
            masked["current_question"] = {
                "id": current_q["id"],
                "question_text": current_q["question_text"],
                "category": current_q["category"],
                "difficulty": current_q["difficulty"],
                "answer_timer": state.get("answer_timer", current_q.get("answer_timer", 25)),
                "question_number": idx + 1,
                "total_questions": state.get("total_questions", len(questions)),
                "deadline_at": state.get("question_deadline_at"),
                "remaining_seconds": masked["remaining_seconds"],
            }
        else:
            masked["current_question"] = None

        round_subs = state.get("submissions", {}).get(idx_key, {})
        masked["submitted_player_ids"] = list(round_subs.keys())
        masked["my_submitted"] = bool(player_id and player_id in round_subs)
        masked["my_submitted_answer"] = (
            round_subs[player_id].get("submitted_answer")
            if (player_id and player_id in round_subs)
            else None
        )

        if phase in ("ANSWER_REVEAL", "MATCH_RESULTS"):
            masked["current_reveal"] = state.get("question_results", {}).get(idx_key)
            if phase == "MATCH_RESULTS":
                # Provide full round-by-round breakdown at end of match
                masked["all_reveals"] = [
                    state["question_results"][str(i)]
                    for i in range(len(questions))
                    if str(i) in state.get("question_results", {})
                ]
        else:
            masked["current_reveal"] = None

        return masked
