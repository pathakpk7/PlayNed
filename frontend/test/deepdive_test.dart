import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hangman_reimagined/games/deepdive/models/deepdive_room.dart';
import 'package:hangman_reimagined/games/deepdive/models/game_session.dart';
import 'package:hangman_reimagined/games/deepdive/models/player_score.dart';
import 'package:hangman_reimagined/games/deepdive/models/question.dart';
import 'package:hangman_reimagined/games/deepdive/models/rarity_result.dart';
import 'package:hangman_reimagined/games/deepdive/screens/answer_reveal_screen.dart';
import 'package:hangman_reimagined/games/deepdive/screens/deepdive_home_screen.dart';
import 'package:hangman_reimagined/games/deepdive/screens/mode_selection_screen.dart';
import 'package:hangman_reimagined/games/deepdive/screens/results_screen.dart';
import 'package:hangman_reimagined/games/deepdive/widgets/answer_input.dart';
import 'package:hangman_reimagined/games/deepdive/widgets/countdown_timer.dart';
import 'package:hangman_reimagined/games/deepdive/widgets/leaderboard_widget.dart';
import 'package:hangman_reimagined/games/deepdive/widgets/question_card.dart';
import 'package:hangman_reimagined/core/router/app_router.dart';
import 'package:hangman_reimagined/platform/registry/game_registry.dart';

Widget _wrapWithApp(Widget child, {Size size = const Size(1280, 800)}) {
  return ProviderScope(
    child: MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(size: size),
        child: child,
      ),
    ),
  );
}

