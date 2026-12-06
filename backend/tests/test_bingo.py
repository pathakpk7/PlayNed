from fastapi.testclient import TestClient
from backend.app.main import app
from backend.app.platform.registry import game_registry
from backend.app.games.bingo.engine import BingoEngine

client = TestClient(app)


def test_bingo_metadata_registered():
    meta = game_registry.get_game_metadata("bingo")
    assert meta is not None
    assert meta.id == "bingo"
    assert meta.name == "Bingo"
    assert meta.min_players == 1
    assert meta.max_players == 2
    assert meta.supports_local is True
    assert meta.supports_online is True
    assert meta.supports_ai is True

    engine = game_registry.get_game_engine("bingo")
    assert engine is not None
    assert isinstance(engine, BingoEngine)


def test_bingo_1_to_25_card_generation_no_repeats():
    engine = BingoEngine()
    card = engine.generate_card()
    cells = card["cells"]
    marked = card["marked"]

    assert len(cells) == 25
    assert len(marked) == 25
    # No FREE space: all cells start unmarked and every 1..25 appears once
    assert all(m is False for m in marked)
    assert set(cells) == set(range(1, 26))
    assert engine.is_valid_1_to_25_card(cells) is True

    # Reject duplicates or out-of-range cards
    dup_cells = list(range(1, 25)) + [1]
    assert engine.is_valid_1_to_25_card(dup_cells) is False
    bad_range = list(range(2, 27))
    assert engine.is_valid_1_to_25_card(bad_range) is False


def test_bingo_initial_state_1_to_25():
    engine = BingoEngine()
    state = engine.create_initial_state(
        player_ids=["p1", "p2"],
        player_names={"p1": "Alice", "p2": "Bob"},
        options={"pattern": "CLASSIC"},
    )

    assert state["game_id"] == "bingo"
    assert state["pattern"] == "CLASSIC"
    assert state["status"] == "in_progress"
    assert len(state["cards"]) == 2
    assert state["draw_pool"] == list(range(1, 26))
    assert state["drawn_numbers"] == []
    assert state["current_number"] is None
    assert state["current_turn_player_id"] == "p1"
    assert state["total_numbers_to_draw"] == 25

    c1 = state["cards"]["p1"]["cells"]
    c2 = state["cards"]["p2"]["cells"]
    assert set(c1) == set(range(1, 26))
    assert set(c2) == set(range(1, 26))


def test_turn_based_call_and_cross_off_both_boards():
    engine = BingoEngine()
    state = engine.create_initial_state(
        player_ids=["p1", "p2"],
        player_names={"p1": "Alice", "p2": "Bob"},
        options={"pattern": "CLASSIC"},
    )

    # Bob cannot call on Alice's turn
    valid, _ = engine.validate_move(state, "p2", {"action": "call_number", "number": 7})
    assert valid is False

    # Alice calls 7
    valid, err = engine.validate_move(state, "p1", {"action": "call_number", "number": 7})
    assert valid is True and err is None
    state = engine.apply_move(state, "p1", {"action": "call_number", "number": 7})

    assert state["current_number"] == 7
    assert state["drawn_numbers"] == [7]
    assert 7 not in state["draw_pool"]
    assert state["current_turn_player_id"] == "p2"

    # Both Alice and Bob cross off 7 on their own 5x5 grids
    for pid in ["p1", "p2"]:
        idx = state["cards"][pid]["cells"].index(7)
        assert state["cards"][pid]["marked"][idx] is True

    # Cannot call 7 again
    valid_dup, _ = engine.validate_move(state, "p2", {"action": "call_number", "number": 7})
    assert valid_dup is False


