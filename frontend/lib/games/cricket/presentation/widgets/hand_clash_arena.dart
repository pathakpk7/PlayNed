import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../domain/models/cricket_models.dart';
import 'cartoon_hand_icon.dart';

/// Playful cartoon Hand-Cricket Stadium Arena with animated hand face-offs,
/// confetti celebrations on boundaries, wicket shakes on OUT, and quick reactions.
class HandClashArena extends StatefulWidget {
  final CricketPlayer batter;
  final CricketPlayer bowler;
  final String battingTeamName;
  final String bowlingTeamName;
  final int? lastBatterNumber;
  final int? lastBowlerNumber;
  final bool? lastWasWicket;
  final int ballSequence;
  final bool bowlerLockedMystery;

  const HandClashArena({
    super.key,
    required this.batter,
    required this.bowler,
    required this.battingTeamName,
    required this.bowlingTeamName,
    this.lastBatterNumber,
    this.lastBowlerNumber,
    this.lastWasWicket,
    this.ballSequence = 0,
    this.bowlerLockedMystery = false,
  });

  @override
  State<HandClashArena> createState() => _HandClashArenaState();
}

class _HandClashArenaState extends State<HandClashArena> with TickerProviderStateMixin {
  late AnimationController _celebrationController;
  String? _activeEmote;
  int _emoteSeed = 0;

  static const List<String> _quickEmotes = [
    '🔥 Nice!',
    '💥 Boom!',
    '😈 Gotcha!',
    '🧤 Close!',
    '👑 King!',
  ];

  @override
  void initState() {
    super.initState();
    _celebrationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
  }

  @override
  void didUpdateWidget(covariant HandClashArena oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.ballSequence != oldWidget.ballSequence && widget.ballSequence > 0) {
      _celebrationController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _celebrationController.dispose();
    super.dispose();
  }

