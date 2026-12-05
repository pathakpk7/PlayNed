import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';

class RarityIndicator extends StatelessWidget {
  final int rarityScore;
  final bool isValid;
  final String raritySource;
  final bool hasSufficientHistoricalData;

  const RarityIndicator({
    super.key,
    required this.rarityScore,
    required this.isValid,
    required this.raritySource,
    this.hasSufficientHistoricalData = true,
  });

  String _tierLabel() {
    if (!isValid) return 'INVALID / NO POINTS';
    if (rarityScore >= 85) return 'ABYSSAL GEM';
    if (rarityScore >= 65) return 'DEEP CUT';
    if (rarityScore >= 40) return 'UNCOMMON PICK';
    if (rarityScore > 0) return 'COMMON PICK';
    return 'UNIVERSAL PICK';
  }

  Color _tierColor() {
    if (!isValid) return PlayNedTokens.terracotta;
    if (rarityScore >= 85) return const Color(0xFF2DD4BF);
    if (rarityScore >= 65) return const Color(0xFF0EA5E9);
    if (rarityScore >= 40) return PlayNedTokens.brandGold;
    return PlayNedTokens.textSecondary;
  }

  @override
  Widget build(BuildContext context) {
    final color = _tierColor();
    final progress = isValid ? (rarityScore / 100.0).clamp(0.0, 1.0) : 0.0;

    return Container(
      padding: const EdgeInsets.all(PlayNedTokens.space20),
      decoration: BoxDecoration(
        color: PlayNedTokens.surfaceElevated,
        borderRadius: BorderRadius.circular(PlayNedTokens.radiusMd),
        border: Border.all(color: color.withOpacity(0.45), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _tierLabel(),
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    raritySource == 'live_group'
                        ? 'Live Group Rarity'
                        : (hasSufficientHistoricalData
                            ? 'Historical Player Rarity'
                            : 'Early Baseline (Limited Data)'),
                    style: PlayNedTokens.bodyMuted.copyWith(fontSize: 12),
                  ),
                ],
              ),
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: '+$rarityScore',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        color: color,
                      ),
                    ),
                    TextSpan(
                      text: ' / 100',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: PlayNedTokens.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: PlayNedTokens.background,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          if (raritySource == 'baseline_limited_data') ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.info_outline, size: 14, color: PlayNedTokens.brandGold),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'This question is still gathering player submissions; a temporary baseline score was applied.',
                    style: GoogleFonts.inter(fontSize: 11.5, color: PlayNedTokens.textSecondary),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
