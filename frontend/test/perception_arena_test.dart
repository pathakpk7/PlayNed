import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hangman_reimagined/games/perception_arena/config/perception_config.dart';
import 'package:hangman_reimagined/games/perception_arena/models/perception_models.dart';
import 'package:hangman_reimagined/games/perception_arena/screens/perception_challenges_screen.dart';
import 'package:hangman_reimagined/games/perception_arena/screens/perception_home_screen.dart';
import 'package:hangman_reimagined/games/perception_arena/services/perception_api_service.dart';
import 'package:hangman_reimagined/games/perception_arena/widgets/challenges/angle_challenge_widget.dart';
import 'package:hangman_reimagined/games/perception_arena/widgets/challenges/color_sense_widget.dart';
import 'package:hangman_reimagined/games/perception_arena/widgets/challenges/shape_balance_widget.dart';
import 'package:hangman_reimagined/games/perception_arena/widgets/challenges/split_challenge_widget.dart';
import 'package:hangman_reimagined/games/perception_arena/widgets/result_breakdown_card.dart';
import 'package:hangman_reimagined/games/perception_arena/widgets/skill_radar_chart.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/release_center_dialog.dart';
import 'package:hangman_reimagined/platform/registry/game_registry.dart';
import 'package:hangman_reimagined/platform/services/update_manager_service.dart';

class _FakePerceptionApiService extends PerceptionApiService {
  @override
  Future<Map<String, dynamic>> fetchDailyOverview({required String playerId, String? challengeDate}) async {
    return {
      'challengeDate': '2026-12-07',
      'totalChallenges': 8,
      'completed': false,
      'currentStreak': 2,
      'bestStreak': 4,
      'leaderboard': [],
    };
  }

  @override
  Future<PerceptionPlayerProfile> fetchProfile(String playerId) async {
    return PerceptionPlayerProfile.fromJson({
      'playerId': playerId,
      'playerName': 'Tester',
      'totalGamesPlayed': 4,
      'totalChallengesCompleted': 8,
      'overallAccuracy': 88.5,
      'bestScore': 940,
      'dailyStreak': 2,
      'bestDailyStreak': 4,
      'survivalBestLevel': 5,
      'multiplayerWins': 1,
      'totalXp': 320,
      'levelInfo': {'level': 3, 'level_xp': 40, 'next_level_xp': 120},
      'skillProfile': [],
      'achievements': [
        {
          'id': 'first_impression',
          'name': 'First Impression',
          'description': 'Complete your first challenge.',
          'category': 'milestone',
          'xpReward': 50,
          'icon': 'spark',
          'unlocked': true,
        }
      ],
    });
  }
}

Widget _wrap(Widget child, {Size size = const Size(1200, 800)}) {
  return ProviderScope(
    overrides: [
      perceptionApiServiceProvider.overrideWithValue(_FakePerceptionApiService()),
    ],
    child: MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(size: size),
        child: Scaffold(body: child),
      ),
    ),
  );
}

