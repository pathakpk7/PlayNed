import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';
import '../../models/bingo_models.dart';
import '../../services/bingo_engine.dart';

class BingoCardWidget extends StatelessWidget {
  final BingoCard card;
  final String playerTitle;
  final bool isLocalPlayer;
  final bool isInteractive;
  final ValueChanged<int>? onNumberTap;
  final Color accentColor;
  final List<int> winningCells;
  final int? lastCalledNumber;

  const BingoCardWidget({
    super.key,
    required this.card,
    required this.playerTitle,
    this.isLocalPlayer = true,
    this.isInteractive = false,
    this.onNumberTap,
    this.accentColor = PlayNedTokens.brandGold,
    this.winningCells = const [],
    this.lastCalledNumber,
  });

  @override
  Widget build(BuildContext context) {
    final completedLines = card.completedLinesCount;
    final lineCells = card.completedLineCells;

    return Container(
      constraints: const BoxConstraints(maxWidth: 440),
      decoration: BoxDecoration(
        color: PlayNedTokens.surface,
        borderRadius: BorderRadius.circular(PlayNedTokens.radiusLg),
        border: Border.all(
          color: winningCells.isNotEmpty
              ? accentColor
              : (isInteractive ? accentColor.withOpacity(0.85) : PlayNedTokens.borderBright),
          width: 2.2,
        ),
        boxShadow: [
          BoxShadow(
            color: PlayNedTokens.shadowLip(
              winningCells.isNotEmpty || isInteractive ? accentColor : PlayNedTokens.cartoonOutline,
              0.55,
            ),
            offset: const Offset(0, 5),
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.35),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(PlayNedTokens.space14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Player Card Title & Crossed-Off Counter
          Padding(
            padding: const EdgeInsets.only(bottom: PlayNedTokens.space10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: isInteractive ? PlayNedTokens.sageGreen : accentColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: PlayNedTokens.cartoonOutline, width: 1.5),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      playerTitle.toUpperCase(),
                      style: GoogleFonts.fredoka(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: PlayNedTokens.textPrimary,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: PlayNedTokens.surfaceElevated,
                    borderRadius: BorderRadius.circular(PlayNedTokens.radiusPill),
                    border: Border.all(color: accentColor.withOpacity(0.5), width: 1.5),
                  ),
                  child: Text(
                    '${card.markedCount}/25 CROSSED',
                    style: GoogleFonts.fredoka(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: accentColor,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // B-I-N-G-O Header Row (letters light up per completed line!)
          Row(
            children: List.generate(5, (colIdx) {
              final letter = BingoEngine.columnLetters[colIdx];
              final lit = completedLines > colIdx;
              return Expanded(
                child: AnimatedContainer(
                  duration: PlayNedTokens.animFast,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: lit ? accentColor : accentColor.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
                    border: Border.all(
                      color: lit ? PlayNedTokens.cartoonOutline : accentColor.withOpacity(0.45),
                      width: 1.8,
                    ),
                    boxShadow: lit
                        ? [
                            BoxShadow(
                              color: PlayNedTokens.shadowLip(accentColor, 0.5),
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: Text(
                      letter,
                      style: GoogleFonts.fredoka(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: lit ? PlayNedTokens.textInverse : accentColor,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 8),

          // 5x5 Number Grid (1..25 uniquely arranged, clickable on your turn!)
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 5,
              crossAxisSpacing: 6,
              mainAxisSpacing: 6,
              childAspectRatio: 1.0,
            ),
            itemCount: 25,
            itemBuilder: (context, idx) {
              return _buildCell(context, idx, lineCells);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCell(BuildContext context, int index, Set<int> lineCells) {
    final number = card.getNumber(index);
    final isMarked = card.isMarked(index);
    final isWinningCell = winningCells.contains(index) || lineCells.contains(index);
    final isJustCalled = lastCalledNumber != null && number == lastCalledNumber;
    final canCallThis = isInteractive && !isMarked && onNumberTap != null && number > 0;

    final semanticLabel =
        'Bingo square $number, ${isMarked ? "crossed off" : (canCallThis ? "tap to call" : "open")}';

    Color bgColor;
    Color borderColor;
    Color textColor;

    if (isWinningCell) {
      bgColor = PlayNedTokens.sageGreen.withOpacity(0.32);
      borderColor = PlayNedTokens.sageGreen;
      textColor = PlayNedTokens.textPrimary;
    } else if (isMarked) {
      bgColor = isJustCalled
          ? accentColor.withOpacity(0.35)
          : accentColor.withOpacity(0.22);
      borderColor = accentColor;
      textColor = PlayNedTokens.textPrimary;
    } else {
      bgColor = canCallThis
          ? PlayNedTokens.surfaceHover
          : PlayNedTokens.surfaceElevated;
      borderColor = canCallThis
          ? PlayNedTokens.borderBright
          : PlayNedTokens.border;
      textColor = PlayNedTokens.textPrimary;
    }

    return Semantics(
      label: semanticLabel,
      button: canCallThis,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: canCallThis ? () => onNumberTap!(number) : null,
          borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
          child: AnimatedContainer(
            duration: PlayNedTokens.animFast,
            curve: PlayNedTokens.animCurve,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
              border: Border.all(
                color: borderColor,
                width: isWinningCell || isMarked ? 2.2 : 1.6,
              ),
              boxShadow: [
                BoxShadow(
                  color: isWinningCell
                      ? PlayNedTokens.shadowLip(PlayNedTokens.sageGreen, 0.5)
                      : PlayNedTokens.cartoonOutline.withOpacity(isMarked ? 0.45 : 0.75),
                  offset: Offset(0, isMarked ? 1.5 : 3),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Subtle diagonal paper-and-pencil X strike on crossed cells
                if (isMarked)
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _CrossOffPainter(
                        color: isWinningCell
                            ? PlayNedTokens.sageGreen.withOpacity(0.55)
                            : accentColor.withOpacity(0.42),
                      ),
                    ),
                  ),

                // Corner checkmark
                if (isMarked)
                  Positioned(
                    top: 3,
                    right: 4,
                    child: Icon(
                      Icons.check_circle_rounded,
                      size: 11,
                      color: isWinningCell ? PlayNedTokens.sageGreen : accentColor,
                    ),
                  ),

                Text(
                  '$number',
                  style: GoogleFonts.fredoka(
                    fontSize: 18,
                    fontWeight: isMarked ? FontWeight.w700 : FontWeight.w600,
                    color: isMarked ? textColor.withOpacity(0.95) : textColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CrossOffPainter extends CustomPainter {
  final Color color;

  const _CrossOffPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    const inset = 9.0;
    canvas.drawLine(
      const Offset(inset, inset),
      Offset(size.width - inset, size.height - inset),
      paint,
    );
    canvas.drawLine(
      Offset(size.width - inset, inset),
      Offset(inset, size.height - inset),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _CrossOffPainter oldDelegate) =>
      oldDelegate.color != color;
}