void main() {
  group('DeepDive Registry & Models', () {
    test('DeepDive is registered in PlayNedGameRegistry', () {
      final meta = PlayNedGameRegistry.getGame('deepdive');
      expect(meta, isNotNull);
      expect(meta!.name, 'DeepDive');
      expect(meta.tagline, 'Think deeper. Answer smarter. Score higher.');
      expect(meta.maxPlayers, 8);
    });

    test('DeepDive models deserialize accurately', () {
      final session = DeepDiveSoloSession.fromJson({
        'session_id': 's1',
        'mode': 'quick',
        'status': 'in_progress',
        'total_score': 133,
        'correct_answers': 2,
        'incorrect_answers': 0,
        'current_question': {
          'id': 'an_02',
          'question_text': 'Name a fast land animal.',
          'category': 'Animals & Nature',
          'difficulty': 'easy',
          'answer_timer': 25,
          'question_number': 3,
          'total_questions': 7,
          'remaining_seconds': 24.0,
        },
      });

      expect(session.sessionId, 's1');
      expect(session.totalScore, 133);
      expect(session.currentQuestion?.questionNumber, 3);

      final mpState = DeepDiveMultiplayerState.fromJson(
        {
          'session_id': 'mp1',
          'mode': 'friend_challenge',
          'player_ids': ['p1', 'p2'],
          'player_names': {'p1': 'Alice', 'p2': 'Bob'},
          'host_player_id': 'p1',
          'phase': 'ANSWER_REVEAL',
          'status': 'in_progress',
          'current_index': 0,
          'total_questions': 7,
          'scores': {'p1': 50, 'p2': 83},
          'current_reveal': {
            'question_id': 'an_02',
            'question_text': 'Name a fast land animal.',
            'explanation': 'Fast mammals.',
            'total_valid_submissions': 2,
            'player_results': [
              {
                'player_id': 'p1',
                'player_name': 'Alice',
                'submitted_answer': 'Cheetah',
                'canonical_answer': 'Cheetah',
                'is_valid': true,
                'match_method': 'exact',
                'rarity_score': 50,
              },
              {
                'player_id': 'p2',
                'player_name': 'Bob',
                'submitted_answer': 'Springbok',
                'canonical_answer': 'Springbok',
                'is_valid': true,
                'match_method': 'exact',
                'rarity_score': 83,
              },
            ],
            'distribution': [
              {
                'canonical_answer': 'Cheetah',
                'count': 1,
                'percentage': 50.0,
                'rarity_score': 50,
                'players': ['Alice'],
              },
              {
                'canonical_answer': 'Springbok',
                'count': 1,
                'percentage': 50.0,
                'rarity_score': 83,
                'players': ['Bob'],
              },
            ],
          },
        },
        localPlayerId: 'p2',
      );

      expect(mpState.currentReveal?.canonicalAnswer, 'Springbok');
      expect(mpState.currentReveal?.rarityScore, 83);
    });
  });

  group('DeepDive Screens & Widgets (Desktop & Mobile)', () {
    testWidgets('DeepDiveHomeScreen renders branding, formula, and mode triggers', (tester) async {
      await tester.pumpWidget(_wrapWithApp(const DeepDiveHomeScreen()));
      await tester.pumpAndSettle();

      expect(find.text('DeepDive'), findsWidgets);
      expect(find.text('Think deeper. Answer smarter. Score higher.'), findsOneWidget);
      expect(find.text('Choose Game Mode'), findsOneWidget);
      expect(find.text('Score = 100 × (1 − n / N)'), findsOneWidget);
    });

    testWidgets('DeepDiveModeSelectionScreen renders all 6 modes on mobile width', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(_wrapWithApp(const DeepDiveModeSelectionScreen(), size: const Size(390, 844)));
      await tester.pumpAndSettle();

      expect(find.text('Solo Daily Dive'), findsOneWidget);
      expect(find.text('Quick Dive'), findsOneWidget);
      expect(find.text('Friend Challenge'), findsOneWidget);
      expect(find.text('Multiplayer Party'), findsOneWidget);
      expect(find.text('Category Challenge'), findsOneWidget);
      expect(find.text('Endless Dive'), findsOneWidget);
    });

    testWidgets('QuestionCard, CountdownTimer, and AnswerInput submit text cleanly', (tester) async {
      String? submitted;
      const q = DeepDiveQuestion(
        id: 'an_02',
        questionText: 'Name a land animal known to run faster than 60 km/h.',
        category: 'Animals & Nature',
        difficulty: 'easy',
        questionNumber: 2,
        totalQuestions: 7,
      );

      await tester.pumpWidget(
        _wrapWithApp(
          Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  const DeepDiveCountdownTimer(remainingSeconds: 19, totalSeconds: 25),
                  const DeepDiveQuestionCard(question: q, totalScore: 83),
                  DeepDiveAnswerInput(
                    isLocked: false,
                    isSubmitting: false,
                    onSubmit: (val) => submitted = val,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('DEPTH 200m'), findsOneWidget);
      expect(find.text('19s'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Springbok');
      await tester.tap(find.text('Lock In Answer'));
      await tester.pump();

      expect(submitted, 'Springbok');
    });

    testWidgets('AnswerRevealScreen displays canonical match, rarity, and distribution', (tester) async {
      const reveal = AnswerRevealData(
        questionId: 'an_02',
        questionText: 'Name a fast land animal.',
        submittedAnswer: 'Springbok',
        canonicalAnswer: 'Springbok',
        isValid: true,
        matchMethod: 'exact',
        rarityScore: 83,
        raritySource: 'live_group',
        totalValidSubmissions: 6,
        explanation: 'Springboks can reach 88 km/h.',
        totalScore: 83,
        distribution: [
          RarityDistributionItem(
            canonicalAnswer: 'Cheetah',
            count: 3,
            percentage: 50.0,
            rarityScore: 50,
            isPlayerChoice: false,
          ),
          RarityDistributionItem(
            canonicalAnswer: 'Springbok',
            count: 1,
            percentage: 16.7,
            rarityScore: 83,
            isPlayerChoice: true,
          ),
        ],
      );

      var nextTapped = false;
      await tester.pumpWidget(
        _wrapWithApp(
          DeepDiveAnswerRevealScreen(
            reveal: reveal,
            isLastQuestion: false,
            onNext: () => nextTapped = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('VALID ANSWER'), findsOneWidget);
      expect(find.textContaining('Springbok'), findsWidgets);
      expect(find.text('Next Question'), findsOneWidget);
      await tester.tap(find.text('Next Question'));
      expect(nextTapped, isTrue);
    });

    testWidgets('ResultsScreen and LeaderboardWidget render final standings', (tester) async {
      const entries = [
        DeepDiveLeaderboardEntry(
          rank: 1,
          playerId: 'p1',
          playerName: 'DeepThinker',
          totalScore: 540,
          correctAnswers: 7,
          completionTimeSeconds: 61.2,
          rarestAnswer: 'Pronghorn',
          rarestScore: 92,
        ),
      ];

      await tester.pumpWidget(
        _wrapWithApp(
          const DeepDiveResultsScreen(
            mode: 'friend_challenge',
            totalScore: 540,
            correctAnswers: 7,
            incorrectAnswers: 0,
            averageRarity: 77.1,
            rarestAnswer: 'Pronghorn',
            rarestScore: 92,
            multiplayerStandings: entries,
            localPlayerId: 'p1',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('VICTORY • RANK #1'), findsOneWidget);
      expect(find.text('540'), findsWidgets);
      expect(find.byType(DeepDiveLeaderboardWidget), findsOneWidget);
    });

    testWidgets('Enter DeepDive button on GameDetailPage opens DeepDiveHomeScreen', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      appRouter.go('/games/deepdive');
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            routerConfig: appRouter,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Enter DeepDive'), findsOneWidget);
      await tester.tap(find.text('Enter DeepDive'));
      await tester.pumpAndSettle();

      expect(find.byType(DeepDiveHomeScreen), findsOneWidget);
      expect(find.text('Choose Game Mode'), findsOneWidget);
    });
  });
}
