import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';
import 'playned_glyph.dart';

/// Tactile interactive wrapper implementing:
/// - Exaggeration (Principle 1)
/// - Origin awareness (Principle 2)
/// - Squash and stretch (Principle 4)
/// - Anticipation (Principle 7)
/// - Slow in, slow out (Principle 9)
/// - Interruptible motion (Principle 15)
class ClayTactileSurface extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final ValueChanged<bool>? onHoverChanged;
  final double hoverLift;
  final double hoverScale;
  final bool enabled;
  final BorderRadius? borderRadius;

  const ClayTactileSurface({
    super.key,
    required this.child,
    this.onTap,
    this.onHoverChanged,
    this.hoverLift = 5.0,
    this.hoverScale = 1.025,
    this.enabled = true,
    this.borderRadius,
  });

  @override
  State<ClayTactileSurface> createState() => _ClayTactileSurfaceState();
}

class _ClayTactileSurfaceState extends State<ClayTactileSurface>
    with TickerProviderStateMixin {
  late final AnimationController _hoverController;
  late final AnimationController _pressController;
  Alignment _tapOrigin = Alignment.center;

  @override
  void initState() {
    super.initState();
    _hoverController = AnimationController(
      vsync: this,
      duration: PlayNedTokens.animDoherty,
      reverseDuration: PlayNedTokens.animMicro,
    );
    _pressController = AnimationController(
      vsync: this,
      duration: PlayNedTokens.animAnticipation,
      reverseDuration: PlayNedTokens.animFollowThrough,
    );
  }

  @override
  void dispose() {
    _hoverController.dispose();
    _pressController.dispose();
    super.dispose();
  }

  void _updateOrigin(Offset localPos, BuildContext ctx) {
    final box = ctx.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || box.size.width == 0 || box.size.height == 0) {
      _tapOrigin = Alignment.center;
      return;
    }
    final nx = ((localPos.dx / box.size.width) * 2 - 1).clamp(-0.85, 0.85);
    final ny = ((localPos.dy / box.size.height) * 2 - 1).clamp(-0.85, 0.85);
    _tapOrigin = Alignment(nx, ny);
  }

  void _handleHover(bool hovered) {
    if (!widget.enabled) return;
    widget.onHoverChanged?.call(hovered);
    // Interruptible motion: seamlessly reverses from exact current value
    if (hovered) {
      _hoverController.animateTo(1.0, curve: PlayNedTokens.animSlowInOut);
    } else {
      _hoverController.animateTo(0.0, curve: PlayNedTokens.animSlowInOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final interactive = widget.enabled && widget.onTap != null;
    return MouseRegion(
      cursor: interactive ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => _handleHover(true),
      onExit: (_) => _handleHover(false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: interactive
            ? (details) {
                HapticFeedback.selectionClick();
                _updateOrigin(details.localPosition, context);
                _pressController.animateTo(1.0, curve: Curves.easeOutCubic);
              }
            : null,
        onTapUp: interactive
            ? (_) {
                _pressController.animateBack(0.0, curve: PlayNedTokens.animOvershoot);
                widget.onTap?.call();
              }
            : null,
        onTapCancel: interactive
            ? () {
                _pressController.animateBack(0.0, curve: PlayNedTokens.animOvershoot);
              }
            : null,
        child: AnimatedBuilder(
          animation: Listenable.merge([_hoverController, _pressController]),
          builder: (context, child) {
            final h = PlayNedTokens.animSlowInOut.transform(_hoverController.value);
            final p = _pressController.value;

            // Squash & Stretch on press + Anticipation crouch (Principle 4 & 7)
            final scaleX = (1.0 + (widget.hoverScale - 1.0) * h) * (1.0 + 0.032 * p);
            final scaleY = (1.0 + (widget.hoverScale - 1.0) * h) * (1.0 - 0.055 * p);
            final dy = (-widget.hoverLift * h) + (3.2 * p);

            return Transform.translate(
              offset: Offset(0, dy),
              child: Transform(
                alignment: _tapOrigin,
                transform: Matrix4.diagonal3Values(scaleX, scaleY, 1.0),
                child: child,
              ),
            );
          },
          child: widget.child,
        ),
      ),
    );
  }
}

/// Principle 12 (Arcs) + Principle 2 (Origin awareness) + Principle 11 (Follow-through):
/// Transitions keyed children along a gentle parabolic arc rather than flat linear pops.
class ArcMotionSwitcher extends StatelessWidget {
  final Widget child;
  final double arcHeight;
  final Duration duration;

  const ArcMotionSwitcher({
    super.key,
    required this.child,
    this.arcHeight = 16.0,
    this.duration = PlayNedTokens.animFollowThrough,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: PlayNedTokens.animSlowInOut,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (widgetChild, animation) {
        return AnimatedBuilder(
          animation: animation,
          builder: (ctx, c) {
            final t = animation.value;
            final arcY = -math.sin(t * math.pi) * arcHeight;
            final slideX = (1.0 - t) * 18.0;
            final scale = 0.94 + (0.06 * t);
            return Opacity(
              opacity: t.clamp(0.0, 1.0),
              child: Transform.translate(
                offset: Offset(slideX, arcY),
                child: Transform.scale(scale: scale, child: c),
              ),
            );
          },
          child: widgetChild,
        );
      },
      child: child,
    );
  }
}

/// Principle 5 (Rubber banding): Elastic horizontal overscroll pull stretch wrapper.
class RubberBandHorizontalStrip extends StatefulWidget {
  final Widget child;

  const RubberBandHorizontalStrip({super.key, required this.child});

  @override
  State<RubberBandHorizontalStrip> createState() =>
      _RubberBandHorizontalStripState();
}

class _RubberBandHorizontalStripState extends State<RubberBandHorizontalStrip> {
  double _stretchX = 1.0;

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification is OverscrollNotification) {
          final stretch =
              (1.0 + (notification.overscroll.abs() / 220.0)).clamp(1.0, 1.05);
          if (_stretchX != stretch) {
            setState(() => _stretchX = stretch);
          }
        } else if (notification is ScrollEndNotification && _stretchX != 1.0) {
          setState(() => _stretchX = 1.0);
        }
        return false;
      },
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 1.0, end: _stretchX),
        duration: PlayNedTokens.animDoherty,
        curve: PlayNedTokens.animOvershoot,
        builder: (context, sx, child) => Transform(
          alignment: Alignment.center,
          transform: Matrix4.diagonal3Values(sx, 1.0, 1.0),
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}

