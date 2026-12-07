"""Centralized configuration for Perception Arena.

All branding, scoring weights, difficulty curves, XP progression, and achievements
are configured here so titles and rules can be tuned without altering game mechanics.
"""

from typing import Dict, Any, List

ARENA_CONFIG: Dict[str, Any] = {
    "game_id": "perception_arena",
    "title": "Perception Arena",
    "tagline": "Estimate. Predict. Tune. Outperceive.",
    "description": (
        "An original 8-challenge perception arcade testing visual estimation, spatial prediction, "
        "geometric intuition, auditory rhythm, proportion, color discrimination, balance reasoning, "
        "and short-term recall across solo, daily, survival, ghost, and real-time multiplayer modes."
    ),
    "category": "Perception / Arcade",
    "accent_color_hex": "#D5A84B",
    "bg_color_hex": "#121210",
    "max_score_per_game": 1000,
    "daily_max_score": 8000,
    "accuracy_weight": 0.88,
    "speed_bonus_weight": 0.12,
    "min_accuracy_for_speed_bonus": 40.0,
    "min_valid_response_ms": 120,
    "max_valid_response_ms": 180000,
}

DIFFICULTY_LEVELS: List[str] = ["easy", "medium", "hard", "expert"]

DIFFICULTY_MULTIPLIERS: Dict[str, float] = {
    "easy": 0.85,
    "medium": 0.92,
    "hard": 0.97,
    "expert": 1.00,
}

# Survival HP tuning
SURVIVAL_STARTING_HP = 100
SURVIVAL_MAX_HP = 100

# XP & Level progression
XP_MODE_BONUS: Dict[str, int] = {
    "daily": 40,
    "quick_play": 18,
    "unlimited": 15,
    "skill_training": 12,
    "survival": 22,
    "ghost": 30,
    "duel": 35,
    "party": 30,
    "weekend": 45,
    "tournament": 50,
}


def xp_for_level(level: int) -> int:
    """Cumulative XP threshold to reach `level` (1-indexed)."""
    if level <= 1:
        return 0
    return int(100 * ((level - 1) ** 1.45))


def calculate_level_from_xp(total_xp: int) -> Dict[str, int]:
    """Returns current level, xp into level, and xp needed for next level."""
    xp = max(0, int(total_xp))
    level = 1
    while xp >= xp_for_level(level + 1) and level < 200:
        level += 1
    current_floor = xp_for_level(level)
    next_floor = xp_for_level(level + 1)
    return {
        "level": level,
        "current_xp": xp,
        "level_xp": xp - current_floor,
        "next_level_xp": max(1, next_floor - current_floor),
    }


CHALLENGE_IDS: List[str] = [
    "count",
    "track",
    "angle",
    "tempo",
    "split",
    "color_sense",
    "shape_balance",
    "sequence_recall",
]

SKILL_ATTRIBUTE_LABELS: Dict[str, str] = {
    "count": "Counting",
    "track": "Tracking",
    "angle": "Angle Estimation",
    "tempo": "Rhythm",
    "split": "Proportion",
    "color_sense": "Color Perception",
    "shape_balance": "Spatial Reasoning",
    "sequence_recall": "Memory",
}

