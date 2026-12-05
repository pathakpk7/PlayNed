import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/platform_app_bar.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/playned_components.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';
import '../models/player_score.dart';
import '../widgets/leaderboard_widget.dart';
import '../widgets/score_card.dart';

class DeepDiveResultsScreen extends StatelessWidget {
  final String mode;
  final int totalScore;
  final int? maxPossibleScore;
  final int correctAnswers;
  final int incorrectAnswers;
  final double averageRarity;
  final String? rarestAnswer;
  final int rarestScore;
  final bool isReplay;
  final List<DeepDiveLeaderboardEntry>? multiplayerStandings;
  final String? localPlayerId;
  final VoidCallback? onPlayAgain;
  final String playAgainLabel;

  const DeepDiveResultsScreen({
    super.key,
    required this.mode,
    required this.totalScore,
    this.maxPossibleScore = 700,
    required this.correctAnswers,
    required this.incorrectAnswers,
    required this.averageRarity,
    this.rarestAnswer,
    this.rarestScore = 0,
    this.isReplay = false,
    this.multiplayerStandings,
    this.localPlayerId,
    this.onPlayAgain,
    this.playAgainLabel = 'Play Again',
  });

  void _shareResults(BuildContext context) {
    final maxPart = maxPossibleScore != null ? '/$maxPossibleScore' : '';
    final shareText = [
      'DeepDive ($mode) — PlayNed',
      'Score: $totalScore$maxPart',
      'Correct: $correctAnswers • Missed: $incorrectAnswers',
      'Avg Rarity: ${averageRarity.toStringAsFixed(1)}',
      if (rarestAnswer != null) 'Rarest Pick: $rarestAnswer ($rarestScore pts)',
    ].join('\n');

    Clipboard.setData(ClipboardData(text: shareText));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('DeepDive results copied to clipboard!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final standings = multiplayerStandings;
    DeepDiveLeaderboardEntry? myStanding;
    if (standings != null && localPlayerId != null) {
      for (final s in standings) {
        if (s.playerId == localPlayerId) {
          myStanding = s;
          break;
        }
      }
    }

    return Scaffold(
      backgroundColor: PlayNedTokens.background,
      appBar: const PlatformAppBar(title: 'DeepDive • Results'),
      body: PlayNedBackgroundPattern(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 840),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(PlayNedTokens.space24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(PlayNedTokens.space24),
                    decoration: BoxDecoration(
                      color: PlayNedTokens.surface,
                      borderRadius: BorderRadius.circular(PlayNedTokens.radiusLg),
                      border: Border.all(color: PlayNedTokens.brandGold.withOpacity(0.4)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          myStanding != null
                              ? (myStanding.rank == 1
                                  ? 'VICTORY • RANK #1'
                                  : 'FINISHED • RANK #${myStanding.rank}')
                              : 'DIVE COMPLETE',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                            color: myStanding?.rank == 1
                                ? PlayNedTokens.brandGold
                                : const Color(0xFF38BDF8),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isReplay ? 'Practice Run Summary' : 'Final Expedition Summary',
                          style: GoogleFonts.dmSerifDisplay(
                            fontSize: 34,
                            color: PlayNedTokens.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          maxPossibleScore != null
                              ? 'You scored $totalScore out of $maxPossibleScore possible rarity points.'
                              : 'Endless streak completed with $correctAnswers valid answers.',
                          style: PlayNedTokens.bodyMuted,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: PlayNedTokens.space20),
                  DeepDiveScoreCard(
                    totalScore: totalScore,
                    correctAnswers: correctAnswers,
                    incorrectAnswers: incorrectAnswers,
                    rarestAnswer: rarestAnswer,
                    rarestScore: rarestScore,
                    averageRarity: averageRarity,
                  ),
                  if (standings != null && standings.isNotEmpty) ...[
                    const SizedBox(height: PlayNedTokens.space24),
                    Text(
                      'Final Match Standings',
                      style: GoogleFonts.dmSerifDisplay(fontSize: 24, color: PlayNedTokens.textPrimary),
                    ),
                    const SizedBox(height: 12),
                    DeepDiveLeaderboardWidget(
                      entries: standings,
                      highlightPlayerId: localPlayerId,
                    ),
                  ],
                  const SizedBox(height: PlayNedTokens.space24),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      if (onPlayAgain != null)
                        PlayNedButton(
                          label: playAgainLabel,
                          icon: Icons.replay,
                          customAccent: const Color(0xFF0EA5E9),
                          onPressed: onPlayAgain,
                        ),
                      PlayNedButton(
                        label: 'Share Results',
                        icon: Icons.share_outlined,
                        variant: PlayNedButtonVariant.outlined,
                        customAccent: PlayNedTokens.brandGold,
                        onPressed: () => _shareResults(context),
                      ),
                      PlayNedButton(
                        label: 'Leaderboards',
                        icon: Icons.leaderboard_outlined,
                        variant: PlayNedButtonVariant.secondary,
                        onPressed: () => context.push('/games/deepdive/leaderboard'),
                      ),
                      PlayNedButton(
                        label: 'DeepDive Home',
                        icon: Icons.home_outlined,
                        variant: PlayNedButtonVariant.ghost,
                        onPressed: () => context.go('/games/deepdive/hub'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
