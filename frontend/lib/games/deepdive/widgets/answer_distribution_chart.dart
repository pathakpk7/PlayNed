import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';
import '../models/rarity_result.dart';

class AnswerDistributionChart extends StatelessWidget {
  final List<RarityDistributionItem> distribution;
  final String title;

  const AnswerDistributionChart({
    super.key,
    required this.distribution,
    this.title = 'Answer Distribution',
  });

  @override
  Widget build(BuildContext context) {
    if (distribution.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(PlayNedTokens.space16),
        decoration: BoxDecoration(
          color: PlayNedTokens.surfaceElevated,
          borderRadius: BorderRadius.circular(PlayNedTokens.radiusMd),
          border: Border.all(color: PlayNedTokens.borderSubtle),
        ),
        child: Text(
          'No valid answers were submitted for this question yet.',
          style: PlayNedTokens.bodyMuted,
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(PlayNedTokens.space20),
      decoration: BoxDecoration(
        color: PlayNedTokens.surface,
        borderRadius: BorderRadius.circular(PlayNedTokens.radiusMd),
        border: Border.all(color: PlayNedTokens.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: PlayNedTokens.textPrimary,
            ),
          ),
          const SizedBox(height: 14),
          ...distribution.take(10).map((item) {
            final barColor = item.isPlayerChoice
                ? const Color(0xFF0EA5E9)
                : PlayNedTokens.brandGold.withOpacity(0.7);
            final fraction = (item.percentage / 100.0).clamp(0.03, 1.0);

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                item.canonicalAnswer,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 13.5,
                                  fontWeight: item.isPlayerChoice ? FontWeight.w700 : FontWeight.w600,
                                  color: item.isPlayerChoice
                                      ? const Color(0xFF38BDF8)
                                      : PlayNedTokens.textPrimary,
                                ),
                              ),
                            ),
                            if (item.isPlayerChoice) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0EA5E9).withOpacity(0.18),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  'YOU',
                                  style: GoogleFonts.inter(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF38BDF8),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      Text(
                        '${item.count} (${item.percentage.toStringAsFixed(0)}%) • ${item.rarityScore} pts',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: PlayNedTokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: fraction,
                      minHeight: 7,
                      backgroundColor: PlayNedTokens.surfaceElevated,
                      valueColor: AlwaysStoppedAnimation<Color>(barColor),
                    ),
                  ),
                  if (item.players.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      item.players.join(', '),
                      style: GoogleFonts.inter(fontSize: 11, color: PlayNedTokens.textMuted),
                    ),
                  ],
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
