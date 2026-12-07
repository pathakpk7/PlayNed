import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config/perception_config.dart';

class AngleChallengeWidget extends StatefulWidget {
  final Map<String, dynamic> roundSpec;
  final bool disabled;
  final void Function(Map<String, dynamic> answer, int responseTimeMs) onSubmit;

  const AngleChallengeWidget({
    super.key,
    required this.roundSpec,
    required this.onSubmit,
    this.disabled = false,
  });

  @override
  State<AngleChallengeWidget> createState() => _AngleChallengeWidgetState();
}

class _AngleChallengeWidgetState extends State<AngleChallengeWidget> {
  final Stopwatch _stopwatch = Stopwatch();
  final TextEditingController _controller = TextEditingController();
  double _selectedDeg = 45.0;

  bool get _isConstruct => widget.roundSpec['subMode'] == 'construct';

  @override
  void initState() {
    super.initState();
    _reset();
  }

  @override
  void didUpdateWidget(covariant AngleChallengeWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.roundSpec['roundIndex'] != widget.roundSpec['roundIndex']) {
      _reset();
    }
  }

  void _reset() {
    _stopwatch.reset();
    _stopwatch.start();
    _selectedDeg = _isConstruct ? 45.0 : 90.0;
    _controller.text = '';
  }

  @override
  void dispose() {
    _stopwatch.stop();
    _controller.dispose();
    super.dispose();
  }

  void _handleDrag(Offset localPos, Size size) {
    if (!_isConstruct || widget.disabled) return;
    final center = Offset(size.width / 2, size.height / 2);
    final baseDeg = ((widget.roundSpec['baseRotationDeg'] ?? 0) as num).toDouble();
    final pointerAngle = (math.atan2(center.dy - localPos.dy, localPos.dx - center.dx) * 180 / math.pi + 360) % 360;
    final rel = (pointerAngle - baseDeg + 360) % 360;
    setState(() {
      _selectedDeg = rel.clamp(5.0, 355.0);
    });
  }

  void _submit() {
    if (widget.disabled) return;
    _stopwatch.stop();
    final val = _isConstruct
        ? _selectedDeg
        : (double.tryParse(_controller.text.trim()) ?? _selectedDeg).clamp(0.0, 360.0);
    widget.onSubmit({'degrees': double.parse(val.toStringAsFixed(1))}, _stopwatch.elapsedMilliseconds);
  }

  @override
  Widget build(BuildContext context) {
    final baseDeg = ((widget.roundSpec['baseRotationDeg'] ?? 0) as num).toDouble();
    final displayDeg = _isConstruct
        ? _selectedDeg
        : ((widget.roundSpec['displayAngleDeg'] ?? 90) as num).toDouble();
    final targetPromptDeg = widget.roundSpec['targetPromptDeg'];
    final angleType = widget.roundSpec['angleType'] ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _isConstruct
              ? 'Rotate the gold ray to construct: $targetPromptDeg° ($angleType)'
              : 'Estimate the degree measure of the highlighted angle (0°–360°).',
          textAlign: TextAlign.center,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: PerceptionConfig.warmIvory,
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: SizedBox(
            width: 240,
            height: 240,
            child: LayoutBuilder(
              builder: (_, constraints) {
                final sz = Size(constraints.maxWidth, constraints.maxHeight);
                return GestureDetector(
                  onTapDown: (d) => _handleDrag(d.localPosition, sz),
                  onPanUpdate: (d) => _handleDrag(d.localPosition, sz),
                  child: Container(
                    decoration: BoxDecoration(
                      color: PerceptionConfig.bgCharcoal,
                      shape: BoxShape.circle,
                      border: Border.all(color: PerceptionConfig.borderSubtle, width: 1.5),
                    ),
                    child: CustomPaint(
                      painter: _AnglePainter(
                        baseDeg: baseDeg,
                        sweepDeg: displayDeg,
                        showDegreeBadge: _isConstruct,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (_isConstruct) ...[
          Row(
            children: [
              Text('0°', style: GoogleFonts.inter(fontSize: 11, color: PerceptionConfig.mutedIvory)),
              Expanded(
                child: Slider(
                  value: _selectedDeg,
                  min: 5,
                  max: 355,
                  activeColor: PerceptionConfig.accentGold,
                  onChanged: widget.disabled ? null : (v) => setState(() => _selectedDeg = v),
                ),
              ),
              Text('355°', style: GoogleFonts.inter(fontSize: 11, color: PerceptionConfig.mutedIvory)),
            ],
          ),
        ] else ...[
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260),
              child: TextField(
                controller: _controller,
                enabled: !widget.disabled,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                textAlign: TextAlign.center,
                onSubmitted: (_) => _submit(),
                style: GoogleFonts.fredoka(fontSize: 22, color: PerceptionConfig.accentGold),
                decoration: InputDecoration(
                  hintText: 'Degrees (e.g. 135)',
                  hintStyle: GoogleFonts.inter(fontSize: 13, color: PerceptionConfig.mutedIvory),
                  suffixText: '°',
                  filled: true,
                  fillColor: PerceptionConfig.surfaceCard,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: PerceptionConfig.accentGold,
            foregroundColor: PerceptionConfig.bgCharcoal,
            padding: const EdgeInsets.symmetric(vertical: 13),
          ),
          onPressed: widget.disabled ? null : _submit,
          icon: const Icon(Icons.check_rounded, size: 18),
          label: Text(
            _isConstruct ? 'SUBMIT ${_selectedDeg.toStringAsFixed(0)}°' : 'SUBMIT ANGLE',
            style: GoogleFonts.fredoka(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class _AnglePainter extends CustomPainter {
  final double baseDeg;
  final double sweepDeg;
  final bool showDegreeBadge;

  _AnglePainter({
    required this.baseDeg,
    required this.sweepDeg,
    required this.showDegreeBadge,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.40;

    // Subtle compass crosshairs
    final guide = Paint()
      ..color = PerceptionConfig.warmIvory.withOpacity(0.1)
      ..strokeWidth = 1;
    canvas.drawCircle(center, radius, guide..style = PaintingStyle.stroke);

    // Canvas angles go clockwise from +X, math standard goes CCW
    final baseRad = -baseDeg * math.pi / 180.0;
    final sweepRad = -sweepDeg * math.pi / 180.0;

    // Arc sector fill
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius * 0.42),
      baseRad,
      sweepRad,
      true,
      Paint()..color = PerceptionConfig.accentGold.withOpacity(0.22),
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius * 0.42),
      baseRad,
      sweepRad,
      false,
      Paint()
        ..color = PerceptionConfig.accentGold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );

    // Base ray
    final p1 = Offset(center.dx + radius * math.cos(baseRad), center.dy + radius * math.sin(baseRad));
    canvas.drawLine(
      center,
      p1,
      Paint()
        ..color = PerceptionConfig.warmIvory.withOpacity(0.85)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );

    // Second ray
    final endRad = baseRad + sweepRad;
    final p2 = Offset(center.dx + radius * math.cos(endRad), center.dy + radius * math.sin(endRad));
    canvas.drawLine(
      center,
      p2,
      Paint()
        ..color = PerceptionConfig.accentGold
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawCircle(center, 5, Paint()..color = PerceptionConfig.warmIvory);
    if (showDegreeBadge) {
      canvas.drawCircle(p2, 8, Paint()..color = PerceptionConfig.accentGold);
    }
  }

  @override
  bool shouldRepaint(covariant _AnglePainter oldDelegate) =>
      oldDelegate.baseDeg != baseDeg || oldDelegate.sweepDeg != sweepDeg;
}
