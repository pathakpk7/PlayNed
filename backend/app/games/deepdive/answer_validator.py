"""Four-level answer validation engine for DeepDive."""

import asyncio
import difflib
import json
import logging
import os
import re
import unicodedata
from dataclasses import dataclass
from typing import Any, Awaitable, Callable, Dict, List, Optional, Tuple

logger = logging.getLogger(__name__)

# Special symbolic tokens preserved before punctuation stripping
_SPECIAL_NORMALIZATIONS = {
    "c++": "c plus plus",
    "c#": "c sharp",
    "f#": "f sharp",
    "a+": "a plus",
    "a-": "a minus",
    "b+": "b plus",
    "b-": "b minus",
    "ab+": "ab plus",
    "ab-": "ab minus",
    "o+": "o plus",
    "o-": "o minus",
}

_ARTICLES_RE = re.compile(r"^(?:the|a|an)\s+")
_PUNCT_RE = re.compile(r"[^\w\s]")
_WHITESPACE_RE = re.compile(r"\s+")

SEMANTIC_CONFIDENCE_THRESHOLD = 0.85
FUZZY_RATIO_THRESHOLD = 0.86


@dataclass
class ValidationResult:
    is_valid: bool
    submitted_answer: str
    normalized_answer: str
    canonical_answer: Optional[str]
    match_method: str  # exact, alias, fuzzy, semantic, invalid, timeout
    confidence: float
    explanation: str


def normalize_answer(text: str) -> str:
    """Level 1: Normalize casing, unicode accents, symbols, punctuation, articles, and whitespace."""
    if not text:
        return ""
    cleaned = unicodedata.normalize("NFKD", text)
    cleaned = "".join(ch for ch in cleaned if not unicodedata.combining(ch))
    cleaned = cleaned.strip().lower()
    if not cleaned:
        return ""

    # Preserve exact symbolic answers like C++, C#, A+, O-
    if cleaned in _SPECIAL_NORMALIZATIONS:
        return _SPECIAL_NORMALIZATIONS[cleaned]

    # Replace common connectors
    cleaned = cleaned.replace("&", " and ")
    cleaned = cleaned.replace("’", "'").replace("'", "")
    cleaned = cleaned.replace("-", " ")
    cleaned = _PUNCT_RE.sub(" ", cleaned)
    cleaned = _WHITESPACE_RE.sub(" ", cleaned).strip()

    # Strip leading articles only if multi-word so single-letter 'A' isn't wiped
    if " " in cleaned:
        stripped = _ARTICLES_RE.sub("", cleaned).strip()
        if stripped:
            cleaned = stripped

    return cleaned


def _edit_distance(a: str, b: str) -> int:
    """Computes Levenshtein edit distance for strict short-word fuzzy guards."""
    if len(a) < len(b):
        return _edit_distance(b, a)
    if not b:
        return len(a)
    prev = list(range(len(b) + 1))
    for i, ca in enumerate(a):
        curr = [i + 1]
        for j, cb in enumerate(b):
            ins = prev[j + 1] + 1
            dele = curr[j] + 1
            sub = prev[j] + (0 if ca == cb else 1)
            curr.append(min(ins, dele, sub))
        prev = curr
    return prev[-1]


def _build_lookup(question: Dict[str, Any]) -> Tuple[Dict[str, str], List[Tuple[str, str]]]:
    """Builds exact lookup map (normalized_term -> canonical) and fuzzy candidate pairs."""
    exact_map: Dict[str, str] = {}
    candidates: List[Tuple[str, str]] = []

    for entry in question.get("accepted_answers", []):
        if not entry.get("valid", True):
            continue
        canonical = entry["canonical"]
        norm_canon = normalize_answer(canonical)
        if norm_canon:
            exact_map.setdefault(norm_canon, canonical)
            candidates.append((norm_canon, canonical))
        for alias in entry.get("aliases", []):
            norm_alias = normalize_answer(alias)
            if norm_alias:
                exact_map.setdefault(norm_alias, canonical)
                candidates.append((norm_alias, canonical))

    return exact_map, candidates


