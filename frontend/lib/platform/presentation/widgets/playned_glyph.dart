import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Supported zero-font-dependency vector icons guaranteed to render cleanly
/// on Flutter Web (CanvasKit/Skwasm/HTML), Windows, Android, and tests without
/// relying on MaterialIcons font glyph subsetting.
enum PlayNedIconType {
  downloadApp,
  browseGrid,
  joinDoor,
  hostPlus,
  aboutSpark,
  signIn,
  profile,
  settings,
  menu,
  android,
  globe,
  desktop,
  puzzle,
  devices,
  touchHand,
  mobileInstall,
  play,
  arrowRight,
  chevronLeft,
  chevronRight,
  layersStack,
  bolt,
  check,
  trophy,
  close,
  celebrate,
  shield,
  share,
}

class PlayNedGlyph extends StatelessWidget {
  final PlayNedIconType type;
  final double size;
  final Color color;

  const PlayNedGlyph(
    this.type, {
    super.key,
    this.size = 18,
    this.color = Colors.white,
  });

  /// Maps a game ID to a crisp bespoke vector glyph so spotlight/frequent cards
  /// never suffer missing Material font codepoints on web builds.
  factory PlayNedGlyph.forGame(
    String gameId, {
    Key? key,
    double size = 20,
    Color color = Colors.white,
  }) {
    final lower = gameId.toLowerCase();
    PlayNedIconType glyph = PlayNedIconType.puzzle;
    if (lower.contains('cricket')) {
      glyph = PlayNedIconType.trophy;
    } else if (lower.contains('bingo') || lower.contains('dots') || lower.contains('ultimate')) {
      glyph = PlayNedIconType.browseGrid;
    } else if (lower.contains('deepdive')) {
      glyph = PlayNedIconType.bolt;
    } else if (lower.contains('perception')) {
      glyph = PlayNedIconType.aboutSpark;
    } else if (lower.contains('higher')) {
      glyph = PlayNedIconType.layersStack;
    } else if (lower.contains('hangman')) {
      glyph = PlayNedIconType.aboutSpark;
    } else if (lower.contains('spyfall') || lower.contains('mafia')) {
      glyph = PlayNedIconType.shield;
    }
    return PlayNedGlyph(glyph, key: key, size: size, color: color);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _PlayNedGlyphPainter(type: type, color: color),
      ),
    );
  }
}

class _PlayNedGlyphPainter extends CustomPainter {
  final PlayNedIconType type;
  final Color color;

