"""Rarity scoring engine for DeepDive (Live Group Rarity & Historical Rarity)."""

from datetime import datetime, timezone
from typing import Any, Dict, List, Optional, Tuple
from sqlalchemy.orm import Session

from backend.app.games.deepdive.models import DBDeepDiveAnswerStat

# Minimum real valid submissions required before presenting historical rarity as statistically reliable
MIN_HISTORICAL_SUBMISSIONS = 10


def calculate_rarity_score(matching_count: int, total_valid: int) -> int:
    """
    Rarity Score = round(100 * (1 - n / N)), clamped to [0, 100].
    - 3/6 submissions -> 50 points
    - 1/6 submissions -> 83 points
    - 6/6 submissions -> 0 points
    - 1/20 submissions -> 95 points
    """
    if total_valid <= 0 or matching_count <= 0:
        return 0
    if matching_count >= total_valid:
        return 0
    p = matching_count / float(total_valid)
    score = round(100.0 * (1.0 - p))
    return max(0, min(100, int(score)))


def compute_live_group_rarity(
    validated_submissions: List[Dict[str, Any]],
) -> Tuple[List[Dict[str, Any]], List[Dict[str, Any]]]:
    """
    Mode A: Live Group Rarity for multiplayer rooms.

    Each item in `validated_submissions` should have:
      player_id, player_name, submitted_answer, canonical_answer, is_valid, match_method, confidence, explanation

    Returns:
      (scored_player_results, distribution_list)
    """
    valid_items = [s for s in validated_submissions if s.get("is_valid") and s.get("canonical_answer")]
    total_valid = len(valid_items)

    # Group valid submissions by canonical answer
    groups: Dict[str, List[Dict[str, Any]]] = {}
    for item in valid_items:
        canon = item["canonical_answer"]
        groups.setdefault(canon, []).append(item)

    distribution: List[Dict[str, Any]] = []
    canon_score_map: Dict[str, int] = {}

    for canon, members in groups.items():
        count = len(members)
        pct = round((count / total_valid) * 100.0, 1) if total_valid > 0 else 0.0
        rarity = calculate_rarity_score(count, total_valid)
        canon_score_map[canon] = rarity
        distribution.append(
            {
                "canonical_answer": canon,
                "count": count,
                "percentage": pct,
                "rarity_score": rarity,
                "players": [m.get("player_name", m["player_id"]) for m in members],
            }
        )

    # Sort distribution: rarest or most popular first? Show highest count first, then alphabetical
    distribution.sort(key=lambda d: (-d["count"], d["canonical_answer"]))

    scored_results: List[Dict[str, Any]] = []
    for item in validated_submissions:
        is_valid = bool(item.get("is_valid"))
        canon = item.get("canonical_answer")
        rarity = canon_score_map.get(canon, 0) if (is_valid and canon) else 0
        enriched = dict(item)
        enriched["rarity_score"] = rarity
        enriched["rarity_source"] = "live_group"
        scored_results.append(enriched)

    return scored_results, distribution


def _baseline_score_for_limited_data(question: Dict[str, Any], canonical_answer: str) -> int:
    """
    Temporary baseline score used ONLY when a question has fewer than MIN_HISTORICAL_SUBMISSIONS
    real recorded answers. Spreads scores conservatively (45–80) by position in accepted_answers
    without claiming statistical reliability.
    """
    accepted = [a["canonical"] for a in question.get("accepted_answers", [])]
    total = max(len(accepted), 1)
    try:
        idx = accepted.index(canonical_answer)
    except ValueError:
        idx = total - 1
    if total == 1:
        return 50
    ratio = idx / float(total - 1)
    return int(round(45 + ratio * 35))


def evaluate_and_record_historical_rarity(
    db: Optional[Session],
    question: Dict[str, Any],
    canonical_answer: Optional[str],
    is_valid: bool,
) -> Dict[str, Any]:
    """
    Mode B: Historical Rarity for Solo Daily Dive, Quick Dive, Category Challenge, and Endless Dive.

    1. Queries existing real submission counts from DBDeepDiveAnswerStat.
    2. If valid, increments the real count for `(question_id, canonical_answer)`.
    3. If total valid submissions >= MIN_HISTORICAL_SUBMISSIONS (including current), computes true
       historical percentage rarity. Otherwise returns a clearly marked temporary baseline score
       (`rarity_source="baseline_limited_data"`, `has_sufficient_historical_data=False`).
    4. Never awards rarity points to invalid answers (always 0).
    """
    question_id = question["id"]

    existing_rows: List[DBDeepDiveAnswerStat] = []
    if db is not None:
        existing_rows = (
            db.query(DBDeepDiveAnswerStat)
            .filter(DBDeepDiveAnswerStat.question_id == question_id)
            .all()
        )

    counts_map: Dict[str, int] = {row.canonical_answer: row.valid_submission_count for row in existing_rows}

    if is_valid and canonical_answer:
        counts_map[canonical_answer] = counts_map.get(canonical_answer, 0) + 1
        if db is not None:
            target_row = next((r for r in existing_rows if r.canonical_answer == canonical_answer), None)
            if target_row:
                target_row.valid_submission_count += 1
                target_row.updated_at = datetime.now(timezone.utc)
            else:
                target_row = DBDeepDiveAnswerStat(
                    question_id=question_id,
                    canonical_answer=canonical_answer,
                    valid_submission_count=1,
                    updated_at=datetime.now(timezone.utc),
                )
                db.add(target_row)
            db.flush()

    total_valid = sum(counts_map.values())
    has_sufficient_data = total_valid >= MIN_HISTORICAL_SUBMISSIONS

    if not is_valid or not canonical_answer:
        rarity_score = 0
        rarity_source = "historical" if has_sufficient_data else "baseline_limited_data"
    elif has_sufficient_data:
        matching = counts_map.get(canonical_answer, 1)
        rarity_score = calculate_rarity_score(matching, total_valid)
        rarity_source = "historical"
    else:
        rarity_score = _baseline_score_for_limited_data(question, canonical_answer)
        rarity_source = "baseline_limited_data"

    distribution: List[Dict[str, Any]] = []
    for canon, cnt in sorted(counts_map.items(), key=lambda kv: (-kv[1], kv[0])):
        pct = round((cnt / total_valid) * 100.0, 1) if total_valid > 0 else 0.0
        dist_rarity = (
            calculate_rarity_score(cnt, total_valid)
            if has_sufficient_data
            else _baseline_score_for_limited_data(question, canon)
        )
        distribution.append(
            {
                "canonical_answer": canon,
                "count": cnt,
                "percentage": pct,
                "rarity_score": dist_rarity,
                "is_player_choice": bool(is_valid and canonical_answer == canon),
                "players": [],
            }
        )

    return {
        "rarity_score": rarity_score,
        "rarity_source": rarity_source,
        "has_sufficient_historical_data": has_sufficient_data,
        "total_valid_submissions": total_valid,
        "distribution": distribution,
    }
