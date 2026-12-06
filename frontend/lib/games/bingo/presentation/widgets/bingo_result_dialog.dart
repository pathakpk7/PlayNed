import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/playned_components.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';

class BingoResultDialog extends StatelessWidget {
  final String winnerName;
  final bool isWinnerLocalPlayer;
  final bool isTie;
  final String? patternName;
  final int numbersDrawn;
  final Duration matchDuration;
  final VoidCallback onRematch;
  final VoidCallback onBackToGames;
  final Color accentColor;

  const BingoResultDialog({
    super.key,
    required this.winnerName,
    this.isWinnerLocalPlayer = true,
    this.isTie = false,
    this.patternName,
    required this.numbersDrawn,
    required this.matchDuration,
    required this.onRematch,
    required this.onBackToGames,
    this.accentColor = PlayNedTokens.brandGold,
  });

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: PlayNedTokens.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(PlayNedTokens.radiusXl),
        side: BorderSide(color: accentColor, width: 2.4),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(PlayNedTokens.space24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Celebration Icon
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  color: accentColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: PlayNedTokens.cartoonOutline, width: 2.5),
                  boxShadow: [
                    BoxShadow(
                      color: PlayNedTokens.shadowLip(accentColor, 0.55),
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(
                  isTie ? Icons.handshake_rounded : Icons.emoji_events_rounded,
                  size: 38,
                  color: PlayNedTokens.textInverse,
                ),
              ),
              const SizedBox(height: PlayNedTokens.space16),

              // Title: BINGO!
              Text(
                'BINGO!',
                style: GoogleFonts.fredoka(
                  fontSize: 36,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                  color: accentColor,
                ),
              ),
              const SizedBox(height: 4),

              // Subtitle Winner statement
              Text(
                isTie ? 'Simultaneous Bingo! Match Tied!' : '$winnerName Shouts Bingo & Wins!',
                style: GoogleFonts.nunito(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: PlayNedTokens.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: PlayNedTokens.space20),

              // Match Statistics Summary Box
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(PlayNedTokens.space16),
                decoration: BoxDecoration(
                  color: PlayNedTokens.surfaceElevated,
                  borderRadius: BorderRadius.circular(PlayNedTokens.radiusMd),
                  border: Border.all(color: PlayNedTokens.borderBright, width: 1.8),
                ),
                child: Column(
                  children: [
                    _buildStatRow('WINNING LINE', patternName ?? '5 in a Row'),
                    const Divider(color: PlayNedTokens.border, height: 16),
                    _buildStatRow('NUMBERS CALLED', '$numbersDrawn / 25'),
                    const Divider(color: PlayNedTokens.border, height: 16),
                    _buildStatRow('MATCH TIME', _formatDuration(matchDuration)),
                  ],
                ),
              ),
              const SizedBox(height: PlayNedTokens.space24),

              // Action Buttons: Rematch & Back to Games
              Row(
                children: [
                  Expanded(
                    child: PlayNedButton(
                      label: 'BACK TO HUB',
                      variant: PlayNedButtonVariant.secondary,
                      onPressed: onBackToGames,
                    ),
                  ),
                  const SizedBox(width: PlayNedTokens.space12),
                  Expanded(
                    child: PlayNedButton(
                      label: 'REMATCH',
                      icon: Icons.replay_rounded,
                      variant: PlayNedButtonVariant.primary,
                      customAccent: accentColor,
                      onPressed: onRematch,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    )
        .animate()
        .scale(begin: const Offset(0.92, 0.92), end: const Offset(1, 1), duration: 220.ms, curve: Curves.easeOutBack)
        .fadeIn(duration: 180.ms);
  }

  Widget _buildStatRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.nunito(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: PlayNedTokens.textSecondary,
          ),
        ),
        Text(
          value,
          style: GoogleFonts.fredoka(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: PlayNedTokens.textPrimary,
          ),
        ),
      ],
    );
  }
}