/// Skeuomorphic recessed physical LED indicator diode (Principle 17: Solid Drawing).
class SkeuoLedIndicator extends StatelessWidget {
  final Color color;
  final double size;
  final bool lit;

  const SkeuoLedIndicator({
    super.key,
    required this.color,
    this.size = 10.0,
    this.lit = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size + 4,
      height: size + 4,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: PlayNedTokens.surfaceRecessed,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withOpacity(0.14), width: 1),
      ),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            center: const Alignment(-0.35, -0.35),
            colors: lit
                ? [Colors.white, color, PlayNedTokens.shadowLip(color, 0.5)]
                : [PlayNedTokens.surfaceHover, PlayNedTokens.surfaceRecessed],
          ),
          boxShadow: lit
              ? [
                  BoxShadow(
                    color: color.withOpacity(0.75),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ]
              : null,
        ),
      ),
    );
  }
}

/// Principle 19 (Peak-end rule): Rewarding tactile completion banner for App Install & milestones.
class PeakEndCelebrationCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final PlayNedIconType glyph;
  final Color accent;
  final VoidCallback? onDismiss;

  const PeakEndCelebrationCard({
    super.key,
    required this.title,
    required this.subtitle,
    this.glyph = PlayNedIconType.celebrate,
    this.accent = PlayNedTokens.sageGreen,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(PlayNedTokens.space16),
      decoration: PlayNedTokens.clayDecoration(
        color: PlayNedTokens.surfaceElevated,
        accentRim: accent,
        radius: PlayNedTokens.radiusMd,
        depth: 5,
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(accent, Colors.white, 0.25)!,
                  accent,
                ],
              ),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withOpacity(0.4), width: 1.8),
              boxShadow: [
                BoxShadow(
                  color: PlayNedTokens.shadowLip(accent, 0.5),
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Center(
              child: PlayNedGlyph(glyph, color: PlayNedTokens.textInverse, size: 22),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.fredoka(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: PlayNedTokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: PlayNedTokens.bodyMuted.copyWith(fontSize: 12.5),
                ),
              ],
            ),
          ),
          if (onDismiss != null)
            IconButton(
              icon: const Icon(Icons.close_rounded,
                  size: 18, color: PlayNedTokens.textSecondary),
              onPressed: onDismiss,
            ),
        ],
      ),
    );
  }
}
