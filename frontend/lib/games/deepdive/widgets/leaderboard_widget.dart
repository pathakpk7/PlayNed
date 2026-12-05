import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';
import '../models/player_score.dart';

class DeepDiveLeaderboardWidget extends StatelessWidget {
  final List<DeepDiveLeaderboardEntry> entries;
  final String? highlightPlayerId;
  final String emptyMessage;

  const DeepDiveLeaderboardWidget({
    super.key,
    required this.entries,
    this.highlightPlayerId,
    this.emptyMessage = 'No scores recorded yet. Be the first to dive in!',
  });

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(PlayNedTokens.space24),
        decoration: BoxDecoration(
          color: PlayNedTokens.surface,
          borderRadius: BorderRadius.circular(PlayNedTokens.radiusMd),
          border: Border.all(color: PlayNedTokens.borderSubtle),
        ),
        child: Center(
          child: Text(emptyMessage, style: PlayNedTokens.bodyMuted),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: PlayNedTokens.surface,
        borderRadius: BorderRadius.circular(PlayNedTokens.radiusMd),
        border: Border.all(color: PlayNedTokens.borderSubtle),
      ),
      child: Column(
        children: entries.asMap().entries.map((mapEntry) {
          final idx = mapEntry.key;
          final e = mapEntry.value;
          final isMe = highlightPlayerId != null && e.playerId == highlightPlayerId;
          final isTop = e.rank == 1;

          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: isMe
                  ? const Color(0xFF0EA5E9).withOpacity(0.10)
                  : Colors.transparent,
              border: idx == entries.length - 1
                  ? null
                  : const Border(bottom: BorderSide(color: PlayNedTokens.borderSubtle)),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 34,
                  child: Text(
                    '#${e.rank}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: isTop
                          ? PlayNedTokens.brandGold
                          : (isMe ? const Color(0xFF38BDF8) : PlayNedTokens.textSecondary),
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              e.playerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 14.5,
                                fontWeight: isMe ? FontWeight.w700 : FontWeight.w600,
                                color: PlayNedTokens.textPrimary,
                              ),
                            ),
                          ),
                          if (isMe) ...[
                            const SizedBox(width: 6),
                            Text(
                              '(You)',
                              style: GoogleFonts.inter(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF38BDF8),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${e.correctAnswers} correct${e.rarestAnswer != null ? ' • Rarest: ${e.rarestAnswer} (${e.rarestScore})' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(fontSize: 11.5, color: PlayNedTokens.textMuted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${e.totalScore}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: isTop ? PlayNedTokens.brandGold : PlayNedTokens.textPrimary,
                      ),
                    ),
                    Text(
                      '${e.completionTimeSeconds.toStringAsFixed(1)}s',
                      style: GoogleFonts.inter(fontSize: 11, color: PlayNedTokens.textMuted),
                    ),
                  ],
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}
