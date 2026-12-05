import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';
import '../models/question.dart';

class DeepDiveQuestionCard extends StatelessWidget {
  final DeepDiveQuestion question;
  final int? totalScore;

  const DeepDiveQuestionCard({
    super.key,
    required this.question,
    this.totalScore,
  });

  Color _difficultyColor(String diff) {
    switch (diff.toLowerCase()) {
      case 'easy':
        return PlayNedTokens.sageGreen;
      case 'hard':
        return PlayNedTokens.terracotta;
      default:
        return PlayNedTokens.brandGold;
    }
  }

  @override
  Widget build(BuildContext context) {
    final depthMeters = question.questionNumber * 100;
    final totalLabel = question.totalQuestions != null
        ? 'Question ${question.questionNumber} of ${question.totalQuestions}'
        : 'Question ${question.questionNumber} • Endless';
    final diffColor = _difficultyColor(question.difficulty);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(PlayNedTokens.space24),
      decoration: BoxDecoration(
        color: PlayNedTokens.surface,
        borderRadius: BorderRadius.circular(PlayNedTokens.radiusLg),
        border: Border.all(color: const Color(0xFF0EA5E9).withOpacity(0.35), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0EA5E9).withOpacity(0.06),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Depth + Category + Difficulty header
          Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFF0EA5E9).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
                  border: Border.all(color: const Color(0xFF0EA5E9).withOpacity(0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.waves, size: 13, color: Color(0xFF38BDF8)),
                    const SizedBox(width: 6),
                    Text(
                      'DEPTH ${depthMeters}m',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.9,
                        color: const Color(0xFF38BDF8),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: PlayNedTokens.surfaceElevated,
                  borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
                  border: Border.all(color: PlayNedTokens.border),
                ),
                child: Text(
                  question.category.toUpperCase(),
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.7,
                    color: PlayNedTokens.textSecondary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: diffColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
                  border: Border.all(color: diffColor.withOpacity(0.35)),
                ),
                child: Text(
                  question.difficulty.toUpperCase(),
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                    color: diffColor,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: PlayNedTokens.space20),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                totalLabel,
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: PlayNedTokens.textMuted,
                ),
              ),
              if (totalScore != null)
                Text(
                  'Score: $totalScore',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: PlayNedTokens.brandGold,
                  ),
                ),
            ],
          ),

          const SizedBox(height: PlayNedTokens.space12),

          Text(
            question.questionText,
            style: GoogleFonts.dmSerifDisplay(
              fontSize: 27,
              height: 1.25,
              color: PlayNedTokens.textPrimary,
            ),
          ),

          const SizedBox(height: PlayNedTokens.space16),

          Text(
            'Think beyond the obvious answer — valid answers chosen by fewer players earn higher rarity points.',
            style: PlayNedTokens.bodyMuted.copyWith(fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}