ACHIEVEMENTS_CATALOG: List[Dict[str, Any]] = [
    {
        "id": "first_impression",
        "name": "First Impression",
        "description": "Complete your first Perception Arena challenge.",
        "category": "milestone",
        "xp_reward": 50,
        "icon": "spark",
        "rule": {"type": "total_challenges_completed", "threshold": 1},
    },
    {
        "id": "sharp_eyes",
        "name": "Sharp Eyes",
        "description": "Achieve 92%+ accuracy in a Color Sense challenge.",
        "category": "mastery",
        "xp_reward": 100,
        "icon": "eye",
        "rule": {"type": "game_accuracy", "game_id": "color_sense", "threshold": 92.0},
    },
    {
        "id": "perfect_rhythm",
        "name": "Perfect Rhythm",
        "description": "Complete a Tempo challenge with 90%+ rhythm accuracy.",
        "category": "mastery",
        "xp_reward": 100,
        "icon": "music",
        "rule": {"type": "game_accuracy", "game_id": "tempo", "threshold": 90.0},
    },
    {
        "id": "human_calculator",
        "name": "Human Calculator",
        "description": "Achieve 95%+ accuracy in a Split proportional challenge.",
        "category": "mastery",
        "xp_reward": 100,
        "icon": "ruler",
        "rule": {"type": "game_accuracy", "game_id": "split", "threshold": 95.0},
    },
    {
        "id": "memory_master",
        "name": "Memory Master",
        "description": "Complete a Sequence Recall challenge of length 6 or longer with 90%+ accuracy.",
        "category": "mastery",
        "xp_reward": 120,
        "icon": "brain",
        "rule": {"type": "sequence_length", "threshold": 6, "min_accuracy": 90.0},
    },
    {
        "id": "balanced_mind",
        "name": "Balanced Mind",
        "description": "Complete a Shape Balance puzzle on Hard or Expert with 100% accuracy.",
        "category": "mastery",
        "xp_reward": 110,
        "icon": "balance",
        "rule": {"type": "game_accuracy_difficulty", "game_id": "shape_balance", "threshold": 100.0, "difficulties": ["hard", "expert"]},
    },
    {
        "id": "hawk_vision",
        "name": "Hawk Vision",
        "description": "Achieve 94%+ accuracy in Count or Track.",
        "category": "mastery",
        "xp_reward": 100,
        "icon": "target",
        "rule": {"type": "any_game_accuracy", "game_ids": ["count", "track"], "threshold": 94.0},
    },
    {
        "id": "angle_architect",
        "name": "Angle Architect",
        "description": "Achieve 96%+ accuracy in an Angle challenge.",
        "category": "mastery",
        "xp_reward": 100,
        "icon": "compass",
        "rule": {"type": "game_accuracy", "game_id": "angle", "threshold": 96.0},
    },
    {
        "id": "daily_discipline",
        "name": "Daily Discipline",
        "description": "Complete 7 Daily Challenges.",
        "category": "dedication",
        "xp_reward": 200,
        "icon": "calendar",
        "rule": {"type": "daily_completed", "threshold": 7},
    },
    {
        "id": "survivor",
        "name": "Survivor",
        "description": "Reach Level 8 or higher in Survival Mode.",
        "category": "endurance",
        "xp_reward": 180,
        "icon": "shield",
        "rule": {"type": "survival_level", "threshold": 8},
    },
    {
        "id": "challenger",
        "name": "Challenger",
        "description": "Win your first multiplayer or ghost match.",
        "category": "competitive",
        "xp_reward": 120,
        "icon": "trophy",
        "rule": {"type": "multiplayer_wins", "threshold": 1},
    },
    {
        "id": "all_rounder",
        "name": "All-Rounder",
        "description": "Complete at least one round in all eight perception games.",
        "category": "milestone",
        "xp_reward": 250,
        "icon": "crown",
        "rule": {"type": "distinct_games_completed", "threshold": 8},
    },
]

WEEKEND_THEMES: List[Dict[str, Any]] = [
    {
        "id": "precision_triathlon",
        "name": "Precision Triathlon",
        "badge": "Precision Gold",
        "description": "High-stakes precision gauntlet featuring Count, Angle, Split, and Track.",
        "games": ["count", "angle", "split", "track", "angle", "split"],
        "difficulty": "hard",
    },
    {
        "id": "sensory_overload",
        "name": "Sensory Overload",
        "badge": "Sensory Prism",
        "description": "Color discrimination, tempo reproduction, and memory sequences back-to-back.",
        "games": ["color_sense", "tempo", "sequence_recall", "color_sense", "tempo", "sequence_recall"],
        "difficulty": "hard",
    },
    {
        "id": "grand_octathlon",
        "name": "Grand Octathlon",
        "badge": "Octathlon Crown",
        "description": "All eight perception disciplines at Expert precision.",
        "games": list(CHALLENGE_IDS),
        "difficulty": "expert",
    },
]
