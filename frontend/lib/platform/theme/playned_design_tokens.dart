import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Tactile Claymorphism + Neumorphism + Skeuomorphism Design System for PlayNed.
/// Embeds timing, easing, and sizing tokens aligned with the 19 Disney & UX Laws:
/// - Doherty threshold (<400ms), Fitts's law (>=48px targets), Slow in/out,
/// - Exaggeration overshoot curves, Anticipation, and Solid Drawing lighting.
class PlayNedTokens {
  // --- Core Twilight Indigo Base & Tactile Surface Layers ---
  static const Color background = Color(0xFF101630);
  static const Color surface = Color(0xFF182144);
  static const Color surfaceElevated = Color(0xFF212D58);
  static const Color surfaceRecessed = Color(0xFF0C1024);
  static const Color surfaceHover = Color(0xFF283669);

  // --- Neumorphic Lighting Pair (Top-Left Light + Bottom-Right Deep Shadow) ---
  static const Color neuLight = Color(0xFF2C3A70);
  static const Color neuDark = Color(0xFF070A18);

  // --- Borders & Skeuomorphic Metallic/Gloss Rims ---
  static const Color border = Color(0xFF334482);
  static const Color borderSubtle = Color(0xFF263466);
  static const Color borderBright = Color(0xFF5369B8);
  static const Color cartoonOutline = Color(0xFF060916);
  static const Color glossHighlight = Color(0x3DFFFFFF);

