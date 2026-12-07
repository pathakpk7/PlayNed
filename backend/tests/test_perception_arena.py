"""Comprehensive unit and integration tests for Perception Arena."""

import os

os.environ["DATABASE_URL"] = "sqlite:///./scratch/test_perception_bootstrap.db"

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from backend.app.database import Base, get_db
from backend.app.main import app
from backend.app.platform.registry import game_registry
from backend.app.games.perception_arena.challenges import CHALLENGE_REGISTRY, get_challenge
from backend.app.games.perception_arena.challenges.shape_balance import compute_net_torque
from backend.app.games.perception_arena.config import CHALLENGE_IDS
from backend.app.games.perception_arena.engine import PerceptionArenaEngine
from backend.app.games.perception_arena.scoring_engine import compute_standardized_score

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


def test_1_registry_and_catalog():
    meta = game_registry.get_game_metadata("perception_arena")
    assert meta is not None
    assert meta.name == "Perception Arena"
    assert meta.max_players == 8

    res = client.get("/api/v1/perception/config")
    assert res.status_code == 200
    data = res.json()
    assert data["title"] == "Perception Arena"
    assert len(data["challenges"]) == 8
    assert {c["id"] for c in data["challenges"]} == set(CHALLENGE_IDS)


def test_2_all_eight_challenges_generate_and_evaluate():
    for gid in CHALLENGE_IDS:
        ch = get_challenge(gid)
        assert ch is not None
        for diff in ("easy", "medium", "hard", "expert"):
            spec = ch.generate_round(seed="test_seed_123", difficulty=diff, round_index=0)
            sanitized = ch.sanitize_round_for_client(spec)
            assert "truth" not in sanitized
            assert sanitized["gameId"] == gid

        # Verify exact / valid answers score high
        spec0 = ch.generate_round(seed="eval_seed", difficulty="medium", round_index=0)
        if gid == "count":
            ans = {"estimate": spec0["truth"]["targetCount"]}
        elif gid == "track":
            ans = {"predictedX": spec0["truth"]["landingX"], "predictedY": spec0["truth"]["landingY"]}
        elif gid == "angle":
            ans = {"degrees": spec0["truth"]["targetDegrees"]}
        elif gid == "tempo":
            ans = {"tapIntervalsMs": spec0["truth"]["intervalsMs"]}
        elif gid == "split":
            ans = {"position": spec0["truth"]["targetPercent"] / 100.0}
        elif gid == "color_sense":
            if spec0["subMode"] == "color_memory":
                ans = spec0["truth"]["targetHsl"]
            else:
                ans = {"selectedIndex": spec0["truth"]["targetIndex"]}
        elif gid == "shape_balance":
            if spec0["subMode"] == "identify":
                ans = {"choice": spec0["truth"]["answer"]}
            else:
                ans = {"slot": spec0["truth"]["targetSlot"]}
        else:
            ans = {"sequence": spec0["truth"]["sequence"]}

        eval_res = ch.evaluate_answer(spec0, ans, response_time_ms=1800, mode="quick_play")
        assert eval_res.is_valid is True
        assert eval_res.accuracy >= 99.0
        assert eval_res.raw_score >= 800


def test_3_shape_balance_torque_determinism():
    ch = CHALLENGE_REGISTRY["shape_balance"]
    for idx in range(10):
        spec = ch.generate_round(seed="bal_seed", difficulty="hard", round_index=idx)
        assert spec["subMode"] == "solve"
        items = list(spec["items"])
        items.append({"slot": spec["truth"]["targetSlot"], "weight": spec["truth"]["spareWeight"]})
        assert compute_net_torque(items) == 0


def test_4_scoring_prioritizes_accuracy_over_speed():
    accurate_slow = compute_standardized_score(
        game_id="split",
        accuracy=96.0,
        response_time_ms=8000,
        target_time_ms=7500,
        difficulty="medium",
    )
    inaccurate_fast = compute_standardized_score(
        game_id="split",
        accuracy=45.0,
        response_time_ms=600,
        target_time_ms=7500,
        difficulty="medium",
    )
    assert accurate_slow.raw_score > inaccurate_fast.raw_score

    invalid = compute_standardized_score(
        game_id="split",
        accuracy=100.0,
        response_time_ms=-10,
        target_time_ms=7500,
        difficulty="medium",
    )
    assert invalid.is_valid is False
    assert invalid.raw_score == 0


