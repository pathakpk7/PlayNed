import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config/perception_config.dart';
import '../../services/perception_audio_service.dart';

class TempoChallengeWidget extends ConsumerStatefulWidget {
  final Map<String, dynamic> roundSpec;
  final bool disabled;
  final void Function(Map<String, dynamic> answer, int responseTimeMs) onSubmit;

  const TempoChallengeWidget({
    super.key,
    required this.roundSpec,
    required this.onSubmit,
    this.disabled = false,
  });

  @override
  ConsumerState<TempoChallengeWidget> createState() => _TempoChallengeWidgetState();
}

class _TempoChallengeWidgetState extends ConsumerState<TempoChallengeWidget> {
  final List<Timer> _timers = [];
  final List<int> _tapTimestamps = [];
  final Stopwatch _stopwatch = Stopwatch();
  final FocusNode _focusNode = FocusNode();

  String _phase = 'listen'; // listen | tap
  int _activeBeatIndex = -1;
  bool _pulseLit = false;

  @override
  void initState() {
    super.initState();
    _startPlayback();
  }

  @override
  void didUpdateWidget(covariant TempoChallengeWidget oldWidget) {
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
    _tapTimestamps.clear();
    _stopwatch.reset();
    setState(() {
      _phase = 'listen';
      _activeBeatIndex = -1;
      _pulseLit = false;
    });

    final offsets = (widget.roundSpec['beatOffsetsMs'] as List<dynamic>? ?? [0, 550, 1100, 1650])
        .map((e) => (e as num).toInt())
        .toList();

    for (int i = 0; i < offsets.length; i++) {
      _timers.add(
        Timer(Duration(milliseconds: 350 + offsets[i]), () {
          if (!mounted) return;
          ref.read(perceptionPreferencesProvider).playBeat(freqHz: i == 0 ? 640 : 480);
          setState(() {
            _activeBeatIndex = i;
            _pulseLit = true;
          });
          _timers.add(
            Timer(const Duration(milliseconds: 140), () {
              if (mounted) setState(() => _pulseLit = false);
            }),
          );
        }),
      );
    }

    final totalPlayMs = (offsets.isNotEmpty ? offsets.last : 1600) + 750;
    _timers.add(
      Timer(Duration(milliseconds: totalPlayMs), () {
        if (!mounted) return;
        setState(() {
          _phase = 'tap';
          _activeBeatIndex = -1;
        });
        _stopwatch.start();
        _focusNode.requestFocus();
      }),
    );
  }

  @override
  void dispose() {
    _clearTimers();
    _stopwatch.stop();
    _focusNode.dispose();
    super.dispose();
  }

  void _recordTap() {
    if (widget.disabled || _phase != 'tap') return;
    final expectedBeats = (widget.roundSpec['beatCount'] ?? 4) as int;
    ref.read(perceptionPreferencesProvider).playTap();
    setState(() {
      _tapTimestamps.add(_stopwatch.elapsedMilliseconds);
      _pulseLit = true;
    });
    _timers.add(
      Timer(const Duration(milliseconds: 110), () {
        if (mounted) setState(() => _pulseLit = false);
      }),
    );

    if (_tapTimestamps.length >= expectedBeats) {
      _submit();
    }
  }

  void _submit() {
    if (_tapTimestamps.length < 2 || widget.disabled) return;
    _stopwatch.stop();
    widget.onSubmit({'tapTimestampsMs': List<int>.from(_tapTimestamps)}, _stopwatch.elapsedMilliseconds);
  }

  @override
  Widget build(BuildContext context) {
    final beatCount = (widget.roundSpec['beatCount'] ?? 4) as int;
    final style = widget.roundSpec['rhythmStyle']?.toString() ?? 'Pulse';
    final prefs = ref.watch(perceptionPreferencesProvider);

    return KeyboardListener(
      focusNode: _focusNode,
      onKeyEvent: (ev) {
        if (ev is KeyDownEvent &&
            (ev.logicalKey == LogicalKeyboardKey.space || ev.logicalKey == LogicalKeyboardKey.enter)) {
          _recordTap();
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$style • $beatCount Beats',
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: PerceptionConfig.accentGold,
                ),
              ),
              TextButton.icon(
                onPressed: _phase == 'listen' ? null : _startPlayback,
                icon: const Icon(Icons.replay_rounded, size: 16, color: PerceptionConfig.sky),
                label: Text('Replay Beat', style: GoogleFonts.inter(color: PerceptionConfig.sky, fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _phase == 'listen'
                ? (prefs.soundEnabled
                    ? 'Listen & watch the beat pulse carefully...'
                    : 'Visual Pulse Mode: watch the glowing beats carefully...')
                : 'Your Turn! Tap $beatCount times (or press Spacebar) matching the rhythm.',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: PerceptionConfig.warmIvory,
            ),
          ),
          const SizedBox(height: 16),
          // Beat timeline indicator (visual fallback + rhythm guide)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(beatCount, (idx) {
              final lit = _phase == 'listen'
                  ? idx <= _activeBeatIndex
                  : idx < _tapTimestamps.length;
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 5),
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: lit ? PerceptionConfig.accentGold : PerceptionConfig.surfaceCard,
                  border: Border.all(
                    color: lit ? PerceptionConfig.accentGoldSoft : PerceptionConfig.borderSubtle,
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 20),
          Center(
            child: GestureDetector(
              onTapDown: (_) => _recordTap(),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 80),
                width: 170,
                height: 170,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _pulseLit
                      ? PerceptionConfig.accentGold.withOpacity(0.28)
                      : PerceptionConfig.surfaceCard,
                  border: Border.all(
                    color: _phase == 'tap'
                        ? PerceptionConfig.accentGold
                        : PerceptionConfig.borderSubtle,
                    width: _pulseLit ? 4 : 2,
                  ),
                  boxShadow: _pulseLit
                      ? [
                          BoxShadow(
                            color: PerceptionConfig.accentGold.withOpacity(0.4),
                            blurRadius: 24,
                          )
                        ]
                      : null,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _phase == 'listen' ? Icons.hearing_rounded : Icons.touch_app_rounded,
                      size: 40,
                      color: _phase == 'tap'
                          ? PerceptionConfig.accentGold
                          : PerceptionConfig.mutedIvory,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _phase == 'listen'
                          ? 'LISTEN'
                          : 'TAP (${_tapTimestamps.length}/$beatCount)',
                      style: GoogleFonts.fredoka(
                        fontSize: 16,
                        color: PerceptionConfig.warmIvory,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (_phase == 'tap' && _tapTimestamps.length >= 2)
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: PerceptionConfig.accentGold,
                foregroundColor: PerceptionConfig.bgCharcoal,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              onPressed: widget.disabled ? null : _submit,
              child: Text('SUBMIT EARLY (${_tapTimestamps.length} TAPS)',
                  style: GoogleFonts.fredoka(fontWeight: FontWeight.w600)),
            ),
        ],
      ),
    );
  }
}
