import json
import logging
from fastapi import APIRouter, WebSocket, WebSocketDisconnect
from backend.app.database import SessionLocal
from backend.app.platform.websocket_manager import ws_manager
from backend.app.platform.room_manager import room_manager

logger = logging.getLogger(__name__)
router = APIRouter(tags=["Platform Real-Time WebSocket"])

def _persist_match_if_finished(room):
    if not room or room.status != "finished" or not room.match_state:
        return
    if room.game_id == "deepdive":
        try:
            from backend.app.games.deepdive.service import persist_multiplayer_match_results
            db = SessionLocal()
            try:
                persist_multiplayer_match_results(db, room.match_state)
                db.commit()
            finally:
                db.close()
        except Exception as exc:
            logger.warning(f"Failed to persist DeepDive match results: {exc}")
    elif room.game_id == "perception_arena":
        try:
            from backend.app.games.perception_arena.service import persist_multiplayer_match_results
            db = SessionLocal()
            try:
                persist_multiplayer_match_results(db, room.match_state)
                db.commit()
            finally:
                db.close()
        except Exception as exc:
            logger.warning(f"Failed to persist Perception Arena match results: {exc}")

@router.websocket("/ws/{room_code}/{player_id}")
async def websocket_room_endpoint(websocket: WebSocket, room_code: str, player_id: str):
    code = room_code.upper().strip()
    await ws_manager.connect(websocket, code, player_id)

    # Broadcast reconnection / active presence
    room = room_manager.get_room(code)
    if room:
        # Mark player as connected
        for p in room.players:
            if p.player_id == player_id:
                p.is_connected = True
        await ws_manager.broadcast(code, {
            "type": "PLAYER_CONNECTED",
            "player_id": player_id,
            "room": room.model_dump()
        })

    try:
        while True:
            data = await websocket.receive_text()
            try:
                msg = json.loads(data)
                msg_type = (msg.get("type") or msg.get("action", "")).upper()

                if msg_type == "MOVE":
                    move_payload = msg.get("move", {})
                    updated_room = room_manager.submit_move(code, player_id, move_payload)
                    _persist_match_if_finished(updated_room)
                    await ws_manager.broadcast(code, {
                        "type": "STATE_UPDATED",
                        "player_id": player_id,
                        "move": move_payload,
                        "room": updated_room.model_dump()
                    })

                elif msg_type in ("DEEPDIVE.SUBMIT_ANSWER", "DEEPDIVE.NEXT_QUESTION", "DEEPDIVE.RESOLVE_TIMEOUT"):
                    action_name = msg_type.split(".", 1)[1].lower()
                    move_payload = {"action": action_name}
                    if "answer" in msg:
                        move_payload["answer"] = msg.get("answer", "")
                    if "timed_out" in msg:
                        move_payload["timed_out"] = bool(msg.get("timed_out", False))
                    updated_room = room_manager.submit_move(code, player_id, move_payload)
                    _persist_match_if_finished(updated_room)
                    await ws_manager.broadcast(code, {
                        "type": "STATE_UPDATED",
                        "player_id": player_id,
                        "move": move_payload,
                        "room": updated_room.model_dump()
                    })

                elif msg_type in ("PERCEPTION.SUBMIT_ANSWER", "PERCEPTION.NEXT_ROUND", "PERCEPTION.RESOLVE_TIMEOUT"):
                    action_name = msg_type.split(".", 1)[1].lower()
                    move_payload = {"action": action_name}
                    if "answer" in msg:
                        move_payload["answer"] = msg.get("answer") or {}
                    if "response_time_ms" in msg:
                        move_payload["response_time_ms"] = msg.get("response_time_ms")
                    updated_room = room_manager.submit_move(code, player_id, move_payload)
                    _persist_match_if_finished(updated_room)
                    await ws_manager.broadcast(code, {
                        "type": "STATE_UPDATED",
                        "player_id": player_id,
                        "move": move_payload,
                        "room": updated_room.model_dump()
                    })

                elif msg_type in ("READY", "DEEPDIVE.READY", "PERCEPTION.READY"):
                    is_ready = bool(msg.get("is_ready", True))
                    updated_room = room_manager.set_player_ready(code, player_id, is_ready)
                    await ws_manager.broadcast(code, {
                        "type": "PLAYER_READY",
                        "player_id": player_id,
                        "is_ready": is_ready,
                        "room": updated_room.model_dump()
                    })

                elif msg_type in ("START", "REMATCH", "DEEPDIVE.START", "PERCEPTION.START"):
                    curr_room = room_manager.get_room(code)
                    starter_pid = curr_room.host_player_id if curr_room else player_id
                    updated_room = room_manager.start_match(code, starter_pid)
                    await ws_manager.broadcast(code, {
                        "type": "GAME_STARTED",
                        "room": updated_room.model_dump()
                    })

                elif msg_type in ("DEEPDIVE.UPDATE_SETTINGS", "PERCEPTION.UPDATE_SETTINGS"):
                    curr_room = room_manager.get_room(code)
                    if not curr_room:
                        raise ValueError("Room not found.")
                    if curr_room.host_player_id != player_id:
                        raise ValueError("Only the room host can update settings.")
                    if curr_room.status != "waiting":
                        raise ValueError("Cannot update settings during an active match.")
                    curr_room.settings = {**curr_room.settings, **(msg.get("settings") or {})}
                    await ws_manager.broadcast(code, {
                        "type": "ROOM_UPDATED",
                        "room": curr_room.model_dump()
                    })

                elif msg_type in ("DEEPDIVE.LEAVE", "PERCEPTION.LEAVE"):
                    updated_room = room_manager.leave_room(code, player_id)
                    if updated_room:
                        await ws_manager.broadcast(code, {
                            "type": "PLAYER_LEFT",
                            "player_id": player_id,
                            "room": updated_room.model_dump()
                        })

                elif msg_type == "PING":
                    await websocket.send_json({"type": "PONG"})

            except ValueError as e:
                await websocket.send_json({
                    "type": "ERROR",
                    "message": str(e)
                })
            except Exception as e:
                logger.error(f"Error handling WS message: {e}")
                await websocket.send_json({
                    "type": "ERROR",
                    "message": "Internal server error processing action."
                })

    except WebSocketDisconnect:
        ws_manager.disconnect(websocket, code)
        room = room_manager.get_room(code)
        if room:
            for p in room.players:
                if p.player_id == player_id:
                    p.is_connected = False
            await ws_manager.broadcast(code, {
                "type": "PLAYER_DISCONNECTED",
                "player_id": player_id,
                "room": room.model_dump()
            })
