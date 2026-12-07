import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config/perception_config.dart';
import '../../services/perception_audio_service.dart';

class ColorSenseChallengeWidget extends ConsumerStatefulWidget {
  final Map<String, dynamic> roundSpec;
  final bool disabled;
  final void Function(Map<String, dynamic> answer, int responseTimeMs) onSubmit;

  const ColorSenseChallengeWidget({
    super.key,
    required this.roundSpec,
    required this.onSubmit,
    this.disabled = false,
  });

  @override
  ConsumerState<ColorSenseChallengeWidget> createState() => _ColorSenseChallengeWidgetState();
}

class _ColorSenseChallengeWidgetState extends ConsumerState<ColorSenseChallengeWidget> {
  final Stopwatch _stopwatch = Stopwatch();
  Timer? _memoryTimer;
  bool _memoryShowingTarget = true;

  double _hue = 180.0;
  double _sat = 60.0;
  double _light = 50.0;

  @override
  void initState() {
    super.initState();
    _initRound();
  }

  @override
  void didUpdateWidget(covariant ColorSenseChallengeWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.roundSpec['roundIndex'] != widget.roundSpec['roundIndex'] ||
        oldWidget.roundSpec['subMode'] != widget.roundSpec['subMode']) {
      _initRound();
    }
  }

  void _initRound() {
    _memoryTimer?.cancel();
    _stopwatch.reset();

    final subMode = widget.roundSpec['subMode']?.toString() ?? 'odd_one_out';
    if (subMode == 'color_memory') {
      final initHsl = Map<String, dynamic>.from(widget.roundSpec['initialHsl'] ?? {});
      _hue = ((initHsl['h'] ?? 180) as num).toDouble();
      _sat = ((initHsl['s'] ?? 60) as num).toDouble();
      _light = ((initHsl['l'] ?? 50) as num).toDouble();
      _memoryShowingTarget = true;
      final exposureMs = (widget.roundSpec['exposureMs'] ?? 1600) as int;
      _memoryTimer = Timer(Duration(milliseconds: exposureMs), () {
        if (!mounted) return;
        setState(() => _memoryShowingTarget = false);
        _stopwatch.start();
      });
    } else {
      _memoryShowingTarget = false;
      _stopwatch.start();
    }
  }

  @override
  void dispose() {
    _memoryTimer?.cancel();
    _stopwatch.stop();
    super.dispose();
  }

  Color _parseHex(String hex) {
    final clean = hex.replaceAll('#', '');
    if (clean.length == 6) {
      return Color(int.parse('FF$clean', radix: 16));
    }
    return PerceptionConfig.accentGold;
  }

  void _submitIndex(int idx) {
    if (widget.disabled) return;
    _stopwatch.stop();
    widget.onSubmit({'selectedIndex': idx}, _stopwatch.elapsedMilliseconds);
  }

  void _submitMemory() {
    if (widget.disabled || _memoryShowingTarget) return;
    _stopwatch.stop();
    widget.onSubmit({'h': _hue, 's': _sat, 'l': _light}, _stopwatch.elapsedMilliseconds);
  }

  @override
  Widget build(BuildContext context) {
    final subMode = widget.roundSpec['subMode']?.toString() ?? 'odd_one_out';
    final prompt = widget.roundSpec['prompt']?.toString() ?? '';
    final prefs = ref.watch(perceptionPreferencesProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                prompt,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: PerceptionConfig.warmIvory,
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilterChip(
              selected: prefs.accessibleLabels,
              label: Text('Labels/Hex', style: GoogleFonts.inter(fontSize: 11)),
              selectedColor: PerceptionConfig.accentGold.withOpacity(0.25),
              checkmarkColor: PerceptionConfig.accentGold,
              onSelected: (_) => ref.read(perceptionPreferencesProvider).toggleAccessibleLabels(),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (subMode == 'odd_one_out') _buildOddOneOut(prefs.accessibleLabels),
        if (subMode == 'color_matching') _buildColorMatching(prefs.accessibleLabels),
        if (subMode == 'color_memory') _buildColorMemory(),
      ],
    );
  }

  Widget _buildOddOneOut(bool showLabels) {
    final gridSize = (widget.roundSpec['gridSize'] ?? 3) as int;
    final tiles = (widget.roundSpec['tiles'] as List<dynamic>? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: tiles.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: gridSize,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
          ),
          itemBuilder: (_, idx) {
            final tile = tiles[idx];
            final color = _parseHex(tile['hex']?.toString() ?? '#FFFFFF');
            return InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: widget.disabled ? null : () => _submitIndex(idx),
              child: Container(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white.withOpacity(0.18)),
                ),
                alignment: Alignment.center,
                child: showLabels
                    ? Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          tile['hex']?.toString() ?? '',
                          style: GoogleFonts.inter(fontSize: 9.5, color: Colors.white, fontWeight: FontWeight.w700),
                        ),
                      )
                    : null,
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildColorMatching(bool showLabels) {
    final targetHex = widget.roundSpec['targetHex']?.toString() ?? '#D5A84B';
    final options = (widget.roundSpec['options'] as List<dynamic>? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    return Column(
      children: [
        Container(
          width: 130,
          height: 92,
          decoration: BoxDecoration(
            color: _parseHex(targetHex),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: PerceptionConfig.warmIvory.withOpacity(0.4), width: 2),
          ),
          alignment: Alignment.bottomCenter,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 4),
            decoration: const BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(14)),
            ),
            child: Text(
              showLabels ? 'TARGET $targetHex' : 'TARGET SHADE',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 10.5, fontWeight: FontWeight.w700, color: Colors.white),
            ),
          ),
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          alignment: WrapAlignment.center,
          children: options.map((opt) {
            final idx = (opt['index'] ?? 0) as int;
            final hex = opt['hex']?.toString() ?? '#FFFFFF';
            return InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: widget.disabled ? null : () => _submitIndex(idx),
              child: Container(
                width: 96,
                height: 82,
                decoration: BoxDecoration(
                  color: _parseHex(hex),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withOpacity(0.24), width: 1.5),
                ),
                alignment: Alignment.bottomCenter,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.vertical(bottom: Radius.circular(12)),
                  ),
                  child: Text(
                    showLabels ? hex : (opt['codeLabel']?.toString() ?? ''),
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(fontSize: 10.5, fontWeight: FontWeight.w700, color: Colors.white),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildColorMemory() {
    final targetHex = widget.roundSpec['targetHex']?.toString() ?? '#D5A84B';
    final previewColor = HSLColor.fromAHSL(1.0, _hue, (_sat / 100.0).clamp(0.0, 1.0), (_light / 100.0).clamp(0.0, 1.0)).toColor();

    if (_memoryShowingTarget) {
      return Center(
        child: Container(
          width: 180,
          height: 180,
          decoration: BoxDecoration(
            color: _parseHex(targetHex),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: PerceptionConfig.accentGold, width: 2.5),
          ),
          alignment: Alignment.bottomCenter,
          padding: const EdgeInsets.all(10),
          child: Text(
            'MEMORIZE',
            style: GoogleFonts.inter(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              shadows: const [Shadow(color: Colors.black, blurRadius: 6)],
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        Center(
          child: Container(
            width: 130,
            height: 100,
            decoration: BoxDecoration(
              color: previewColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: PerceptionConfig.warmIvory.withOpacity(0.35), width: 2),
            ),
          ),
        ),
        const SizedBox(height: 14),
        _hslSlider('Hue', _hue, 0, 359, (v) => setState(() => _hue = v)),
        _hslSlider('Saturation', _sat, 15, 95, (v) => setState(() => _sat = v)),
        _hslSlider('Lightness', _light, 15, 85, (v) => setState(() => _light = v)),
        const SizedBox(height: 10),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: PerceptionConfig.accentGold,
            foregroundColor: PerceptionConfig.bgCharcoal,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          ),
          onPressed: widget.disabled ? null : _submitMemory,
          icon: const Icon(Icons.check_rounded, size: 18),
          label: Text('SUBMIT RECALLED COLOR', style: GoogleFonts.fredoka(fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }

  Widget _hslSlider(String label, double val, double min, double max, ValueChanged<double> onChanged) {
    return Row(
      children: [
        SizedBox(
          width: 78,
          child: Text(label, style: GoogleFonts.inter(fontSize: 12, color: PerceptionConfig.mutedIvory)),
        ),
        Expanded(
          child: Slider(
            value: val.clamp(min, max),
            min: min,
            max: max,
            activeColor: PerceptionConfig.accentGold,
            onChanged: widget.disabled ? null : onChanged,
          ),
        ),
        SizedBox(
          width: 36,
          child: Text('${val.round()}',
              textAlign: TextAlign.right,
              style: GoogleFonts.inter(fontSize: 12, color: PerceptionConfig.warmIvory)),
        ),
      ],
    );
  }
}
