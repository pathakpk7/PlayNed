"""Comprehensive unit and integration tests for DeepDive."""

import asyncio
import os
import time
import uuid

# Ensure tests never connect to production Neon/PostgreSQL database during import
os.environ["DATABASE_URL"] = "sqlite:///./scratch/test_deepdive_bootstrap.db"

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from backend.app.database import Base, get_db
from backend.app.main import app
from backend.app.platform.registry import game_registry
from backend.app.platform.room_manager import room_manager
from backend.app.games.deepdive.answer_validator import (
    normalize_answer,
    validate_answer_async,
    validate_deterministic,
)
from backend.app.games.deepdive.engine import DEEPDIVE_METADATA, DeepDiveEngine
from backend.app.games.deepdive.question_bank import (
    DEEPDIVE_CATEGORIES,
    get_all_questions,
    get_daily_question_ids,
    get_question_by_id,
    get_questions_by_category,
)
from backend.app.games.deepdive.rarity_engine import (
    MIN_HISTORICAL_SUBMISSIONS,
    calculate_rarity_score,
    compute_live_group_rarity,
    evaluate_and_record_historical_rarity,
)
from backend.app.games.deepdive.scoring import get_leaderboard, record_leaderboard_entry


# Isolated in-memory SQLite DB for tests
TEST_ENGINE = create_engine(
    "sqlite://",
    connect_args={"check_same_thread": False},
    poolclass=StaticPool,
)
TestingSessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=TEST_ENGINE)


@pytest.fixture(autouse=True)
def setup_test_db():
    Base.metadata.create_all(bind=TEST_ENGINE)

    def override_get_db():
        db = TestingSessionLocal()
        try:
            yield db
        finally:
            db.close()

    app.dependency_overrides[get_db] = override_get_db
    yield
    app.dependency_overrides.clear()
    Base.metadata.drop_all(bind=TEST_ENGINE)


client = TestClient(app)


def test_1_question_bank_and_retrieval():
    all_q = get_all_questions()
    assert len(all_q) >= 200
    ids = [q["id"] for q in all_q]
    assert len(ids) == len(set(ids)), "Question IDs must be unique"

    for q in all_q:
        assert q["question_text"]
        assert q["category"] in DEEPDIVE_CATEGORIES
        assert q["difficulty"] in ("easy", "medium", "hard")
        assert len(q["accepted_answers"]) >= 3
        assert q["explanation"]
        assert q["answer_timer"] == 25
        assert q["active_status"] is True


def test_2_question_category_filtering():
    assert len(DEEPDIVE_CATEGORIES) == 15
    for cat in DEEPDIVE_CATEGORIES:
        qs = get_questions_by_category(category=cat)
        assert len(qs) >= 10
        assert all(q["category"] == cat for q in qs)

    easy_sci = get_questions_by_category(category="Science", difficulty="easy")
    assert all(q["category"] == "Science" and q["difficulty"] == "easy" for q in easy_sci)


def test_3_daily_question_consistency():
    day_a_1 = get_daily_question_ids("2026-12-06", count=7)
    day_a_2 = get_daily_question_ids("2026-12-06", count=7)
    day_b = get_daily_question_ids("2026-12-07", count=7)

    assert day_a_1 == day_a_2
    assert len(day_a_1) == 7
    assert len(set(day_a_1)) == 7
    assert day_a_1 != day_b


def test_4_answer_normalization():
    assert normalize_answer("  The   Pronghorn! ") == "pronghorn"
    assert normalize_answer("São Tomé & Príncipe") == "sao tome and principe"
    assert normalize_answer("C++") == "c plus plus"
    assert normalize_answer("AB-") == "ab minus"
    assert normalize_answer("") == ""


def test_5_alias_and_fuzzy_matching_and_rejection():
    q = get_question_by_id("an_02")  # fast land animals
    assert q is not None

    # Exact canonical
    r1 = validate_deterministic(q, "Cheetah")
    assert r1.is_valid and r1.canonical_answer == "Cheetah" and r1.match_method == "exact"

    # Alias match
    r2 = validate_deterministic(q, "American pronghorn")
    assert r2.is_valid and r2.canonical_answer == "Pronghorn" and r2.match_method == "alias"

    # Conservative fuzzy match
    r3 = validate_deterministic(q, "Cheeta")
    assert r3.is_valid and r3.canonical_answer == "Cheetah" and r3.match_method == "fuzzy"

    # Incorrect answer must be rejected
    r_bad = validate_deterministic(q, "Penguin")
    assert not r_bad.is_valid and r_bad.canonical_answer is None

    # Short distinct word must NOT fuzzy match (e.g. "House" vs "Horse")
    r_house = validate_deterministic(q, "House")
    assert not r_house.is_valid


