"""Server-authoritative Perception Arena multiplayer engine for PlayNed Duel & Party rooms."""

import random
import time
import uuid
from typing import Any, Dict, List, Optional, Tuple

from backend.app.games.perception_arena.challenges import get_challenge
from backend.app.games.perception_arena.config import ARENA_CONFIG, CHALLENGE_IDS, DIFFICULTY_LEVELS
from backend.app.platform.game_definition import BaseGameEngine, GameMetadata

PERCEPTION_ARENA_METADATA = GameMetadata(
    id=ARENA_CONFIG["game_id"],
    name=ARENA_CONFIG["title"],
    tagline=ARENA_CONFIG["tagline"],
    description=ARENA_CONFIG["description"],
    category=ARENA_CONFIG["category"],
    min_players=1,
    max_players=8,
    supports_local=True,
    supports_online=True,
    supports_teams=False,
    supports_ai=False,
    estimated_duration_minutes=6,
    accent_color_hex=ARENA_CONFIG["accent_color_hex"],
    bg_color_hex=ARENA_CONFIG["bg_color_hex"],
    icon_name="visibility",
    rules_summary=[
        "Compete across 8 original visual, spatial, geometric, auditory, and memory perception challenges.",
        "Accuracy drives up to 88% of your 1,000-point score per round; speed provides a smaller precision bonus.",
        "Daily Challenge pairs every player worldwide on the same deterministic 8-game gauntlet.",
        "Survival Mode tests endurance starting at 100 HP with escalating difficulty.",
        "Duel (2P) and Party (2–8P) keep opponent answers hidden until every player locks in.",
    ],
)


def _rank_leaderboard(state: Dict[str, Any]) -> List[Dict[str, Any]]:
    pids = state.get("player_ids", [])
    names = state.get("player_names", {})
    scores = state.get("scores", {})
    acc_sums = state.get("accuracy_sums", {})
    counts = state.get("completed_counts", {})
    times = state.get("total_times_ms", {})

    rows: List[Dict[str, Any]] = []
    for pid in pids:
        cnt = int(counts.get(pid, 0))
        avg_acc = round(float(acc_sums.get(pid, 0.0)) / cnt, 1) if cnt > 0 else 0.0
        rows.append(
            {
                "player_id": pid,
                "player_name": names.get(pid, pid),
                "total_score": int(scores.get(pid, 0)),
                "average_accuracy": avg_acc,
                "total_time_ms": int(times.get(pid, 0)),
            }
        )

    rows.sort(key=lambda r: (-r["total_score"], -r["average_accuracy"], r["total_time_ms"]))
    for idx, r in enumerate(rows, start=1):
        r["rank"] = idx
    return rows


