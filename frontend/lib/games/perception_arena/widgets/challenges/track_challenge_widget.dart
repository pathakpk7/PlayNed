import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config/perception_config.dart';

class TrackChallengeWidget extends StatefulWidget {
  final Map<String, dynamic> roundSpec;
  final bool disabled;
  final Map<String, dynamic>? revealDetails;
  final void Function(Map<String, dynamic> answer, int responseTimeMs) onSubmit;

  const TrackChallengeWidget({
    super.key,
    required this.roundSpec,
    required this.onSubmit,
    this.revealDetails,
    this.disabled = false,
  });

  @override
  State<TrackChallengeWidget> createState() => _TrackChallengeWidgetState();
}

class _TrackChallengeWidgetState extends State<TrackChallengeWidget> with SingleTickerProviderStateMixin {
  late AnimationController _anim;
  final Stopwatch _stopwatch = Stopwatch();
  double _predictedX = 0.6;
  bool _animationDone = false;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
    _anim.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _animationDone = true);
        if (!_stopwatch.isRunning) _stopwatch.start();
      }
    });
    _startRound();
  }

  @override
  void didUpdateWidget(covariant TrackChallengeWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.roundSpec['roundIndex'] != widget.roundSpec['roundIndex']) {
      _startRound();
    }
  }

  void _startRound() {
    _stopwatch.reset();
    _animationDone = false;
    _predictedX = 0.60;
    _anim.forward(from: 0);
  }

  @override
  void dispose() {
    _anim.dispose();
    _stopwatch.stop();
    super.dispose();
  }

  void _updateFromLocalOffset(Offset pos, Size size) {
    if (widget.disabled || widget.revealDetails != null) return;
    setState(() {
      _predictedX = (pos.dx / size.width).clamp(0.05, 0.95);
    });
  }

  void _submit() {
    if (widget.disabled || !_animationDone || widget.revealDetails != null) return;
    _stopwatch.stop();
    final floorY = ((widget.roundSpec['floorY'] ?? 0.56) as num).toDouble();
    widget.onSubmit(
      {'predictedX': double.parse(_predictedX.toStringAsFixed(4)), 'predictedY': floorY},
      _stopwatch.elapsedMilliseconds,
    );
  }

  @override
  Widget build(BuildContext context) {
    final visiblePath = (widget.roundSpec['visiblePath'] as List<dynamic>? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final obstacles = (widget.roundSpec['obstacles'] as List<dynamic>? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final floorY = ((widget.roundSpec['floorY'] ?? 0.56) as num).toDouble();
    final windAx = ((widget.roundSpec['windAx'] ?? 0.0) as num).toDouble();

    final revealPath = (widget.revealDetails?['fullPath'] as List<dynamic>?)
        ?.map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final targetX = (widget.revealDetails?['targetX'] as num?)?.toDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                _animationDone
                    ? 'Tap or drag the landing zone marker where the projectile lands.'
                    : 'Tracking initial launch trajectory...',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: PerceptionConfig.warmIvory,
                ),
              ),
            ),
            if (windAx.abs() > 0.01)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: PerceptionConfig.sky.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: PerceptionConfig.sky.withOpacity(0.4)),
                ),
                child: Text(
                  windAx > 0 ? 'Wind →' : '← Wind',
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: PerceptionConfig.sky,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        AspectRatio(
          aspectRatio: 1.61,
          child: LayoutBuilder(
            builder: (ctx, constraints) {
              final arenaSize = Size(constraints.maxWidth, constraints.maxHeight);
              return GestureDetector(
                onTapDown: (d) => _updateFromLocalOffset(d.localPosition, arenaSize),
                onHorizontalDragUpdate: (d) => _updateFromLocalOffset(d.localPosition, arenaSize),
                child: Container(
                  decoration: BoxDecoration(
                    color: PerceptionConfig.bgCharcoal,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: PerceptionConfig.borderSubtle, width: 1.5),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: AnimatedBuilder(
                      animation: _anim,
                      builder: (_, __) => CustomPaint(
                        painter: _TrackArenaPainter(
                          visiblePath: visiblePath,
                          obstacles: obstacles,
                          floorY: floorY,
                          progress: _anim.value,
                          predictedX: _predictedX,
                          showMarker: _animationDone || widget.revealDetails != null,
                          revealPath: revealPath,
                          targetX: targetX,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        if (_animationDone && widget.revealDetails == null) ...[
          Row(
            children: [
              Text('0%', style: GoogleFonts.inter(fontSize: 11, color: PerceptionConfig.mutedIvory)),
              Expanded(
                child: Slider(
                  value: _predictedX,
                  min: 0.05,
                  max: 0.95,
                  activeColor: PerceptionConfig.accentGold,
                  onChanged: widget.disabled ? null : (v) => setState(() => _predictedX = v),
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
            icon: const Icon(Icons.my_location_rounded, size: 18),
            label: Text(
              'LOCK LANDING AT ${(_predictedX * 100).toStringAsFixed(0)}%',
              style: GoogleFonts.fredoka(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ],
    );
  }
}

class _TrackArenaPainter extends CustomPainter {
  final List<Map<String, dynamic>> visiblePath;
  final List<Map<String, dynamic>> obstacles;
  final double floorY;
  final double progress;
  final double predictedX;
  final bool showMarker;
  final List<Map<String, dynamic>>? revealPath;
  final double? targetX;

  _TrackArenaPainter({
    required this.visiblePath,
    required this.obstacles,
    required this.floorY,
    required this.progress,
    required this.predictedX,
    required this.showMarker,
    this.revealPath,
    this.targetX,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final normFloor = (floorY / 0.62) * size.height;

    // Floor line
    canvas.drawLine(
      Offset(0, normFloor),
      Offset(size.width, normFloor),
      Paint()
        ..color = PerceptionConfig.warmIvory.withOpacity(0.35)
        ..strokeWidth = 2,
    );

    // Obstacles
    for (final obs in obstacles) {
      final ox = ((obs['x'] ?? 0) as num).toDouble() * size.width;
      final oy = (((obs['y'] ?? 0) as num).toDouble() / 0.62) * size.height;
      final ow = ((obs['w'] ?? 0.04) as num).toDouble() * size.width;
      final oh = (((obs['h'] ?? 0.09) as num).toDouble() / 0.62) * size.height;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(ox, oy, ow, oh), const Radius.circular(4)),
        Paint()..color = const Color(0xFFFB7185).withOpacity(0.8),
      );
    }

    // Visible trajectory
    if (visiblePath.isNotEmpty) {
      final maxIdx = math.max(1, (visiblePath.length * progress).round()).clamp(1, visiblePath.length);
      final path = Path();
      for (int i = 0; i < maxIdx; i++) {
        final px = ((visiblePath[i]['x'] ?? 0) as num).toDouble() * size.width;
        final py = (((visiblePath[i]['y'] ?? 0) as num).toDouble() / 0.62) * size.height;
        if (i == 0) {
          path.moveTo(px, py);
        } else {
          path.lineTo(px, py);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = PerceptionConfig.sky
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6,
      );

      if (progress < 1.0) {
        final cur = visiblePath[maxIdx - 1];
        final cx = ((cur['x'] ?? 0) as num).toDouble() * size.width;
        final cy = (((cur['y'] ?? 0) as num).toDouble() / 0.62) * size.height;
        canvas.drawCircle(Offset(cx, cy), 7, Paint()..color = PerceptionConfig.accentGold);
      }
    }

    // Reveal full path & error
    if (revealPath != null && revealPath!.isNotEmpty) {
      final full = Path();
      for (int i = 0; i < revealPath!.length; i++) {
        final px = ((revealPath![i]['x'] ?? 0) as num).toDouble() * size.width;
        final py = (((revealPath![i]['y'] ?? 0) as num).toDouble() / 0.62) * size.height;
        if (i == 0) {
          full.moveTo(px, py);
        } else {
          full.lineTo(px, py);
        }
      }
      canvas.drawPath(
        full,
        Paint()
          ..color = PerceptionConfig.emerald.withOpacity(0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
    }

    if (showMarker) {
      final mx = predictedX * size.width;
      canvas.drawCircle(Offset(mx, normFloor), 9, Paint()..color = PerceptionConfig.accentGold);
      canvas.drawLine(
        Offset(mx, normFloor - 18),
        Offset(mx, normFloor + 10),
        Paint()
          ..color = PerceptionConfig.accentGold
          ..strokeWidth = 2.5,
      );
    }

    if (targetX != null) {
      final tx = targetX! * size.width;
      canvas.drawCircle(Offset(tx, normFloor), 9, Paint()..color = PerceptionConfig.emerald);
      canvas.drawLine(
        Offset(predictedX * size.width, normFloor),
        Offset(tx, normFloor),
        Paint()
          ..color = PerceptionConfig.coral
          ..strokeWidth = 3,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TrackArenaPainter oldDelegate) => true;
}
