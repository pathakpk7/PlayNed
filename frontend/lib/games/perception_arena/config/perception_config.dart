import 'package:flutter/material.dart';

/// Centralized, configurable branding & palette for Perception Arena.
/// Changing [arenaTitle] updates all headers without altering underlying mechanics.
class PerceptionConfig {
  static const String gameId = 'perception_arena';
  static const String arenaTitle = 'Perception Arena';
  static const String arenaTagline = 'Estimate. Predict. Tune. Outperceive.';
  static const String arenaDescription =
      'Test visual estimation, spatial prediction, geometry, rhythm, proportion, color discrimination, '
      'torque reasoning, and short-term recall across 8 precision arcade challenges.';

  // Premium arcade palette: deep charcoal + warm ivory + restrained gold
  static const Color bgCharcoal = Color(0xFF121210);
  static const Color surfaceDark = Color(0xFF1A1916);
  static const Color surfaceCard = Color(0xFF22201C);
  static const Color borderSubtle = Color(0xFF33302A);
  static const Color warmIvory = Color(0xFFF5F0E6);
  static const Color mutedIvory = Color(0xFFB5AFA2);
  static const Color accentGold = Color(0xFFD5A84B);
  static const Color accentGoldSoft = Color(0xFFE6C87A);
  static const Color emerald = Color(0xFF22C55E);
  static const Color coral = Color(0xFFEF4444);
  static const Color sky = Color(0xFF38BDF8);

  static const List<String> difficultyLevels = ['easy', 'medium', 'hard', 'expert'];

  static String difficultyLabel(String diff) {
    switch (diff.toLowerCase()) {
      case 'easy':
        return 'Beginner';
      case 'medium':
        return 'Intermediate';
      case 'hard':
        return 'Advanced';
      case 'expert':
        return 'Expert';
      default:
        return diff;
    }
  }

  static Color difficultyColor(String diff) {
    switch (diff.toLowerCase()) {
      case 'easy':
        return emerald;
      case 'medium':
        return sky;
      case 'hard':
        return const Color(0xFFF59E0B);
      case 'expert':
        return coral;
      default:
        return accentGold;
    }
  }

  static const List<Map<String, dynamic>> challengeCatalog = [
    {
      'id': 'count',
      'name': 'Count',
      'category': 'Visual Estimation',
      'description': 'Estimate the exact count of target shapes flashed briefly on screen.',
      'tutorial': 'Scan clusters in groups of 5 instead of counting one-by-one. Watch out for hollow decoy outlines on Hard & Expert.',
      'icon': Icons.scatter_plot_rounded,
      'color': Color(0xFFD5A84B),
    },
    {
      'id': 'track',
      'name': 'Track',
      'category': 'Spatial Prediction',
      'description': 'Predict where a moving projectile lands after its path fades away.',
      'tutorial': 'Observe initial launch angle, speed, and wind drift. Anticipate elastic bounces off obstacles on higher difficulties.',
      'icon': Icons.timeline_rounded,
      'color': Color(0xFF38BDF8),
    },
    {
      'id': 'angle',
      'name': 'Angle',
      'category': 'Geometric Perception',
      'description': 'Estimate displayed angles or rotate a ray to construct a target degree.',
      'tutorial': 'Anchor mentally around 45°, 90°, 180°, and 270° landmarks, even when the baseline is rotated.',
      'icon': Icons.architecture_rounded,
      'color': Color(0xFFA855F7),
    },
    {
      'id': 'tempo',
      'name': 'Tempo',
      'category': 'Auditory Perception',
      'description': 'Hear or watch a reference beat pattern and tap it back accurately.',
      'tutorial': 'Subdivide pauses in your head. If sound is muted, follow the pulsing visual beat indicator.',
      'icon': Icons.graphic_eq_rounded,
      'color': Color(0xFF22C55E),
    },
    {
      'id': 'split',
      'name': 'Split',
      'category': 'Proportional Estimation',
      'description': 'Place a marker at the requested percentage or fraction along a line.',
      'tutorial': 'Locate the 50% midpoint first, then subdivide halves or quarters from the nearest anchor.',
      'icon': Icons.linear_scale_rounded,
      'color': Color(0xFFF97316),
    },
    {
      'id': 'color_sense',
      'name': 'Color Sense',
      'category': 'Color Perception',
      'description': 'Spot the odd shade, match target swatches, or recall colors from memory.',
      'tutorial': 'Relax your gaze to spot luminance shifts across the grid. Toggle Accessibility Labels anytime for pattern/code aids.',
      'icon': Icons.palette_outlined,
      'color': Color(0xFFEC4899),
    },
    {
      'id': 'shape_balance',
      'name': 'Shape Balance',
      'category': 'Spatial & Visual Reasoning',
      'description': 'Judge beam equilibrium or place a weight to cancel net torque.',
      'tutorial': 'Torque equals Weight × Distance from pivot. Balance Left torque against Right torque so their sum equals zero.',
      'icon': Icons.balance_rounded,
      'color': Color(0xFF14B8A6),
    },
    {
      'id': 'sequence_recall',
      'name': 'Sequence Recall',
      'category': 'Short-Term Memory',
      'description': 'Observe a rising sequence of colors, numbers, directions, or tones and repeat it.',
      'tutorial': 'Chunk sequences into pairs or triplets (e.g. 1-3, 2-4) as speeds increase.',
      'icon': Icons.memory_rounded,
      'color': Color(0xFF818CF8),
    },
  ];

  static Map<String, dynamic> getChallengeMeta(String gameId) {
    return challengeCatalog.firstWhere(
      (c) => c['id'] == gameId,
      orElse: () => challengeCatalog.first,
    );
  }
}
