import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';

class DeepDiveScoreCard extends StatelessWidget {
  final int totalScore;
  final int correctAnswers;
  final int incorrectAnswers;
  final String? rarestAnswer;
  final int rarestScore;
  final double averageRarity;

  const DeepDiveScoreCard({
    super.key,
    required this.totalScore,
    required this.correctAnswers,
    required this.incorrectAnswers,
    this.rarestAnswer,
    this.rarestScore = 0,
    this.averageRarity = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(PlayNedTokens.space20),
      decoration: BoxDecoration(
        color: PlayNedTokens.surface,
        borderRadius: BorderRadius.circular(PlayNedTokens.radiusLg),
        border: Border.all(color: PlayNedTokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'TOTAL SCORE',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: PlayNedTokens.textMuted,
                ),
              ),
              Text(
                'Avg Rarity: ${averageRarity.toStringAsFixed(1)}',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF38BDF8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '$totalScore',
            style: GoogleFonts.dmSerifDisplay(
              fontSize: 44,
              color: PlayNedTokens.brandGold,
              height: 1.05,
            ),
          ),
          const SizedBox(height: PlayNedTokens.space16),
          Row(
            children: [
              Expanded(
                child: _StatPill(
                  label: 'Correct',
                  value: '$correctAnswers',
                  color: PlayNedTokens.sageGreen,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatPill(
                  label: 'Missed',
                  value: '$incorrectAnswers',
                  color: PlayNedTokens.terracotta,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: _StatPill(
                  label: 'Rarest Pick',
                  value: rarestAnswer != null ? '$rarestAnswer ($rarestScore)' : '—',
                  color: const Color(0xFF38BDF8),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatPill({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: PlayNedTokens.surfaceElevated,
        borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
        border: Border.all(color: PlayNedTokens.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(fontSize: 11, color: PlayNedTokens.textMuted),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
