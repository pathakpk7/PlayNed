import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config/perception_config.dart';
import '../../services/perception_audio_service.dart';

class SequenceRecallChallengeWidget extends ConsumerStatefulWidget {
  final Map<String, dynamic> roundSpec;
  final bool disabled;
  final void Function(Map<String, dynamic> answer, int responseTimeMs) onSubmit;

  const SequenceRecallChallengeWidget({
    super.key,
    required this.roundSpec,
    required this.onSubmit,
    this.disabled = false,
  });

  @override
  ConsumerState<SequenceRecallChallengeWidget> createState() => _SequenceRecallChallengeWidgetState();
}

class _SequenceRecallChallengeWidgetState extends ConsumerState<SequenceRecallChallengeWidget> {
  final List<Timer> _timers = [];
  final List<int> _entered = [];
  final Stopwatch _stopwatch = Stopwatch();

  String _phase = 'watch'; // watch | input
  int? _litPadId;

  @override
  void initState() {
    super.initState();
    _startPlayback();
  }

  @override
  void didUpdateWidget(covariant SequenceRecallChallengeWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.roundSpec['roundIndex'] != widget.roundSpec['roundIndex']) {
      _startPlayback();
    }
  }

  void _clearTimers() {
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
  }

  void _startPlayback() {
    _clearTimers();
    _entered.clear();
    _stopwatch.reset();
    setState(() {
      _phase = 'watch';
      _litPadId = null;
    });

    final seq = (widget.roundSpec['playbackSequence'] as List<dynamic>? ?? [])
        .map((e) => (e as num).toInt())
        .toList();
    final pads = (widget.roundSpec['pads'] as List<dynamic>? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final stepMs = (widget.roundSpec['stepIntervalMs'] ?? 550) as int;

    for (int i = 0; i < seq.length; i++) {
      final startMs = 400 + i * stepMs;
      final padId = seq[i];
      _timers.add(
        Timer(Duration(milliseconds: startMs), () {
          if (!mounted) return;
          final pad = pads.firstWhere((p) => p['id'] == padId, orElse: () => {});
          final freq = ((pad['freqHz'] ?? (340 + padId * 65)) as num).toDouble();
          ref.read(perceptionPreferencesProvider).playBeat(freqHz: freq);
          setState(() => _litPadId = padId);
        }),
      );
      _timers.add(
        Timer(Duration(milliseconds: startMs + (stepMs * 0.65).round()), () {
          if (mounted) setState(() => _litPadId = null);
        }),
      );
    }

    final doneMs = 450 + seq.length * stepMs;
    _timers.add(
      Timer(Duration(milliseconds: doneMs), () {
        if (!mounted) return;
        setState(() {
          _phase = 'input';
          _litPadId = null;
        });
        _stopwatch.start();
      }),
    );
  }

  @override
  void dispose() {
    _clearTimers();
    _stopwatch.stop();
    super.dispose();
  }

  Color _parseColor(String hex) {
    final clean = hex.replaceAll('#', '');
    if (clean.length == 6) return Color(int.parse('FF$clean', radix: 16));
    return PerceptionConfig.accentGold;
  }

  void _tapPad(int padId, Map<String, dynamic> pad) {
    if (widget.disabled || _phase != 'input') return;
    final targetLen = (widget.roundSpec['sequenceLength'] ?? 3) as int;
    final freq = ((pad['freqHz'] ?? (340 + padId * 65)) as num).toDouble();
    ref.read(perceptionPreferencesProvider).playBeat(freqHz: freq);

    setState(() {
      _entered.add(padId);
      _litPadId = padId;
    });
    _timers.add(
      Timer(const Duration(milliseconds: 140), () {
        if (mounted) setState(() => _litPadId = null);
      }),
    );

    if (_entered.length >= targetLen) {
      _submit();
    }
  }

  void _submit() {
    if (_entered.isEmpty || widget.disabled) return;
    _stopwatch.stop();
    widget.onSubmit({'sequence': List<int>.from(_entered)}, _stopwatch.elapsedMilliseconds);
  }

  @override
  Widget build(BuildContext context) {
    final variant = widget.roundSpec['variant']?.toString() ?? 'colors';
    final pads = (widget.roundSpec['pads'] as List<dynamic>? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final targetLen = (widget.roundSpec['sequenceLength'] ?? 3) as int;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Variant: ${variant.toUpperCase()} • Length: $targetLen',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: PerceptionConfig.accentGold,
              ),
            ),
            if (_phase == 'input')
              Text(
                '${_entered.length}/$targetLen',
                style: GoogleFonts.fredoka(fontSize: 16, color: PerceptionConfig.warmIvory),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          _phase == 'watch'
              ? 'Observe the sequence carefully...'
              : 'Reproduce the sequence by tapping the pads in order.',
          textAlign: TextAlign.center,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
            color: PerceptionConfig.warmIvory,
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: pads.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: pads.length <= 4 ? 2 : 3,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.25,
              ),
              itemBuilder: (_, idx) {
                final pad = pads[idx];
                final padId = (pad['id'] ?? idx) as int;
                final color = _parseColor(pad['color']?.toString() ?? '#D5A84B');
                final isLit = _litPadId == padId;

                return GestureDetector(
                  onTap: () => _tapPad(padId, pad),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 110),
                    decoration: BoxDecoration(
                      color: isLit ? color : color.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: color, width: isLit ? 3 : 1.5),
                      boxShadow: isLit
                          ? [BoxShadow(color: color.withOpacity(0.5), blurRadius: 20)]
                          : null,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          pad['symbol']?.toString() ?? '●',
                          style: GoogleFonts.fredoka(
                            fontSize: 26,
                            color: isLit ? PerceptionConfig.bgCharcoal : PerceptionConfig.warmIvory,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          pad['label']?.toString() ?? '',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: isLit ? PerceptionConfig.bgCharcoal : PerceptionConfig.mutedIvory,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (_phase == 'input' && _entered.isNotEmpty)
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: PerceptionConfig.mutedIvory,
                    side: const BorderSide(color: PerceptionConfig.borderSubtle),
                  ),
                  onPressed: widget.disabled ? null : () => setState(() => _entered.clear()),
                  child: const Text('CLEAR'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PerceptionConfig.accentGold,
                    foregroundColor: PerceptionConfig.bgCharcoal,
                  ),
                  onPressed: widget.disabled ? null : _submit,
                  child: Text('SUBMIT (${_entered.length})', style: GoogleFonts.fredoka(fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