void main() {
  group('Perception Arena Registry & Models', () {
    test('Perception Arena is registered in PlayNedGameRegistry', () {
      final meta = PlayNedGameRegistry.getGame('perception_arena');
      expect(meta, isNotNull);
      expect(meta!.name, PerceptionConfig.arenaTitle);
      expect(meta.maxPlayers, 8);
      expect(PerceptionConfig.challengeCatalog.length, 8);
    });

    test('Perception models deserialize cleanly', () {
      final sess = PerceptionSession.fromJson({
        'sessionId': 's1',
        'mode': 'survival',
        'gameId': 'mixed',
        'difficulty': 'easy',
        'status': 'in_progress',
        'isReplay': false,
        'currentIndex': 0,
        'hp': 100,
        'maxHp': 100,
        'survivalLevel': 1,
        'totalScore': 910,
        'totalXp': 30,
        'completedRounds': 1,
        'averageAccuracy': 94.5,
        'totalResponseTimeMs': 1800,
      });
      expect(sess.sessionId, 's1');
      expect(sess.hp, 100);
      expect(sess.totalScore, 910);

      final res = PerceptionRoundResult.fromJson({
        'gameId': 'split',
        'rawScore': 880,
        'accuracy': 95.0,
        'responseTime': 2100,
        'difficulty': 'medium',
        'maxScore': 1000,
        'isValid': true,
        'xpEarned': 22,
        'explanation': 'Exact split!',
      });
      expect(res.rawScore, 880);
      expect(res.accuracy, 95.0);
    });
  });

  group('Perception Arena Interactive Widgets & Responsive Views', () {
    testWidgets('PerceptionHomeScreen and PerceptionChallengesScreen render on mobile without overflow',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(_wrap(const PerceptionHomeScreen(), size: const Size(390, 844)));
      await tester.pump();
      expect(find.text(PerceptionConfig.arenaTitle), findsWidgets);
      expect(find.text('Quick Play & 8 Games'), findsOneWidget);

      await tester.pumpWidget(_wrap(const PerceptionChallengesScreen(), size: const Size(390, 844)));
      await tester.pump();
      expect(find.text('Count'), findsOneWidget);
      expect(find.text('Track'), findsOneWidget);
    });

    testWidgets('Split, Angle, Shape Balance, and Color Sense widgets submit valid answers', (tester) async {
      Map<String, dynamic>? submitted;

      await tester.pumpWidget(_wrap(
        SplitChallengeWidget(
          roundSpec: const {'gameId': 'split', 'roundIndex': 0, 'targetLabel': '75%', 'orientationDeg': 0},
          onSubmit: (ans, _) => submitted = ans,
        ),
      ));
      expect(find.text('75%'), findsOneWidget);
      await tester.tap(find.text('LOCK SPLIT'));
      expect(submitted?['position'], isNotNull);

      submitted = null;
      await tester.pumpWidget(_wrap(
        AngleChallengeWidget(
          roundSpec: const {
            'gameId': 'angle',
            'roundIndex': 1,
            'subMode': 'construct',
            'baseRotationDeg': 0,
            'targetPromptDeg': 90,
            'angleType': 'Right Angle',
          },
          onSubmit: (ans, _) => submitted = ans,
        ),
      ));
      await tester.tap(find.textContaining('SUBMIT'));
      expect(submitted?['degrees'], isNotNull);

      submitted = null;
      await tester.pumpWidget(_wrap(
        ShapeBalanceChallengeWidget(
          roundSpec: const {
            'gameId': 'shape_balance',
            'roundIndex': 2,
            'subMode': 'identify',
            'prompt': 'Determine balance.',
            'items': [
              {'slot': -2, 'weight': 4, 'shape': 'cube'},
              {'slot': 2, 'weight': 4, 'shape': 'sphere'},
            ],
          },
          onSubmit: (ans, _) => submitted = ans,
        ),
      ));
      await tester.tap(find.text('Balanced'));
      expect(submitted?['choice'], 'balanced');

      submitted = null;
      await tester.pumpWidget(_wrap(
        ColorSenseChallengeWidget(
          roundSpec: const {
            'gameId': 'color_sense',
            'roundIndex': 3,
            'subMode': 'odd_one_out',
            'gridSize': 3,
            'prompt': 'Find the different shade.',
            'tiles': [
              {'index': 0, 'hex': '#D5A84B'},
              {'index': 1, 'hex': '#D5A84B'},
              {'index': 2, 'hex': '#D5A84B'},
              {'index': 3, 'hex': '#D5A84B'},
              {'index': 4, 'hex': '#38BDF8'},
              {'index': 5, 'hex': '#D5A84B'},
              {'index': 6, 'hex': '#D5A84B'},
              {'index': 7, 'hex': '#D5A84B'},
              {'index': 8, 'hex': '#D5A84B'},
            ],
          },
          onSubmit: (ans, _) => submitted = ans,
        ),
      ));
      await tester.tap(find.descendant(of: find.byType(GridView), matching: find.byType(InkWell)).at(4));
      expect(submitted?['selectedIndex'], 4);
    });

    testWidgets('SkillRadarChart, ResultBreakdownCard, and ReleaseCenterDialog render cleanly', (tester) async {
      await tester.pumpWidget(_wrap(
        SingleChildScrollView(
          child: Column(
            children: [
              const SkillRadarChart(
                attributes: [
                  PerceptionSkillAttribute(gameId: 'count', label: 'Counting', score: 85, attempts: 2, bestScore: 900, bestAccuracy: 92),
                  PerceptionSkillAttribute(gameId: 'track', label: 'Tracking', score: 75, attempts: 2, bestScore: 810, bestAccuracy: 85),
                  PerceptionSkillAttribute(gameId: 'angle', label: 'Angle', score: 90, attempts: 2, bestScore: 930, bestAccuracy: 95),
                  PerceptionSkillAttribute(gameId: 'tempo', label: 'Rhythm', score: 70, attempts: 1, bestScore: 760, bestAccuracy: 70),
                  PerceptionSkillAttribute(gameId: 'split', label: 'Proportion', score: 92, attempts: 2, bestScore: 940, bestAccuracy: 94),
                  PerceptionSkillAttribute(gameId: 'color_sense', label: 'Color', score: 80, attempts: 2, bestScore: 850, bestAccuracy: 88),
                  PerceptionSkillAttribute(gameId: 'shape_balance', label: 'Spatial', score: 88, attempts: 2, bestScore: 910, bestAccuracy: 91),
                  PerceptionSkillAttribute(gameId: 'sequence_recall', label: 'Memory', score: 78, attempts: 1, bestScore: 820, bestAccuracy: 78),
                ],
              ),
              ResultBreakdownCard(
                result: const PerceptionRoundResult(
                  gameId: 'split',
                  rawScore: 910,
                  accuracy: 96.5,
                  responseTimeMs: 1850,
                  difficulty: 'medium',
                  maxScore: 1000,
                  isValid: true,
                  xpEarned: 25,
                  explanation: 'Spot on!',
                  details: {},
                ),
                isNewPersonalBest: true,
                previousBestScore: 800,
                xpAwarded: 25,
                unlockedAchievements: const [
                  {'name': 'Human Calculator', 'xpReward': 100}
                ],
                hasNextRound: true,
                onNext: () {},
              ),
              const ReleaseCenterDialog(),
            ],
          ),
        ),
      ));
      await tester.pump();
      expect(find.text('NEW RECORD'), findsOneWidget);
      expect(find.text('PlayNed Release Center'), findsOneWidget);
      expect(find.text('Installed: v${UpdateManagerService.installedVersion}'), findsOneWidget);
    });
  });

  group('UpdateManagerService Safe Behavior', () {
    test('setMatchActive suppresses update notifications during active matches', () {
      final mgr = UpdateManagerService();
      expect(mgr.isMatchActive, isFalse);
      mgr.setMatchActive(true);
      expect(mgr.isMatchActive, isTrue);
      expect(mgr.shouldShowNotificationBanner, isFalse);
      mgr.setMatchActive(false);
      expect(mgr.isMatchActive, isFalse);
    });
  });
}