class PerceptionArenaEngine(BaseGameEngine):
    """Server-authoritative, privacy-preserving engine for Perception Arena Duel & Party modes."""

    ROUND_TIMER_SECONDS = 35
    GRACE_SECONDS = 2.0

    def create_initial_state(
        self,
        player_ids: List[str],
        player_names: Dict[str, str],
        options: Optional[Dict[str, Any]] = None,
    ) -> Dict[str, Any]:
        opts = options or {}
        pids = list(player_ids)
        if len(pids) < 2 or len(pids) > 8:
            raise ValueError(f"Perception Arena multiplayer requires 2 to 8 players (got {len(pids)}).")

        mode = str(opts.get("mode", "party" if len(pids) > 2 else "duel")).lower().strip()
        if mode not in ("duel", "party"):
            mode = "party" if len(pids) > 2 else "duel"

        difficulty = str(opts.get("difficulty", "medium")).lower().strip()
        if difficulty not in DIFFICULTY_LEVELS:
            difficulty = "medium"

        num_rounds = max(1, min(12, int(opts.get("num_rounds", 5 if mode == "duel" else 6))))
        round_timer = max(15, min(90, int(opts.get("round_timer", self.ROUND_TIMER_SECONDS))))

        raw_games = opts.get("games") or opts.get("categories")
        selected_pool: List[str] = []
        if isinstance(raw_games, list):
            selected_pool = [str(g).lower().strip() for g in raw_games if get_challenge(str(g))]
        elif isinstance(raw_games, str) and raw_games.strip():
            selected_pool = [g.strip().lower() for g in raw_games.split(",") if get_challenge(g.strip())]
        if not selected_pool:
            selected_pool = list(CHALLENGE_IDS)

        seed = str(opts.get("seed") or uuid.uuid4().hex[:16])
        rng = random.Random(seed)
        rounds: List[Dict[str, Any]] = []
        for idx in range(num_rounds):
            gid = selected_pool[idx % len(selected_pool)] if len(selected_pool) >= num_rounds else rng.choice(selected_pool)
            ch = get_challenge(gid)
            assert ch is not None
            rounds.append(ch.generate_round(seed=seed, difficulty=difficulty, round_index=idx))

        now = time.time()
        return {
            "game_id": ARENA_CONFIG["game_id"],
            "session_id": str(uuid.uuid4()),
            "mode": mode,
            "seed": seed,
            "difficulty": difficulty,
            "player_ids": pids,
            "player_names": dict(player_names),
            "host_player_id": pids[0],
            "phase": "ROUND_ACTIVE",  # ROUND_ACTIVE | ROUND_REVEAL | MATCH_RESULTS
            "status": "in_progress",
            "current_index": 0,
            "total_rounds": len(rounds),
            "round_timer": round_timer,
            "round_started_at": now,
            "round_deadline_at": now + round_timer,
            "rounds": rounds,
            "submissions": {},  # str(idx) -> {pid: payload_record}
            "round_results": {},  # str(idx) -> reveal dict
            "scores": {pid: 0 for pid in pids},
            "accuracy_sums": {pid: 0.0 for pid in pids},
            "completed_counts": {pid: 0 for pid in pids},
            "total_times_ms": {pid: 0 for pid in pids},
            "leaderboard": _rank_leaderboard(
                {
                    "player_ids": pids,
                    "player_names": player_names,
                    "scores": {pid: 0 for pid in pids},
                    "accuracy_sums": {pid: 0.0 for pid in pids},
                    "completed_counts": {pid: 0 for pid in pids},
                    "total_times_ms": {pid: 0 for pid in pids},
                }
            ),
            "winner_id": None,
            "persisted_stats": False,
            "created_at": now,
            "updated_at": now,
        }

    def validate_move(self, state: Dict[str, Any], player_id: str, move: Dict[str, Any]) -> Tuple[bool, Optional[str]]:
        if state.get("status") == "finished" or state.get("phase") == "MATCH_RESULTS":
            return False, "Match has already finished."
        if player_id not in state.get("player_ids", []):
            return False, "Player is not a member of this room."

        action = str(move.get("action", "")).lower().strip()
        phase = state.get("phase")
        idx_key = str(state.get("current_index", 0))

        if action == "submit_answer":
            if phase != "ROUND_ACTIVE":
                return False, "Answers can only be submitted while a round is active."
            if player_id in state.get("submissions", {}).get(idx_key, {}):
                return False, "You have already submitted for this round."
            return True, None

        if action == "resolve_timeout":
            if phase != "ROUND_ACTIVE":
                return False, "No active round to resolve."
            if time.time() < float(state.get("round_deadline_at", 0)):
                return False, "Round timer has not expired yet."
            return True, None

        if action == "next_round":
            if phase != "ROUND_REVEAL":
                return False, "Can only advance after round reveal."
            host_id = state.get("host_player_id")
            if host_id and player_id != host_id and host_id in state.get("player_ids", []):
                return False, "Only the room host can advance to the next round."
            return True, None

        return False, f"Unknown Perception Arena action '{action}'."

    def apply_move(self, state: Dict[str, Any], player_id: str, move: Dict[str, Any]) -> Dict[str, Any]:
        ok, err = self.validate_move(state, player_id, move)
        if not ok:
            raise ValueError(err or "Invalid move.")

        new_state = {
            **state,
            "submissions": {k: dict(v) for k, v in state.get("submissions", {}).items()},
            "round_results": dict(state.get("round_results", {})),
            "scores": dict(state.get("scores", {})),
            "accuracy_sums": dict(state.get("accuracy_sums", {})),
            "completed_counts": dict(state.get("completed_counts", {})),
            "total_times_ms": dict(state.get("total_times_ms", {})),
        }

        action = str(move.get("action", "")).lower().strip()
        idx = int(new_state.get("current_index", 0))
        idx_key = str(idx)
        now = time.time()

        if action == "submit_answer":
            started_at = float(new_state.get("round_started_at", now))
            server_rt_ms = max(200, int((now - started_at) * 1000))
            client_rt = move.get("response_time_ms")
            rt_ms = min(server_rt_ms + 500, int(client_rt)) if isinstance(client_rt, (int, float)) and client_rt >= 0 else server_rt_ms

            round_spec = new_state["rounds"][idx]
            ch = get_challenge(round_spec["gameId"])
            answer_payload = move.get("answer") or {}
            res = ch.evaluate_answer(
                round_spec=round_spec,
                answer_payload=answer_payload if isinstance(answer_payload, dict) else {},
                response_time_ms=rt_ms,
                mode=new_state.get("mode", "duel"),
            )

            round_subs = new_state["submissions"].setdefault(idx_key, {})
            round_subs[player_id] = {
                "player_id": player_id,
                "player_name": new_state.get("player_names", {}).get(player_id, player_id),
                "result": res.to_dict(),
                "submitted_at": now,
            }

            if len(round_subs) >= len(new_state["player_ids"]):
                new_state = self._resolve_round(new_state)

        elif action == "resolve_timeout":
            new_state = self._resolve_round(new_state)

        elif action == "next_round":
            next_idx = idx + 1
            if next_idx >= int(new_state.get("total_rounds", len(new_state["rounds"]))):
                new_state["phase"] = "MATCH_RESULTS"
                new_state["status"] = "finished"
                lb = _rank_leaderboard(new_state)
                new_state["leaderboard"] = lb
                new_state["winner_id"] = lb[0]["player_id"] if lb else None
            else:
                new_state["current_index"] = next_idx
                new_state["phase"] = "ROUND_ACTIVE"
                new_state["round_started_at"] = now
                new_state["round_deadline_at"] = now + int(new_state.get("round_timer", self.ROUND_TIMER_SECONDS))

        new_state["updated_at"] = now
        return new_state

    def _resolve_round(self, state: Dict[str, Any]) -> Dict[str, Any]:
        idx = int(state.get("current_index", 0))
        idx_key = str(idx)
        round_spec = state["rounds"][idx]
        subs = state["submissions"].setdefault(idx_key, {})
        names = state.get("player_names", {})

        player_results: List[Dict[str, Any]] = []
        for pid in state["player_ids"]:
            sub = subs.get(pid)
            if sub:
                r = sub["result"]
                score = int(r.get("rawScore", 0)) if r.get("isValid") else 0
                acc = float(r.get("accuracy", 0.0)) if r.get("isValid") else 0.0
                rt = int(r.get("responseTime", 0))
                explanation = r.get("explanation", "")
            else:
                score = 0
                acc = 0.0
                rt = int(state.get("round_timer", self.ROUND_TIMER_SECONDS)) * 1000
                explanation = "Timed out before submitting."

            state["scores"][pid] = state["scores"].get(pid, 0) + score
            state["accuracy_sums"][pid] = state["accuracy_sums"].get(pid, 0.0) + acc
            state["completed_counts"][pid] = state["completed_counts"].get(pid, 0) + 1
            state["total_times_ms"][pid] = state["total_times_ms"].get(pid, 0) + rt

            player_results.append(
                {
                    "player_id": pid,
                    "player_name": names.get(pid, pid),
                    "score": score,
                    "accuracy": round(acc, 1),
                    "response_time_ms": rt,
                    "explanation": explanation,
                }
            )

        player_results.sort(key=lambda r: (-r["score"], -r["accuracy"], r["response_time_ms"]))
        state["round_results"][idx_key] = {
            "round_index": idx,
            "game_id": round_spec["gameId"],
            "difficulty": round_spec["difficulty"],
            "player_results": player_results,
        }
        state["leaderboard"] = _rank_leaderboard(state)
        state["phase"] = "ROUND_REVEAL"
        return state

    def get_available_moves(self, state: Dict[str, Any], player_id: str) -> List[Dict[str, Any]]:
        if player_id not in state.get("player_ids", []):
            return []
        phase = state.get("phase")
        idx_key = str(state.get("current_index", 0))
        if phase == "ROUND_ACTIVE":
            if player_id not in state.get("submissions", {}).get(idx_key, {}):
                return [{"action": "submit_answer"}]
            return []
        if phase == "ROUND_REVEAL" and player_id == state.get("host_player_id"):
            return [{"action": "next_round"}]
        return []

    def filter_state_for_player(self, state: Dict[str, Any], player_id: Optional[str]) -> Dict[str, Any]:
        idx = int(state.get("current_index", 0))
        idx_key = str(idx)
        rounds = state.get("rounds", [])
        phase = state.get("phase")
        now = time.time()

        sanitized_round = None
        if 0 <= idx < len(rounds):
            ch = get_challenge(rounds[idx]["gameId"])
            if ch:
                sanitized_round = ch.sanitize_round_for_client(rounds[idx])

        round_subs = state.get("submissions", {}).get(idx_key, {})

        masked: Dict[str, Any] = {
            "game_id": state.get("game_id", ARENA_CONFIG["game_id"]),
            "session_id": state.get("session_id"),
            "mode": state.get("mode"),
            "difficulty": state.get("difficulty"),
            "player_ids": list(state.get("player_ids", [])),
            "player_names": dict(state.get("player_names", {})),
            "host_player_id": state.get("host_player_id"),
            "phase": phase,
            "status": state.get("status"),
            "current_index": idx,
            "total_rounds": state.get("total_rounds", len(rounds)),
            "round_timer": state.get("round_timer", self.ROUND_TIMER_SECONDS),
            "remaining_seconds": max(0.0, round(float(state.get("round_deadline_at", now)) - now, 1)),
            "current_round": sanitized_round,
            "submitted_player_ids": list(round_subs.keys()),
            "my_submitted": bool(player_id and player_id in round_subs),
            "scores": dict(state.get("scores", {})),
            "leaderboard": list(state.get("leaderboard", [])),
            "winner_id": state.get("winner_id"),
        }

        if phase in ("ROUND_REVEAL", "MATCH_RESULTS"):
            masked["current_reveal"] = state.get("round_results", {}).get(idx_key)
        else:
            masked["current_reveal"] = None

        return masked
