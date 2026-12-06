import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';
import 'playned_glyph.dart';

enum FlexPreset { liquid, ribbon, vortex, arch }

enum FlexIntro { rise, bloom, spin, deal, none }

enum FlexCurl { twist, rise, fall }

enum FlexCardFit { natural, portrait, square, landscape }

class _PresetConfig {
  final double lensWidth;
  final double lensHeight;
  final double tilt;
  final double roundness;
  final double bend;
  final double reach;
  final FlexCurl curl;
  final double dispersion;
  final double liquid;
  final bool followCursor;

  const _PresetConfig({
    required this.lensWidth,
    required this.lensHeight,
    required this.tilt,
    required this.roundness,
    required this.bend,
    required this.reach,
    required this.curl,
    required this.dispersion,
    required this.liquid,
    required this.followCursor,
  });
}

const Map<FlexPreset, _PresetConfig> _flexPresets = {
  FlexPreset.liquid: _PresetConfig(
    lensWidth: 0.74,
    lensHeight: 1.18,
    tilt: 62,
    roundness: 1,
    bend: 0.34,
    reach: 0.38,
    curl: FlexCurl.twist,
    dispersion: 0.45,
    liquid: 0,
    followCursor: false,
  ),
  FlexPreset.ribbon: _PresetConfig(
    lensWidth: 0.80,
    lensHeight: 0.80,
    tilt: 0,
    roundness: 1,
    bend: 0.34,
    reach: 0.34,
    curl: FlexCurl.twist,
    dispersion: 0.40,
    liquid: 0,
    followCursor: false,
  ),
  FlexPreset.vortex: _PresetConfig(
    lensWidth: 0.70,
    lensHeight: 0.95,
    tilt: 30,
    roundness: 1,
    bend: 0.46,
    reach: 0.30,
    curl: FlexCurl.twist,
    dispersion: 0.50,
    liquid: 0,
    followCursor: false,
  ),
  FlexPreset.arch: _PresetConfig(
    lensWidth: 0.80,
    lensHeight: 0.80,
    tilt: 0,
    roundness: 1,
    bend: 0.30,
    reach: 0.36,
    curl: FlexCurl.rise,
    dispersion: 0.40,
    liquid: 0,
    followCursor: false,
  ),
};

class FlexCarouselItemData {
  final String title;
  final String? subtitle;
  final String? alt;

  const FlexCarouselItemData({
    required this.title,
    this.subtitle,
    this.alt,
  });
}

/// Flutter port of the React Bits <FlexCarousel /> component for Laptop & Tablet views.
///
/// Features horizontal infinite-loop track with elliptical glass-lens bend (`liquid`,
/// `ribbon`, `vortex`, `arch`), velocity squeeze (`squeeze: 0.2`), chromatic edge rim
/// dispersion, `rise`/`bloom`/`spin`/`deal` staggered intro, click-to-center &
/// `focusOnClick` parting animation, wheel/drag/keyboard navigation, and animated
/// rolling `<Digits />` caption counter (`01 / 15`).
class FlexCarousel<T> extends StatefulWidget {
  final List<T> items;
  final Widget Function(BuildContext context, T item, int index, bool isCentered, bool isFocusOpen)
      itemBuilder;
  final FlexCarouselItemData Function(T item, int index) metadataBuilder;
  final FlexPreset preset;
  final FlexIntro intro;
  final FlexCardFit fit;
  final double cardHeight;
  final double gap;
  final double radius;
  final double? lensWidth;
  final double? lensHeight;
  final double? tilt;
  final double? roundness;
  final double? bend;
  final double? reach;
  final FlexCurl? curl;
  final double? dispersion;
  final double? liquid;
  final bool? followCursor;
  final double squeeze;
  final bool focusOnClick;
  final bool autoplay;
  final double interval;
  final bool captions;
  final double stageHeight;
  final void Function(int index, T item)? onChange;
  final void Function(int index, T item)? onSelect;

