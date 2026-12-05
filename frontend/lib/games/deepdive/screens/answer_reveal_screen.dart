import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/platform_app_bar.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/playned_components.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';
import '../models/rarity_result.dart';
import '../widgets/answer_distribution_chart.dart';
import '../widgets/rarity_indicator.dart';

class DeepDiveAnswerRevealScreen extends StatelessWidget {
  final AnswerRevealData reveal;
  final bool isLastQuestion;
  final bool isEndless;
  final VoidCallback onNext;
  final VoidCallback? onStopEndless;

  const DeepDiveAnswerRevealScreen({
    super.key,
    required this.reveal,
    required this.isLastQuestion,
    this.isEndless = false,
    required this.onNext,
    this.onStopEndless,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = reveal.isValid ? PlayNedTokens.sageGreen : PlayNedTokens.terracotta;

    return Scaffold(
      backgroundColor: PlayNedTokens.background,
      appBar: const PlatformAppBar(title: 'DeepDive • Reveal'),
      body: PlayNedBackgroundPattern(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(PlayNedTokens.space24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Result Summary Banner
                  Container(
                    padding: const EdgeInsets.all(PlayNedTokens.space24),
                    decoration: BoxDecoration(
                      color: PlayNedTokens.surface,
                      borderRadius: BorderRadius.circular(PlayNedTokens.radiusLg),
                      border: Border.all(color: statusColor.withOpacity(0.5), width: 1.3),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  reveal.isValid ? Icons.check_circle_outline : Icons.cancel_outlined,
                                  color: statusColor,
                                  size: 24,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  reveal.isValid ? 'VALID ANSWER' : (reveal.matchMethod == 'timeout' ? 'TIME EXPIRED' : 'INVALID ANSWER'),
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.0,
                                    color: statusColor,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              'Total: ${reveal.totalScore}',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: PlayNedTokens.brandGold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          reveal.questionText,
                          style: GoogleFonts.dmSerifDisplay(fontSize: 22, color: PlayNedTokens.textPrimary),
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 12,
                          runSpacing: 10,
                          children: [
                            _InfoTag(
                              label: 'Your Submission',
                              value: reveal.submittedAnswer.isEmpty ? '— (No answer)' : reveal.submittedAnswer,
                            ),
                            if (reveal.canonicalAnswer != null)
                              _InfoTag(
                                label: 'Canonical Match (${reveal.matchMethod})',
                                value: reveal.canonicalAnswer!,
                                valueColor: const Color(0xFF38BDF8),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: PlayNedTokens.space16),

                  RarityIndicator(
                    rarityScore: reveal.rarityScore,
                    isValid: reveal.isValid,
                    raritySource: reveal.raritySource,
                    hasSufficientHistoricalData: reveal.hasSufficientHistoricalData,
                  ),

                  const SizedBox(height: PlayNedTokens.space16),

                  // Factual Explanation
                  if (reveal.explanation.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(PlayNedTokens.space20),
                      decoration: BoxDecoration(
                        color: PlayNedTokens.surface,
                        borderRadius: BorderRadius.circular(PlayNedTokens.radiusMd),
                        border: Border.all(color: PlayNedTokens.borderSubtle),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.lightbulb_outline, color: PlayNedTokens.brandGold, size: 20),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Fact Check',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: PlayNedTokens.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  reveal.explanation,
                                  style: PlayNedTokens.bodyMuted.copyWith(fontSize: 13.5, height: 1.5),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: PlayNedTokens.space16),

                  AnswerDistributionChart(
                    distribution: reveal.distribution,
                    title: reveal.raritySource == 'live_group'
                        ? 'Room Answer Distribution'
                        : 'Historical Player Distribution (${reveal.totalValidSubmissions} valid)',
                  ),

                  const SizedBox(height: PlayNedTokens.space24),

                  Row(
                    children: [
                      if (onStopEndless != null) ...[
                        Expanded(
                          child: PlayNedButton(
                            label: 'Bank Score & Stop',
                            icon: Icons.flag_outlined,
                            variant: PlayNedButtonVariant.outlined,
                            customAccent: PlayNedTokens.brandGold,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            onPressed: onStopEndless,
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        flex: 2,
                        child: PlayNedButton(
                          label: isLastQuestion
                              ? (reveal.endlessEliminated ? 'Run Ended — View Results' : 'View Final Results')
                              : 'Next Question',
                          icon: isLastQuestion ? Icons.emoji_events_outlined : Icons.arrow_forward_rounded,
                          customAccent: const Color(0xFF0EA5E9),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          onPressed: onNext,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoTag extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoTag({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: PlayNedTokens.surfaceElevated,
        borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
        border: Border.all(color: PlayNedTokens.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: GoogleFonts.inter(fontSize: 11, color: PlayNedTokens.textMuted)),
          const SizedBox(height: 2),
          Text(
            value,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: valueColor ?? PlayNedTokens.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