def test_6_optional_semantic_review_and_threshold():
    q = get_question_by_id("an_02")

    async def high_conf_reviewer(_q, _ans):
        return {
            "is_valid": True,
            "canonical_answer": "Cheetah",
            "confidence": 0.96,
            "reason": "Matched valid fast mammal.",
        }

    async def low_conf_reviewer(_q, _ans):
        return {
            "is_valid": True,
            "canonical_answer": "Cheetah",
            "confidence": 0.52,
            "reason": "Uncertain.",
        }

    db = TestingSessionLocal()
    try:
        res_ok = asyncio.run(validate_answer_async(q, "King cheetah", db=db, semantic_reviewer=high_conf_reviewer))
        assert res_ok.is_valid and res_ok.match_method == "semantic"

        res_low = asyncio.run(validate_answer_async(q, "Mystery beast", db=db, semantic_reviewer=low_conf_reviewer))
        assert not res_low.is_valid
    finally:
        db.close()


def test_7_mandatory_six_player_live_rarity_calculation():
    """
    Prompt requirement:
    Six players: Cheetah, Cheetah, Cheetah, Horse, Pronghorn, Springbok
    - Cheetah -> 50 rarity points
    - Horse -> ~83 points
    - Pronghorn -> ~83 points
    - Springbok -> ~83 points
    """
    q = get_question_by_id("an_02")
    raw_answers = {
        "p1": "Cheetah",
        "p2": "cheetah",
        "p3": "Cheetah!",
        "p4": "Horse",
        "p5": "American pronghorn",
        "p6": "Springbok",
    }
    validated = []
    for pid, ans in raw_answers.items():
        res = validate_deterministic(q, ans)
        assert res.is_valid
        validated.append(
            {
                "player_id": pid,
                "player_name": pid,
                "submitted_answer": res.submitted_answer,
                "canonical_answer": res.canonical_answer,
                "is_valid": res.is_valid,
                "match_method": res.match_method,
                "confidence": res.confidence,
                "explanation": res.explanation,
            }
        )

    scored, distribution = compute_live_group_rarity(validated)
    score_by_pid = {s["player_id"]: s["rarity_score"] for s in scored}
    assert score_by_pid["p1"] == 50
    assert score_by_pid["p2"] == 50
    assert score_by_pid["p3"] == 50
    assert score_by_pid["p4"] == 83
    assert score_by_pid["p5"] == 83
    assert score_by_pid["p6"] == 83
    assert calculate_rarity_score(6, 6) == 0


def test_8_historical_rarity_limited_vs_established():
    q = get_question_by_id("an_02")
    db = TestingSessionLocal()
    try:
        # First submission -> limited data baseline
        first = evaluate_and_record_historical_rarity(db, q, "Cheetah", True)
        assert first["has_sufficient_historical_data"] is False
        assert first["rarity_source"] == "baseline_limited_data"

        # Add real submissions to reach MIN_HISTORICAL_SUBMISSIONS (10)
        for _ in range(MIN_HISTORICAL_SUBMISSIONS - 2):
            evaluate_and_record_historical_rarity(db, q, "Cheetah", True)

        # 10th valid submission is Springbok (1/10 -> 90 points, statistically active)
        tenth = evaluate_and_record_historical_rarity(db, q, "Springbok", True)
        assert tenth["has_sufficient_historical_data"] is True
        assert tenth["rarity_source"] == "historical"
        assert tenth["rarity_score"] == 90

        # Invalid answer must always score 0
        invalid = evaluate_and_record_historical_rarity(db, q, None, False)
        assert invalid["rarity_score"] == 0
    finally:
        db.close()


