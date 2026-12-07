import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config/perception_config.dart';

class CountChallengeWidget extends StatefulWidget {
  final Map<String, dynamic> roundSpec;
  final bool disabled;
  final void Function(Map<String, dynamic> answer, int responseTimeMs) onSubmit;

  const CountChallengeWidget({
    super.key,
    required this.roundSpec,
    required this.onSubmit,
    this.disabled = false,
  });

  @override
  State<CountChallengeWidget> createState() => _CountChallengeWidgetState();
}

class _CountChallengeWidgetState extends State<CountChallengeWidget> {
  static const List<Color> _palette = [
    Color(0xFFD5A84B),
    Color(0xFF38BDF8),
    Color(0xFF22C55E),
    Color(0xFFFB7185),
    Color(0xFFA855F7),
  ];

  bool _showingItems = true;
  Timer? _hideTimer;
  final Stopwatch _stopwatch = Stopwatch();
  final TextEditingController _controller = TextEditingController();
  int _estimate = 15;

  @override
  void initState() {
    super.initState();
    _initRound();
  }

  @override
  void didUpdateWidget(covariant CountChallengeWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.roundSpec['roundIndex'] != widget.roundSpec['roundIndex']) {
      _initRound();
    }
  }

  void _initRound() {
    _hideTimer?.cancel();
    _stopwatch.reset();
    final items = (widget.roundSpec['items'] as List<dynamic>? ?? []);
    _estimate = math.max(1, (items.length * 0.85).round());
    _controller.text = '';
    _showingItems = true;

    final exposureMs = (widget.roundSpec['exposureMs'] ?? 1600) as int;
    _hideTimer = Timer(Duration(milliseconds: exposureMs), () {
      if (!mounted) return;
      setState(() {
        _showingItems = false;
      });
      _stopwatch.start();
    });
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _stopwatch.stop();
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (widget.disabled || _showingItems) return;
    final parsed = int.tryParse(_controller.text.trim()) ?? _estimate;
    _stopwatch.stop();
    widget.onSubmit({'estimate': parsed.clamp(0, 500)}, _stopwatch.elapsedMilliseconds);
  }

  @override
  Widget build(BuildContext context) {
    final items = (widget.roundSpec['items'] as List<dynamic>? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final prompt = widget.roundSpec['prompt']?.toString() ?? 'Estimate the number of objects.';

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
          aspectRatio: 1.5,
          child: Container(
            decoration: BoxDecoration(
              color: PerceptionConfig.bgCharcoal,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: _showingItems
                    ? PerceptionConfig.accentGold.withOpacity(0.6)
                    : PerceptionConfig.borderSubtle,
                width: 1.5,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: _showingItems
                  ? CustomPaint(
                      painter: _CountItemsPainter(items: items, palette: _palette),
                      child: Align(
                        alignment: Alignment.topRight,
                        child: Container(
                          margin: const EdgeInsets.all(10),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'OBSERVE',
                            style: GoogleFonts.inter(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2,
                              color: PerceptionConfig.accentGold,
                            ),
                          ),
                        ),
                      ),
                    )
                  : Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.visibility_off_outlined,
                                size: 32, color: PerceptionConfig.accentGold),
                            const SizedBox(height: 10),
                            Text(
                              'Objects Hidden — Enter Your Count',
                              style: GoogleFonts.fredoka(
                                fontSize: 18,
                                color: PerceptionConfig.warmIvory,
                              ),
                            ),
                            const SizedBox(height: 14),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 260),
                              child: Row(
                                children: [
                                  IconButton.outlined(
                                    onPressed: widget.disabled
                                        ? null
                                        : () {
                                            final cur = int.tryParse(_controller.text) ?? _estimate;
                                            final next = math.max(0, cur - 1);
                                            setState(() {
                                              _estimate = next;
                                              _controller.text = '$next';
                                            });
                                          },
                                    icon: const Icon(Icons.remove, color: PerceptionConfig.warmIvory),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextField(
                                      controller: _controller,
                                      enabled: !widget.disabled,
                                      keyboardType: TextInputType.number,
                                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                      textAlign: TextAlign.center,
                                      autofocus: true,
                                      onSubmitted: (_) => _submit(),
                                      style: GoogleFonts.fredoka(
                                        fontSize: 24,
                                        color: PerceptionConfig.accentGold,
                                      ),
                                      decoration: InputDecoration(
                                        hintText: '$_estimate',
                                        hintStyle: GoogleFonts.fredoka(
                                          color: PerceptionConfig.mutedIvory.withOpacity(0.5),
                                        ),
                                        filled: true,
                                        fillColor: PerceptionConfig.surfaceCard,
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(12),
                                          borderSide: const BorderSide(color: PerceptionConfig.borderSubtle),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  IconButton.outlined(
                                    onPressed: widget.disabled
                                        ? null
                                        : () {
                                            final cur = int.tryParse(_controller.text) ?? _estimate;
                                            final next = math.min(500, cur + 1);
                                            setState(() {
                                              _estimate = next;
                                              _controller.text = '$next';
                                            });
                                          },
                                    icon: const Icon(Icons.add, color: PerceptionConfig.warmIvory),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: PerceptionConfig.accentGold,
                                foregroundColor: PerceptionConfig.bgCharcoal,
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                              ),
                              onPressed: widget.disabled ? null : _submit,
                              icon: const Icon(Icons.check_rounded, size: 18),
                              label: Text(
                                'SUBMIT ESTIMATE',
                                style: GoogleFonts.fredoka(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CountItemsPainter extends CustomPainter {
  final List<Map<String, dynamic>> items;
  final List<Color> palette;

  _CountItemsPainter({required this.items, required this.palette});

  @override
  void paint(Canvas canvas, Size size) {
    for (final item in items) {
      final x = ((item['x'] ?? 0.5) as num).toDouble() * size.width;
      final y = ((item['y'] ?? 0.5) as num).toDouble() * size.height;
      final radius = ((item['size'] ?? 0.04) as num).toDouble() * math.min(size.width, size.height) * 0.55;
      final colorIdx = (item['colorIndex'] ?? 0) as int;
      final color = palette[colorIdx % palette.length];
      final shape = item['shape']?.toString() ?? 'circle';
      final isDistractor = item['isDistractor'] == true;

      if (isDistractor || shape == 'diamond_outline') {
        final p = Paint()
          ..color = Colors.white.withOpacity(0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6;
        final path = Path()
          ..moveTo(x, y - radius)
          ..lineTo(x + radius, y)
          ..lineTo(x, y + radius)
          ..lineTo(x - radius, y)
          ..close();
        canvas.drawPath(path, p);
      } else if (shape == 'rounded_square') {
        final p = Paint()..color = color;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(x, y), width: radius * 1.9, height: radius * 1.9),
            Radius.circular(radius * 0.35),
          ),
          p,
        );
      } else {
        final p = Paint()..color = color;
        canvas.drawCircle(Offset(x, y), radius, p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CountItemsPainter oldDelegate) => oldDelegate.items != items;
}
