import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';

class DeepDiveCountdownTimer extends StatelessWidget {
  final int remainingSeconds;
  final int totalSeconds;

  const DeepDiveCountdownTimer({
    super.key,
    required this.remainingSeconds,
    required this.totalSeconds,
  });

  @override
  Widget build(BuildContext context) {
    final safeTotal = totalSeconds > 0 ? totalSeconds : 25;
    final progress = (remainingSeconds / safeTotal).clamp(0.0, 1.0);
    final isUrgent = remainingSeconds <= 5;
    final color = isUrgent ? PlayNedTokens.terracotta : const Color(0xFF0EA5E9);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(
                  Icons.timer_outlined,
                  size: 16,
                  color: isUrgent ? PlayNedTokens.terracotta : PlayNedTokens.textSecondary,
                ),
                const SizedBox(width: 6),
                Text(
                  isUrgent ? 'FINAL SECONDS' : 'TIME REMAINING',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                    color: isUrgent ? PlayNedTokens.terracotta : PlayNedTokens.textSecondary,
                  ),
                ),
              ],
            ),
            Text(
              '${remainingSeconds}s',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: isUrgent ? PlayNedTokens.terracotta : PlayNedTokens.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            backgroundColor: PlayNedTokens.surfaceElevated,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}
