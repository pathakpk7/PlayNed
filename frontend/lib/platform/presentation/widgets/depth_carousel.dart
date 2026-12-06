import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';
import 'playned_glyph.dart';

/// Flutter port of the React Bits <DepthCarousel /> component, adapted with
/// PlayNed's Claymorphism + Neumorphism + Skeuomorphism controls.
///
/// Stacks cards along a 3D depth rail with perspective foreshortening, lateral
/// spread, Y-axis edge tilt, depth-based brightness/tint/blur falloff, drag
/// with velocity projection, wheel/keyboard navigation, dot indicators, and arrows.
class DepthCarousel<T> extends StatefulWidget {
  final List<T> items;
  final Widget Function(BuildContext context, T item, int index, bool isFocused)
      itemBuilder;
  final double cardWidth;
  final double cardHeight;
  final double radius;
  final Color tint;
  final double depth;
  final double spread;
  final double tilt;
  final AxisDirection tiltDirection;
  final double perspective;
  final int visibleCards;
  final double falloff;
  final double blur;
  final Duration duration;
  final Curve curve;
  final bool autoplay;
  final Duration autoplayDelay;
  final bool loop;
  final bool showControls;
  final bool showIndicators;
  final void Function(int index, T item)? onChange;
  final void Function(int index, T item)? onFocusedCardTap;

  const DepthCarousel({
    super.key,
    required this.items,
    required this.itemBuilder,
    this.cardWidth = 300,
    this.cardHeight = 380,
    this.radius = 22,
    this.tint = const Color(0xFF05060A),
    this.depth = 220,
    this.spread = 90,
    this.tilt = 22,
    this.tiltDirection = AxisDirection.right,
    this.perspective = 1400,
    this.visibleCards = 4,
    this.falloff = 0.2,
    this.blur = 6,
    this.duration = const Duration(milliseconds: 700),
    this.curve = Curves.easeOutCubic,
    this.autoplay = false,
    this.autoplayDelay = const Duration(milliseconds: 3200),
    this.loop = true,
    this.showControls = true,
    this.showIndicators = true,
    this.onChange,
    this.onFocusedCardTap,
  });

  @override
  State<DepthCarousel<T>> createState() => _DepthCarouselState<T>();
}

