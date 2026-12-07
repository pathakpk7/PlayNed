import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config/perception_config.dart';

class SplitChallengeWidget extends StatefulWidget {
  final Map<String, dynamic> roundSpec;
  final bool disabled;
  final void Function(Map<String, dynamic> answer, int responseTimeMs) onSubmit;

  const SplitChallengeWidget({
    super.key,
    required this.roundSpec,
    required this.onSubmit,
    this.disabled = false,
  });

  @override
  State<SplitChallengeWidget> createState() => _SplitChallengeWidgetState();
}

class _SplitChallengeWidgetState extends State<SplitChallengeWidget> {
  final Stopwatch _stopwatch = Stopwatch();
  double _position = 0.5;

  @override
  void initState() {
    super.initState();
    _reset();
  }

  @override
  void didUpdateWidget(covariant SplitChallengeWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.roundSpec['roundIndex'] != widget.roundSpec['roundIndex']) {
      _reset();
    }
  }

  void _reset() {
    _stopwatch.reset();
    _stopwatch.start();
    _position = 0.5;
  }

  @override
  void dispose() {
    _stopwatch.stop();
    super.dispose();
  }

  void _updateFromPointer(Offset pos, Size size, double orientationDeg) {
    if (widget.disabled) return;
    final rad = orientationDeg * math.pi / 180.0;
    final center = Offset(size.width / 2, size.height / 2);
    final lineLen = math.min(size.width * 0.78, size.height * 0.78);
    final dir = Offset(math.cos(rad), math.sin(rad));
    final start = center - dir * (lineLen / 2);
    final rel = pos - start;
    final proj = (rel.dx * dir.dx + rel.dy * dir.dy) / lineLen;
    setState(() {
      _position = proj.clamp(0.0, 1.0);
    });
  }

  void _submit() {
    if (widget.disabled) return;
    _stopwatch.stop();
    widget.onSubmit(
      {'position': double.parse(_position.toStringAsFixed(4))},
      _stopwatch.elapsedMilliseconds,
    );
  }

  @override
  Widget build(BuildContext context) {
    final targetLabel = widget.roundSpec['targetLabel']?.toString() ?? '50%';
    final orientationDeg = ((widget.roundSpec['orientationDeg'] ?? 0) as num).toDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Place the marker at:',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(fontSize: 13, color: PerceptionConfig.mutedIvory),
        ),
        const SizedBox(height: 4),
        Text(
          targetLabel,
          textAlign: TextAlign.center,
          style: GoogleFonts.fredoka(
            fontSize: 34,
            fontWeight: FontWeight.w700,
            color: PerceptionConfig.accentGold,
          ),
        ),
        const SizedBox(height: 10),
        AspectRatio(
          aspectRatio: 1.6,
          child: LayoutBuilder(
            builder: (_, constraints) {
              final sz = Size(constraints.maxWidth, constraints.maxHeight);
              return GestureDetector(
                onTapDown: (d) => _updateFromPointer(d.localPosition, sz, orientationDeg),
                onPanUpdate: (d) => _updateFromPointer(d.localPosition, sz, orientationDeg),
                child: Container(
                  decoration: BoxDecoration(
                    color: PerceptionConfig.bgCharcoal,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: PerceptionConfig.borderSubtle, width: 1.5),
                  ),
                  child: CustomPaint(
                    painter: _SplitLinePainter(
                      position: _position,
                      orientationDeg: orientationDeg,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Text('0%', style: GoogleFonts.inter(fontSize: 11, color: PerceptionConfig.mutedIvory)),
            Expanded(
              child: Slider(
                value: _position,
                min: 0.0,
                max: 1.0,
                activeColor: PerceptionConfig.accentGold,
                onChanged: widget.disabled ? null : (v) => setState(() => _position = v),
              ),
            ),
            Text('100%', style: GoogleFonts.inter(fontSize: 11, color: PerceptionConfig.mutedIvory)),
          ],
        ),
        const SizedBox(height: 6),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: PerceptionConfig.accentGold,
            foregroundColor: PerceptionConfig.bgCharcoal,
            padding: const EdgeInsets.symmetric(vertical: 13),
          ),
          onPressed: widget.disabled ? null : _submit,
          icon: const Icon(Icons.check_rounded, size: 18),
          label: Text('LOCK SPLIT', style: GoogleFonts.fredoka(fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}

class _SplitLinePainter extends CustomPainter {
  final double position;
  final double orientationDeg;

  _SplitLinePainter({required this.position, required this.orientationDeg});

  @override
  void paint(Canvas canvas, Size size) {
    final rad = orientationDeg * math.pi / 180.0;
    final center = Offset(size.width / 2, size.height / 2);
    final lineLen = math.min(size.width * 0.78, size.height * 0.78);
    final dir = Offset(math.cos(rad), math.sin(rad));
    final perp = Offset(-dir.dy, dir.dx);
    final start = center - dir * (lineLen / 2);
    final end = center + dir * (lineLen / 2);
    final marker = start + dir * (lineLen * position);

    // Base track
    canvas.drawLine(
      start,
      end,
      Paint()
        ..color = PerceptionConfig.warmIvory.withOpacity(0.28)
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );

    // Filled portion up to marker
    canvas.drawLine(
      start,
      marker,
      Paint()
        ..color = PerceptionConfig.accentGold
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );

    // End ticks
    canvas.drawLine(start - perp * 10, start + perp * 10, Paint()..color = PerceptionConfig.warmIvory..strokeWidth = 2.5);
    canvas.drawLine(end - perp * 10, end + perp * 10, Paint()..color = PerceptionConfig.warmIvory..strokeWidth = 2.5);

    // Marker knob
    canvas.drawCircle(marker, 11, Paint()..color = PerceptionConfig.accentGold);
    canvas.drawCircle(
      marker,
      5,
      Paint()..color = PerceptionConfig.bgCharcoal,
    );
  }

  @override
  bool shouldRepaint(covariant _SplitLinePainter oldDelegate) =>
      oldDelegate.position != position || oldDelegate.orientationDeg != orientationDeg;
}