  void _triggerEmote(String emote) {
    setState(() {
      _activeEmote = emote;
      _emoteSeed++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasClash = widget.lastBatterNumber != null && widget.lastBowlerNumber != null;
    final isWicket = widget.lastWasWicket == true;
    final runs = hasClash && !isWicket ? widget.lastBatterNumber! : 0;
    final isBoundary = hasClash && !isWicket && (runs == 4 || runs == 6);

    final Color bannerBg;
    final String bannerText;
    if (!hasClash) {
      bannerBg = const Color(0xFFF59E0B);
      bannerText = 'READY!';
    } else if (isWicket) {
      bannerBg = const Color(0xFFEF4444);
      bannerText = 'OUT! 💥';
    } else if (runs == 6) {
      bannerBg = const Color(0xFF9333EA);
      bannerText = 'SIXER! 🚀';
    } else if (runs == 4) {
      bannerBg = const Color(0xFF2563EB);
      bannerText = 'FOUR! 🔥';
    } else if (runs == 0) {
      bannerBg = const Color(0xFF475569);
      bannerText = 'DOT! 🛡️';
    } else {
      bannerBg = const Color(0xFF10B981);
      bannerText = '+$runs RUN${runs == 1 ? '' : 'S'}!';
    }

    Widget arenaCard = Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F3D2E), Color(0xFF166534), Color(0xFF0B291E)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isWicket
              ? const Color(0xFFEF4444)
              : (isBoundary ? const Color(0xFFFBBF24) : const Color(0xFF34D399)),
          width: 2.5,
        ),
        boxShadow: [
          BoxShadow(
            color: (isWicket ? const Color(0xFFEF4444) : const Color(0xFF10B981)).withOpacity(0.28),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          children: [
            // Stadium mowed stripes + pitch
            Positioned.fill(
              child: CustomPaint(
                painter: _CartoonStadiumPainter(),
              ),
            ),

            // Confetti burst on 4 / 6 / OUT
            if (hasClash && (isBoundary || isWicket))
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _celebrationController,
                    builder: (context, _) {
                      if (_celebrationController.isDismissed || _celebrationController.value >= 1.0) {
                        return const SizedBox.shrink();
                      }
                      return CustomPaint(
                        painter: _ConfettiBurstPainter(
                          progress: _celebrationController.value,
                          isWicket: isWicket,
                        ),
                      );
                    },
                  ),
                ),
              ),

            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
              child: Column(
                children: [
                  // Top VS Badges + Player Avatars
                  Row(
                    children: [
                      Expanded(
                        child: _PlayerPill(
                          name: widget.batter.name,
                          subLabel: 'BATTER • ${widget.battingTeamName}',
                          color: widget.batter.avatarColor,
                          badgeColor: const Color(0xFFF59E0B),
                          alignRight: false,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _PlayerPill(
                          name: widget.bowler.name,
                          subLabel: 'BOWLER • ${widget.bowlingTeamName}',
                          color: widget.bowler.avatarColor,
                          badgeColor: const Color(0xFF10B981),
                          alignRight: true,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Hand Clash Face-Off Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // Batter Cartoon Hand
                      _HandBadgeBox(
                        key: ValueKey('bat_${widget.ballSequence}_${widget.lastBatterNumber}'),
                        number: widget.lastBatterNumber ?? 0,
                        isMystery: !hasClash,
                        label: hasClash ? '${widget.lastBatterNumber}' : '?',
                        accentColor: const Color(0xFFF59E0B),
                        gloveColor: const Color(0xFFFFDDA1),
                        flipHorizontal: false,
                      )
                          .animate(key: ValueKey('bat_anim_${widget.ballSequence}'))
                          .scale(
                            begin: const Offset(0.75, 0.75),
                            end: const Offset(1.0, 1.0),
                            duration: 320.ms,
                            curve: Curves.elasticOut,
                          )
                          .slideX(begin: -0.25, end: 0, duration: 240.ms, curve: Curves.easeOutBack),

                      // Center Comic Outcome Burst
                      Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: bannerBg,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: const Color(0xFF1A1410), width: 2.2),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0xFF1A1410),
                                  offset: Offset(0, 4),
                                  blurRadius: 0,
                                ),
                              ],
                            ),
                            child: Text(
                              bannerText,
                              style: GoogleFonts.fredoka(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                letterSpacing: 0.6,
                              ),
                            ),
                          )
                              .animate(key: ValueKey('banner_${widget.ballSequence}'))
                              .scale(
                                begin: const Offset(0.6, 0.6),
                                end: const Offset(1.0, 1.0),
                                duration: 360.ms,
                                curve: Curves.elasticOut,
                              ),
                          const SizedBox(height: 6),
                          Text(
                            hasClash ? '${widget.lastBatterNumber} vs ${widget.lastBowlerNumber}' : 'PICK 0–6',
                            style: GoogleFonts.fredoka(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),

                      // Bowler Cartoon Hand
                      _HandBadgeBox(
                        key: ValueKey('bowl_${widget.ballSequence}_${widget.lastBowlerNumber}_${widget.bowlerLockedMystery}'),
                        number: widget.lastBowlerNumber ?? 0,
                        isMystery: widget.bowlerLockedMystery || !hasClash,
                        label: widget.bowlerLockedMystery
                            ? '🔒'
                            : (hasClash ? '${widget.lastBowlerNumber}' : '?'),
                        accentColor: const Color(0xFF10B981),
                        gloveColor: const Color(0xFFA7F3D0),
                        flipHorizontal: true,
                      )
                          .animate(key: ValueKey('bowl_anim_${widget.ballSequence}_${widget.bowlerLockedMystery}'))
                          .scale(
                            begin: const Offset(0.75, 0.75),
                            end: const Offset(1.0, 1.0),
                            duration: 320.ms,
                            curve: Curves.elasticOut,
                          )
                          .slideX(begin: 0.25, end: 0, duration: 240.ms, curve: Curves.easeOutBack),
                    ],
                  ),

                  const SizedBox(height: 10),

                  // Quick Playful Reaction Emotes
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: _quickEmotes.map((emote) {
                              return Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: InkWell(
                                  onTap: () => _triggerEmote(emote),
                                  borderRadius: BorderRadius.circular(20),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withOpacity(0.35),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(color: Colors.white24),
                                    ),
                                    child: Text(
                                      emote,
                                      style: GoogleFonts.inter(fontSize: 10.5, fontWeight: FontWeight.w700, color: Colors.white),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                      if (_activeEmote != null)
                        Container(
                          key: ValueKey('emote_$_emoteSeed'),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFF1A1410), width: 1.8),
                          ),
                          child: Text(
                            _activeEmote!,
                            style: GoogleFonts.fredoka(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF1A1410),
                            ),
                          ),
                        )
                            .animate(key: ValueKey('emote_pop_$_emoteSeed'))
                            .scale(begin: const Offset(0.5, 0.5), end: const Offset(1, 1), curve: Curves.elasticOut)
                            .fadeOut(delay: 1400.ms, duration: 300.ms),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    if (hasClash && isWicket) {
      arenaCard = arenaCard
          .animate(key: ValueKey('shake_${widget.ballSequence}'))
          .shakeX(hz: 7, amount: 7, duration: 420.ms);
    }