class _DepthCarouselState<T> extends State<DepthCarousel<T>>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Animation<double>? _posAnim;

  double _pos = 0.0;
  int _active = 0;

  // Pointer drag state (interruptible mid-flight)
  double? _dragStartPos;
  bool _isHovered = false;
  bool _isFocused = false;
  Timer? _autoTimer;
  Timer? _wheelSnapTimer;
  double _wheelTarget = 0.0;
  bool _wheelActive = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..addListener(() {
        if (_posAnim != null) {
          setState(() {
            _pos = _posAnim!.value;
          });
        }
      })
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && widget.items.isNotEmpty) {
          final n = widget.items.length;
          if (widget.loop && n > 0) {
            setState(() {
              _pos = ((_pos % n) + n) % n;
            });
          }
        }
      });

    _syncAutoplay();
  }

  @override
  void didUpdateWidget(covariant DepthCarousel<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _controller.duration = widget.duration;
    }
    if (oldWidget.items.length != widget.items.length) {
      _controller.stop();
      final maxIdx = math.max(0, widget.items.length - 1);
      _active = _active.clamp(0, maxIdx);
      _pos = _active.toDouble();
    }
    if (oldWidget.autoplay != widget.autoplay ||
        oldWidget.autoplayDelay != widget.autoplayDelay ||
        oldWidget.items.length != widget.items.length) {
      _syncAutoplay();
    }
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    _wheelSnapTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _syncAutoplay() {
    _autoTimer?.cancel();
    _autoTimer = null;
    if (!widget.autoplay || widget.items.length < 2) return;

    final delayMs = math.max(widget.autoplayDelay.inMilliseconds, 600);
    _autoTimer = Timer.periodic(Duration(milliseconds: delayMs), (_) {
      if (!mounted || _isHovered || _isFocused) return;
      navigateBy(1);
    });
  }

  void _tweenTo(double target, {bool animate = true}) {
    _wheelSnapTimer?.cancel();
    _wheelActive = false;
    _controller.duration = widget.duration;
    _controller.stop();
    if (!animate) {
      final n = widget.items.length;
      setState(() {
        _pos = (widget.loop && n > 0) ? ((target % n) + n) % n : target;
      });
      return;
    }

    _posAnim = Tween<double>(begin: _pos, end: target).animate(
      CurvedAnimation(parent: _controller, curve: widget.curve),
    );
    _controller
      ..reset()
      ..forward();
  }

  void _handleWheelDelta(double rawDelta, double stepPx, int count) {
    if (count <= 1 || stepPx <= 0 || rawDelta.abs() < 0.05) return;
    _dragStartPos = null;
    if (!_wheelActive) {
      _wheelTarget = _pos;
      _wheelActive = true;
    }
    _wheelTarget += rawDelta / stepPx;

    _controller.stop();
    _controller.duration = const Duration(milliseconds: 170);
    _posAnim = Tween<double>(begin: _pos, end: _wheelTarget).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _controller
      ..reset()
      ..forward();

    final idx = widget.loop
        ? ((_wheelTarget.round() % count) + count) % count
        : _wheelTarget.round().clamp(0, count - 1);
    if (idx != _active) {
      setState(() => _active = idx);
      widget.onChange?.call(idx, widget.items[idx]);
    }

    _wheelSnapTimer?.cancel();
    _wheelSnapTimer = Timer(const Duration(milliseconds: 220), () {
      if (mounted && _wheelActive && _dragStartPos == null) {
        final targetIdx = _wheelTarget.round();
        _wheelActive = false;
        setFocus(targetIdx, animate: true);
      }
    });
  }

  void setFocus(int rawIndex, {bool animate = true}) {
    final n = widget.items.length;
    if (n == 0) return;

    final idx = widget.loop
        ? ((rawIndex % n) + n) % n
        : rawIndex.clamp(0, n - 1);

    double delta = idx - _pos;
    if (widget.loop && n > 1) {
      delta = ((delta % n) + n) % n;
      if (delta > n / 2) delta -= n;
    }

    _tweenTo(_pos + delta, animate: animate);

    if (idx != _active) {
      setState(() => _active = idx);
      widget.onChange?.call(idx, widget.items[idx]);
    }
  }

  void navigateBy(int step) => setFocus(_active + step, animate: true);

  double _relativeOffset(int index, double pos, int count) {
    double d = index - pos;
    if (widget.loop && count > 1) {
      d = ((d % count) + count) % count;
      if (d > count / 2) d -= count;
    }
    return d;
  }

  double _computeScale(double availableWidth) {
    final needed = widget.cardWidth + widget.spread.abs() * 2 + 120;
    return (availableWidth / needed).clamp(0.45, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.items.length;
    if (count == 0) {
      return const SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth.isFinite ? constraints.maxWidth : 900.0;
        final sc = _computeScale(maxW);
        final stageHeight = math.max(widget.cardHeight * sc + 88, 340.0);
        final dir = widget.tiltDirection == AxisDirection.left ? -1.0 : 1.0;
        final stepPx = math.max(widget.cardWidth * 0.55 * sc, 40.0);

        // Painter's order: draw deepest / furthest back cards first, active front card last
        final sortedIndices = List<int>.generate(count, (i) => i)
          ..sort((a, b) {
            final da = _relativeOffset(a, _pos, count);
            final db = _relativeOffset(b, _pos, count);
            // Cards behind (d > 0) sorted from largest d to smallest d;
            // cards slightly in front (d < 0) paint underneath d ~ 0 only if further away
            return db.compareTo(da);
          });

        return Focus(
          onFocusChange: (focused) => _isFocused = focused,
          onKeyEvent: (_, event) {
            if (event is KeyDownEvent) {
              if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
                navigateBy(-1);
                return KeyEventResult.handled;
              }
              if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
                navigateBy(1);
                return KeyEventResult.handled;
              }
            }
            return KeyEventResult.ignored;
          },
          child: MouseRegion(
            cursor: count > 1
                ? (_dragStartPos != null
                    ? SystemMouseCursors.grabbing
                    : SystemMouseCursors.grab)
                : SystemMouseCursors.basic,
            onEnter: (_) => _isHovered = true,
            onExit: (_) => _isHovered = false,
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerSignal: count > 1
                  ? (event) {
                      if (event is PointerScrollEvent) {
                        final dx = event.scrollDelta.dx;
                        final dy = event.scrollDelta.dy;
                        final signed = dx.abs() >= dy.abs() ? dx : dy;
                        if (signed.abs() < 0.05) return;
                        GestureBinding.instance.pointerSignalResolver.register(
                          event,
                          (resolved) {
                            if (!mounted) return;
                            final scroll = resolved as PointerScrollEvent;
                            final sdx = scroll.scrollDelta.dx;
                            final sdy = scroll.scrollDelta.dy;
                            final delta =
                                sdx.abs() >= sdy.abs() ? sdx : sdy;
                            _handleWheelDelta(delta, stepPx, count);
                          },
                        );
                      } else if (event is PointerScrollInertiaCancelEvent) {
                        _wheelSnapTimer?.cancel();
                        _wheelActive = false;
                      }
                    }
                  : null,
              onPointerPanZoomStart: count > 1
                  ? (_) {
                      _wheelSnapTimer?.cancel();
                      _wheelActive = false;
                      _controller.stop();
                    }
                  : null,
              onPointerPanZoomUpdate: count > 1
                  ? (event) {
                      final dx = event.localPanDelta.dx;
                      final dy = event.localPanDelta.dy;
                      final pan = dx.abs() >= dy.abs() ? -dx : -dy;
                      if (pan.abs() < 0.05) return;
                      setState(() {
                        _pos = _pos + (pan / stepPx);
                      });
                    }
                  : null,
              onPointerPanZoomEnd: count > 1
                  ? (_) => setFocus(_pos.round(), animate: true)
                  : null,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: count > 1
                    ? (_) {
                        _wheelSnapTimer?.cancel();
                        _wheelActive = false;
                        _controller.stop();
                        setState(() => _dragStartPos = _pos);
                      }
                    : null,
                onHorizontalDragUpdate: count > 1
                    ? (details) {
                        if (_dragStartPos == null) return;
                        setState(() {
                          _pos = _pos - (details.delta.dx / stepPx);
                        });
                      }
                    : null,
                onHorizontalDragEnd: count > 1
                    ? (details) {
                        _dragStartPos = null;
                        final vx = details.velocity.pixelsPerSecond.dx / 1000.0;
                        final projected = _pos - (vx * 180) / stepPx;
                        setFocus(projected.round(), animate: true);
                      }
                    : null,
                onHorizontalDragCancel: () {
                  if (_dragStartPos != null) {
                    _dragStartPos = null;
                    setFocus(_pos.round(), animate: true);
                  }
                },
              child: Semantics(
                label: 'Depth carousel',
                child: SizedBox(
                  width: double.infinity,
                  height: stageHeight,
                  child: Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      // 3D Stacked Cards
                      ...sortedIndices.map((i) {
                        final item = widget.items[i];
                        final d = _relativeOffset(i, _pos, count);
                        final back = math.max(0.0, d);
                        final az = d.abs();
                        final shown = az <= widget.visibleCards + 0.5;

                        final tz = -widget.depth * d;
                        final tx = dir * widget.spread * d;
                        final ryDeg = dir * widget.tilt * d.clamp(0.0, 1.0);
                        final ryRad = ryDeg * math.pi / 180.0;

                        double opacity = d < 0 ? math.max(0.0, 1.0 + d) : 1.0;
                        if (!shown) opacity = 0.0;

                        final brightness = math.max(0.15, 1.0 - back * widget.falloff);
                        final blurPx = widget.blur > 0
                            ? math.min(
                                widget.blur,
                                (back / math.max(1, widget.visibleCards)) * widget.blur,
                              )
                            : 0.0;
                        final tintOpacity =
                            (back * widget.falloff * 1.25).clamp(0.0, 0.86);

                        final interactive = shown && opacity > 0.05;

                        final matrix = Matrix4.identity()
                          ..setEntry(3, 2, -1.0 / widget.perspective)
                          ..scale(sc, sc, 1.0)
                          ..translate(tx, 0.0, tz)
                          ..rotateY(ryRad);

                        Widget cardBody = SizedBox(
                          width: widget.cardWidth,
                          height: widget.cardHeight,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(widget.radius),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                widget.itemBuilder(context, item, i, i == _active),
                                if (tintOpacity > 0.01)
                                  IgnorePointer(
                                    child: Container(
                                      color: widget.tint.withOpacity(
                                        (tintOpacity + (1.0 - brightness) * 0.35)
                                            .clamp(0.0, 0.88),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );

                        if (blurPx > 0.35) {
                          cardBody = ImageFiltered(
                            imageFilter: ImageFilter.blur(
                              sigmaX: blurPx,
                              sigmaY: blurPx,
                            ),
                            child: cardBody,
                          );
                        }

                        return KeyedSubtree(
                          key: ValueKey('depth-card-$i'),
                          child: IgnorePointer(
                            ignoring: !interactive,
                            child: Opacity(
                              opacity: opacity.clamp(0.0, 1.0),
                              child: Transform(
                                alignment: Alignment.center,
                                transform: matrix,
                                child: GestureDetector(
                                  behavior: HitTestBehavior.translucent,
                                  onTap: () {
                                    if (i == _active) {
                                      widget.onFocusedCardTap?.call(i, item);
                                    } else {
                                      setFocus(i, animate: true);
                                    }
                                  },
                                  // Block direct inner taps on non-focused cards so clicking
                                  // a stacked card cleanly focuses it first!
                                  child: AbsorbPointer(
                                    absorbing: i != _active,
                                    child: cardBody,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),

                      // Previous / Next Arrows
                      if (widget.showControls && count > 1) ...[
                        Positioned(
                          left: 12,
                          child: _DepthArrowButton(
                            glyph: PlayNedIconType.chevronLeft,
                            tooltip: 'Previous slide',
                            onTap: () => navigateBy(-1),
                          ),
                        ),
                        Positioned(
                          right: 12,
                          child: _DepthArrowButton(
                            glyph: PlayNedIconType.chevronRight,
                            tooltip: 'Next slide',
                            onTap: () => navigateBy(1),
                          ),
                        ),
                      ],

                      // Expanding Pill Dot Indicators
                      if (widget.showIndicators && count > 1)
                        Positioned(
                          bottom: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 7),
                            decoration: PlayNedTokens.neuDecoration(
                              recessed: true,
                              color: PlayNedTokens.surfaceRecessed.withOpacity(0.88),
                              radius: PlayNedTokens.radiusPill,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: List.generate(count, (i) {
                                final isAct = _active == i;
                                return GestureDetector(
                                  onTap: () => setFocus(i, animate: true),
                                  child: AnimatedContainer(
                                    duration: PlayNedTokens.animDoherty,
                                    curve: PlayNedTokens.animSlowInOut,
                                    margin: const EdgeInsets.symmetric(horizontal: 4),
                                    width: isAct ? 22 : 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: isAct
                                          ? PlayNedTokens.brandGold
                                          : PlayNedTokens.textMuted.withOpacity(0.4),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            ),
          ),
        );
      },
    );
  }
}

class _DepthArrowButton extends StatefulWidget {
  final PlayNedIconType glyph;
  final String tooltip;
  final VoidCallback onTap;

  const _DepthArrowButton({
    required this.glyph,
    required this.tooltip,
    required this.onTap,
  });

  @override
  State<_DepthArrowButton> createState() => _DepthArrowButtonState();
}

class _DepthArrowButtonState extends State<_DepthArrowButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: PlayNedTokens.animMicro,
            curve: PlayNedTokens.animSlowInOut,
            width: 46,
            height: 46,
            decoration: PlayNedTokens.clayDecoration(
              color: _hovered
                  ? PlayNedTokens.brandGold
                  : PlayNedTokens.surfaceElevated,
              accentRim: _hovered
                  ? PlayNedTokens.brandGoldBright
                  : PlayNedTokens.borderBright,
              radius: 23,
              depth: 4,
              isHovered: _hovered,
            ),
            child: Center(
              child: PlayNedGlyph(
                widget.glyph,
                size: 20,
                color: _hovered
                    ? PlayNedTokens.textInverse
                    : PlayNedTokens.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
