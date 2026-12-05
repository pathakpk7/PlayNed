import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/core/session/client_session.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/platform_app_bar.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/playned_components.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';
import '../models/deepdive_room.dart';
import '../state/deepdive_controller.dart';
import '../widgets/answer_distribution_chart.dart';
import '../widgets/answer_input.dart';
import '../widgets/countdown_timer.dart';
import '../widgets/leaderboard_widget.dart';
import '../widgets/question_card.dart';
import '../widgets/rarity_indicator.dart';
import 'results_screen.dart';

class DeepDiveMultiplayerGameScreen extends ConsumerStatefulWidget {
  final String roomCode;
  final String? localPlayerId;

  const DeepDiveMultiplayerGameScreen({
    super.key,
    required this.roomCode,
    this.localPlayerId,
  });

  @override
  ConsumerState<DeepDiveMultiplayerGameScreen> createState() =>
      _DeepDiveMultiplayerGameScreenState();
}

class _DeepDiveMultiplayerGameScreenState
    extends ConsumerState<DeepDiveMultiplayerGameScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final session = ref.read(clientSessionProvider);
      final pid = widget.localPlayerId ?? session.playerId;
      ref.read(deepDiveMultiplayerControllerProvider).connectToRoom(
            roomCode: widget.roomCode,
            playerId: pid,
            playerName: session.playerName,
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(clientSessionProvider);
    final localPid = widget.localPlayerId ?? session.playerId;
    final ctrl = ref.watch(deepDiveMultiplayerControllerProvider);
    final room = ctrl.room;

    if (room == null || room.matchState == null) {
      return Scaffold(
        backgroundColor: PlayNedTokens.background,
        appBar: PlatformAppBar(title: 'DeepDive • Room ${widget.roomCode}'),
        body: const Center(child: CircularProgressIndicator(color: Color(0xFF0EA5E9))),
      );
    }

    final state = DeepDiveMultiplayerState.fromJson(
      room.matchState!,
      localPlayerId: localPid,
    );

    if (state.phase == 'MATCH_RESULTS' || state.status == 'finished') {
      final myScore = state.scores[localPid] ?? 0;
      final myCorrect = state.correctCounts[localPid] ?? 0;
      final myIncorrect = state.incorrectCounts[localPid] ?? 0;
      final avgRarity = myCorrect > 0 ? myScore / myCorrect : 0.0;
      final myLb = state.leaderboard.where((e) => e.playerId == localPid).toList();

      return DeepDiveResultsScreen(
        mode: state.mode,
        totalScore: myScore,
        maxPossibleScore: state.totalQuestions * 100,
        correctAnswers: myCorrect,
        incorrectAnswers: myIncorrect,
        averageRarity: avgRarity,
        rarestAnswer: myLb.isNotEmpty ? myLb.first.rarestAnswer : null,
        rarestScore: myLb.isNotEmpty ? myLb.first.rarestScore : 0,
        multiplayerStandings: state.leaderboard,
        localPlayerId: localPid,
        playAgainLabel: state.hostPlayerId == localPid ? 'Rematch (Host)' : 'Rematch',
        onPlayAgain: state.hostPlayerId == localPid ? ctrl.rematch : null,
      );
    }

    if (state.phase == 'ANSWER_REVEAL' && state.currentReveal != null) {
      return _buildRevealPhase(state, localPid, ctrl);
    }

    return _buildActiveQuestionPhase(state, localPid, ctrl);
  }

  Widget _buildActiveQuestionPhase(
    DeepDiveMultiplayerState state,
    String localPid,
    DeepDiveMultiplayerController ctrl,
  ) {
    final q = state.currentQuestion;
    if (q == null) return const SizedBox.shrink();

    return Scaffold(
      backgroundColor: PlayNedTokens.background,
      appBar: PlatformAppBar(
        title: 'DeepDive • Room ${widget.roomCode}',
      ),
      body: PlayNedBackgroundPattern(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(PlayNedTokens.space24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DeepDiveCountdownTimer(
                    remainingSeconds: ctrl.remainingSeconds,
                    totalSeconds: state.answerTimer,
                  ),
                  const SizedBox(height: PlayNedTokens.space20),
                  DeepDiveQuestionCard(
                    question: q,
                    totalScore: state.scores[localPid] ?? 0,
                  ),
                  const SizedBox(height: PlayNedTokens.space20),
                  DeepDiveAnswerInput(
                    isLocked: state.mySubmitted,
                    isSubmitting: ctrl.isSubmitting,
                    lockedAnswer: state.mySubmittedAnswer,
                    onSubmit: (ans) => ctrl.submitAnswer(ans),
                  ),
                  const SizedBox(height: PlayNedTokens.space20),
                  // Player lock-in status bar (never exposes answers!)
                  Container(
                    padding: const EdgeInsets.all(PlayNedTokens.space16),
                    decoration: BoxDecoration(
                      color: PlayNedTokens.surface,
                      borderRadius: BorderRadius.circular(PlayNedTokens.radiusMd),
                      border: Border.all(color: PlayNedTokens.borderSubtle),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Submission Status (${state.submittedPlayerIds.length}/${state.playerIds.length} locked)',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: PlayNedTokens.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: state.playerIds.map((pid) {
                            final name = state.playerNames[pid] ?? pid;
                            final locked = state.submittedPlayerIds.contains(pid);
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: locked
                                    ? PlayNedTokens.sageGreen.withOpacity(0.14)
                                    : PlayNedTokens.surfaceElevated,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: locked ? PlayNedTokens.sageGreen : PlayNedTokens.borderSubtle,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    locked ? Icons.check_circle : Icons.hourglass_bottom,
                                    size: 13,
                                    color: locked ? PlayNedTokens.sageGreen : PlayNedTokens.textMuted,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    name,
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: locked ? PlayNedTokens.textPrimary : PlayNedTokens.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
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
    );
  }

  Widget _buildRevealPhase(
    DeepDiveMultiplayerState state,
    String localPid,
    DeepDiveMultiplayerController ctrl,
  ) {
    final reveal = state.currentReveal!;
    final isHost = state.hostPlayerId == localPid;
    final isLast = state.currentIndex + 1 >= state.totalQuestions;

    return Scaffold(
      backgroundColor: PlayNedTokens.background,
      appBar: PlatformAppBar(title: 'DeepDive • Question ${state.currentIndex + 1} Reveal'),
      body: PlayNedBackgroundPattern(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(PlayNedTokens.space24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  RarityIndicator(
                    rarityScore: reveal.rarityScore,
                    isValid: reveal.isValid,
                    raritySource: 'live_group',
                  ),
                  const SizedBox(height: PlayNedTokens.space16),
                  if (reveal.explanation.isNotEmpty)
                    PlayNedCard(
                      padding: const EdgeInsets.all(PlayNedTokens.space16),
                      child: Text(
                        reveal.explanation,
                        style: PlayNedTokens.bodyMuted.copyWith(fontSize: 13.5),
                      ),
                    ),
                  const SizedBox(height: PlayNedTokens.space16),
                  AnswerDistributionChart(
                    distribution: reveal.distribution,
                    title: 'Group Answer Distribution (${reveal.totalValidSubmissions} valid)',
                  ),
                  const SizedBox(height: PlayNedTokens.space16),
                  // Individual player answers list
                  PlayNedCard(
                    padding: const EdgeInsets.all(PlayNedTokens.space20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'All Submissions',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: PlayNedTokens.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ...reveal.playerResults.map((pr) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    '${pr.playerName}: ${pr.submittedAnswer.isEmpty ? "—" : pr.submittedAnswer}${pr.canonicalAnswer != null ? " → ${pr.canonicalAnswer}" : ""}',
                                    style: GoogleFonts.inter(
                                      fontSize: 13,
                                      color: pr.isValid ? PlayNedTokens.textPrimary : PlayNedTokens.terracotta,
                                    ),
                                  ),
                                ),
                                Text(
                                  '+${pr.rarityScore}',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: pr.isValid ? const Color(0xFF38BDF8) : PlayNedTokens.terracotta,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: PlayNedTokens.space20),
                  Text(
                    'Live Standings',
                    style: GoogleFonts.dmSerifDisplay(fontSize: 22, color: PlayNedTokens.textPrimary),
                  ),
                  const SizedBox(height: 10),
                  DeepDiveLeaderboardWidget(
                    entries: state.leaderboard,
                    highlightPlayerId: localPid,
                  ),
                  const SizedBox(height: PlayNedTokens.space24),
                  if (isHost)
                    PlayNedButton(
                      label: isLast ? 'Show Final Podium' : 'Next Question',
                      icon: isLast ? Icons.emoji_events_outlined : Icons.arrow_forward_rounded,
                      customAccent: const Color(0xFF0EA5E9),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      onPressed: ctrl.nextQuestion,
                    )
                  else
                    Center(
                      child: Text(
                        'Waiting for host to advance...',
                        style: PlayNedTokens.bodyMuted,
                      ),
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