def test_9_registry_and_multiplayer_engine_privacy_and_timer():
    meta = game_registry.get_game_metadata("deepdive")
    engine = game_registry.get_game_engine("deepdive")
    assert meta is not None and meta.id == "deepdive"
    assert isinstance(engine, DeepDiveEngine)

    players = ["p1", "p2", "p3"]
    names = {"p1": "Alice", "p2": "Bob", "p3": "Charlie"}
    state = engine.create_initial_state(players, names, options={"num_questions": 3, "answer_timer": 25})

    # Privacy check during QUESTION_ACTIVE
    masked_p1 = engine.filter_state_for_player(state, "p1")
    assert "questions" not in masked_p1
    assert "submissions" not in masked_p1
    assert "accepted_answers" not in str(masked_p1["current_question"])
    assert masked_p1["current_reveal"] is None

    # Early resolve_timeout must fail
    with pytest.raises(ValueError, match="not expired"):
        engine.apply_move(state, "p1", {"action": "resolve_timeout"})

    # Submit p1 answer
    q0 = state["questions"][0]
    ans1 = q0["accepted_answers"][0]["canonical"]
    state = engine.apply_move(state, "p1", {"action": "submit_answer", "answer": ans1})

    # Duplicate submission rejected
    with pytest.raises(ValueError, match="already submitted"):
        engine.apply_move(state, "p1", {"action": "submit_answer", "answer": ans1})

    # p2 cannot see p1's answer before reveal
    masked_p2 = engine.filter_state_for_player(state, "p2")
    assert masked_p2["submitted_player_ids"] == ["p1"]
    assert ans1 not in str(masked_p2)

    # Unauthorized player cannot submit
    with pytest.raises(ValueError, match="not a member"):
        engine.apply_move(state, "intruder", {"action": "submit_answer", "answer": ans1})


def test_10_timer_expiration_awards_zero_to_missing_players():
    engine = DeepDiveEngine()
    state = engine.create_initial_state(["p1", "p2"], {"p1": "Alice", "p2": "Bob"}, options={"answer_timer": 10})
    ans = state["questions"][0]["accepted_answers"][0]["canonical"]
    state = engine.apply_move(state, "p1", {"action": "submit_answer", "answer": ans})

    # Simulate server clock past deadline
    state["question_deadline_at"] = time.time() - 1.0
    state = engine.apply_move(state, "p1", {"action": "resolve_timeout"})
    assert state["phase"] == "ANSWER_REVEAL"
    assert state["scores"]["p2"] == 0
    assert state["incorrect_counts"]["p2"] == 1


def test_11_daily_challenge_replay_protection_and_duplicate_leaderboard_protection():
    # Start daily challenge for player_x
    res = client.post(
        "/api/v1/deepdive/sessions/start",
        json={"mode": "daily", "player_id": "player_x", "player_name": "Xavier"},
    )
    assert res.status_code == 200
    sess = res.json()
    sid = sess["session_id"]

    # Play through all 7 questions
    for i in range(7):
        q = sess["current_question"]
        full_q = get_question_by_id(q["id"])
        valid_ans = full_q["accepted_answers"][0]["canonical"]
        ans_res = client.post(
            f"/api/v1/deepdive/sessions/{sid}/answer",
            json={"player_id": "player_x", "answer": valid_ans},
        )
        assert ans_res.status_code == 200
        # Duplicate answer rejected
        dup_res = client.post(
            f"/api/v1/deepdive/sessions/{sid}/answer",
            json={"player_id": "player_x", "answer": valid_ans},
        )
        assert dup_res.status_code == 400
        if i < 6:
            nxt = client.post(f"/api/v1/deepdive/sessions/{sid}/next", json={"player_id": "player_x"})
            assert nxt.status_code == 200
            sess = nxt.json()

    # Second official daily attempt on same day must be blocked
    res_again = client.post(
        "/api/v1/deepdive/sessions/start",
        json={"mode": "daily", "player_id": "player_x", "player_name": "Xavier"},
    )
    assert res_again.status_code == 400

    # Practice replay is allowed and flagged is_replay=True
    res_replay = client.post(
        "/api/v1/deepdive/sessions/start",
        json={"mode": "daily", "player_id": "player_x", "player_name": "Xavier", "replay": True},
    )
    assert res_replay.status_code == 200
    assert res_replay.json()["is_replay"] is True

    # Duplicate leaderboard entry protection
    db = TestingSessionLocal()
    try:
        e1 = record_leaderboard_entry(db, "sess_dup", "p_dup", "Dup", "quick", 500, 7, 7, 45.0)
        e2 = record_leaderboard_entry(db, "sess_dup", "p_dup", "Dup", "quick", 999, 7, 7, 10.0)
        assert e1.id == e2.id
        lb = get_leaderboard(db, scope="all_time")
        matching = [x for x in lb if x["player_id"] == "p_dup"]
        assert len(matching) == 1
        assert matching[0]["total_score"] == 500
    finally:
        db.close()