def validate_deterministic(question: Dict[str, Any], raw_answer: str) -> ValidationResult:
    """
    Runs Levels 1–3 deterministically:
    1. Normalization
    2. Canonical & Alias exact match
    3. Conservative Fuzzy match (edit-distance & similarity guarded)
    """
    submitted = (raw_answer or "").strip()
    norm = normalize_answer(submitted)
    explanation = question.get("explanation", "")

    if not norm:
        return ValidationResult(
            is_valid=False,
            submitted_answer=submitted,
            normalized_answer="",
            canonical_answer=None,
            match_method="invalid",
            confidence=0.0,
            explanation=explanation,
        )

    exact_map, candidates = _build_lookup(question)

    # Level 2: Exact canonical or alias match
    if norm in exact_map:
        canon = exact_map[norm]
        method = "exact" if norm == normalize_answer(canon) else "alias"
        return ValidationResult(
            is_valid=True,
            submitted_answer=submitted,
            normalized_answer=norm,
            canonical_answer=canon,
            match_method=method,
            confidence=1.0,
            explanation=explanation,
        )

    # Also check simple singular/plural stripping on words >= 5 chars
    if len(norm) >= 5:
        for suffix in ("es", "s"):
            if norm.endswith(suffix):
                stem = norm[: -len(suffix)]
                if stem in exact_map:
                    canon = exact_map[stem]
                    return ValidationResult(
                        is_valid=True,
                        submitted_answer=submitted,
                        normalized_answer=norm,
                        canonical_answer=canon,
                        match_method="alias",
                        confidence=0.98,
                        explanation=explanation,
                    )

    # Level 3: Conservative Fuzzy Matching
    # Guard against short words (e.g., 'ion' vs 'iron', 'mars' vs 'cars', '1' vs '11')
    if len(norm) >= 5:
        best_ratio = 0.0
        best_canon: Optional[str] = None
        best_dist = 99

        for cand_norm, cand_canon in candidates:
            if len(cand_norm) < 5:
                continue
            if abs(len(cand_norm) - len(norm)) > 2:
                continue
            ratio = difflib.SequenceMatcher(None, norm, cand_norm).ratio()
            if ratio >= FUZZY_RATIO_THRESHOLD:
                dist = _edit_distance(norm, cand_norm)
                max_allowed_dist = 1 if len(cand_norm) <= 7 else 2
                if dist <= max_allowed_dist and ratio > best_ratio:
                    best_ratio = ratio
                    best_canon = cand_canon
                    best_dist = dist

        if best_canon is not None and best_dist <= 2:
            return ValidationResult(
                is_valid=True,
                submitted_answer=submitted,
                normalized_answer=norm,
                canonical_answer=best_canon,
                match_method="fuzzy",
                confidence=round(best_ratio, 3),
                explanation=explanation,
            )

    return ValidationResult(
        is_valid=False,
        submitted_answer=submitted,
        normalized_answer=norm,
        canonical_answer=None,
        match_method="invalid",
        confidence=0.0,
        explanation=explanation,
    )


