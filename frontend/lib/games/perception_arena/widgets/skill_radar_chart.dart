import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../config/perception_config.dart';
import '../models/perception_models.dart';

class SkillRadarChart extends StatelessWidget {
  final List<PerceptionSkillAttribute> attributes;
  final double size;

  const SkillRadarChart({
    super.key,
    required this.attributes,
    this.size = 280,
  });

  @override
  Widget build(BuildContext context) {
    if (attributes.isEmpty) {
      return const SizedBox.shrink();
    }
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RadarPainter(attributes: attributes),
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  final List<PerceptionSkillAttribute> attributes;

  _RadarPainter({required this.attributes});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) * 0.34;
    final count = attributes.length;
    if (count < 3) return;

    final gridPaint = Paint()
      ..color = PerceptionConfig.warmIvory.withOpacity(0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    // Concentric rings (25%, 50%, 75%, 100%)
    for (int ring = 1; ring <= 4; ring++) {
      final r = radius * (ring / 4.0);
      final ringPath = Path();
      for (int i = 0; i < count; i++) {
        final angle = -math.pi / 2 + (2 * math.pi * i / count);
        final pt = Offset(center.dx + r * math.cos(angle), center.dy + r * math.sin(angle));
        if (i == 0) {
          ringPath.moveTo(pt.dx, pt.dy);
        } else {
          ringPath.lineTo(pt.dx, pt.dy);
        }
      }
      ringPath.close();
      canvas.drawPath(ringPath, gridPaint);
    }

    // Axis spokes + labels
    final dataPath = Path();
    final points = <Offset>[];
    for (int i = 0; i < count; i++) {
      final angle = -math.pi / 2 + (2 * math.pi * i / count);
      final outer = Offset(center.dx + radius * math.cos(angle), center.dy + radius * math.sin(angle));
      canvas.drawLine(center, outer, gridPaint);

      final valNorm = (attributes[i].score / 100.0).clamp(0.05, 1.0);
      final pt = Offset(
        center.dx + radius * valNorm * math.cos(angle),
        center.dy + radius * valNorm * math.sin(angle),
      );
      points.add(pt);
      if (i == 0) {
        dataPath.moveTo(pt.dx, pt.dy);
      } else {
        dataPath.lineTo(pt.dx, pt.dy);
      }

      // Label positioned beyond outer vertex
      final labelPos = Offset(
        center.dx + (radius + 24) * math.cos(angle),
        center.dy + (radius + 20) * math.sin(angle),
      );
      final tp = TextPainter(
        text: TextSpan(
          text: attributes[i].label,
          style: GoogleFonts.inter(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: PerceptionConfig.warmIvory,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(labelPos.dx - tp.width / 2, labelPos.dy - tp.height / 2));
    }
    dataPath.close();

    canvas.drawPath(
      dataPath,
      Paint()..color = PerceptionConfig.accentGold.withOpacity(0.28),
    );
    canvas.drawPath(
      dataPath,
      Paint()
        ..color = PerceptionConfig.accentGold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );

    for (final pt in points) {
      canvas.drawCircle(pt, 4, Paint()..color = PerceptionConfig.accentGoldSoft);
    }
  }

  @override
  bool shouldRepaint(covariant _RadarPainter oldDelegate) => oldDelegate.attributes != attributes;
}
