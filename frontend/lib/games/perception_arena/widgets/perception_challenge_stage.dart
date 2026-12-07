import 'package:flutter/material.dart';
import 'challenges/angle_challenge_widget.dart';
import 'challenges/color_sense_widget.dart';
import 'challenges/count_challenge_widget.dart';
import 'challenges/sequence_recall_widget.dart';
import 'challenges/shape_balance_widget.dart';
import 'challenges/split_challenge_widget.dart';
import 'challenges/tempo_challenge_widget.dart';
import 'challenges/track_challenge_widget.dart';

/// Shared interactive stage routing any Perception Arena roundSpec to its dedicated widget.
class PerceptionChallengeStage extends StatelessWidget {
  final Map<String, dynamic> roundSpec;
  final bool disabled;
  final Map<String, dynamic>? revealDetails;
  final void Function(Map<String, dynamic> answer, int responseTimeMs) onSubmit;

  const PerceptionChallengeStage({
    super.key,
    required this.roundSpec,
    required this.onSubmit,
    this.disabled = false,
    this.revealDetails,
  });

  @override
  Widget build(BuildContext context) {
    final gameId = roundSpec['gameId']?.toString() ?? 'count';
    final key = ValueKey('${gameId}_${roundSpec['roundIndex']}_${roundSpec['subMode'] ?? ''}');

    switch (gameId) {
      case 'count':
        return CountChallengeWidget(key: key, roundSpec: roundSpec, disabled: disabled, onSubmit: onSubmit);
      case 'track':
        return TrackChallengeWidget(
          key: key,
          roundSpec: roundSpec,
          disabled: disabled,
          revealDetails: revealDetails,
          onSubmit: onSubmit,
        );
      case 'angle':
        return AngleChallengeWidget(key: key, roundSpec: roundSpec, disabled: disabled, onSubmit: onSubmit);
      case 'tempo':
        return TempoChallengeWidget(key: key, roundSpec: roundSpec, disabled: disabled, onSubmit: onSubmit);
      case 'split':
        return SplitChallengeWidget(key: key, roundSpec: roundSpec, disabled: disabled, onSubmit: onSubmit);
      case 'color_sense':
        return ColorSenseChallengeWidget(key: key, roundSpec: roundSpec, disabled: disabled, onSubmit: onSubmit);
      case 'shape_balance':
        return ShapeBalanceChallengeWidget(key: key, roundSpec: roundSpec, disabled: disabled, onSubmit: onSubmit);
      case 'sequence_recall':
        return SequenceRecallChallengeWidget(key: key, roundSpec: roundSpec, disabled: disabled, onSubmit: onSubmit);
      default:
        return CountChallengeWidget(key: key, roundSpec: roundSpec, disabled: disabled, onSubmit: onSubmit);
    }
  }
}