def test_classic_win_patterns():
    engine = BingoEngine()

    # 1. Row win
    card = {"cells": list(range(1, 26)), "marked": [False] * 25}
    for i in range(5):
        card["marked"][i] = True
    res = engine.check_winner(card, "CLASSIC")
    assert res["winner"] is True
    assert res["pattern"] == "ROW_1"
    assert res["winning_cells"] == [0, 1, 2, 3, 4]

    # 2. Column win
    card2 = {"cells": list(range(1, 26)), "marked": [False] * 25}
    for r in range(5):
        card2["marked"][r * 5 + 1] = True
    res2 = engine.check_winner(card2, "CLASSIC")
    assert res2["winner"] is True
    assert res2["pattern"] == "COLUMN_2"
    assert res2["winning_cells"] == [1, 6, 11, 16, 21]

    # 3. Main Diagonal win
    card3 = {"cells": list(range(1, 26)), "marked": [False] * 25}
    for i in [0, 6, 12, 18, 24]:
        card3["marked"][i] = True
    res3 = engine.check_winner(card3, "CLASSIC")
    assert res3["winner"] is True
    assert res3["pattern"] == "DIAGONAL_MAIN"

    # 4. Anti Diagonal win
    card4 = {"cells": list(range(1, 26)), "marked": [False] * 25}
    for i in [4, 8, 12, 16, 20]:
        card4["marked"][i] = True
    res4 = engine.check_winner(card4, "CLASSIC")
    assert res4["winner"] is True
    assert res4["pattern"] == "DIAGONAL_ANTI"

    # Incomplete line should not win
    card_inc = {"cells": list(range(1, 26)), "marked": [False] * 25}
    for i in [0, 1, 2, 3]:
        card_inc["marked"][i] = True
    assert engine.check_winner(card_inc, "CLASSIC")["winner"] is False


def test_four_corners_x_and_blackout_patterns():
    engine = BingoEngine()
    card = {"cells": list(range(1, 26)), "marked": [False] * 25}
    for c in [0, 4, 20, 24]:
        card["marked"][c] = True
    assert engine.check_winner(card, "FOUR_CORNERS")["winner"] is True

    card_x = {"cells": list(range(1, 26)), "marked": [False] * 25}
    for c in [0, 6, 12, 18, 24, 4, 8, 16, 20]:
        card_x["marked"][c] = True
    assert engine.check_winner(card_x, "X")["winner"] is True

    card_b = {"cells": list(range(1, 26)), "marked": [True] * 25}
    assert engine.check_winner(card_b, "BLACKOUT")["winner"] is True


def test_bingo_room_api_lifecycle_and_shout_bingo():
    # 1. Create room
    res = client.post(
        "/api/v1/rooms",
        json={
            "game_id": "bingo",
            "player_name": "HostPlayer",
            "player_id": "host_bingo",
            "max_players": 2,
            "settings": {"pattern": "CLASSIC"},
        },
    )
    assert res.status_code == 200
    code = res.json()["room_code"]

    # 2. Guest joins and readies
    assert client.post(f"/api/v1/rooms/{code}/join", json={"player_name": "GuestPlayer", "player_id": "guest_bingo"}).status_code == 200
    assert client.post(f"/api/v1/rooms/{code}/ready", json={"player_id": "guest_bingo", "is_ready": True}).status_code == 200

    # 3. Host starts match
    res = client.post(f"/api/v1/rooms/{code}/start", json={"player_id": "host_bingo"})
    assert res.status_code == 200
    room = res.json()
    assert room["status"] == "in_progress"
    assert room["match_state"]["total_numbers_to_draw"] == 25

    # 4. Set deterministic sequential 1..25 grid for host before first call
    ordered = list(range(1, 26))
    res = client.post(
        f"/api/v1/rooms/{code}/move",
        json={"player_id": "host_bingo", "move": {"action": "set_card", "cells": ordered}},
    )
    assert res.status_code == 200

    # 5. Alternate turns calling 1, 6, 2, 7, 3, 8, 4, 9, 5 so host completes top row (1..5)
    turns = [
        ("host_bingo", 1),
        ("guest_bingo", 6),
        ("host_bingo", 2),
        ("guest_bingo", 7),
        ("host_bingo", 3),
        ("guest_bingo", 8),
        ("host_bingo", 4),
        ("guest_bingo", 9),
        ("host_bingo", 5),
    ]
    for pid, num in turns:
        res = client.post(
            f"/api/v1/rooms/{code}/move",
            json={"player_id": pid, "move": {"action": "call_number", "number": num}},
        )
        assert res.status_code == 200

    state = res.json()["match_state"]
    assert "host_bingo" in state["eligible_bingo_players"]

    # 6. Host shouts Bingo!
    res = client.post(
        f"/api/v1/rooms/{code}/move",
        json={"player_id": "host_bingo", "move": {"action": "call_bingo"}},
    )
    assert res.status_code == 200
    final_state = res.json()["match_state"]
    assert final_state["status"] == "finished"
    assert final_state["winner_id"] == "host_bingo"
