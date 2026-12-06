import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../domain/services/hand_cricket_clash.dart';
import 'cartoon_hand_icon.dart';

/// Playful 3D cartoon arcade 0–6 Number Clash control pad shared across
/// Super Over Duel and Cricket Draft.
class HandCricketNumberPad extends StatefulWidget {
  final bool isVsAi;
  final bool isOnline;
  final bool isHumanBatting;
  final String battingName;
  final String bowlingName;

  /// Pass & Play / Online pending lock status
  final int? lockedBowlerNumber;
  final bool bowlerAlreadyLocked;
  final bool batterAlreadyLocked;

  /// Last ball reveal (optional)
  final int? lastBatterNumber;
  final int? lastBowlerNumber;
  final bool? lastWasWicket;

  final ValueChanged<int>? onAiTurnSubmit;
  final ValueChanged<int>? onLockBowlerNumber;
  final ValueChanged<int>? onPlayBatterNumber;
  final ValueChanged<int>? onOnlineSubmitNumber;

  const HandCricketNumberPad({
    super.key,
    required this.isVsAi,
    this.isOnline = false,
    required this.isHumanBatting,
    required this.battingName,
    required this.bowlingName,
    this.lockedBowlerNumber,
    this.bowlerAlreadyLocked = false,
    this.batterAlreadyLocked = false,
    this.lastBatterNumber,
    this.lastBowlerNumber,
    this.lastWasWicket,
    this.onAiTurnSubmit,
    this.onLockBowlerNumber,
    this.onPlayBatterNumber,
    this.onOnlineSubmitNumber,
  });

  @override
  State<HandCricketNumberPad> createState() => _HandCricketNumberPadState();
}

class _HandCricketNumberPadState extends State<HandCricketNumberPad> {
  int? _pendingSelection;

