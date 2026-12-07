"""Registry of modular Perception Arena challenges."""

from typing import Dict, List, Optional

from backend.app.games.perception_arena.challenges.angle import AngleChallenge
from backend.app.games.perception_arena.challenges.base import BasePerceptionChallenge
from backend.app.games.perception_arena.challenges.color_sense import ColorSenseChallenge
from backend.app.games.perception_arena.challenges.count import CountChallenge
from backend.app.games.perception_arena.challenges.sequence_recall import SequenceRecallChallenge
from backend.app.games.perception_arena.challenges.shape_balance import ShapeBalanceChallenge
from backend.app.games.perception_arena.challenges.split import SplitChallenge
from backend.app.games.perception_arena.challenges.tempo import TempoChallenge
from backend.app.games.perception_arena.challenges.track import TrackChallenge

CHALLENGE_REGISTRY: Dict[str, BasePerceptionChallenge] = {
    "count": CountChallenge(),
    "track": TrackChallenge(),
    "angle": AngleChallenge(),
    "tempo": TempoChallenge(),
    "split": SplitChallenge(),
    "color_sense": ColorSenseChallenge(),
    "shape_balance": ShapeBalanceChallenge(),
    "sequence_recall": SequenceRecallChallenge(),
}


def get_challenge(game_id: str) -> Optional[BasePerceptionChallenge]:
    return CHALLENGE_REGISTRY.get(game_id.lower().strip())


def list_challenges() -> List[BasePerceptionChallenge]:
    return list(CHALLENGE_REGISTRY.values())