async def _default_ai_semantic_review(question: Dict[str, Any], submitted_answer: str) -> Optional[Dict[str, Any]]:
    """
    Optional Level 4 semantic review using Gemini REST API if GEMINI_API_KEY is configured.
    Never blocks gameplay: runs with strict timeout and falls back to None on any failure.
    """
    api_key = os.getenv("GEMINI_API_KEY", "").strip()
    if not api_key:
        return None

    try:
        import httpx
    except ImportError:
        return None

    canon_list = [a["canonical"] for a in question.get("accepted_answers", [])]
    prompt = (
        "You are a strict factual trivia answer validator. "
        "Determine if the user's answer is factually valid for the question, and if valid, "
        "map it to the closest canonical answer or provide a concise canonical name. "
        "Do NOT invent facts. Reject guesses or vague answers.\n"
        f"Question: {question['question_text']}\n"
        f"Known examples: {', '.join(canon_list[:15])}\n"
        f"User answer: {submitted_answer}\n"
        'Respond strictly in JSON: {"is_valid": bool, "canonical_answer": str|null, "confidence": float, "reason": str}'
    )

    url = (
        "https://generativelanguage.googleapis.com/v1beta/models/"
        f"gemini-2.0-flash:generateContent?key={api_key}"
    )
    payload = {
        "contents": [{"parts": [{"text": prompt}]}],
        "generationConfig": {"temperature": 0.0, "responseMimeType": "application/json"},
    }

    try:
        async with httpx.AsyncClient(timeout=2.5) as client:
            resp = await client.post(url, json=payload)
            if resp.status_code != 200:
                return None
            data = resp.json()
            text = data["candidates"][0]["content"]["parts"][0]["text"]
            parsed = json.loads(text)
            if isinstance(parsed, dict):
                return parsed
    except Exception as exc:
        logger.debug("DeepDive optional semantic review skipped: %s", exc)
    return None


async def validate_answer_async(
    question: Dict[str, Any],
    raw_answer: str,
    db: Optional[Any] = None,
    semantic_reviewer: Optional[Callable[[Dict[str, Any], str], Awaitable[Optional[Dict[str, Any]]]]] = None,
) -> ValidationResult:
    """
    Validates an answer using deterministic Levels 1–3 first, and optionally Level 4
    semantic review with caching and strict confidence thresholds.
    """
    det = validate_deterministic(question, raw_answer)
    if det.is_valid or not det.normalized_answer:
        return det

    # Check cache first if DB session is provided
    if db is not None:
        try:
            from backend.app.games.deepdive.models import DBDeepDiveSemanticCache

            cached = (
                db.query(DBDeepDiveSemanticCache)
                .filter(
                    DBDeepDiveSemanticCache.question_id == question["id"],
                    DBDeepDiveSemanticCache.normalized_answer == det.normalized_answer,
                )
                .first()
            )
            if cached:
                if cached.is_valid and cached.confidence >= SEMANTIC_CONFIDENCE_THRESHOLD and cached.canonical_answer:
                    return ValidationResult(
                        is_valid=True,
                        submitted_answer=det.submitted_answer,
                        normalized_answer=det.normalized_answer,
                        canonical_answer=cached.canonical_answer,
                        match_method="semantic",
                        confidence=cached.confidence,
                        explanation=cached.reason or det.explanation,
                    )
                return det
        except Exception:
            pass

    reviewer = semantic_reviewer or _default_ai_semantic_review
    try:
        review = await asyncio.wait_for(reviewer(question, det.submitted_answer), timeout=2.5)
    except Exception:
        review = None

    if not review:
        return det

    is_valid = bool(review.get("is_valid", False))
    confidence = float(review.get("confidence", 0.0) or 0.0)
    canon = review.get("canonical_answer")
    reason = str(review.get("reason") or det.explanation)

    # Persist to semantic cache
    if db is not None:
        try:
            from backend.app.games.deepdive.models import DBDeepDiveSemanticCache

            cache_row = DBDeepDiveSemanticCache(
                question_id=question["id"],
                normalized_answer=det.normalized_answer,
                is_valid=is_valid,
                canonical_answer=str(canon) if canon else None,
                confidence=confidence,
                reason=reason,
            )
            db.add(cache_row)
            db.commit()
        except Exception:
            try:
                db.rollback()
            except Exception:
                pass

    if is_valid and confidence >= SEMANTIC_CONFIDENCE_THRESHOLD and canon:
        return ValidationResult(
            is_valid=True,
            submitted_answer=det.submitted_answer,
            normalized_answer=det.normalized_answer,
            canonical_answer=str(canon).strip(),
            match_method="semantic",
            confidence=round(confidence, 3),
            explanation=reason,
        )

    return det
