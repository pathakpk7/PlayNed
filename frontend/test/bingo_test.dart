import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hangman_reimagined/core/theme/app_theme.dart';
import 'package:hangman_reimagined/games/bingo/models/bingo_models.dart';
import 'package:hangman_reimagined/games/bingo/presentation/pages/bingo_game_page.dart';
import 'package:hangman_reimagined/games/bingo/services/bingo_engine.dart';

void main() {
  group('Classic 1–25 Bingo Card Generation & Validation Tests', () {
    test('Generates valid 5x5 card containing each number 1..25 once (no FREE, no repeats)', () {
      final card = BingoEngine.generateCard(rng: Random(42));

      expect(card.cells.length, 25);
      expect(card.marked.length, 25);
      expect(card.isFree(12), isFalse);
      expect(card.marked.every((m) => !m), isTrue);

      final unique = card.cells.toSet();
      expect(unique.length, 25);
      expect(unique.containsAll(List.generate(25, (i) => i + 1)), isTrue);
      expect(BingoEngine.isValid1To25Card(card.cells), isTrue);
    });

    test('Rejects duplicate numbers or out-of-range cards', () {
      final dupCard = List<int>.generate(25, (i) => i == 24 ? 1 : i + 1);
      expect(BingoEngine.isValid1To25Card(dupCard), isFalse);

      final outOfRange = List<int>.generate(25, (i) => i + 2);
      expect(BingoEngine.isValid1To25Card(outOfRange), isFalse);
    });

    test('Deterministic generation with same Random seed produces identical card', () {
      final card1 = BingoEngine.generateCard(rng: Random(12345));
      final card2 = BingoEngine.generateCard(rng: Random(12345));

      expect(card1.cells, card2.cells);
    });

    test('Different Random seeds produce different cards', () {
      final card1 = BingoEngine.generateCard(rng: Random(100));
      final card2 = BingoEngine.generateCard(rng: Random(200));

      final diffCount = List.generate(25, (i) => card1.cells[i] != card2.cells[i])
          .where((diff) => diff)
          .length;
      expect(diffCount, greaterThan(0));
    });
  });

  group('Classic 1–25 Turn-Based Calling & Cross-Off Tests', () {
    test('Initializes state with 25-number pool and Player 1 first turn', () {
      final state = BingoEngine.createInitialState(
        playerIds: ['p1', 'p2'],
        playerNames: {'p1': 'Player 1', 'p2': 'Player 2'},
        pattern: BingoPattern.classic,
      );

      expect(state.drawPool.length, 25);
      expect(state.drawPool.toSet(), Set.from(List.generate(25, (i) => i + 1)));
      expect(state.drawnNumbers, isEmpty);
      expect(state.currentNumber, isNull);
      expect(state.currentTurnPlayerId, 'p1');
      expect(state.isGameOver, isFalse);
      expect(state.winnerId, isNull);
    });

    test('Calling a number crosses it off on BOTH players grids and advances turn', () {
      final state0 = BingoEngine.createInitialState(
        playerIds: ['p1', 'p2'],
        playerNames: {'p1': 'Alice', 'p2': 'Bob'},
        rng: Random(42),
      );

      // Wrong player turn rejected
      final blocked = BingoEngine.callNumber(state0, 'p2', 14);
      expect(blocked.drawnNumbers, isEmpty);

      // Player 1 calls 14
      final state1 = BingoEngine.callNumber(state0, 'p1', 14);
      expect(state1.currentNumber, 14);
      expect(state1.drawnNumbers, [14]);
      expect(state1.drawPool.contains(14), isFalse);
      expect(state1.currentTurnPlayerId, 'p2');

      for (final pid in ['p1', 'p2']) {
        final card = state1.cards[pid]!;
        final idx = card.cells.indexOf(14);
        expect(idx, isNonNegative);
        expect(card.marked[idx], isTrue);
      }

      // Calling already-called number is ignored
      final stateDup = BingoEngine.callNumber(state1, 'p2', 14);
      expect(stateDup.drawnNumbers, [14]);
      expect(stateDup.currentTurnPlayerId, 'p2');
    });

    test('Shouting Bingo ends match when 5-in-a-row is completed', () {
      final sequential = List<int>.generate(25, (i) => i + 1);
      // Arrange P2 so numbers 1..5 never form a line together:
      // Row1: [1, 6, 7, 8, 9], Row2: [10, 2, 11, 12, 13], ...
      final nonAlignedP2 = [
        1, 10, 11, 12, 13,
        14, 2, 15, 16, 17,
        18, 19, 20, 3, 21,
        22, 4, 23, 24, 9,
        6, 7, 8, 5, 25,
      ];
      var state = BingoEngine.createInitialState(
        playerIds: ['p1', 'p2'],
        playerNames: {'p1': 'Alice', 'p2': 'Bob'},
        customCards: {'p1': sequential, 'p2': nonAlignedP2},
      );

      // P1 calls 1,2,3,4,5 alternating with P2 calling 6,7,8,9
      final moves = [
        ('p1', 1),
        ('p2', 6),
        ('p1', 2),
        ('p2', 7),
        ('p1', 3),
        ('p2', 8),
        ('p1', 4),
        ('p2', 9),
        ('p1', 5),
      ];
      for (final (pid, num) in moves) {
        state = BingoEngine.callNumber(state, pid, num);
      }

      expect(state.eligibleBingoPlayers, contains('p1'));
      expect(state.isGameOver, isFalse);

      // P2 tries premature Bingo shout -> rejected
      final invalidShout = BingoEngine.shoutBingo(state, 'p2');
      expect(invalidShout.isGameOver, isFalse);

      // P1 shouts Bingo!
      final wonState = BingoEngine.shoutBingo(state, 'p1');
      expect(wonState.isGameOver, isTrue);
      expect(wonState.winnerId, 'p1');
      expect(wonState.winningPattern, 'Row 1');
      expect(wonState.winningCells, [0, 1, 2, 3, 4]);
    });

    test('AI picks valid uncalled 1..25 numbers', () {
      final state = BingoEngine.createInitialState(
        playerIds: ['p1', 'p2'],
        playerNames: {'p1': 'Player 1', 'p2': 'CPU'},
        rng: Random(7),
      );
      final afterP1 = BingoEngine.callNumber(state, 'p1', 13);
      final pick = BingoEngine.pickAiCallNumber(afterP1, 'p2', BingoDifficulty.hard);
      expect(pick, isNotNull);
      expect(pick, inInclusiveRange(1, 25));
      expect(pick, isNot(13));
    });
  });

  group('Bingo Win Pattern Detection Tests', () {
    test('Classic row win', () {
      final card = BingoEngine.generateCard(rng: Random(1));
      final newMarked = List<bool>.from(card.marked);
      for (final idx in [0, 1, 2, 3, 4]) {
        newMarked[idx] = true;
      }
      final modifiedCard = card.copyWith(marked: newMarked);

      final win = BingoEngine.checkWinner(modifiedCard, BingoPattern.classic);
      expect(win.isWinner, isTrue);
      expect(win.patternName, 'Row 1');
      expect(win.winningCells, [0, 1, 2, 3, 4]);
    });

    test('Classic column win', () {
      final card = BingoEngine.generateCard(rng: Random(2));
      final newMarked = List<bool>.from(card.marked);
      for (final idx in [2, 7, 12, 17, 22]) {
        newMarked[idx] = true;
      }
      final modifiedCard = card.copyWith(marked: newMarked);

      final win = BingoEngine.checkWinner(modifiedCard, BingoPattern.classic);
      expect(win.isWinner, isTrue);
      expect(win.patternName, 'Column 3');
      expect(win.winningCells, [2, 7, 12, 17, 22]);
    });

    test('Classic diagonal win (top-left to bottom-right)', () {
      final card = BingoEngine.generateCard(rng: Random(3));
      final newMarked = List<bool>.from(card.marked);
      for (final idx in [0, 6, 12, 18, 24]) {
        newMarked[idx] = true;
      }
      final modifiedCard = card.copyWith(marked: newMarked);

      final win = BingoEngine.checkWinner(modifiedCard, BingoPattern.classic);
      expect(win.isWinner, isTrue);
      expect(win.patternName, contains('Diagonal'));
      expect(win.winningCells, [0, 6, 12, 18, 24]);
    });

    test('Four Corners pattern win', () {
      final card = BingoEngine.generateCard(rng: Random(4));
      final newMarked = List<bool>.from(card.marked);
      for (final idx in [0, 4, 20, 24]) {
        newMarked[idx] = true;
      }
      final modifiedCard = card.copyWith(marked: newMarked);

      final win = BingoEngine.checkWinner(modifiedCard, BingoPattern.fourCorners);
      expect(win.isWinner, isTrue);
      expect(win.patternName, 'Four Corners');
      expect(win.winningCells, [0, 4, 20, 24]);
    });

    test('X Pattern & Blackout pattern wins', () {
      final card = BingoEngine.generateCard(rng: Random(5));
      final newMarked = List<bool>.from(card.marked);
      for (final idx in [0, 6, 12, 18, 24, 4, 8, 16, 20]) {
        newMarked[idx] = true;
      }
      expect(
        BingoEngine.checkWinner(card.copyWith(marked: newMarked), BingoPattern.xPattern).isWinner,
        isTrue,
      );

      final allMarked = List<bool>.filled(25, true);
      expect(
        BingoEngine.checkWinner(card.copyWith(marked: allMarked), BingoPattern.blackout).isWinner,
        isTrue,
      );
    });
  });

  group('Classic 1–25 Bingo Widget Flow Tests', () {
    testWidgets('Setup 1–25 grids, alternate calls, cross off, and Shout Bingo in Pass & Play',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const BingoGamePage(mode: 'local'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Player 1 setup screen appears
      expect(find.textContaining('FILL YOUR 5×5 GRID'), findsOneWidget);
      expect(find.text('NEXT: #1'), findsOneWidget);

      // Test manual tap places #1 cleanly, then fill sequential 1..25
      await tester.tap(find.text('1 → 25 Order'));
      await tester.pumpAndSettle();
      expect(find.text('READY 25/25'), findsOneWidget);

      await tester.tap(find.text('LOCK GRID & SETUP PLAYER 2'));
      await tester.pumpAndSettle();

      // Player 2 setup screen
      expect(find.textContaining('PLAYER 2: FILL YOUR 5×5 GRID'), findsOneWidget);
      await tester.tap(find.text('1 → 25 Order'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('START MATCH!'));
      await tester.pumpAndSettle();

      // Active match view with 1..25 grids & Called Numbers (1–25)
      expect(find.text('CALLED NUMBERS (1–25)'), findsOneWidget);
      expect(find.text('0 / 25 CALLED'), findsOneWidget);

      // P1 calls 1, P2 calls 6, P1 calls 2, P2 calls 7, P1 calls 3, P2 calls 8, P1 calls 4, P2 calls 9, P1 calls 5
      Future<void> callSquare(String numLabel) async {
        await tester.tap(find.text(numLabel).first);
        await tester.pumpAndSettle();
      }

      await callSquare('1');
      expect(find.text('1 / 25 CALLED'), findsOneWidget);
      await callSquare('6');
      await callSquare('2');
      await callSquare('7');
      await callSquare('3');
      await callSquare('8');
      await callSquare('4');
      await callSquare('9');
      await callSquare('5');

      // Now Player 1 completed Row 1 (1..5), switch tab back to Player 1 if needed or tap SHOUT BINGO!
      await tester.tap(find.textContaining('PLAYER 1').first);
      await tester.pumpAndSettle();

      expect(find.text('SHOUT BINGO!'), findsOneWidget);
      await tester.tap(find.text('SHOUT BINGO!'));
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();

      expect(find.text('BINGO!'), findsOneWidget);
      expect(find.text('REMATCH'), findsOneWidget);
    });
  });
}