def test_5_daily_challenge_consistency_and_anti_duplicate():
    d1 = client.get("/api/v1/perception/daily?player_id=p_daily_1&challenge_date=2026-12-07").json()
    d2 = client.get("/api/v1/perception/daily?player_id=p_daily_2&challenge_date=2026-12-07").json()
    assert d1["totalChallenges"] == 8
    assert d1["gamesOrder"] == d2["gamesOrder"]

    # Complete official daily run for p_daily_1
    start = client.post(
        "/api/v1/perception/sessions/start",
        json={"mode": "daily", "player_id": "p_daily_1", "player_name": "DailyAce", "challenge_date": "2026-12-07"},
    )
    assert start.status_code == 200
    sid = start.json()["sessionId"]

    for i in range(8):
        st = client.get(f"/api/v1/perception/sessions/{sid}?player_id=p_daily_1").json()
        rnd = st["currentRound"]
        gid = rnd["gameId"]
        payload = _dummy_valid_answer(gid, rnd)
        sub = client.post(
            f"/api/v1/perception/sessions/{sid}/submit",
            json={"player_id": "p_daily_1", "answer": payload, "response_time_ms": 2000},
        )
        assert sub.status_code == 200
        if i < 7:
            client.post(f"/api/v1/perception/sessions/{sid}/next", json={"player_id": "p_daily_1"})

    # Duplicate official daily attempt rejected unless replay=true
    dup = client.post(
        "/api/v1/perception/sessions/start",
        json={"mode": "daily", "player_id": "p_daily_1", "player_name": "DailyAce", "challenge_date": "2026-12-07"},
    )
    assert dup.status_code == 400

    replay = client.post(
        "/api/v1/perception/sessions/start",
        json={"mode": "daily", "player_id": "p_daily_1", "player_name": "DailyAce", "challenge_date": "2026-12-07", "replay": True},
    )
    assert replay.status_code == 200
    assert replay.json()["isReplay"] is True


def test_6_survival_ghost_profile_achievements_and_leaderboards():
    # Ghost creation & privacy check
    ghost = client.post(
        "/api/v1/perception/ghost/create",
        json={"player_id": "g_host", "player_name": "Host", "difficulty": "medium", "game_ids": ["split", "angle"]},
    ).json()
    gcode = ghost["ghostCode"]

    # Play ghost as host
    s_host = client.post(
        "/api/v1/perception/sessions/start",
        json={"mode": "ghost", "player_id": "g_host", "player_name": "Host", "ghost_code": gcode},
    ).json()
    sid_h = s_host["sessionId"]
    for i in range(2):
        st = client.get(f"/api/v1/perception/sessions/{sid_h}?player_id=g_host").json()
        rnd = st["currentRound"]
        client.post(
            f"/api/v1/perception/sessions/{sid_h}/submit",
            json={"player_id": "g_host", "answer": _dummy_valid_answer(rnd["gameId"], rnd), "response_time_ms": 1800},
        )
        if i == 0:
            client.post(f"/api/v1/perception/sessions/{sid_h}/next", json={"player_id": "g_host"})

    # Friend cannot view comparison before completing
    pre_info = client.get(f"/api/v1/perception/ghost/{gcode}?player_id=g_friend").json()
    assert pre_info["viewerCompleted"] is False
    assert pre_info["comparison"] is None
    blocked_cmp = client.get(f"/api/v1/perception/ghost/{gcode}/compare?player_id=g_friend")
    assert blocked_cmp.status_code == 400

    # Friend completes ghost -> comparison unlocked
    s_friend = client.post(
        "/api/v1/perception/sessions/start",
        json={"mode": "ghost", "player_id": "g_friend", "player_name": "Friend", "ghost_code": gcode},
    ).json()
    sid_f = s_friend["sessionId"]
    for i in range(2):
        st = client.get(f"/api/v1/perception/sessions/{sid_f}?player_id=g_friend").json()
        rnd = st["currentRound"]
        client.post(
            f"/api/v1/perception/sessions/{sid_f}/submit",
            json={"player_id": "g_friend", "answer": _dummy_valid_answer(rnd["gameId"], rnd), "response_time_ms": 1900},
        )
        if i == 0:
            client.post(f"/api/v1/perception/sessions/{sid_f}/next", json={"player_id": "g_friend"})

    post_info = client.get(f"/api/v1/perception/ghost/{gcode}?player_id=g_friend").json()
    assert post_info["viewerCompleted"] is True
    assert len(post_info["comparison"]["players"]) == 2

    # Profile & First Impression achievement unlocked
    prof = client.get("/api/v1/perception/profile/g_host").json()
    assert prof["totalChallengesCompleted"] >= 2
    assert prof["totalXp"] > 0
    assert len(prof["skillProfile"]) == 8
    unlocked_ids = {a["id"] for a in prof["achievements"] if a["unlocked"]}
    assert "first_impression" in unlocked_ids

    # Leaderboard pagination
    lb = client.get("/api/v1/perception/leaderboards?scope=global&page=1&page_size=10").json()
    assert lb["totalEntries"] >= 2


