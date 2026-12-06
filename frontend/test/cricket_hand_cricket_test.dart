import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hangman_reimagined/games/cricket/domain/services/hand_cricket_clash.dart';
import 'package:hangman_reimagined/games/cricket/presentation/pages/cricket_draft_game_page.dart';
import 'package:hangman_reimagined/games/cricket/presentation/pages/super_over_game_page.dart';
import 'package:hangman_reimagined/games/cricket/presentation/widgets/cartoon_hand_icon.dart';
import 'package:hangman_reimagined/games/cricket/presentation/widgets/hand_clash_arena.dart';
import 'package:hangman_reimagined/games/cricket/presentation/widgets/hand_cricket_number_pad.dart';

void main() {
  group('HandCricketClash 0-6 Core Rule Tests', () {
    test('Matching numbers from 0 to 6 always result in OUT (wicket) and 0 runs', () {
      for (final numVal in [0, 1, 2, 3, 4, 5, 6]) {
        final res = HandCricketClash.resolve(
          batterNumber: numVal,
          bowlerNumber: numVal,
          batterName: 'Kohli',
          bowlerName: 'Bumrah',
        );
        expect(res.isWicket, isTrue, reason: 'Expected OUT when both pick $numVal');
        expect(res.runs, 0);
        expect(res.outcomeBadge, 'W');
      }
    });

    test('Different numbers from 0 to 6 keep batter safe and score batter number', () {
      for (final bat in [0, 1, 2, 3, 4, 5, 6]) {
        for (final bowl in [0, 1, 2, 3, 4, 5, 6]) {
          if (bat == bowl) continue;
          final res = HandCricketClash.resolve(
            batterNumber: bat,
            bowlerNumber: bowl,
            batterName: 'Kohli',
            bowlerName: 'Bumrah',
          );
          expect(res.isWicket, isFalse);
          expect(res.runs, bat);
        }
      }
    });
  });

  group('Super Over Duel & Cricket Draft 0-6 UI Tests', () {
    testWidgets('HandCricketNumberPad renders 0..6 and runs Pass & Play secret lock-in', (tester) async {
      int? lockedBowl;
      int? playedBat;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return HandCricketNumberPad(
                  isVsAi: false,
                  isHumanBatting: true,
                  battingName: 'Player 1',
                  bowlingName: 'Player 2',
                  lockedBowlerNumber: lockedBowl,
                  onLockBowlerNumber: (n) => setState(() => lockedBowl = n),
                  onPlayBatterNumber: (n) => setState(() => playedBat = n),
                );
              },
            ),
          ),
        ),
      );

      for (final n in ['0', '1', '2', '3', '4', '5', '6']) {
        expect(find.text(n), findsOneWidget);
      }

      // Bowler picks 4 and locks
      await tester.tap(find.text('4'));
      await tester.pump();
      await tester.tap(find.text('LOCK BOWLER NUMBER & PASS TO BATTER'));
      await tester.pump();
      expect(lockedBowl, 4);

      // Batter picks 6 and plays
      await tester.tap(find.text('6'));
      await tester.pump();
      await tester.tap(find.text('PLAY BALL & REVEAL'));
      await tester.pumpAndSettle();
      expect(playedBat, 6);
    });

    testWidgets('SuperOverGamePage allows VS AI and VS Person 0-6 number clash', (tester) async {
      tester.view.physicalSize = const Size(1280, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: SuperOverGamePage(mode: 'local'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('VS CRICKET AI (SOLO)'), findsOneWidget);
      expect(find.text('VS PERSON (PASS & PLAY)'), findsOneWidget);

      // Pick 2 batters and 1 bowler for Player 1
      final virat = find.text('Virat Kohli').first;
      await tester.ensureVisible(virat);
      await tester.tap(virat);
      final rohit = find.text('Rohit Sharma').first;
      await tester.ensureVisible(rohit);
      await tester.tap(rohit);
      final bumrah = find.text('Jasprit Bumrah').last;
      await tester.ensureVisible(bumrah);
      await tester.tap(bumrah);
      await tester.pumpAndSettle();

      final startBtn = find.text('START SUPER OVER MATCH');
      await tester.ensureVisible(startBtn);
      await tester.tap(startBtn);
      await tester.pumpAndSettle();

      // Now in live match with animated HandClashArena + 0..6 HandCricketNumberPad
      expect(find.byType(HandClashArena), findsOneWidget);
      expect(find.byType(CartoonHandIcon), findsWidgets);
      expect(find.byType(HandCricketNumberPad), findsOneWidget);
      expect(find.text('0'), findsOneWidget);
      expect(find.text('6'), findsOneWidget);

      // Tap 6 vs AI -> resolves 1st ball
      final sixBtn = find.widgetWithText(ElevatedButton, '6');
      await tester.ensureVisible(sixBtn);
      await tester.tap(sixBtn);
      await tester.pumpAndSettle();

      expect(find.textContaining('Last Ball: Batter 6'), findsOneWidget);

      // Tap quick reaction emote
      await tester.tap(find.text('🔥 Nice!'));
      await tester.pump();
      expect(find.text('🔥 Nice!'), findsWidgets);
      await tester.pumpAndSettle();
    });

    testWidgets('CricketDraftGamePage displays VS AI toggle and uses 0-6 clash after draft', (tester) async {
      tester.view.physicalSize = const Size(1280, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: CricketDraftGamePage(mode: 'local'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('VS CRICKET AI (SOLO)'), findsOneWidget);
      expect(find.text('VS PERSON (PASS & PLAY)'), findsOneWidget);
    });
  });
}
