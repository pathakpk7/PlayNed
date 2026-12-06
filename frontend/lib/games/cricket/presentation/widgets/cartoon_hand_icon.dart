import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Draws a playful, bold-outlined cartoon hand gesture representing 0..6 for Hand Cricket.
class CartoonHandIcon extends StatelessWidget {
  final int number;
  final double size;
  final bool flipHorizontal;
  final Color gloveColor;
  final Color accentColor;
  final bool isMystery;

  const CartoonHandIcon({
    super.key,
    required this.number,
    this.size = 56,
    this.flipHorizontal = false,
    this.gloveColor = const Color(0xFFFFD89C),
    this.accentColor = const Color(0xFFE5A93C),
    this.isMystery = false,
  });

  @override
  Widget build(BuildContext context) {
    Widget graphic = CustomPaint(
      size: Size.square(size),
      painter: _CartoonHandPainter(
        number: number.clamp(0, 6),
        gloveColor: gloveColor,
        accentColor: accentColor,
        isMystery: isMystery,
      ),
    );
    if (flipHorizontal) {
      graphic = Transform(
        alignment: Alignment.center,
        transform: Matrix4.diagonal3Values(-1, 1, 1),
        child: graphic,
      );
    }
    return graphic;
  }
}

class _CartoonHandPainter extends CustomPainter {
  final int number;
  final Color gloveColor;
  final Color accentColor;
  final bool isMystery;

  _CartoonHandPainter({
    required this.number,
    required this.gloveColor,
    required this.accentColor,
    required this.isMystery,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final fillPaint = Paint()
      ..color = isMystery ? const Color(0xFF2D3748) : gloveColor
      ..style = PaintingStyle.fill;

    final shadePaint = Paint()
      ..color = isMystery
          ? const Color(0xFF1A202C)
          : Color.lerp(gloveColor, const Color(0xFFD97706), 0.25)!
      ..style = PaintingStyle.fill;

    final outlinePaint = Paint()
      ..color = const Color(0xFF1A1410)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.8, w * 0.045)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final cuffPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.fill;

    if (isMystery) {
      // Closed mystery glove silhouette
      final palmRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.24, h * 0.28, w * 0.52, h * 0.48),
        Radius.circular(w * 0.18),
      );
      canvas.drawRRect(palmRect, fillPaint);
      canvas.drawRRect(palmRect, outlinePaint);

      final cuffRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.30, h * 0.72, w * 0.40, h * 0.16),
        Radius.circular(w * 0.06),
      );
      canvas.drawRRect(cuffRect, cuffPaint);
      canvas.drawRRect(cuffRect, outlinePaint);
      return;
    }

    // Finger layout helper: draws a rounded cartoon finger
    void drawFinger(double xFrac, double topFrac, double widthFrac, double bottomFrac) {
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTRB(w * xFrac, h * topFrac, w * (xFrac + widthFrac), h * bottomFrac),
        Radius.circular(w * widthFrac * 0.5),
      );
      canvas.drawRRect(rect, fillPaint);
      canvas.drawRRect(rect, outlinePaint);
    }

    // Which fingers are raised for 0..6:
    // 0: closed fist (no fingers up)
    // 1: index
    // 2: index + middle
    // 3: index + middle + ring
    // 4: index + middle + ring + pinky
    // 5: all 4 fingers + thumb out
    // 6: thumb + pinky ("shaka / sixer" hand sign!)
    final bool indexUp = number >= 1 && number <= 5;
    final bool middleUp = number >= 2 && number <= 5;
    final bool ringUp = number >= 3 && number <= 5;
    final bool pinkyUp = (number >= 4 && number <= 5) || number == 6;
    final bool thumbOut = number == 5 || number == 6;

    // Draw raised fingers behind palm
    if (indexUp) drawFinger(0.24, 0.12, 0.13, 0.48);
    if (middleUp) drawFinger(0.38, 0.07, 0.13, 0.47);
    if (ringUp) drawFinger(0.52, 0.11, 0.13, 0.48);
    if (pinkyUp) drawFinger(0.65, 0.19, 0.12, 0.50);

    // Thumb (either sticking out for 5/6 or tucked across fist for 0..4)
    if (thumbOut) {
      canvas.save();
      canvas.translate(w * 0.22, h * 0.52);
      canvas.rotate(-0.65);
      final thumbRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(-w * 0.06, -h * 0.22, w * 0.13, h * 0.25),
        Radius.circular(w * 0.065),
      );
      canvas.drawRRect(thumbRect, fillPaint);
      canvas.drawRRect(thumbRect, outlinePaint);
      canvas.restore();
    }

    // Palm / fist body
    final palmTop = number == 0 ? 0.32 : 0.38;
    final palmRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(w * 0.22, h * palmTop, w * 0.78, h * 0.75),
      Radius.circular(w * 0.16),
    );
    canvas.drawRRect(palmRect, fillPaint);

    // Bottom palm shading
    final shadeRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(w * 0.24, h * 0.60, w * 0.76, h * 0.74),
      Radius.circular(w * 0.12),
    );
    canvas.drawRRect(shadeRect, shadePaint);
    canvas.drawRRect(palmRect, outlinePaint);

    // Curled finger knuckles for tucked fingers (when 0 or 6 or partial)
    if (!indexUp) {
      final knuckle = RRect.fromRectAndRadius(
        Rect.fromLTRB(w * 0.25, h * 0.36, w * 0.38, h * 0.52),
        Radius.circular(w * 0.06),
      );
      canvas.drawRRect(knuckle, shadePaint);
      canvas.drawRRect(knuckle, outlinePaint);
    }
    if (!middleUp) {
      final knuckle = RRect.fromRectAndRadius(
        Rect.fromLTRB(w * 0.38, h * 0.35, w * 0.51, h * 0.52),
        Radius.circular(w * 0.06),
      );
      canvas.drawRRect(knuckle, shadePaint);
      canvas.drawRRect(knuckle, outlinePaint);
    }
    if (!ringUp) {
      final knuckle = RRect.fromRectAndRadius(
        Rect.fromLTRB(w * 0.51, h * 0.36, w * 0.64, h * 0.52),
        Radius.circular(w * 0.06),
      );
      canvas.drawRRect(knuckle, shadePaint);
      canvas.drawRRect(knuckle, outlinePaint);
    }
    if (!pinkyUp) {
      final knuckle = RRect.fromRectAndRadius(
        Rect.fromLTRB(w * 0.64, h * 0.39, w * 0.76, h * 0.53),
        Radius.circular(w * 0.06),
      );
      canvas.drawRRect(knuckle, shadePaint);
      canvas.drawRRect(knuckle, outlinePaint);
    }

    if (!thumbOut) {
      final tuckedThumb = RRect.fromRectAndRadius(
        Rect.fromLTRB(w * 0.22, h * 0.50, w * 0.50, h * 0.62),
        Radius.circular(w * 0.06),
      );
      canvas.drawRRect(tuckedThumb, fillPaint);
      canvas.drawRRect(tuckedThumb, outlinePaint);
    }

    // Wristband / jersey cuff
    final cuffRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(w * 0.28, h * 0.73, w * 0.72, h * 0.90),
      Radius.circular(w * 0.07),
    );
    canvas.drawRRect(cuffRect, cuffPaint);
    canvas.drawRRect(cuffRect, outlinePaint);
  }

  @override
  bool shouldRepaint(covariant _CartoonHandPainter oldDelegate) {
    return oldDelegate.number != number ||
        oldDelegate.gloveColor != gloveColor ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.isMystery != isMystery;
  }
}