  const _PlayNedGlyphPainter({required this.type, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = (s * 0.105).clamp(1.5, 3.0)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    switch (type) {
      case PlayNedIconType.downloadApp:
      case PlayNedIconType.mobileInstall:
        // Smartphone outline + crisp downward arrow
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(s * 0.22, s * 0.08, s * 0.56, s * 0.84),
          Radius.circular(s * 0.12),
        );
        canvas.drawRRect(rect, stroke);
        canvas.drawLine(Offset(s * 0.50, s * 0.28), Offset(s * 0.50, s * 0.64), stroke);
        canvas.drawLine(Offset(s * 0.36, s * 0.50), Offset(s * 0.50, s * 0.65), stroke);
        canvas.drawLine(Offset(s * 0.64, s * 0.50), Offset(s * 0.50, s * 0.65), stroke);
        break;

      case PlayNedIconType.browseGrid:
        final box = s * 0.30;
        final rad = Radius.circular(s * 0.07);
        for (final pos in [
          Offset(s * 0.14, s * 0.14),
          Offset(s * 0.56, s * 0.14),
          Offset(s * 0.14, s * 0.56),
          Offset(s * 0.56, s * 0.56),
        ]) {
          canvas.drawRRect(RRect.fromRectAndRadius(pos & Size(box, box), rad), fill);
        }
        break;

      case PlayNedIconType.joinDoor:
        // Door frame + entering arrow
        final door = RRect.fromRectAndRadius(
          Rect.fromLTWH(s * 0.34, s * 0.12, s * 0.50, s * 0.76),
          Radius.circular(s * 0.08),
        );
        canvas.drawRRect(door, stroke);
        canvas.drawLine(Offset(s * 0.10, s * 0.50), Offset(s * 0.54, s * 0.50), stroke);
        canvas.drawLine(Offset(s * 0.42, s * 0.37), Offset(s * 0.56, s * 0.50), stroke);
        canvas.drawLine(Offset(s * 0.42, s * 0.63), Offset(s * 0.56, s * 0.50), stroke);
        break;

      case PlayNedIconType.hostPlus:
        canvas.drawCircle(Offset(s * 0.50, s * 0.50), s * 0.39, stroke);
        canvas.drawLine(Offset(s * 0.50, s * 0.31), Offset(s * 0.50, s * 0.69), stroke);
        canvas.drawLine(Offset(s * 0.31, s * 0.50), Offset(s * 0.69, s * 0.50), stroke);
        break;

      case PlayNedIconType.aboutSpark:
      case PlayNedIconType.celebrate:
        final p = Path()
          ..moveTo(s * 0.50, s * 0.10)
          ..lineTo(s * 0.61, s * 0.39)
          ..lineTo(s * 0.90, s * 0.50)
          ..lineTo(s * 0.61, s * 0.61)
          ..lineTo(s * 0.50, s * 0.90)
          ..lineTo(s * 0.39, s * 0.61)
          ..lineTo(s * 0.10, s * 0.50)
          ..lineTo(s * 0.39, s * 0.39)
          ..close();
        canvas.drawPath(p, fill);
        break;

      case PlayNedIconType.signIn:
      case PlayNedIconType.profile:
        canvas.drawCircle(Offset(s * 0.50, s * 0.32), s * 0.18, stroke);
        final arcRect = Rect.fromLTWH(s * 0.18, s * 0.54, s * 0.64, s * 0.38);
        canvas.drawArc(arcRect, math.pi, math.pi, false, stroke);
        break;

      case PlayNedIconType.settings:
        canvas.drawCircle(Offset(s * 0.50, s * 0.50), s * 0.18, stroke);
        for (int i = 0; i < 6; i++) {
          final a = i * math.pi / 3;
          canvas.drawLine(
            Offset(s * 0.50 + math.cos(a) * s * 0.25, s * 0.50 + math.sin(a) * s * 0.25),
            Offset(s * 0.50 + math.cos(a) * s * 0.39, s * 0.50 + math.sin(a) * s * 0.39),
            stroke,
          );
        }
        break;

      case PlayNedIconType.menu:
        for (final y in [0.28, 0.50, 0.72]) {
          canvas.drawLine(Offset(s * 0.18, s * y), Offset(s * 0.82, s * y), stroke);
        }
        break;

      case PlayNedIconType.android:
        // Friendly Android-inspired dome + antennae + eyes
        final headRect = Rect.fromLTWH(s * 0.18, s * 0.34, s * 0.64, s * 0.52);
        canvas.drawArc(headRect, math.pi, math.pi, true, fill);
        canvas.drawLine(Offset(s * 0.33, s * 0.35), Offset(s * 0.24, s * 0.18), stroke);
        canvas.drawLine(Offset(s * 0.67, s * 0.35), Offset(s * 0.76, s * 0.18), stroke);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(s * 0.20, s * 0.62, s * 0.60, s * 0.22),
            Radius.circular(s * 0.08),
          ),
          fill,
        );
        break;

      case PlayNedIconType.globe:
        canvas.drawCircle(Offset(s * 0.50, s * 0.50), s * 0.38, stroke);
        canvas.drawOval(Rect.fromLTWH(s * 0.32, s * 0.12, s * 0.36, s * 0.76), stroke);
        canvas.drawLine(Offset(s * 0.12, s * 0.50), Offset(s * 0.88, s * 0.50), stroke);
        break;