def test_12_full_seven_question_three_player_multiplayer_integration():
    """
    End-to-end 7-question multiplayer integration test via PlayNed rooms API + WebSockets:
    - 3 players join room, host starts match
    - All players receive identical questions
    - Answers remain hidden until all 3 submit
    - Rarity is calculated accurately on each question
    - Final leaderboard is consistent and persisted
    """
    # Create room
    r_create = client.post(
        "/api/v1/rooms",
        json={
            "game_id": "deepdive",
            "player_name": "HostAlice",
            "player_id": "p_alice",
            "max_players": 8,
            "settings": {"mode": "friend_challenge", "num_questions": 7, "answer_timer": 25},
        },
    )
    assert r_create.status_code == 200
    code = r_create.json()["room_code"]

    # Create a concurrent second room to verify isolation
    r_create_2 = client.post(
        "/api/v1/rooms",
        json={"game_id": "deepdive", "player_name": "OtherHost", "player_id": "p_other"},
    )
    assert r_create_2.status_code == 200
    assert r_create_2.json()["room_code"] != code

    # Bob and Charlie join room 1
    assert client.post(f"/api/v1/rooms/{code}/join", json={"player_name": "Bob", "player_id": "p_bob"}).status_code == 200
    assert client.post(f"/api/v1/rooms/{code}/join", json={"player_name": "Charlie", "player_id": "p_charlie"}).status_code == 200

    # Start match
    r_start = client.post(f"/api/v1/rooms/{code}/start", json={"player_id": "p_alice"})
    assert r_start.status_code == 200
    assert r_start.json()["status"] == "in_progress"

    for q_idx in range(7):
        # Verify all 3 players see identical question text and NO accepted_answers
        q_alice = client.get(f"/api/v1/rooms/{code}?player_id=p_alice").json()["match_state"]["current_question"]
        q_bob = client.get(f"/api/v1/rooms/{code}?player_id=p_bob").json()["match_state"]["current_question"]
        q_charlie = client.get(f"/api/v1/rooms/{code}?player_id=p_charlie").json()["match_state"]["current_question"]
        assert q_alice["id"] == q_bob["id"] == q_charlie["id"]
        assert q_alice["question_number"] == q_idx + 1

        full_q = get_question_by_id(q_alice["id"])
        common_ans = full_q["accepted_answers"][0]["canonical"]
        rare_ans = full_q["accepted_answers"][1]["canonical"]

        # Alice & Bob submit common_ans; verify Charlie cannot see their answers yet
        client.post(
            f"/api/v1/rooms/{code}/move",
            json={"player_id": "p_alice", "move": {"action": "submit_answer", "answer": common_ans}},
        )
        mid_charlie = client.get(f"/api/v1/rooms/{code}?player_id=p_charlie").json()["match_state"]
        assert mid_charlie["phase"] == "QUESTION_ACTIVE"
        assert mid_charlie["submitted_player_ids"] == ["p_alice"]
        assert mid_charlie["current_reveal"] is None

        client.post(
            f"/api/v1/rooms/{code}/move",
            json={"player_id": "p_bob", "move": {"action": "submit_answer", "answer": common_ans}},
        )
        # Charlie submits rare_ans -> triggers reveal!
        reveal_resp = client.post(
            f"/api/v1/rooms/{code}/move",
            json={"player_id": "p_charlie", "move": {"action": "submit_answer", "answer": rare_ans}},
        )
        assert reveal_resp.status_code == 200
        ms = reveal_resp.json()["match_state"]
        assert ms["phase"] == "ANSWER_REVEAL"

        # 2 of 3 picked common -> 33 pts; 1 of 3 picked rare -> 67 pts
        p_res = {p["player_id"]: p["rarity_score"] for p in ms["current_reveal"]["player_results"]}
        assert p_res["p_alice"] == 33
        assert p_res["p_bob"] == 33
        assert p_res["p_charlie"] == 67

        # Host advances
        adv = client.post(
            f"/api/v1/rooms/{code}/move",
            json={"player_id": "p_alice", "move": {"action": "next_question"}},
        )
        assert adv.status_code == 200

    final_room = client.get(f"/api/v1/rooms/{code}?player_id=p_charlie").json()
    assert final_room["status"] == "finished"
    final_ms = final_room["match_state"]
    assert final_ms["phase"] == "MATCH_RESULTS"
    assert final_ms["winner_id"] == "p_charlie"
    assert final_ms["scores"]["p_charlie"] == 67 * 7
    assert final_ms["scores"]["p_alice"] == 33 * 7

    # Verify leaderboard persisted Charlie
    lb_resp = client.get("/api/v1/deepdive/leaderboard?scope=all_time")
    assert lb_resp.status_code == 200
    entries = lb_resp.json()["entries"]
    assert any(e["player_id"] == "p_charlie" and e["total_score"] == 67 * 7 for e in entries)


