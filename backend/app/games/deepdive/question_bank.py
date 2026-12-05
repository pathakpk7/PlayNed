"""Extensible question bank and deterministic selection logic for DeepDive."""

import hashlib
import random
from datetime import datetime, timezone
from typing import Any, Dict, Iterable, List, Optional, Sequence

from backend.app.games.deepdive.questions.part1_nature_geo_science import QUESTIONS_PART_1
from backend.app.games.deepdive.questions.part2_history_sports_movies import QUESTIONS_PART_2
from backend.app.games.deepdive.questions.part3_tech_food_space import QUESTIONS_PART_3
from backend.app.games.deepdive.questions.part4_gk_india_world import QUESTIONS_PART_4
from backend.app.games.deepdive.questions.part5_body_business_art import QUESTIONS_PART_5

DEEPDIVE_CATEGORIES: List[str] = [
    "Animals & Nature",
    "Geography",
    "Science",
    "History",
    "Sports",
    "Movies & Entertainment",
    "Technology",
    "Food & Culture",
    "Space & Astronomy",
    "General Knowledge",
    "India Special",
    "World Knowledge",
    "Human Body",
    "Business & Economics",
    "Art & Literature",
]

DEFAULT_TIMESTAMP = "2026-01-01T00:00:00Z"


def _hydrate_question(raw: Dict[str, Any]) -> Dict[str, Any]:
    accepted = []
    aliases_map: Dict[str, List[str]] = {}
    for entry in raw.get("accepted_answers", []):
        canonical = str(entry["canonical"]).strip()
        aliases = [str(a).strip() for a in entry.get("aliases", []) if str(a).strip()]
        accepted.append(
            {
                "canonical": canonical,
                "aliases": aliases,
                "valid": entry.get("valid", True),
                "explanation": entry.get("explanation", raw.get("explanation", "")),
                "source": entry.get("source"),
            }
        )
        aliases_map[canonical] = aliases

    return {
        "id": raw["id"],
        "question_text": raw["question_text"],
        "category": raw["category"],
        "difficulty": raw.get("difficulty", "medium"),
        "accepted_answers": accepted,
        "aliases": aliases_map,
        "explanation": raw.get("explanation", ""),
        "answer_timer": int(raw.get("answer_timer", 25)),
        "active_status": bool(raw.get("active_status", True)),
        "created_at": raw.get("created_at", DEFAULT_TIMESTAMP),
        "updated_at": raw.get("updated_at", DEFAULT_TIMESTAMP),
    }


_RAW_QUESTIONS: List[Dict[str, Any]] = (
    QUESTIONS_PART_1
    + QUESTIONS_PART_2
    + QUESTIONS_PART_3
    + QUESTIONS_PART_4
    + QUESTIONS_PART_5
)

_QUESTION_LIST: List[Dict[str, Any]] = [_hydrate_question(q) for q in _RAW_QUESTIONS]
_QUESTION_BY_ID: Dict[str, Dict[str, Any]] = {q["id"]: q for q in _QUESTION_LIST}


def get_utc_today_str() -> str:
    """Returns authoritative UTC date string YYYY-MM-DD."""
    return datetime.now(timezone.utc).strftime("%Y-%m-%d")


def get_all_questions(active_only: bool = True) -> List[Dict[str, Any]]:
    if active_only:
        return [q for q in _QUESTION_LIST if q["active_status"]]
    return list(_QUESTION_LIST)


def get_question_by_id(question_id: str) -> Optional[Dict[str, Any]]:
    return _QUESTION_BY_ID.get(question_id)


def get_questions_by_category(
    category: Optional[str] = None,
    difficulty: Optional[str] = None,
    active_only: bool = True,
) -> List[Dict[str, Any]]:
    pool = get_all_questions(active_only=active_only)
    if category and category.lower() not in ("all", "any", "mixed"):
        cat_clean = category.strip().lower()
        pool = [q for q in pool if q["category"].lower() == cat_clean]
    if difficulty and difficulty.lower() not in ("all", "any", "mixed"):
        diff_clean = difficulty.strip().lower()
        pool = [q for q in pool if q["difficulty"].lower() == diff_clean]
    return pool


def select_questions(
    num_questions: int = 7,
    categories: Optional[Sequence[str]] = None,
    difficulty: Optional[str] = None,
    exclude_ids: Optional[Iterable[str]] = None,
    seed: Optional[int] = None,
    question_ids: Optional[Sequence[str]] = None,
) -> List[Dict[str, Any]]:
    """Selects questions cleanly without duplicates, avoiding recently seen IDs where possible."""
    if question_ids:
        selected = [get_question_by_id(qid) for qid in question_ids]
        valid = [q for q in selected if q is not None]
        if valid:
            return valid[:num_questions]

    pool = get_all_questions(active_only=True)

    if categories:
        norm_cats = {c.strip().lower() for c in categories if c and c.strip().lower() not in ("all", "any", "mixed")}
        if norm_cats:
            filtered = [q for q in pool if q["category"].lower() in norm_cats]
            if filtered:
                pool = filtered

    if difficulty and difficulty.lower() not in ("all", "any", "mixed"):
        diff_clean = difficulty.strip().lower()
        diff_filtered = [q for q in pool if q["difficulty"].lower() == diff_clean]
        if diff_filtered:
            pool = diff_filtered

    excluded = set(exclude_ids or [])
    fresh_pool = [q for q in pool if q["id"] not in excluded]
    if len(fresh_pool) >= num_questions:
        pool = fresh_pool
    elif fresh_pool:
        # Take all fresh first, top up from remaining pool
        rng = random.Random(seed)
        rem_pool = [q for q in pool if q["id"] in excluded]
        rng.shuffle(fresh_pool)
        rng.shuffle(rem_pool)
        combined = fresh_pool + rem_pool
        return combined[:num_questions]

    rng = random.Random(seed)
    shuffled = list(pool)
    rng.shuffle(shuffled)
    return shuffled[:num_questions]


def get_daily_question_ids(utc_date_str: Optional[str] = None, count: int = 7) -> List[str]:
    """
    Deterministically selects `count` questions for a given UTC date across diverse categories.
    Every player worldwide gets the exact same ordered questions for the UTC date.
    """
    date_str = utc_date_str or get_utc_today_str()
    digest = hashlib.sha256(f"playned-deepdive-daily-{date_str}".encode("utf-8")).hexdigest()
    seed = int(digest[:16], 16)
    rng = random.Random(seed)

    pool = get_all_questions(active_only=True)
    by_cat: Dict[str, List[Dict[str, Any]]] = {}
    for q in pool:
        by_cat.setdefault(q["category"], []).append(q)

    cats = sorted(by_cat.keys())
    rng.shuffle(cats)

    chosen: List[str] = []
    chosen_set = set()
    # Pick 1 from up to `count` distinct categories for balanced daily variety
    for cat in cats:
        if len(chosen) >= count:
            break
        candidates = sorted(by_cat[cat], key=lambda item: item["id"])
        pick = rng.choice(candidates)
        if pick["id"] not in chosen_set:
            chosen.append(pick["id"])
            chosen_set.add(pick["id"])

    if len(chosen) < count:
        remaining = [q["id"] for q in sorted(pool, key=lambda x: x["id"]) if q["id"] not in chosen_set]
        rng.shuffle(remaining)
        chosen.extend(remaining[: count - len(chosen)])

    return chosen[:count]