  @override
  void didUpdateWidget(covariant HandCricketNumberPad oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lockedBowlerNumber != widget.lockedBowlerNumber ||
        oldWidget.bowlerAlreadyLocked != widget.bowlerAlreadyLocked ||
        oldWidget.batterAlreadyLocked != widget.batterAlreadyLocked ||
        oldWidget.isHumanBatting != widget.isHumanBatting) {
      _pendingSelection = null;
    }
  }

  static Color _colorForNumber(int n) {
    switch (n) {
      case 0:
        return const Color(0xFF64748B);
      case 1:
        return const Color(0xFF0EA5E9);
      case 2:
        return const Color(0xFF10B981);
      case 3:
        return const Color(0xFF14B8A6);
      case 4:
        return const Color(0xFF3B82F6);
      case 5:
        return const Color(0xFF8B5CF6);
      case 6:
        return const Color(0xFFF59E0B);
      default:
        return const Color(0xFF10B981);
    }
  }

  static String _tagForNumber(int n) {
    switch (n) {
      case 0:
        return 'DOT';
      case 4:
        return 'FOUR';
      case 6:
        return 'SIX!';
      default:
        return '+$n';
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isBowlerPhasePassPlay = !widget.isVsAi && !widget.isOnline && widget.lockedBowlerNumber == null;
    final bool isBatterPhasePassPlay = !widget.isVsAi && !widget.isOnline && widget.lockedBowlerNumber != null;

    final bool waitingInOnline = widget.isOnline &&
        ((widget.isHumanBatting && widget.batterAlreadyLocked) ||
            (!widget.isHumanBatting && widget.bowlerAlreadyLocked));

    final String headerTitle;
    final Color accent;
    if (widget.isVsAi) {
      if (widget.isHumanBatting) {
        headerTitle = "SMASH A NUMBER (${widget.battingName}) — PICK 0 TO 6!";
        accent = const Color(0xFFF59E0B);
      } else {
        headerTitle = "TRY TO MATCH AI (${widget.bowlingName}) — PICK 0 TO 6!";
        accent = const Color(0xFF10B981);
      }
    } else if (widget.isOnline) {
      if (waitingInOnline) {
        headerTitle = "NUMBER LOCKED 🔒 — WAITING FOR OPPONENT";
        accent = const Color(0xFF38BDF8);
      } else if (widget.isHumanBatting) {
        headerTitle = "YOUR BATTING PICK (${widget.battingName})";
        accent = const Color(0xFFF59E0B);
      } else {
        headerTitle = "YOUR BOWLING PICK (${widget.bowlingName})";
        accent = const Color(0xFF10B981);
      }
    } else {
      if (isBowlerPhasePassPlay) {
        headerTitle = "STEP 1 • BOWLER SECRET PICK (${widget.bowlingName})";
        accent = const Color(0xFF10B981);
      } else {
        headerTitle = "STEP 2 • BATTER PICK (${widget.battingName}) — BOWLER LOCKED 🔒";
        accent = const Color(0xFFF59E0B);
      }
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF152920), Color(0xFF0D1D16)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withOpacity(0.65), width: 2.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.35),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Playful Rule Banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF1E3A2C),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF34D399).withOpacity(0.45)),
            ),
            child: Row(
              children: [
                const Text("🏏", style: TextStyle(fontSize: 16)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "Same number = OUT! Different number = Batter scores their number!",
                    style: GoogleFonts.fredoka(fontSize: 12.5, fontWeight: FontWeight.w500, color: const Color(0xFFFEF3C7)),
                  ),
                ),
              ],
            ),
          ),

          if (widget.lastBatterNumber != null && widget.lastBowlerNumber != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: (widget.lastWasWicket == true)
                    ? const Color(0xFFEF4444).withOpacity(0.18)
                    : const Color(0xFF10B981).withOpacity(0.16),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: (widget.lastWasWicket == true) ? const Color(0xFFEF4444) : const Color(0xFF34D399),
                  width: 1.5,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Last Ball: Batter ${widget.lastBatterNumber}  vs  Bowler ${widget.lastBowlerNumber}",
                    style: GoogleFonts.fredoka(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: (widget.lastWasWicket == true) ? const Color(0xFFEF4444) : const Color(0xFFF59E0B),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFF1A1410), width: 1.5),
                    ),
                    child: Text(
                      (widget.lastWasWicket == true) ? "OUT! 💥" : "+${widget.lastBatterNumber} RUNS!",
                      style: GoogleFonts.fredoka(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: (widget.lastWasWicket == true) ? Colors.white : const Color(0xFF1A1410),
                      ),
                    ),
                  ),
                ],
              ),
            )
                .animate(key: ValueKey('pad_last_${widget.lastBatterNumber}_${widget.lastBowlerNumber}'))
                .scale(begin: const Offset(0.92, 0.92), end: const Offset(1.0, 1.0), duration: 220.ms, curve: Curves.easeOutBack),
          ],

          const SizedBox(height: 14),

          Row(
            children: [
              Icon(
                widget.isHumanBatting ? Icons.sports_cricket : Icons.sports_baseball,
                size: 16,
                color: accent,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  headerTitle,
                  style: GoogleFonts.fredoka(fontSize: 13.5, fontWeight: FontWeight.w600, color: accent),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (waitingInOnline) ...[
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Text(
                  "Waiting for your opponent to lock in their 0–6 number...",
                  style: GoogleFonts.fredoka(fontSize: 13.5, color: const Color(0xFFA7F3D0)),
                ),
              ),
            ),
          ] else ...[
            LayoutBuilder(
              builder: (context, constraints) {
                final tileWidth = ((constraints.maxWidth - (8 * 6)) / 7).clamp(52.0, 110.0);
                return Wrap(
                  spacing: 8,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: HandCricketClash.validNumbers.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final numVal = entry.value;
                    final isSelected = _pendingSelection == numVal;
                    final baseCol = _colorForNumber(numVal);

                    return _CartoonNumberButton(
                      width: tileWidth,
                      number: numVal,
                      tag: _tagForNumber(numVal),
                      baseColor: baseCol,
                      isSelected: isSelected,
                      onPressed: () {
                        if (widget.isVsAi) {
                          widget.onAiTurnSubmit?.call(numVal);
                        } else {
                          setState(() => _pendingSelection = numVal);
                        }
                      },
                    )
                        .animate()
                        .fadeIn(delay: (idx * 35).ms, duration: 220.ms)
                        .scale(begin: const Offset(0.85, 0.85), end: const Offset(1, 1), curve: Curves.easeOutBack);
                  }).toList(),
                );
              },
            ),

            if (!widget.isVsAi) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: _pendingSelection == null
                      ? null
                      : [
                          BoxShadow(
                            color: Color.lerp(accent, Colors.black, 0.45)!,
                            offset: const Offset(0, 4),
                            blurRadius: 0,
                          ),
                        ],
                ),
                child: ElevatedButton.icon(
                  onPressed: _pendingSelection == null
                      ? null
                      : () {
                          final picked = _pendingSelection!;
                          setState(() => _pendingSelection = null);
                          if (widget.isOnline) {
                            widget.onOnlineSubmitNumber?.call(picked);
                          } else if (isBowlerPhasePassPlay) {
                            widget.onLockBowlerNumber?.call(picked);
                          } else if (isBatterPhasePassPlay) {
                            widget.onPlayBatterNumber?.call(picked);
                          }
                        },
                  icon: Icon(isBowlerPhasePassPlay || widget.isOnline ? Icons.lock_outline : Icons.sports_cricket, size: 19),
                  label: Text(
                    widget.isOnline
                        ? "LOCK NUMBER"
                        : (isBowlerPhasePassPlay ? "LOCK BOWLER NUMBER & PASS TO BATTER" : "PLAY BALL & REVEAL"),
                    style: GoogleFonts.fredoka(fontSize: 13.5, fontWeight: FontWeight.w600, letterSpacing: 0.4),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accent,
                    disabledBackgroundColor: const Color(0xFF1F362B),
                    foregroundColor: const Color(0xFF0F1E16),
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: Color(0xFF1A1410), width: 1.8),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _CartoonNumberButton extends StatefulWidget {
  final double width;
  final int number;
  final String tag;
  final Color baseColor;
  final bool isSelected;
  final VoidCallback onPressed;

  const _CartoonNumberButton({
    required this.width,
    required this.number,
    required this.tag,
    required this.baseColor,
    required this.isSelected,
    required this.onPressed,
  });

  @override
  State<_CartoonNumberButton> createState() => _CartoonNumberButtonState();
}

class _CartoonNumberButtonState extends State<_CartoonNumberButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final shadowColor = Color.lerp(widget.baseColor, Colors.black, 0.55)!;
    final bgColor = widget.isSelected
        ? widget.baseColor
        : Color.lerp(widget.baseColor, const Color(0xFF0F1E16), 0.58)!;

    return Listener(
      onPointerDown: (_) => setState(() => _pressed = true),
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        transform: Matrix4.translationValues(0, _pressed ? 3 : 0, 0),
        width: widget.width,
        height: 92,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: _pressed
              ? null
              : [
                  BoxShadow(
                    color: shadowColor,
                    offset: const Offset(0, 5),
                    blurRadius: 0,
                  ),
                ],
        ),
        child: ElevatedButton(
          onPressed: widget.onPressed,
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            backgroundColor: bgColor,
            foregroundColor: widget.isSelected ? const Color(0xFF0F1E16) : Colors.white,
            side: BorderSide(
              color: widget.isSelected ? Colors.white : widget.baseColor,
              width: widget.isSelected ? 2.5 : 1.8,
            ),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 0,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CartoonHandIcon(
                number: widget.number,
                size: 34,
                gloveColor: widget.isSelected ? Colors.white : const Color(0xFFFFDDA1),
                accentColor: widget.baseColor,
              ),
              const SizedBox(height: 2),
              Text(
                "${widget.number}",
                style: GoogleFonts.fredoka(
                  fontSize: 20,
                  height: 1.0,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                widget.tag,
                style: GoogleFonts.inter(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: widget.isSelected ? const Color(0xFF0F1E16) : Colors.white70,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
