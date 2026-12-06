import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/playned_components.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';

class BingoCallerWidget extends StatelessWidget {
  final int? currentNumber;
  final int drawCount;
  final int totalPoolCount;
  final String turnStatusText;
  final bool isLocalTurn;
  final bool canShoutBingo;
  final VoidCallback? onShoutBingo;
  final bool isGameOver;
  final Color accentColor;

  const BingoCallerWidget({
    super.key,
    required this.currentNumber,
    required this.drawCount,
    this.totalPoolCount = 25,
    required this.turnStatusText,
    this.isLocalTurn = true,
    this.canShoutBingo = false,
    this.onShoutBingo,
    this.isGameOver = false,
    this.accentColor = PlayNedTokens.brandGold,
  });

  @override
  Widget build(BuildContext context) {
    final hasNumber = currentNumber != null;

    return Container(
      constraints: const BoxConstraints(maxWidth: 440),
      padding: const EdgeInsets.all(PlayNedTokens.space16),
      decoration: BoxDecoration(
        color: PlayNedTokens.surface,
        borderRadius: BorderRadius.circular(PlayNedTokens.radiusLg),
        border: Border.all(
          color: canShoutBingo
              ? PlayNedTokens.sageGreen
              : (isLocalTurn ? accentColor : PlayNedTokens.borderBright),
          width: 2.2,
        ),
        boxShadow: [
          BoxShadow(
            color: PlayNedTokens.shadowLip(
              canShoutBingo ? PlayNedTokens.sageGreen : accentColor,
              0.55,
            ),
            offset: const Offset(0, 5),
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.32),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header info: LAST NUMBER CALLED & Call Counter
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'LAST NUMBER CALLED',
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.fredoka(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: PlayNedTokens.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: PlayNedTokens.surfaceElevated,
                  borderRadius: BorderRadius.circular(PlayNedTokens.radiusPill),
                  border: Border.all(color: accentColor.withOpacity(0.45), width: 1.5),
                ),
                child: Text(
                  '$drawCount / $totalPoolCount CALLED',
                  style: GoogleFonts.fredoka(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: accentColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: PlayNedTokens.space12),

          // Central Prominent Number Token
          AnimatedContainer(
            duration: PlayNedTokens.animFast,
            curve: PlayNedTokens.animCurve,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: PlayNedTokens.space16, horizontal: PlayNedTokens.space12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: hasNumber
                    ? [
                        accentColor.withOpacity(0.24),
                        PlayNedTokens.surfaceElevated,
                      ]
                    : [
                        PlayNedTokens.surfaceElevated,
                        PlayNedTokens.surfaceElevated,
                      ],
              ),
              borderRadius: BorderRadius.circular(PlayNedTokens.radiusMd),
              border: Border.all(
                color: hasNumber ? accentColor : PlayNedTokens.borderBright,
                width: 2,
              ),
            ),
            child: Column(
              children: [
                if (hasNumber)
                  Container(
                    width: 68,
                    height: 68,
                    alignment: Alignment.center,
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
                    child: Text(
                      '$currentNumber',
                      style: GoogleFonts.fredoka(
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                        color: PlayNedTokens.textInverse,
                        height: 1.0,
                      ),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6.0),
                    child: Text(
                      'TAP ANY OPEN SQUARE TO CALL',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.fredoka(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: PlayNedTokens.brandGold,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                const SizedBox(height: 10),
                Text(
                  turnStatusText,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.nunito(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: PlayNedTokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),

          // Giant "SHOUT BINGO!" button when a player completes 5 in a row!
          if (!isGameOver && canShoutBingo && onShoutBingo != null) ...[
            const SizedBox(height: PlayNedTokens.space14),
            PlayNedButton(
              width: double.infinity,
              label: 'SHOUT BINGO!',
              icon: Icons.campaign_rounded,
              variant: PlayNedButtonVariant.primary,
              customAccent: PlayNedTokens.sageGreen,
              padding: const EdgeInsets.symmetric(vertical: 14),
              onPressed: onShoutBingo,
            ),
          ],
        ],
      ),
    );
  }
}
