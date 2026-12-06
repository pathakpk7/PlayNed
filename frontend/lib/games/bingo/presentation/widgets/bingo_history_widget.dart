import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';

class BingoHistoryWidget extends StatelessWidget {
  final List<int> drawnNumbers;
  final int? latestNumber;
  final Color accentColor;

  const BingoHistoryWidget({
    super.key,
    required this.drawnNumbers,
    this.latestNumber,
    this.accentColor = PlayNedTokens.brandGold,
  });

  @override
  Widget build(BuildContext context) {
    final drawnSet = drawnNumbers.toSet();

    return Container(
      constraints: const BoxConstraints(maxWidth: 440),
      padding: const EdgeInsets.all(PlayNedTokens.space14),
      decoration: BoxDecoration(
        color: PlayNedTokens.surface,
        borderRadius: BorderRadius.circular(PlayNedTokens.radiusLg),
        border: Border.all(color: PlayNedTokens.borderBright, width: 2),
        boxShadow: const [
          BoxShadow(
            color: PlayNedTokens.cartoonOutline,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'CALLED NUMBERS (1–25)',
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.fredoka(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: PlayNedTokens.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                decoration: BoxDecoration(
                  color: PlayNedTokens.surfaceElevated,
                  borderRadius: BorderRadius.circular(PlayNedTokens.radiusPill),
                  border: Border.all(color: accentColor.withOpacity(0.4)),
                ),
                child: Text(
                  '${drawnNumbers.length}/25 CALLED',
                  style: GoogleFonts.fredoka(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: accentColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // 5x5 Master Reference Board for Numbers 1..25
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 5,
              crossAxisSpacing: 6,
              mainAxisSpacing: 6,
              childAspectRatio: 1.35,
            ),
            itemCount: 25,
            itemBuilder: (context, idx) {
              final numVal = idx + 1;
              final isCalled = drawnSet.contains(numVal);
              final isLatest = latestNumber == numVal;

              return AnimatedContainer(
                duration: PlayNedTokens.animMicro,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isLatest
                      ? accentColor
                      : (isCalled
                          ? accentColor.withOpacity(0.24)
                          : PlayNedTokens.surfaceElevated),
                  borderRadius: BorderRadius.circular(PlayNedTokens.radiusXs),
                  border: Border.all(
                    color: isLatest
                        ? PlayNedTokens.cartoonOutline
                        : (isCalled ? accentColor : PlayNedTokens.border),
                    width: isLatest ? 2.0 : 1.4,
                  ),
                ),
                child: Text(
                  '$numVal',
                  style: GoogleFonts.fredoka(
                    fontSize: 13,
                    fontWeight: isCalled ? FontWeight.w700 : FontWeight.w600,
                    decoration: isCalled && !isLatest ? TextDecoration.lineThrough : null,
                    decorationThickness: 2.2,
                    color: isLatest
                        ? PlayNedTokens.textInverse
                        : (isCalled
                            ? PlayNedTokens.textPrimary
                            : PlayNedTokens.textMuted),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