def test_13_endless_dive_quick_dive_stats_and_websocket_sync():
    # 1. Endless Dive: valid answer continues, invalid ends run; separate leaderboard
    start_endless = client.post(
        "/api/v1/deepdive/sessions/start",
        json={"mode": "endless", "player_id": "endless_p1", "player_name": "DiverOne"},
    )
    assert start_endless.status_code == 200
    s_data = start_endless.json()
    sid = s_data["session_id"]
    q0 = get_question_by_id(s_data["current_question"]["id"])
    r1 = client.post(
        f"/api/v1/deepdive/sessions/{sid}/answer",
        json={"player_id": "endless_p1", "answer": q0["accepted_answers"][0]["canonical"]},
    )
    assert r1.status_code == 200
    assert r1.json()["is_valid"] is True
    assert r1.json()["endless_eliminated"] is False

    nxt = client.post(f"/api/v1/deepdive/sessions/{sid}/next", json={"player_id": "endless_p1"})
    assert nxt.status_code == 200
    # Submit clearly wrong answer -> run ends immediately
    r2 = client.post(
        f"/api/v1/deepdive/sessions/{sid}/answer",
        json={"player_id": "endless_p1", "answer": "zzzz_wrong_answer_999"},
    )
    assert r2.status_code == 200
    assert r2.json()["is_valid"] is False
    assert r2.json()["endless_eliminated"] is True
    assert r2.json()["rarity_score"] == 0

    # Endless must appear on endless leaderboard, NOT on all_time standard leaderboard
    lb_endless = client.get("/api/v1/deepdive/leaderboard?scope=endless").json()["entries"]
    lb_all = client.get("/api/v1/deepdive/leaderboard?scope=all_time").json()["entries"]
    assert any(e["player_id"] == "endless_p1" for e in lb_endless)
    assert not any(e["player_id"] == "endless_p1" for e in lb_all)

    # Stats check
    stats = client.get("/api/v1/deepdive/stats/endless_p1").json()
    assert stats["games_played"] == 1
    assert stats["endless_best_streak"] == 1
    assert stats["rarest_answer_ever"] is not None

    # 2. WebSocket privacy & simultaneous flow check
    rm = client.post(
        "/api/v1/rooms",
        json={
            "game_id": "deepdive",
            "player_name": "WSHost",
            "player_id": "ws_p1",
            "settings": {"mode": "party", "num_questions": 3, "answer_timer": 20},
        },
    ).json()
    code = rm["room_code"]
    client.post(f"/api/v1/rooms/{code}/join", json={"player_name": "WSGuest", "player_id": "ws_p2"})

    with client.websocket_connect(f"/api/v1/ws/{code}/ws_p1") as ws1, client.websocket_connect(
        f"/api/v1/ws/{code}/ws_p2"
    ) as ws2:
        # Drain connection broadcasts
        ws1.receive_json()
        ws1.receive_json()
        ws2.receive_json()

        ws1.send_json({"type": "deepdive.start"})
        started1 = ws1.receive_json()
        started2 = ws2.receive_json()
        assert started1["type"] == "GAME_STARTED"
        assert started2["type"] == "GAME_STARTED"
        q_id = started1["room"]["match_state"]["current_question"]["id"]
        full_q = get_question_by_id(q_id)
        ans_a = full_q["accepted_answers"][0]["canonical"]
        ans_b = full_q["accepted_answers"][1]["canonical"]

        ws1.send_json({"type": "deepdive.submit_answer", "answer": ans_a})
        upd1_a = ws1.receive_json()
        upd2_a = ws2.receive_json()
        assert upd2_a["room"]["match_state"]["phase"] == "QUESTION_ACTIVE"
        assert upd2_a["room"]["match_state"]["submitted_player_ids"] == ["ws_p1"]
        assert upd2_a["room"]["match_state"].get("my_submitted_answer") is None
        assert "submissions" not in upd2_a["room"]["match_state"]

        ws2.send_json({"type": "deepdive.submit_answer", "answer": ans_b})
        rev1 = ws1.receive_json()
        rev2 = ws2.receive_json()
        assert rev1["room"]["match_state"]["phase"] == "ANSWER_REVEAL"
        assert rev2["room"]["match_state"]["phase"] == "ANSWER_REVEAL"
        assert rev1["room"]["match_state"]["scores"]["ws_p1"] == 50
        assert rev2["room"]["match_state"]["scores"]["ws_p2"] == 50