def test_7_multiplayer_duel_websocket_privacy_and_sync():
    rm = client.post(
        "/api/v1/rooms",
        json={
            "game_id": "perception_arena",
            "player_name": "P1",
            "player_id": "mp_p1",
            "settings": {"mode": "duel", "num_rounds": 2, "difficulty": "easy", "games": ["split", "angle"]},
        },
    ).json()
    code = rm["room_code"]
    client.post(f"/api/v1/rooms/{code}/join", json={"player_name": "P2", "player_id": "mp_p2"})

    with client.websocket_connect(f"/api/v1/ws/{code}/mp_p1") as ws1, client.websocket_connect(
        f"/api/v1/ws/{code}/mp_p2"
    ) as ws2:
        ws1.receive_json()
        ws1.receive_json()
        ws2.receive_json()

        ws1.send_json({"type": "perception.start"})
        st1 = ws1.receive_json()
        st2 = ws2.receive_json()
        assert st1["type"] == "GAME_STARTED"
        assert st2["type"] == "GAME_STARTED"

        rnd = st1["room"]["match_state"]["current_round"]
        # P1 submits -> P2 should see P1 in submitted_player_ids, current_reveal still None
        ws1.send_json(
            {
                "type": "perception.submit_answer",
                "answer": _dummy_valid_answer(rnd["gameId"], rnd),
                "response_time_ms": 1500,
            }
        )
        u1 = ws1.receive_json()
        u2 = ws2.receive_json()
        assert u2["room"]["match_state"]["phase"] == "ROUND_ACTIVE"
        assert u2["room"]["match_state"]["submitted_player_ids"] == ["mp_p1"]
        assert u2["room"]["match_state"]["current_reveal"] is None

        # P2 submits -> round resolves immediately
        ws2.send_json(
            {
                "type": "perception.submit_answer",
                "answer": _dummy_valid_answer(rnd["gameId"], rnd),
                "response_time_ms": 1700,
            }
        )
        r1 = ws1.receive_json()
        ws2.receive_json()
        assert r1["room"]["match_state"]["phase"] == "ROUND_REVEAL"
        assert r1["room"]["match_state"]["current_reveal"] is not None


def test_8_tournaments_and_weekend():
    wk = client.get("/api/v1/perception/weekend?player_id=t_p1")
    assert wk.status_code == 200
    assert "theme" in wk.json()

    t = client.post(
        "/api/v1/perception/tournaments",
        json={"title": "Weekly Cup", "created_by": "t_p1", "difficulty": "medium", "game_ids": ["count", "split"]},
    ).json()
    tid = t["id"]
    reg = client.post(
        f"/api/v1/perception/tournaments/{tid}/register",
        json={"player_id": "t_p1", "player_name": "CupPlayer"},
    )
    assert reg.status_code == 200
    assert reg.json()["participantCount"] == 1


def _dummy_valid_answer(gid: str, rnd: dict) -> dict:
    if gid == "count":
        return {"estimate": 15}
    if gid == "track":
        return {"predictedX": 0.65, "predictedY": 0.56}
    if gid == "angle":
        return {"degrees": 90}
    if gid == "tempo":
        return {"tapIntervalsMs": rnd.get("intervalsMs", [500, 500, 500])}
    if gid == "split":
        return {"position": 0.5}
    if gid == "color_sense":
        if rnd.get("subMode") == "color_memory":
            return {"h": 180, "s": 60, "l": 50}
        return {"selectedIndex": 0}
    if gid == "shape_balance":
        if rnd.get("subMode") == "identify":
            return {"choice": "balanced"}
        avail = rnd.get("availableSlots") or [1]
        return {"slot": avail[0]}
    return {"sequence": rnd.get("playbackSequence", [0, 1, 2])}
