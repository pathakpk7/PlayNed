import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../config/perception_config.dart';
import '../models/perception_models.dart';

class ResultBreakdownCard extends StatelessWidget {
  final PerceptionRoundResult result;
  final bool isNewPersonalBest;
  final int previousBestScore;
  final int xpAwarded;
  final List<Map<String, dynamic>> unlockedAchievements;
  final bool hasNextRound;
  final VoidCallback? onNext;
  final VoidCallback? onReplay;
  final VoidCallback? onFinish;

  const ResultBreakdownCard({
    super.key,
    required this.result,
    required this.isNewPersonalBest,
    required this.previousBestScore,
    required this.xpAwarded,
    required this.unlockedAchievements,
    required this.hasNextRound,
    this.onNext,
    this.onReplay,
    this.onFinish,
  });

  @override
  Widget build(BuildContext context) {
    final meta = PerceptionConfig.getChallengeMeta(result.gameId);
    final good = result.accuracy >= 70.0;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: PerceptionConfig.surfaceDark,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: good ? PerceptionConfig.emerald.withOpacity(0.6) : PerceptionConfig.accentGold.withOpacity(0.5),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(meta['icon'] as IconData, color: meta['color'] as Color, size: 22),
                  const SizedBox(width: 8),
                  Text(
                    '${meta['name']} Result',
                    style: GoogleFonts.fredoka(fontSize: 20, color: PerceptionConfig.warmIvory),
                  ),
                ],
              ),
              if (isNewPersonalBest)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: PerceptionConfig.accentGold.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: PerceptionConfig.accentGold),
                  ),
                  child: Text(
                    'NEW RECORD',
                    style: GoogleFonts.inter(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: PerceptionConfig.accentGold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _metricBox('Score', '${result.rawScore}/${result.maxScore}', PerceptionConfig.accentGold),
              const SizedBox(width: 10),
              _metricBox('Accuracy', '${result.accuracy.toStringAsFixed(1)}%',
                  good ? PerceptionConfig.emerald : PerceptionConfig.sky),
              const SizedBox(width: 10),
              _metricBox('Time', '${(result.responseTimeMs / 1000).toStringAsFixed(2)}s', PerceptionConfig.warmIvory),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: PerceptionConfig.bgCharcoal,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: PerceptionConfig.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.explanation,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13.5,
                    color: PerceptionConfig.warmIvory,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Difficulty: ${PerceptionConfig.difficultyLabel(result.difficulty)} • '
                  'Previous Best: $previousBestScore • +$xpAwarded XP',
                  style: GoogleFonts.inter(fontSize: 11.5, color: PerceptionConfig.mutedIvory),
                ),
              ],
            ),
          ),
          if (unlockedAchievements.isNotEmpty) ...[
            const SizedBox(height: 12),
            ...unlockedAchievements.map((a) => Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: PerceptionConfig.accentGold.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: PerceptionConfig.accentGold.withOpacity(0.6)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.emoji_events_rounded, color: PerceptionConfig.accentGold, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Achievement Unlocked: ${a['name']} (+${a['xpReward']} XP)',
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: PerceptionConfig.warmIvory,
                          ),
                        ),
                      ),
                    ],
                  ),
                )),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.end,
            children: [
              if (onReplay != null)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: PerceptionConfig.warmIvory,
                    side: const BorderSide(color: PerceptionConfig.borderSubtle),
                  ),
                  onPressed: onReplay,
                  icon: const Icon(Icons.replay_rounded, size: 17),
                  label: const Text('Replay'),
                ),
              if (onFinish != null)
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: PerceptionConfig.mutedIvory,
                    side: const BorderSide(color: PerceptionConfig.borderSubtle),
                  ),
                  onPressed: onFinish,
                  child: const Text('Bank & Finish'),
                ),
              if (hasNextRound && onNext != null)
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PerceptionConfig.accentGold,
                    foregroundColor: PerceptionConfig.bgCharcoal,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  ),
                  onPressed: onNext,
                  icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                  label: Text('NEXT CHALLENGE', style: GoogleFonts.fredoka(fontWeight: FontWeight.w600)),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metricBox(String label, String val, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: PerceptionConfig.surfaceCard,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: PerceptionConfig.borderSubtle),
        ),
        child: Column(
          children: [
            Text(label, style: GoogleFonts.inter(fontSize: 11, color: PerceptionConfig.mutedIvory)),
            const SizedBox(height: 3),
            Text(val, style: GoogleFonts.fredoka(fontSize: 18, color: color)),
          ],
        ),
      ),
    );
  }
}
