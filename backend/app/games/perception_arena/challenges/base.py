"""Base interface for modular Perception Arena challenges."""

from abc import ABC, abstractmethod
from typing import Any, Dict, List

from backend.app.games.perception_arena.config import DIFFICULTY_LEVELS
from backend.app.games.perception_arena.scoring_engine import StandardizedChallengeResult


class BasePerceptionChallenge(ABC):
    """Modular challenge contract. Adding a 9th game only requires implementing this interface."""

    id: str
    name: str
    description: str
    category: str
    skill_key: str
    difficulty_levels: List[str] = list(DIFFICULTY_LEVELS)

    def metadata(self) -> Dict[str, Any]:
        return {
            "id": self.id,
            "name": self.name,
            "description": self.description,
            "category": self.category,
            "skill_key": self.skill_key,
            "difficulty_levels": self.difficulty_levels,
        }

    @abstractmethod
    def generate_round(self, seed: str, difficulty: str, round_index: int = 0) -> Dict[str, Any]:
        """Generates a deterministic round specification containing both public prompt data and hidden truth."""
        pass

    @abstractmethod
    def sanitize_round_for_client(self, round_spec: Dict[str, Any]) -> Dict[str, Any]:
        """Strips private truth fields before sending the round to the client."""
        pass

    @abstractmethod
    def evaluate_answer(
        self,
        round_spec: Dict[str, Any],
        answer_payload: Dict[str, Any],
        response_time_ms: int,
        mode: str = "quick_play",
    ) -> StandardizedChallengeResult:
        """Evaluates player submission server-side and returns StandardizedChallengeResult."""
        pass
