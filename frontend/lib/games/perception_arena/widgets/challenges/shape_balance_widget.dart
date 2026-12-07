import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config/perception_config.dart';

class ShapeBalanceChallengeWidget extends StatefulWidget {
  final Map<String, dynamic> roundSpec;
  final bool disabled;
  final void Function(Map<String, dynamic> answer, int responseTimeMs) onSubmit;

  const ShapeBalanceChallengeWidget({
    super.key,
    required this.roundSpec,
    required this.onSubmit,
    this.disabled = false,
  });

  @override
  State<ShapeBalanceChallengeWidget> createState() => _ShapeBalanceChallengeWidgetState();
}

class _ShapeBalanceChallengeWidgetState extends State<ShapeBalanceChallengeWidget> {
  final Stopwatch _stopwatch = Stopwatch();
  int? _selectedSlot;

  bool get _isSolve => widget.roundSpec['subMode'] == 'solve';

  @override
  void initState() {
    super.initState();
    _reset();
  }

  @override
  void didUpdateWidget(covariant ShapeBalanceChallengeWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.roundSpec['roundIndex'] != widget.roundSpec['roundIndex']) {
      _reset();
    }
  }

  void _reset() {
    _stopwatch.reset();
    _stopwatch.start();
    _selectedSlot = null;
  }

  @override
  void dispose() {
    _stopwatch.stop();
    super.dispose();
  }

  void _submitIdentify(String choice) {
    if (widget.disabled) return;
    _stopwatch.stop();
    widget.onSubmit({'choice': choice}, _stopwatch.elapsedMilliseconds);
  }

  void _submitSolve() {
    if (widget.disabled || _selectedSlot == null) return;
    _stopwatch.stop();
    widget.onSubmit({'slot': _selectedSlot}, _stopwatch.elapsedMilliseconds);
  }

  @override
  Widget build(BuildContext context) {
    final items = (widget.roundSpec['items'] as List<dynamic>? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final spareWeight = widget.roundSpec['spareWeight'] as int?;
    final availableSlots = (widget.roundSpec['availableSlots'] as List<dynamic>? ?? [])
        .map((e) => (e as num).toInt())
        .toList();
    final prompt = widget.roundSpec['prompt']?.toString() ?? '';

    final displayItems = List<Map<String, dynamic>>.from(items);
    if (_isSolve && _selectedSlot != null && spareWeight != null) {
      displayItems.add({
        'slot': _selectedSlot,
        'weight': spareWeight,
        'shape': 'cube',
        'isPreview': true,
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          prompt,
          textAlign: TextAlign.center,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
            color: PerceptionConfig.warmIvory,
          ),
        ),
        const SizedBox(height: 14),
        AspectRatio(
          aspectRatio: 1.75,
          child: Container(
            decoration: BoxDecoration(
              color: PerceptionConfig.bgCharcoal,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: PerceptionConfig.borderSubtle, width: 1.5),
            ),
            child: CustomPaint(
              painter: _BalanceBeamPainter(items: displayItems),
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (!_isSolve)
          Row(
            children: [
              Expanded(
                child: _choiceButton('Tilts Left', Icons.arrow_back_rounded, () => _submitIdentify('left')),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _choiceButton('Balanced', Icons.balance_rounded, () => _submitIdentify('balanced')),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _choiceButton('Tilts Right', Icons.arrow_forward_rounded, () => _submitIdentify('right')),
              ),
            ],
          )
        else ...[
          Text(
            'Select slot for the ${spareWeight ?? 0} kg weight:',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(fontSize: 12.5, color: PerceptionConfig.mutedIvory),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [-5, -4, -3, -2, -1, 1, 2, 3, 4, 5].map((slot) {
              final open = availableSlots.contains(slot);
              final selected = _selectedSlot == slot;
              return ChoiceChip(
                label: Text(slot > 0 ? '+$slot' : '$slot'),
                selected: selected,
                selectedColor: PerceptionConfig.accentGold,
                backgroundColor: open ? PerceptionConfig.surfaceCard : PerceptionConfig.bgCharcoal,
                labelStyle: GoogleFonts.fredoka(
                  color: selected
                      ? PerceptionConfig.bgCharcoal
                      : (open ? PerceptionConfig.warmIvory : PerceptionConfig.mutedIvory.withOpacity(0.35)),
                ),
                onSelected: (!open || widget.disabled) ? null : (_) => setState(() => _selectedSlot = slot),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: PerceptionConfig.accentGold,
              foregroundColor: PerceptionConfig.bgCharcoal,
              padding: const EdgeInsets.symmetric(vertical: 13),
            ),
            onPressed: (widget.disabled || _selectedSlot == null) ? null : _submitSolve,
            icon: const Icon(Icons.check_rounded, size: 18),
            label: Text(
              _selectedSlot == null ? 'CHOOSE A SLOT' : 'PLACE WEIGHT AT SLOT $_selectedSlot',
              style: GoogleFonts.fredoka(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ],
    );
  }

  Widget _choiceButton(String label, IconData icon, VoidCallback onTap) {
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        foregroundColor: PerceptionConfig.warmIvory,
        side: const BorderSide(color: PerceptionConfig.accentGold),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onPressed: widget.disabled ? null : onTap,
      icon: Icon(icon, size: 17, color: PerceptionConfig.accentGold),
      label: Text(label, style: GoogleFonts.fredoka(fontSize: 13)),
    );
  }
}

class _BalanceBeamPainter extends CustomPainter {
  final List<Map<String, dynamic>> items;

  _BalanceBeamPainter({required this.items});

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    final beamY = size.height * 0.58;
    final beamHalfWidth = size.width * 0.42;

    // Fulcrum triangle
    final fulcrum = Path()
      ..moveTo(centerX, beamY + 4)
      ..lineTo(centerX - 18, beamY + 42)
      ..lineTo(centerX + 18, beamY + 42)
      ..close();
    canvas.drawPath(fulcrum, Paint()..color = PerceptionConfig.accentGold.withOpacity(0.8));

    // Horizontal beam (visual stays neutral so player calculates torque rather than reading tilt directly!)
    canvas.drawLine(
      Offset(centerX - beamHalfWidth, beamY),
      Offset(centerX + beamHalfWidth, beamY),
      Paint()
        ..color = PerceptionConfig.warmIvory
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );

    // Slot markers -5..+5
    for (int s = -5; s <= 5; s++) {
      final sx = centerX + (s / 5.0) * (beamHalfWidth * 0.92);
      canvas.drawLine(
        Offset(sx, beamY - 5),
        Offset(sx, beamY + 5),
        Paint()
          ..color = s == 0 ? PerceptionConfig.accentGold : PerceptionConfig.mutedIvory.withOpacity(0.55)
          ..strokeWidth = s == 0 ? 2.5 : 1.5,
      );
      if (s != 0) {
        final tp = TextPainter(
          text: TextSpan(
            text: s > 0 ? '+$s' : '$s',
            style: TextStyle(color: PerceptionConfig.mutedIvory.withOpacity(0.8), fontSize: 10.5),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(sx - tp.width / 2, beamY + 10));
      }
    }

    // Placed weighted blocks
    for (final obj in items) {
      final slot = (obj['slot'] as num).toInt();
      final weight = (obj['weight'] as num).toInt();
      final isPreview = obj['isPreview'] == true;
      final sx = centerX + (slot / 5.0) * (beamHalfWidth * 0.92);
      final boxSize = (18.0 + math.min(18.0, weight * 1.9));
      final rect = Rect.fromLTWH(sx - boxSize / 2, beamY - boxSize - 3, boxSize, boxSize);

      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(6)),
        Paint()..color = isPreview ? PerceptionConfig.accentGold : const Color(0xFF14B8A6),
      );

      final tp = TextPainter(
        text: TextSpan(
          text: '$weight',
          style: const TextStyle(color: Color(0xFF121210), fontSize: 12, fontWeight: FontWeight.w800),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(sx - tp.width / 2, rect.center.dy - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant _BalanceBeamPainter oldDelegate) => oldDelegate.items != items;
}