  const FlexCarousel({
    super.key,
    required this.items,
    required this.itemBuilder,
    required this.metadataBuilder,
    this.preset = FlexPreset.liquid,
    this.intro = FlexIntro.rise,
    this.fit = FlexCardFit.natural,
    this.cardHeight = 0.56,
    this.gap = 14,
    this.radius = 24,
    this.lensWidth,
    this.lensHeight,
    this.tilt,
    this.roundness,
    this.bend,
    this.reach,
    this.curl,
    this.dispersion,
    this.liquid,
    this.followCursor,
    this.squeeze = 0.2,
    this.focusOnClick = true,
    this.autoplay = false,
    this.interval = 4.0,
    this.captions = true,
    this.stageHeight = 520,
    this.onChange,
    this.onSelect,
  });

  @override
  State<FlexCarousel<T>> createState() => _FlexCarouselState<T>();
}

class _FlexCarouselState<T> extends State<FlexCarousel<T>>
    with TickerProviderStateMixin {
  late final AnimationController _posController;
  late final AnimationController _introController;
  late final AnimationController _focusController;

  Animation<double>? _posAnim;
  double _pos = 0.0;
  int _active = 0;
  double _energy = 0.0;
  double _focusAmt = 0.0;
  bool _focusOpen = false;
  int _focusedIndex = -1;

  double? _dragStartPos;
  bool _hovered = false;
  bool _focused = false;
  Offset _pointerRel = Offset.zero;
  Timer? _autoTimer;
  Timer? _wheelSnapTimer;
  double _wheelTarget = 0.0;
  bool _wheelActive = false;

  double _wrap(double value, double size) {
    if (size <= 0) return value;
    return ((((value + size / 2) % size) + size) % size) - size / 2;
  }

  _PresetConfig get _cfg {
    final base = _flexPresets[widget.preset] ?? _flexPresets[FlexPreset.liquid]!;
    return _PresetConfig(
      lensWidth: widget.lensWidth ?? base.lensWidth,
      lensHeight: widget.lensHeight ?? base.lensHeight,
      tilt: widget.tilt ?? base.tilt,
      roundness: widget.roundness ?? base.roundness,
      bend: widget.bend ?? base.bend,
      reach: widget.reach ?? base.reach,
      curl: widget.curl ?? base.curl,
      dispersion: widget.dispersion ?? base.dispersion,
      liquid: widget.liquid ?? base.liquid,
      followCursor: widget.followCursor ?? base.followCursor,
    );
  }

  @override
  void initState() {
    super.initState();
    _posController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    )
      ..addListener(() {
        if (_posAnim != null) {
          setState(() {
            _pos = _posAnim!.value;
            _energy = (_posController.velocity.abs() / 1600.0).clamp(0.0, 1.0);
          });
        }
      })
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          setState(() => _energy = 0.0);
        }
      });

    final introMs = switch (widget.intro) {
      FlexIntro.rise => 560,
      FlexIntro.bloom => 480,
      FlexIntro.spin => 620,
      FlexIntro.deal => 480,
      FlexIntro.none => 0,
    };

    _introController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: math.max(1, introMs)),
      value: widget.intro == FlexIntro.none ? 1.0 : 0.0,
    )..addListener(() => setState(() {}));

    if (widget.intro != FlexIntro.none) {
      _introController.forward();
    }

    _focusController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    )..addListener(() {
        setState(() {
          _focusAmt = Curves.easeInOutCubic.transform(_focusController.value);
        });
      });

    _syncAutoplay();
  }

  @override
  void didUpdateWidget(covariant FlexCarousel<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items.length != widget.items.length) {
      final n = widget.items.length;
      if (n == 0) {
        _active = 0;
        _pos = 0;
      } else {
        _active = _active.clamp(0, n - 1);
      }
      _closeFocus();
    }
    if (oldWidget.autoplay != widget.autoplay ||
        oldWidget.interval != widget.interval ||
        oldWidget.items.length != widget.items.length) {
      _syncAutoplay();
    }
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    _wheelSnapTimer?.cancel();
    _posController.dispose();
    _introController.dispose();
    _focusController.dispose();
    super.dispose();
  }

  void _syncAutoplay() {
    _autoTimer?.cancel();
    _autoTimer = null;
    if (!widget.autoplay || widget.items.length < 2) return;
    final ms = math.max(900, (widget.interval * 1000).round());
    _autoTimer = Timer.periodic(Duration(milliseconds: ms), (_) {
      if (!mounted || _hovered || _focused || _focusOpen) return;
      _stepBy(1);
    });
  }

  void _skipIntro() {
    if (_introController.isAnimating) {
      _introController.value = 1.0;
    }
  }

  void _openFocus(int idx) {
    _focusedIndex = idx;
    _focusOpen = true;
    _focusController.forward();
  }

  bool _closeFocus() {
    if (!_focusOpen && _focusController.value == 0) return false;
    _focusOpen = false;
    _focusController.reverse();
    return true;
  }

  double _cardAspect() {
    switch (widget.fit) {
      case FlexCardFit.portrait:
        return 0.78;
      case FlexCardFit.square:
        return 0.96;
      case FlexCardFit.landscape:
        return 1.22;
      case FlexCardFit.natural:
        return 0.80;
    }
  }

  void _goToIndex(int targetIndex, double stride, {bool openAfter = false}) {
    final n = widget.items.length;
    if (n == 0 || stride <= 0) return;

    _wheelSnapTimer?.cancel();
    _wheelActive = false;

    final idx = ((targetIndex % n) + n) % n;
    final totalSpan = n * stride;
    final targetPx = idx * stride;
    final delta = _wrap(targetPx - _pos, totalSpan);
    final goal = _pos + delta;

    _posController.stop();
    _posController.duration = const Duration(milliseconds: 520);
    _posAnim = Tween<double>(begin: _pos, end: goal).animate(
      CurvedAnimation(parent: _posController, curve: Curves.easeOutCubic),
    );
    _posController
      ..reset()
      ..forward().whenComplete(() {
        if (mounted && openAfter && widget.focusOnClick && _active == idx) {
          _openFocus(idx);
        }
      });

    if (idx != _active) {
      setState(() => _active = idx);
      widget.onChange?.call(idx, widget.items[idx]);
    }
  }

  void _snapToNearest(double stride, double totalLoop, int count) {
    final refPos = _wheelActive ? _wheelTarget : _pos;
    _wheelActive = false;
    int landingIdx = 0;
    double landingDist = double.infinity;
    for (int i = 0; i < count; i++) {
      final d = _wrap(i * stride - refPos, totalLoop).abs();
      if (d < landingDist) {
        landingDist = d;
        landingIdx = i;
      }
    }
    _goToIndex(landingIdx, stride);
  }

  void _handleWheelDelta(double rawDelta, double stride, double totalLoop, int count) {
    if (count <= 1 || stride <= 0 || rawDelta.abs() < 0.05) return;
    _skipIntro();
    _closeFocus();
    _dragStartPos = null;

    if (!_wheelActive) {
      _wheelTarget = _pos;
      _wheelActive = true;
    }
    _wheelTarget += rawDelta * 1.25;

    _posController.stop();
    _posController.duration = const Duration(milliseconds: 170);
    _posAnim = Tween<double>(begin: _pos, end: _wheelTarget).animate(
      CurvedAnimation(parent: _posController, curve: Curves.easeOutCubic),
    );
    _posController
      ..reset()
      ..forward();

    // Update active index immediately when crossing card midpoints
    int nearestIdx = _active;
    double bestDist = double.infinity;
    for (int i = 0; i < count; i++) {
      final d = _wrap(i * stride - _wheelTarget, totalLoop).abs();
      if (d < bestDist) {
        bestDist = d;
        nearestIdx = i;
      }
    }
    if (nearestIdx != _active) {
      setState(() => _active = nearestIdx);
      widget.onChange?.call(nearestIdx, widget.items[nearestIdx]);
    }

    _wheelSnapTimer?.cancel();
    _wheelSnapTimer = Timer(const Duration(milliseconds: 220), () {
      if (mounted && _wheelActive && _dragStartPos == null) {
        _snapToNearest(stride, totalLoop, count);
      }
    });
  }

  void _stepBy(int delta) {
    final n = widget.items.length;
    if (n == 0) return;
    _skipIntro();
    _closeFocus();
    final cardH = (widget.cardHeight * widget.stageHeight).clamp(240.0, 390.0);
    final cardW = cardH * _cardAspect();
    final stride = cardW + widget.gap;
    _goToIndex(_active + delta, stride);
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.items.length;
    if (count == 0) return const SizedBox.shrink();

    final cfg = _cfg;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite ? constraints.maxWidth : 1000.0;
        final height = widget.stageHeight;
        final cardH = (widget.cardHeight * height).clamp(240.0, 380.0);
        final cardW = (cardH * _cardAspect()).clamp(220.0, 310.0);
        final stride = cardW + widget.gap;
        final totalLoop = math.max(stride * count, 1.0);

        final activeMeta = widget.metadataBuilder(widget.items[_active], _active);
        final introT = _introController.value;
        final bendStrength = Curves.easeInOut.transform(introT) * (1.0 - _focusAmt);
        final focusScale = (1.14).clamp(1.0, (height * 0.78) / cardH);

        // Lens ellipse parameters matching React Bits shader math
        final halfW = math.max((cfg.lensWidth * width) / 2, 1.0);
        final halfH = math.max((cfg.lensHeight * width) / 2, 1.0);
        final angle = cfg.tilt * math.pi / 180.0;
        final ca = math.cos(angle);
        final sa = math.sin(angle);
        final exponent = 2.0 + math.pow(1.0 - cfg.roundness.clamp(0.0, 1.0), 1.5) * 10.0;
        final inner = math.max(4.0, cfg.reach * (halfW + halfH) * 0.5);
        final outer = inner * 1.6;
        final flow = cfg.bend * (halfW + halfH) * 0.30;

        // Current nearest index during drag
        int nearestIdx = 0;
        double bestDist = double.infinity;
        for (int i = 0; i < count; i++) {
          final dist = _wrap(i * stride - _pos, totalLoop).abs();
          if (dist < bestDist) {
            bestDist = dist;
            nearestIdx = i;
          }
        }
        if (nearestIdx != _active && _dragStartPos != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && nearestIdx != _active) {
              setState(() => _active = nearestIdx);
              widget.onChange?.call(nearestIdx, widget.items[nearestIdx]);
            }
          });
        }

        // Collect visible card renders along the horizontal loop
        final draws = <({int i, double rel, double cx, double cy, double scale, double alpha, double rotZ, double slopeGlow})>[];
        for (int i = 0; i < count; i++) {
          final rel = _wrap(i * stride - _pos, totalLoop);
          {
            if (rel.abs() - cardW / 2 > width * 0.65) continue;

            // Intro effect per card
            double introY = 0;
            double introX = 0;
            double introScale = 1.0;
            double introAlpha = 1.0;
            if (introT < 1.0) {
              if (widget.intro == FlexIntro.rise) {
                final delay = math.min(rel.abs() / (width * 0.6), 1.0) * 0.34;
                final local = ((introT - delay) / 0.66).clamp(0.0, 1.0);
                introAlpha = (local * 3.5).clamp(0.0, 1.0);
                introY = (1.0 - Curves.easeOutQuint.transform(local)) * 120.0;
                introScale = 0.72 + 0.28 * Curves.easeInOut.transform(local);
              } else if (widget.intro == FlexIntro.bloom) {
                final local = Curves.easeOutCubic.transform(introT);
                introAlpha = local;
                introScale = 0.90 + 0.10 * local;
              } else if (widget.intro == FlexIntro.deal) {
                final local = Curves.easeOutCubic.transform(introT);
                introX = -rel * (1.0 - local);
                introAlpha = (local * 2.5).clamp(0.0, 1.0);
              }
            }

            double x = width / 2 + rel + introX;
            double scale = (1.0 - cfg.liquid.clamp(0.0, 0.35) * _energy) *
                (1.0 - widget.squeeze.clamp(0.0, 0.45) * _energy) *
                introScale;
            double alpha = introAlpha;

            // Focus parting animation (focusOnClick)
            if (_focusAmt > 0) {
              if (i == _focusedIndex && rel.abs() < cardW) {
                scale *= 1.0 + (focusScale - 1.0) * _focusAmt;
              } else {
                final order = math.min(rel.abs() / width, 1.0) * 0.22;
                final part = Curves.easeInOutCubic.transform(
                  ((_focusAmt * 1.25 - order)).clamp(0.0, 1.0),
                );
                x += (rel >= 0 ? 1 : -1) * part * width * 0.42;
                alpha *= 1.0 - part;
              }
            }

            // Glass lens bend math (mirroring React Bits GLSL shader)
            final lensOffset = cfg.followCursor && _hovered && !_focusOpen
                ? _pointerRel
                : Offset.zero;
            final relLens = Offset((x - width / 2) - lensOffset.dx, -lensOffset.dy);
            final lx = ca * relLens.dx + sa * relLens.dy;
            final ly = -sa * relLens.dx + ca * relLens.dy;
            final kx = math.max(lx.abs() / halfW, 1e-5);
            final ky = math.max(ly.abs() / halfH, 1e-5);
            final nd = math.pow(math.pow(kx, exponent) + math.pow(ky, exponent), 1.0 / exponent).toDouble();
            final gx = math.pow(kx, exponent - 1.0) * (lx >= 0 ? 1 : -1) / halfW * math.pow(nd, 1.0 - exponent);
            final gy = math.pow(ky, exponent - 1.0) * (ly >= 0 ? 1 : -1) / halfH * math.pow(nd, 1.0 - exponent);
            final glen = math.max(math.sqrt(gx * gx + gy * gy), 1e-6);
            final edge = (nd - 1.0) / glen;
            final t = ((edge + inner) / (inner + outer)).clamp(0.0, 1.0);
            final ramp = t * t * t * (t * (t * 6.0 - 15.0) + 10.0);
            final slope = 16.0 * t * t * (1.0 - t) * (1.0 - t);

            final reachX = relLens.dx / (width * 0.5);
            final absReach = reachX.abs();
            final smoothReach = ((absReach - 0.02) / 0.28).clamp(0.0, 1.0);
            final reachWeight = smoothReach * smoothReach * (3 - 2 * smoothReach);
            final curlDir = cfg.curl == FlexCurl.rise
                ? 1.0
                : (cfg.curl == FlexCurl.fall
                    ? -1.0
                    : (reachX >= 0 ? 1.0 : -1.0));
            final side = reachWeight * curlDir;
            final liftY = -ramp * side * flow * bendStrength * 0.28;
            final tiltZ = side * slope * cfg.bend * 0.16 * bendStrength;
            final slopeGlow = (slope * cfg.dispersion * bendStrength).clamp(0.0, 1.0);

            if (alpha <= 0.01) continue;
            draws.add((
              i: i,
              rel: rel,
              cx: x,
              cy: height * 0.44 + liftY + introY,
              scale: scale,
              alpha: alpha,
              rotZ: tiltZ,
              slopeGlow: slopeGlow,
            ));
          }
        }

        // Draw outer cards first, centered focused card on top
        draws.sort((a, b) => b.rel.abs().compareTo(a.rel.abs()));

        return Focus(
          onFocusChange: (f) => _focused = f,
          onKeyEvent: (_, event) {
            if (event is KeyDownEvent) {
              if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
                _stepBy(1);
                return KeyEventResult.handled;
              }
              if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
                _stepBy(-1);
                return KeyEventResult.handled;
              }
              if (event.logicalKey == LogicalKeyboardKey.escape) {
                if (_closeFocus()) return KeyEventResult.handled;
              }
              if (event.logicalKey == LogicalKeyboardKey.enter ||
                  event.logicalKey == LogicalKeyboardKey.space) {
                if (_focusOpen) {
                  _closeFocus();
                } else {
                  widget.onSelect?.call(_active, widget.items[_active]);
                  if (widget.focusOnClick) _openFocus(_active);
                }
                return KeyEventResult.handled;
              }
            }
            return KeyEventResult.ignored;
          },
          child: MouseRegion(
            cursor: _dragStartPos != null
                ? SystemMouseCursors.grabbing
                : SystemMouseCursors.grab,
            onEnter: (_) => _hovered = true,
            onExit: (_) => setState(() {
              _hovered = false;
              _pointerRel = Offset.zero;
            }),
            onHover: (event) {
              if (cfg.followCursor && !_focusOpen) {
                setState(() {
                  _pointerRel = Offset(
                    event.localPosition.dx - width / 2,
                    event.localPosition.dy - height / 2,
                  );
                });
              }
            },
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
                            _handleWheelDelta(delta, stride, totalLoop, count);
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
                      _skipIntro();
                      _closeFocus();
                      _wheelSnapTimer?.cancel();
                      _wheelActive = false;
                      _posController.stop();
                    }
                  : null,
              onPointerPanZoomUpdate: count > 1
                  ? (event) {
                      final dx = event.localPanDelta.dx;
                      final dy = event.localPanDelta.dy;
                      final pan = dx.abs() >= dy.abs() ? -dx : -dy;
                      if (pan.abs() < 0.05) return;
                      setState(() {
                        _pos += pan;
                        _energy = (pan.abs() / 24.0).clamp(0.0, 1.0);
                      });
                    }
                  : null,
              onPointerPanZoomEnd: count > 1
                  ? (_) => _snapToNearest(stride, totalLoop, count)
                  : null,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: count > 1
                    ? (_) {
                        _skipIntro();
                        _closeFocus();
                        _wheelSnapTimer?.cancel();
                        _wheelActive = false;
                        _posController.stop();
                        setState(() => _dragStartPos = _pos);
                      }
                    : null,
                onHorizontalDragUpdate: count > 1
                    ? (details) {
                        if (_dragStartPos == null) return;
                        setState(() {
                          _pos -= details.delta.dx;
                          _energy = (details.delta.dx.abs() / 28.0).clamp(0.0, 1.0);
                        });
                      }
                    : null,
                onHorizontalDragEnd: count > 1
                    ? (details) {
                        _dragStartPos = null;
                        final vx = -details.velocity.pixelsPerSecond.dx;
                        final projected = _pos + vx * 0.24;
                        int landingIdx = 0;
                        double landingDist = double.infinity;
                        for (int i = 0; i < count; i++) {
                          final d = _wrap(i * stride - projected, totalLoop).abs();
                          if (d < landingDist) {
                            landingDist = d;
                            landingIdx = i;
                          }
                        }
                        _goToIndex(landingIdx, stride);
                      }
                    : null,
                onHorizontalDragCancel: () {
                  if (_dragStartPos != null) {
                    _dragStartPos = null;
                    _goToIndex(_active, stride);
                  }
                },
              child: Semantics(
                label: 'Flex carousel',
                child: SizedBox(
                  width: double.infinity,
                  height: height,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Liquid / ribbon curved horizontal cards
                      ...draws.map((d) {
                        final isCentered = d.i == _active && d.rel.abs() < stride * 0.45;
                        final item = widget.items[d.i];
                        final scaledW = cardW * d.scale;
                        final scaledH = cardH * d.scale;

                        return Positioned(
                          key: ValueKey('flex-card-${d.i}'),
                          left: d.cx - scaledW / 2,
                          top: d.cy - scaledH / 2,
                          width: scaledW,
                          height: scaledH,
                          child: Opacity(
                            opacity: d.alpha.clamp(0.0, 1.0),
                            child: Transform.rotate(
                              angle: d.rotZ,
                              child: Container(
                                decoration: d.slopeGlow > 0.08
                                    ? BoxDecoration(
                                        borderRadius: BorderRadius.circular(widget.radius),
                                        boxShadow: [
                                          BoxShadow(
                                            color: PlayNedTokens.brandElectric
                                                .withOpacity(0.18 * d.slopeGlow),
                                            offset: const Offset(-4, 0),
                                            blurRadius: 12,
                                          ),
                                          BoxShadow(
                                            color: PlayNedTokens.terracotta
                                                .withOpacity(0.18 * d.slopeGlow),
                                            offset: const Offset(4, 0),
                                            blurRadius: 12,
                                          ),
                                        ],
                                      )
                                    : null,
                                child: GestureDetector(
                                  behavior: HitTestBehavior.translucent,
                                  onTap: () {
                                    _skipIntro();
                                    if (_focusOpen && d.i == _focusedIndex) {
                                      _closeFocus();
                                      return;
                                    }
                                    if (isCentered) {
                                      widget.onSelect?.call(d.i, item);
                                      if (widget.focusOnClick) {
                                        _openFocus(d.i);
                                      }
                                    } else {
                                      _closeFocus();
                                      _goToIndex(
                                        d.i,
                                        stride,
                                        openAfter: widget.focusOnClick,
                                      );
                                    }
                                  },
                                  child: AbsorbPointer(
                                    absorbing: !isCentered,
                                    child: SizedBox(
                                      width: cardW,
                                      height: cardH,
                                      child: FittedBox(
                                        fit: BoxFit.contain,
                                        child: SizedBox(
                                          width: cardW,
                                          height: cardH,
                                          child: widget.itemBuilder(
                                            context,
                                            item,
                                            d.i,
                                            isCentered,
                                            _focusOpen && _focusedIndex == d.i,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),

                      // Previous / Next Controls for quick desktop/tablet stepping
                      if (count > 1) ...[
                        Positioned(
                          left: 16,
                          top: height * 0.44 - 23,
                          child: _FlexArrowButton(
                            glyph: PlayNedIconType.chevronLeft,
                            tooltip: 'Previous game',
                            onTap: () => _stepBy(-1),
                          ),
                        ),
                        Positioned(
                          right: 16,
                          top: height * 0.44 - 23,
                          child: _FlexArrowButton(
                            glyph: PlayNedIconType.chevronRight,
                            tooltip: 'Next game',
                            onTap: () => _stepBy(1),
                          ),
                        ),
                      ],

                      // React Bits Captions + Rolling Digit Counter below the flexed row
                      if (widget.captions)
                        Positioned(
                          left: 16,
                          right: 16,
                          bottom: 16,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 280),
                                child: Column(
                                  key: ValueKey('flex-cap-$_active'),
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      activeMeta.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.fredoka(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                        color: PlayNedTokens.textPrimary,
                                      ),
                                    ),
                                    if (activeMeta.subtitle != null)
                                      Text(
                                        activeMeta.subtitle!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: PlayNedTokens.bodyMuted.copyWith(fontSize: 12.5),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 6),
                              AnimatedOpacity(
                                opacity: _focusOpen ? 0.0 : 0.72,
                                duration: const Duration(milliseconds: 240),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 4),
                                  decoration: PlayNedTokens.neuDecoration(
                                    recessed: true,
                                    radius: PlayNedTokens.radiusPill,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _RollingDigits(value: _active + 1),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 4),
                                        child: Text(
                                          '/',
                                          style: GoogleFonts.fredoka(
                                            fontSize: 12,
                                            color: PlayNedTokens.textMuted,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        count.toString().padLeft(2, '0'),
                                        style: GoogleFonts.fredoka(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: PlayNedTokens.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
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

/// Rolling odometer-style <Digits /> counter ported from React Bits FlexCarousel.
class _RollingDigits extends StatelessWidget {
  final int value;

  const _RollingDigits({required this.value});

  @override
  Widget build(BuildContext context) {
    final str = value.toString().padLeft(2, '0');
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: str.split('').map((ch) {
        final digit = int.tryParse(ch) ?? 0;
        return SizedBox(
          width: 9,
          height: 16,
          child: ClipRect(
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: digit.toDouble()),
              duration: const Duration(milliseconds: 360),
              curve: Curves.easeOutCubic,
              builder: (context, pos, _) {
                return Stack(
                  children: [
                    Positioned(
                      top: -pos * 16.0,
                      left: 0,
                      right: 0,
                      child: Column(
                        children: List.generate(
                          10,
                          (n) => SizedBox(
                            height: 16,
                            child: Center(
                              child: Text(
                                '$n',
                                style: GoogleFonts.fredoka(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: PlayNedTokens.brandGoldBright,
                                  height: 1.0,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _FlexArrowButton extends StatefulWidget {
  final PlayNedIconType glyph;
  final String tooltip;
  final VoidCallback onTap;

  const _FlexArrowButton({
    required this.glyph,
    required this.tooltip,
    required this.onTap,
  });

  @override
  State<_FlexArrowButton> createState() => _FlexArrowButtonState();
}

class _FlexArrowButtonState extends State<_FlexArrowButton> {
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