      case PlayNedIconType.desktop:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(s * 0.14, s * 0.18, s * 0.72, s * 0.48),
            Radius.circular(s * 0.08),
          ),
          stroke,
        );
        canvas.drawLine(Offset(s * 0.08, s * 0.78), Offset(s * 0.92, s * 0.78), stroke);
        break;

      case PlayNedIconType.puzzle:
        // Crisp 3D arcade cube / dice tile
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(s * 0.16, s * 0.16, s * 0.68, s * 0.68),
          Radius.circular(s * 0.14),
        );
        canvas.drawRRect(rect, stroke);
        canvas.drawCircle(Offset(s * 0.36, s * 0.36), s * 0.06, fill);
        canvas.drawCircle(Offset(s * 0.64, s * 0.64), s * 0.06, fill);
        canvas.drawCircle(Offset(s * 0.50, s * 0.50), s * 0.06, fill);
        break;

      case PlayNedIconType.devices:
        // Dual overlapping device screens
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(s * 0.12, s * 0.20, s * 0.56, s * 0.46),
            Radius.circular(s * 0.08),
          ),
          stroke,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(s * 0.52, s * 0.36, s * 0.36, s * 0.48),
            Radius.circular(s * 0.08),
          ),
          stroke,
        );
        break;

      case PlayNedIconType.touchHand:
        // Concentric tactile tap rings + finger dot
        canvas.drawCircle(Offset(s * 0.50, s * 0.50), s * 0.38, stroke);
        canvas.drawCircle(Offset(s * 0.50, s * 0.50), s * 0.21, stroke);
        canvas.drawCircle(Offset(s * 0.50, s * 0.50), s * 0.08, fill);
        break;

      case PlayNedIconType.play:
        final tri = Path()
          ..moveTo(s * 0.28, s * 0.18)
          ..lineTo(s * 0.80, s * 0.50)
          ..lineTo(s * 0.28, s * 0.82)
          ..close();
        canvas.drawPath(tri, fill);
        break;

      case PlayNedIconType.arrowRight:
        canvas.drawLine(Offset(s * 0.16, s * 0.50), Offset(s * 0.80, s * 0.50), stroke);
        canvas.drawLine(Offset(s * 0.56, s * 0.26), Offset(s * 0.82, s * 0.50), stroke);
        canvas.drawLine(Offset(s * 0.56, s * 0.74), Offset(s * 0.82, s * 0.50), stroke);
        break;

      case PlayNedIconType.chevronLeft:
        canvas.drawLine(Offset(s * 0.64, s * 0.22), Offset(s * 0.34, s * 0.50), stroke);
        canvas.drawLine(Offset(s * 0.34, s * 0.50), Offset(s * 0.64, s * 0.78), stroke);
        break;

      case PlayNedIconType.chevronRight:
        canvas.drawLine(Offset(s * 0.36, s * 0.22), Offset(s * 0.66, s * 0.50), stroke);
        canvas.drawLine(Offset(s * 0.66, s * 0.50), Offset(s * 0.36, s * 0.78), stroke);
        break;

      case PlayNedIconType.layersStack:
        final top = Path()
          ..moveTo(s * 0.50, s * 0.16)
          ..lineTo(s * 0.86, s * 0.36)
          ..lineTo(s * 0.50, s * 0.56)
          ..lineTo(s * 0.14, s * 0.36)
          ..close();
        canvas.drawPath(top, stroke);
        final mid = Path()
          ..moveTo(s * 0.14, s * 0.54)
          ..lineTo(s * 0.50, s * 0.74)
          ..lineTo(s * 0.86, s * 0.54);
        canvas.drawPath(mid, stroke);
        break;

      case PlayNedIconType.bolt:
        final bolt = Path()
          ..moveTo(s * 0.56, s * 0.10)
          ..lineTo(s * 0.26, s * 0.54)
          ..lineTo(s * 0.50, s * 0.54)
          ..lineTo(s * 0.42, s * 0.90)
          ..lineTo(s * 0.74, s * 0.46)
          ..lineTo(s * 0.50, s * 0.46)
          ..close();
        canvas.drawPath(bolt, fill);
        break;

      case PlayNedIconType.check:
        canvas.drawCircle(Offset(s * 0.50, s * 0.50), s * 0.40, stroke);
        canvas.drawLine(Offset(s * 0.32, s * 0.52), Offset(s * 0.46, s * 0.66), stroke);
        canvas.drawLine(Offset(s * 0.46, s * 0.66), Offset(s * 0.70, s * 0.36), stroke);
        break;

      case PlayNedIconType.trophy:
        final cup = Path()
          ..moveTo(s * 0.28, s * 0.20)
          ..lineTo(s * 0.72, s * 0.20)
          ..lineTo(s * 0.66, s * 0.56)
          ..lineTo(s * 0.34, s * 0.56)
          ..close();
        canvas.drawPath(cup, stroke);
        canvas.drawLine(Offset(s * 0.50, s * 0.56), Offset(s * 0.50, s * 0.78), stroke);
        canvas.drawLine(Offset(s * 0.32, s * 0.78), Offset(s * 0.68, s * 0.78), stroke);
        break;

      case PlayNedIconType.close:
        canvas.drawLine(Offset(s * 0.24, s * 0.24), Offset(s * 0.76, s * 0.76), stroke);
        canvas.drawLine(Offset(s * 0.76, s * 0.24), Offset(s * 0.24, s * 0.76), stroke);
        break;

      case PlayNedIconType.shield:
        final shield = Path()
          ..moveTo(s * 0.50, s * 0.12)
          ..lineTo(s * 0.82, s * 0.26)
          ..lineTo(s * 0.78, s * 0.60)
          ..lineTo(s * 0.50, s * 0.88)
          ..lineTo(s * 0.22, s * 0.60)
          ..lineTo(s * 0.18, s * 0.26)
          ..close();
        canvas.drawPath(shield, stroke);
        break;

      case PlayNedIconType.share:
        canvas.drawCircle(Offset(s * 0.72, s * 0.24), s * 0.10, fill);
        canvas.drawCircle(Offset(s * 0.26, s * 0.50), s * 0.10, fill);
        canvas.drawCircle(Offset(s * 0.72, s * 0.76), s * 0.10, fill);
        canvas.drawLine(Offset(s * 0.34, s * 0.45), Offset(s * 0.64, s * 0.29), stroke);
        canvas.drawLine(Offset(s * 0.34, s * 0.55), Offset(s * 0.64, s * 0.71), stroke);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _PlayNedGlyphPainter oldDelegate) =>
      oldDelegate.type != type || oldDelegate.color != color;
}
