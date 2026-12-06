import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';

/// Claymorphic + Skeuomorphic PlayNed Emblem & Wordmark
class PlayNedLogo extends StatelessWidget {
  final double size;
  final bool showText;
  final double? fontSize;
  final VoidCallback? onTap;

  const PlayNedLogo({
    super.key,
    this.size = 30,
    this.showText = true,
    this.fontSize,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Widget content = Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: size + 8,
          height: size + 8,
          padding: const EdgeInsets.all(4),
          decoration: PlayNedTokens.clayDecoration(
            color: PlayNedTokens.brandGold,
            accentRim: PlayNedTokens.brandGoldBright,
            radius: 12,
            depth: 4,
          ),
          child: Image.asset(
            'assets/icons/playned_icon.png',
            width: size,
            height: size,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return Center(
                child: Text(
                  "P",
                  style: GoogleFonts.fredoka(
                    fontSize: size * 0.56,
                    fontWeight: FontWeight.w700,
                    color: PlayNedTokens.textInverse,
                  ),
                ),
              );
            },
          ),
        ),
        if (showText) ...[
          const SizedBox(width: 10),
          Text(
            "PlayNed",
            style: GoogleFonts.fredoka(
              fontSize: fontSize ?? (size * 0.62).clamp(18.0, 26.0),
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
              color: PlayNedTokens.textPrimary,
            ),
          ),
        ],
      ],
    );

    if (onTap != null) {
      return MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: onTap,
          child: content,
        ),
      );
    }

    return content;
  }
}