  // --- Typography Palette ---
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFCBD5F5);
  static const Color textMuted = Color(0xFF94A3CB);
  static const Color textInverse = Color(0xFF0B1022);

  // --- Signature Brand Accents ---
  static const Color brandGold = Color(0xFFFFB703);
  static const Color brandGoldBright = Color(0xFFFFD166);
  static const Color brandGoldMuted = Color(0xFFD97706);
  static const Color brandElectric = Color(0xFF38BDF8);
  static const Color terracotta = Color(0xFFFF4D6D);
  static const Color sageGreen = Color(0xFF22C55E);

  // --- Game-Specific Vibrant Accents ---
  static const Color accentHangman = Color(0xFFFFB703);
  static const Color accentDots = Color(0xFF38BDF8);
  static const Color accentQuoridor = Color(0xFFFF4D6D);
  static const Color accentPentago = Color(0xFF22C55E);
  static const Color accentShutTheBox = Color(0xFFFB923C);
  static const Color accentCricket = Color(0xFF10B981);
  static const Color accentReversi = Color(0xFF14B8A6);
  static const Color accentUltimateTicTacToe = Color(0xFFFACC15);
  static const Color accentBingo = Color(0xFFF97316);
  static const Color accentRajaMantri = Color(0xFFF43F5E);
  static const Color accentBluff = Color(0xFFA855F7);
  static const Color accentSpyfall = Color(0xFFEC4899);
  static const Color accentMafia = Color(0xFFEF4444);
  static const Color accentHigherOrLower = Color(0xFF818CF8);
  static const Color accentDeepDive = Color(0xFF0EA5E9);
  static const Color accentPerceptionArena = Color(0xFFD5A84B);

  static Color getGameAccent(String gameId) {
    switch (gameId.toLowerCase()) {
      case 'hangman':
        return accentHangman;
      case 'dots_and_boxes':
        return accentDots;
      case 'quoridor':
        return accentQuoridor;
      case 'pentago':
        return accentPentago;
      case 'shut_the_box':
        return accentShutTheBox;
      case 'cricket':
        return accentCricket;
      case 'reversi':
      case 'othello':
        return accentReversi;
      case 'ultimate_tic_tac_toe':
      case 'ultimate-tic-tac-toe':
        return accentUltimateTicTacToe;
      case 'bingo':
        return accentBingo;
      case 'raja_mantri_chor_sipahi':
      case 'raja_mantri':
        return accentRajaMantri;
      case 'bluff':
      case 'bluff_cheat':
        return accentBluff;
      case 'spyfall':
        return accentSpyfall;
      case 'mafia':
      case 'werewolf':
        return accentMafia;
      case 'higher_or_lower':
      case 'higher_lower':
        return accentHigherOrLower;
      case 'deepdive':
        return accentDeepDive;
      case 'perception_arena':
        return accentPerceptionArena;
      default:
        return brandGold;
    }
  }

  /// Helper for solid 3D clay/bevel depth lips (Solid Drawing)
  static Color shadowLip(Color color, [double factor = 0.54]) =>
      Color.lerp(color, cartoonOutline, factor) ?? cartoonOutline;

  /// Pillow-plump Claymorphism surface with dual-tone volume, inner top rim, & colored depth shadow
  static BoxDecoration clayDecoration({
    Color color = surface,
    Color? accentRim,
    double radius = radiusLg,
    double depth = 6,
    bool isHovered = false,
  }) {
    final topTint = Color.lerp(color, Colors.white, isHovered ? 0.14 : 0.08)!;
    final bottomTint = Color.lerp(color, neuDark, 0.16)!;
    final rim = accentRim ?? glossHighlight;

    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [topTint, color, bottomTint],
      ),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: isHovered
            ? (accentRim ?? Colors.white.withOpacity(0.32))
            : rim.withOpacity(0.26),
        width: 2.0,
      ),
      boxShadow: [
        // Top-left neumorphic highlight rim
        BoxShadow(
          color: neuLight.withOpacity(isHovered ? 0.65 : 0.42),
          offset: const Offset(-4, -4),
          blurRadius: 10,
        ),
        // Thick clay bottom lip / 3D volume
        BoxShadow(
          color: accentRim != null
              ? shadowLip(accentRim, 0.55)
              : neuDark,
          offset: Offset(0, isHovered ? depth + 2 : depth),
          blurRadius: 0,
        ),
        // Soft ambient drop shadow
        BoxShadow(
          color: neuDark.withOpacity(isHovered ? 0.72 : 0.55),
          offset: const Offset(4, 10),
          blurRadius: 18,
        ),
      ],
    );
  }

  /// Neumorphic raised or concave recessed surface (Soft UI opposing lighting)
  static BoxDecoration neuDecoration({
    bool recessed = false,
    Color? color,
    double radius = radiusMd,
    Color? accentBorder,
  }) {
    if (recessed) {
      return BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color ?? surfaceRecessed,
            Color.lerp(color ?? surfaceRecessed, surface, 0.35)!,
          ],
        ),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: accentBorder ?? neuDark.withOpacity(0.9),
          width: 1.6,
        ),
        boxShadow: [
          // Outer bottom-right subtle lip gives recessed concave well feel
          BoxShadow(
            color: neuLight.withOpacity(0.32),
            offset: const Offset(2, 2),
            blurRadius: 5,
          ),
          BoxShadow(
            color: neuDark.withOpacity(0.85),
            offset: const Offset(-2, -2),
            blurRadius: 5,
          ),
        ],
      );
    }

    final base = color ?? surface;
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(base, Colors.white, 0.06)!,
          base,
          Color.lerp(base, neuDark, 0.14)!,
        ],
      ),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: accentBorder ?? Colors.white.withOpacity(0.10),
        width: 1.5,
      ),
      boxShadow: [
        BoxShadow(
          color: neuLight.withOpacity(0.45),
          offset: const Offset(-4, -4),
          blurRadius: 10,
        ),
        BoxShadow(
          color: neuDark.withOpacity(0.85),
          offset: const Offset(5, 6),
          blurRadius: 12,
        ),
      ],
    );
  }

  /// Skeuomorphic metallic / acrylic physical chassis frame (handheld / hardware feel)
  static BoxDecoration skeuoBezelDecoration({
    Color accent = brandGold,
    double radius = radiusXl,
  }) {
    return BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF2A366A),
          Color(0xFF192247),
          Color(0xFF0E142D),
        ],
      ),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: Colors.white.withOpacity(0.20),
        width: 2.2,
      ),
      boxShadow: [
        BoxShadow(
          color: neuLight.withOpacity(0.5),
          offset: const Offset(-5, -5),
          blurRadius: 12,
        ),
        BoxShadow(
          color: shadowLip(accent, 0.65),
          offset: const Offset(0, 7),
          blurRadius: 0,
        ),
        BoxShadow(
          color: Colors.black.withOpacity(0.65),
          offset: const Offset(6, 14),
          blurRadius: 26,
        ),
      ],
    );
  }

  // --- Spatial Scale ---
  static const double space2 = 2.0;
  static const double space4 = 4.0;
  static const double space6 = 6.0;
  static const double space8 = 8.0;
  static const double space10 = 10.0;
  static const double space12 = 12.0;
  static const double space14 = 14.0;
  static const double space16 = 16.0;
  static const double space20 = 20.0;
  static const double space24 = 24.0;
  static const double space28 = 28.0;
  static const double space32 = 32.0;
  static const double space40 = 40.0;
  static const double space48 = 48.0;
  static const double space64 = 64.0;
  static const double space80 = 80.0;

  // --- Geometry & Fitts's Law Scale ---
  static const double radiusXs = 10.0;
  static const double radiusSm = 14.0;
  static const double radiusMd = 20.0;
  static const double radiusLg = 26.0;
  static const double radiusXl = 32.0;
  static const double radiusPill = 28.0;
  static const double radiusFull = 999.0;
  static const double minFittsTarget = 48.0;

  // --- Timing & Easing Hierarchy (19 Principles) ---
  /// Principle 7 (Anticipation): quick crouch before snap
  static const Duration animAnticipation = Duration(milliseconds: 90);

  /// Principle 14 (Timing): crisp micro-feedback
  static const Duration animMicro = Duration(milliseconds: 110);

  /// Principle 6 (Doherty threshold < 400ms): immediate tactile response
  static const Duration animDoherty = Duration(milliseconds: 210);
  static const Duration animFast = animDoherty;

  /// Principle 11 (Follow-through): layered settling slightly behind primary motion
  static const Duration animFollowThrough = Duration(milliseconds: 290);
  static const Duration animStandard = Duration(milliseconds: 300);

  /// Principle 1 (Exaggeration): expressive entrance curve (within <400ms Doherty cap)
  static const Duration animPage = Duration(milliseconds: 380);

  /// Principle 9 (Slow in, slow out)
  static const Curve animSlowInOut = Curves.easeInOutCubic;

  /// Principle 1 & 4 (Exaggeration + Squash & Stretch) for Transform/Scale widgets
  static const Curve animOvershoot = Cubic(0.34, 1.56, 0.64, 1.0);

  /// Safe curve for AnimatedContainer / BoxShadow interpolation (clamped inside 0..1)
  static const Curve animCurve = Curves.easeOutCubic;
  static const Curve animSpringCurve = Curves.easeOutBack;

  // --- Breakpoints ---
  static const double bpMobile = 600.0;
  static const double bpTablet = 960.0;
  static const double bpDesktop = 1200.0;
  static const double breakpointSm = 600.0;
  static const double breakpointMd = 768.0;
  static const double breakpointLg = 1024.0;
  static const double breakpointXl = 1380.0;

  // --- Typography ---
  static TextStyle get heroDisplay => GoogleFonts.fredoka(
        fontSize: 48,
        fontWeight: FontWeight.w700,
        color: textPrimary,
        height: 1.08,
        letterSpacing: -0.4,
      );

  static TextStyle get heroTitle => heroDisplay;

  static TextStyle get sectionHeading => GoogleFonts.fredoka(
        fontSize: 30,
        fontWeight: FontWeight.w700,
        color: textPrimary,
        height: 1.18,
        letterSpacing: -0.2,
      );

  static TextStyle get sectionHeader => sectionHeading;

  static TextStyle get gameTitle => GoogleFonts.fredoka(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: textPrimary,
        letterSpacing: 0.1,
      );

  static TextStyle get gameTagline => GoogleFonts.nunito(
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
        color: textSecondary,
        height: 1.45,
      );

  static TextStyle get cardTitle => GoogleFonts.fredoka(
        fontSize: 19,
        fontWeight: FontWeight.w600,
        color: textPrimary,
      );

  static TextStyle get body => GoogleFonts.nunito(
        fontSize: 14.5,
        fontWeight: FontWeight.w600,
        color: textPrimary,
        height: 1.5,
      );

  static TextStyle get bodyMuted => GoogleFonts.nunito(
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
        color: textSecondary,
        height: 1.45,
      );

  static TextStyle get metadata => GoogleFonts.nunito(
        fontSize: 11.5,
        fontWeight: FontWeight.w800,
        color: textSecondary,
        letterSpacing: 0.2,
      );

  static TextStyle get buttonLabel => GoogleFonts.fredoka(
        fontSize: 14.5,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
      );
}
