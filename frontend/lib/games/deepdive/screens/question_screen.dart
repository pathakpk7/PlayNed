import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/core/session/client_session.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/platform_app_bar.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/playned_components.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';
import '../state/deepdive_controller.dart';
import '../widgets/answer_input.dart';
import '../widgets/countdown_timer.dart';
import '../widgets/question_card.dart';
import 'answer_reveal_screen.dart';
import 'results_screen.dart';

class DeepDiveQuestionScreen extends ConsumerStatefulWidget {
  final String mode; // daily, quick, category, endless
  final String? category;
  final String? difficulty;
  final int numQuestions;
  final int answerTimer;
  final bool replay;

  const DeepDiveQuestionScreen({
    super.key,
    required this.mode,
    this.category,
    this.difficulty,
    this.numQuestions = 7,
    this.answerTimer = 25,
    this.replay = false,
  });

  @override
  ConsumerState<DeepDiveQuestionScreen> createState() => _DeepDiveQuestionScreenState();
}

class _DeepDiveQuestionScreenState extends ConsumerState<DeepDiveQuestionScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final session = ref.read(clientSessionProvider);
      final ctrl = ref.read(deepDiveSoloControllerProvider);
      ctrl.setPlayerId(session.playerId);
      ctrl.startSession(
        mode: widget.mode,
        playerId: session.playerId,
        playerName: session.playerName,
        category: widget.category,
        difficulty: widget.difficulty,
        numQuestions: widget.numQuestions,
        answerTimer: widget.answerTimer,
        replay: widget.replay,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final clientSession = ref.watch(clientSessionProvider);
    final ctrl = ref.watch(deepDiveSoloControllerProvider);

    if (ctrl.isLoading && ctrl.session == null) {
      return const Scaffold(
        backgroundColor: PlayNedTokens.background,
        appBar: PlatformAppBar(title: 'DeepDive'),
        body: Center(child: CircularProgressIndicator(color: Color(0xFF0EA5E9))),
      );
    }

    if (ctrl.errorMessage != null && ctrl.session == null) {
      return Scaffold(
        backgroundColor: PlayNedTokens.background,
        appBar: const PlatformAppBar(title: 'DeepDive'),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, color: PlayNedTokens.terracotta, size: 42),
                  const SizedBox(height: 12),
                  Text(
                    ctrl.errorMessage!,
                    textAlign: TextAlign.center,
                    style: PlayNedTokens.body,
                  ),
                  const SizedBox(height: 20),
                  PlayNedButton(
                    label: 'Back to Modes',
                    onPressed: () => context.pop(),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final sess = ctrl.session;
    if (sess == null) return const SizedBox.shrink();

    // 1. Answer Reveal screen
    if (ctrl.currentReveal != null) {
      final reveal = ctrl.currentReveal!;
      final isSessionDone = sess.status == 'completed' || reveal.endlessEliminated;
      return DeepDiveAnswerRevealScreen(
        reveal: reveal,
        isLastQuestion: isSessionDone,
        isEndless: sess.mode == 'endless',
        onNext: () async {
          if (isSessionDone) {
            // Clear reveal so ResultsScreen renders
            await ctrl.nextQuestion(clientSession.playerId);
          } else {
            await ctrl.nextQuestion(clientSession.playerId);
          }
        },
        onStopEndless: sess.mode == 'endless' && !isSessionDone
            ? () => ctrl.stopEndlessRun(clientSession.playerId)
            : null,
      );
    }

    // 2. Final Results screen
    if (sess.status == 'completed' || sess.currentQuestion == null) {
      return DeepDiveResultsScreen(
        mode: sess.mode,
        totalScore: sess.totalScore,
        maxPossibleScore: sess.mode == 'endless' ? null : (sess.totalQuestions ?? 7) * 100,
        correctAnswers: sess.correctAnswers,
        incorrectAnswers: sess.incorrectAnswers,
        averageRarity: sess.averageRarity,
        rarestAnswer: sess.rarestAnswer,
        rarestScore: sess.rarestScore,
        isReplay: sess.isReplay,
        onPlayAgain: () {
          ctrl.startSession(
            mode: widget.mode,
            playerId: clientSession.playerId,
            playerName: clientSession.playerName,
            category: widget.category,
            difficulty: widget.difficulty,
            numQuestions: widget.numQuestions,
            answerTimer: widget.answerTimer,
            replay: widget.replay,
          );
        },
      );
    }

    // 3. Active Question screen
    final q = sess.currentQuestion!;
    return Scaffold(
      backgroundColor: PlayNedTokens.background,
      appBar: PlatformAppBar(
        title: 'DeepDive • ${_modeTitle(sess.mode)}',
        actions: [
          if (sess.mode == 'endless' && sess.correctAnswers > 0)
            TextButton.icon(
              icon: const Icon(Icons.flag_outlined, size: 16, color: PlayNedTokens.brandGold),
              label: Text(
                'Bank & Stop',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: PlayNedTokens.brandGold,
                ),
              ),
              onPressed: () => ctrl.stopEndlessRun(clientSession.playerId),
            ),
        ],
      ),
      body: PlayNedBackgroundPattern(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(PlayNedTokens.space24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (sess.isReplay)
                    Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: PlayNedTokens.brandGold.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
                        border: Border.all(color: PlayNedTokens.brandGold.withOpacity(0.35)),
                      ),
                      child: Text(
                        'Practice Replay Mode — Scores will not overwrite today\'s official Daily Leaderboard.',
                        style: GoogleFonts.inter(fontSize: 12, color: PlayNedTokens.brandGold),
                      ),
                    ),
                  DeepDiveCountdownTimer(
                    remainingSeconds: ctrl.remainingSeconds,
                    totalSeconds: q.answerTimer,
                  ),
                  const SizedBox(height: PlayNedTokens.space20),
                  DeepDiveQuestionCard(
                    question: q,
                    totalScore: sess.totalScore,
                  ),
                  const SizedBox(height: PlayNedTokens.space20),
                  DeepDiveAnswerInput(
                    isLocked: false,
                    isSubmitting: ctrl.isSubmitting,
                    onSubmit: (text) => ctrl.submitAnswer(
                      playerId: clientSession.playerId,
                      answer: text,
                    ),
                  ),
                  if (ctrl.errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      ctrl.errorMessage!,
                      style: GoogleFonts.inter(color: PlayNedTokens.terracotta, fontSize: 13),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _modeTitle(String mode) {
    switch (mode) {
      case 'daily':
        return 'Daily Dive';
      case 'category':
        return widget.category ?? 'Category';
      case 'endless':
        return 'Endless Dive';
      default:
        return 'Quick Dive';
    }
  }
}