    return arenaCard;
  }
}

class _PlayerPill extends StatelessWidget {
  final String name;
  final String subLabel;
  final Color color;
  final Color badgeColor;
  final bool alignRight;

  const _PlayerPill({
    required this.name,
    required this.subLabel,
    required this.color,
    required this.badgeColor,
    required this.alignRight,
  });

  @override
  Widget build(BuildContext context) {
    final avatar = Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
      alignment: Alignment.center,
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : 'P',
        style: GoogleFonts.fredoka(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
      ),
    );

    final textCol = Expanded(
      child: Column(
        crossAxisAlignment: alignRight ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.fredoka(fontSize: 13.5, fontWeight: FontWeight.w700, color: Colors.white),
          ),
          Text(
            subLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(fontSize: 9.5, fontWeight: FontWeight.w700, color: badgeColor),
          ),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.32),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: badgeColor.withOpacity(0.55), width: 1.2),
      ),
      child: Row(
        children: alignRight
            ? [textCol, const SizedBox(width: 8), avatar]
            : [avatar, const SizedBox(width: 8), textCol],
      ),
    );
  }
}

class _HandBadgeBox extends StatelessWidget {
  final int number;
  final bool isMystery;
  final String label;
  final Color accentColor;
  final Color gloveColor;
  final bool flipHorizontal;

  const _HandBadgeBox({
    super.key,
    required this.number,
    required this.isMystery,
    required this.label,
    required this.accentColor,
    required this.gloveColor,
    required this.flipHorizontal,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 92,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF0E1D15).withOpacity(0.85),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accentColor, width: 2.2),
        boxShadow: [
          BoxShadow(
            color: accentColor.withOpacity(0.28),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          CartoonHandIcon(
            number: number,
            size: 52,
            flipHorizontal: flipHorizontal,
            gloveColor: gloveColor,
            accentColor: accentColor,
            isMystery: isMystery,
          ),
          const SizedBox(height: 2),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 1),
            decoration: BoxDecoration(
              color: accentColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              label,
              style: GoogleFonts.fredoka(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF0F1E16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CartoonStadiumPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final stripePaint = Paint()..color = Colors.white.withOpacity(0.04);
    const stripeCount = 8;
    final stripeWidth = size.width / stripeCount;
    for (int i = 0; i < stripeCount; i += 2) {
      canvas.drawRect(Rect.fromLTWH(i * stripeWidth, 0, stripeWidth, size.height), stripePaint);
    }

    // Center clay pitch
    final pitchRect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: 94,
      height: size.height,
    );
    canvas.drawRect(
      pitchRect,
      Paint()..color = const Color(0xFFD6B272).withOpacity(0.20),
    );

    // Crease lines
    final linePaint = Paint()
      ..color = Colors.white.withOpacity(0.35)
      ..strokeWidth = 2;
    canvas.drawLine(Offset(size.width / 2 - 42, 24), Offset(size.width / 2 + 42, 24), linePaint);
    canvas.drawLine(Offset(size.width / 2 - 42, size.height - 24), Offset(size.width / 2 + 42, size.height - 24), linePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ConfettiBurstPainter extends CustomPainter {
  final double progress;
  final bool isWicket;

  _ConfettiBurstPainter({required this.progress, required this.isWicket});

  @override
  void paint(Canvas canvas, Size size) {
    final colors = isWicket
        ? [const Color(0xFFEF4444), const Color(0xFFF97316), const Color(0xFFFACC15)]
        : [const Color(0xFFFBBF24), const Color(0xFF34D399), const Color(0xFF60A5FA), const Color(0xFFC084FC)];

    final center = Offset(size.width / 2, size.height / 2);
    final rng = math.Random(42);
    final alpha = (1.0 - progress).clamp(0.0, 1.0);

    for (int i = 0; i < 24; i++) {
      final angle = (i / 24.0) * math.pi * 2 + rng.nextDouble() * 0.2;
      final dist = (24 + rng.nextDouble() * 110) * progress;
      final pos = Offset(
        center.dx + math.cos(angle) * dist,
        center.dy + math.sin(angle) * dist * 0.7,
      );
      final paint = Paint()..color = colors[i % colors.length].withOpacity(alpha);
      canvas.drawCircle(pos, 4.5 * (1.0 - progress * 0.4), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiBurstPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.isWicket != isWicket;
  }
}
