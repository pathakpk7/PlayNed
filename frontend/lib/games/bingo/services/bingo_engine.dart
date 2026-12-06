import 'dart:math';
import '../models/bingo_models.dart';

/// Pure deterministic engine for Classic 1–25 Paper-and-Pencil Bingo.
class BingoEngine {
  static const int gridDimension = 5;
  static const int totalNumbers = 25;
  static const List<String> columnLetters = ['B', 'I', 'N', 'G', 'O'];

  /// Validates that [cells] contains every number 1..25 exactly once.
  static bool isValid1To25Card(List<int> cells) {
    if (cells.length != totalNumbers) return false;
    final seen = <int>{};
    for (final n in cells) {
      if (n < 1 || n > totalNumbers) return false;
      if (!seen.add(n)) return false;
    }
    return seen.length == totalNumbers;
  }

  /// Generates a shuffled 5x5 grid with every number 1..25 appearing once (no FREE square).
  static BingoCard generateCard({Random? rng, List<int>? customCells}) {
    if (customCells != null && isValid1To25Card(customCells)) {
      return BingoCard(
        cells: List<int>.from(customCells),
        marked: List<bool>.filled(totalNumbers, false),
      );
    }

    final random = rng ?? Random();
    final cells = List<int>.generate(totalNumbers, (i) => i + 1);
    cells.shuffle(random);
    return BingoCard(
      cells: cells,
      marked: List<bool>.filled(totalNumbers, false),
    );
  }

  /// Returns the uncalled 1..25 number pool in sequential order (or shuffled if seeded).
  static List<int> generateDrawPool({Random? rng}) {
    final pool = List<int>.generate(totalNumbers, (i) => i + 1);
    if (rng != null) {
      pool.shuffle(rng);
    }
    return pool;
  }

  static BingoWinResult checkWinner(BingoCard card, BingoPattern pattern) {
    final marked = card.marked;

    switch (pattern) {
      case BingoPattern.fourCorners:
        const corners = [0, 4, 20, 24];
        if (corners.every((c) => marked[c])) {
          return const BingoWinResult(
            isWinner: true,
            patternName: 'Four Corners',
            winningCells: corners,
          );
        }
        break;

      case BingoPattern.xPattern:
        const xCells = [0, 6, 12, 18, 24, 4, 8, 16, 20];
        if (xCells.every((c) => marked[c])) {
          return const BingoWinResult(
            isWinner: true,
            patternName: 'X Pattern',
            winningCells: [0, 4, 6, 8, 12, 16, 18, 20, 24],
          );
        }
        break;

      case BingoPattern.blackout:
        if (marked.every((m) => m)) {
          return BingoWinResult(
            isWinner: true,
            patternName: 'Blackout',
            winningCells: List<int>.generate(totalNumbers, (i) => i),
          );
        }
        break;

      case BingoPattern.classic:
        // 1. Check horizontal rows
        for (int r = 0; r < 5; r++) {
          final rowCells = [r * 5, r * 5 + 1, r * 5 + 2, r * 5 + 3, r * 5 + 4];
          if (rowCells.every((c) => marked[c])) {
            return BingoWinResult(
              isWinner: true,
              patternName: 'Row ${r + 1}',
              winningCells: rowCells,
            );
          }
        }

        // 2. Check vertical columns
        for (int c = 0; c < 5; c++) {
          final colCells = [c, c + 5, c + 10, c + 15, c + 20];
          if (colCells.every((idx) => marked[idx])) {
            return BingoWinResult(
              isWinner: true,
              patternName: 'Column ${c + 1}',
              winningCells: colCells,
            );
          }
        }

        // 3. Main Diagonal
        const mainDiag = [0, 6, 12, 18, 24];
        if (mainDiag.every((c) => marked[c])) {
          return const BingoWinResult(
            isWinner: true,
            patternName: 'Main Diagonal',
            winningCells: mainDiag,
          );
        }

        // 4. Anti-Diagonal
        const antiDiag = [4, 8, 12, 16, 20];
        if (antiDiag.every((c) => marked[c])) {
          return const BingoWinResult(
            isWinner: true,
            patternName: 'Anti Diagonal',
            winningCells: antiDiag,
          );
        }
        break;
    }

    return BingoWinResult.notWon;
  }

  static bool validateBingoClaim(BingoCard card, BingoPattern pattern) {
    return checkWinner(card, pattern).isWinner;
  }

  static BingoGameState createInitialState({
    required List<String> playerIds,
    required Map<String, String> playerNames,
    BingoPattern pattern = BingoPattern.classic,
    Map<String, List<int>>? customCards,
    Random? rng,
  }) {
    final cards = <String, BingoCard>{};
    for (final pid in playerIds) {
      cards[pid] = generateCard(
        rng: rng,
        customCells: customCards?[pid],
      );
    }

    final firstPid = playerIds.isNotEmpty ? playerIds.first : 'p1';
    final firstName = playerNames[firstPid] ?? firstPid;

    return BingoGameState(
      pattern: pattern,
      playerIds: playerIds,
      playerNames: playerNames,
      cards: cards,
      drawPool: generateDrawPool(),
      drawnNumbers: const [],
      drawIndex: 0,
      turnIndex: 0,
      currentTurnPlayerId: firstPid,
      eligibleBingoPlayers: const [],
      isGameOver: false,
      lastAction: '$firstName goes first! Tap a number (1–25) on your grid.',
      startedAt: DateTime.now(),
    );
  }

  /// Turn-based calling: [playerId] calls [number] (1..25) and EVERYONE crosses it off.
  static BingoGameState callNumber(
    BingoGameState state,
    String playerId,
    int number,
  ) {
    if (state.isGameOver) return state;
    if (playerId != state.currentTurnPlayerId) return state;
    if (number < 1 || number > totalNumbers) return state;
    if (state.drawnNumbers.contains(number)) return state;

    final newPool = List<int>.from(state.drawPool)..remove(number);
    final newDrawn = List<int>.from(state.drawnNumbers)..add(number);

    // Cross out the called number on ALL players' 5x5 grids
    final updatedCards = <String, BingoCard>{};
    state.cards.forEach((pid, card) {
      final copy = card.copyWith();
      copy.markNumber(number);
      updatedCards[pid] = copy;
    });

    // Check which players now have a complete winning pattern ready to shout Bingo!
    final eligible = <String>[];
    for (final pid in state.playerIds) {
      final card = updatedCards[pid];
      if (card != null && checkWinner(card, state.pattern).isWinner) {
        eligible.add(pid);
      }
    }

    final nextTurnIdx = state.playerIds.isNotEmpty
        ? (state.turnIndex + 1) % state.playerIds.length
        : 0;
    final nextPid = state.playerIds.isNotEmpty
        ? state.playerIds[nextTurnIdx]
        : state.currentTurnPlayerId;
    final callerName = state.playerNames[playerId] ?? playerId;

    bool isGameOver = false;
    String lastAction = '$callerName called $number! Crossed off on all grids.';
    if (newPool.isEmpty && eligible.isEmpty) {
      isGameOver = true;
      lastAction = 'All 25 numbers called without a Bingo!';
    }

    return BingoGameState(
      gameId: state.gameId,
      pattern: state.pattern,
      playerIds: state.playerIds,
      playerNames: state.playerNames,
      cards: updatedCards,
      drawPool: newPool,
      drawnNumbers: newDrawn,
      currentNumber: number,
      currentLetter: null,
      drawIndex: newDrawn.length,
      turnIndex: nextTurnIdx,
      currentTurnPlayerId: nextPid,
      eligibleBingoPlayers: eligible,
      isGameOver: isGameOver,
      lastAction: lastAction,
      startedAt: state.startedAt,
      endedAt: isGameOver ? DateTime.now() : null,
    );
  }

  /// Validates and completes a player's "Bingo!" shout when they have 5 in a row (or active pattern).
  static BingoGameState shoutBingo(BingoGameState state, String playerId) {
    if (state.isGameOver) return state;
    final card = state.cards[playerId];
    if (card == null) return state;

    final win = checkWinner(card, state.pattern);
    if (!win.isWinner) return state;

    final wname = state.playerNames[playerId] ?? playerId;
    return BingoGameState(
      gameId: state.gameId,
      pattern: state.pattern,
      playerIds: state.playerIds,
      playerNames: state.playerNames,
      cards: state.cards,
      drawPool: state.drawPool,
      drawnNumbers: state.drawnNumbers,
      currentNumber: state.currentNumber,
      currentLetter: state.currentLetter,
      drawIndex: state.drawIndex,
      turnIndex: state.turnIndex,
      currentTurnPlayerId: state.currentTurnPlayerId,
      eligibleBingoPlayers: state.eligibleBingoPlayers,
      isGameOver: true,
      winnerId: playerId,
      winnerName: wname,
      winningPattern: win.patternName,
      winningCells: win.winningCells,
      lastAction: 'BINGO! $wname completed ${win.patternName} and shouted Bingo!',
      startedAt: state.startedAt,
      endedAt: DateTime.now(),
    );
  }

  /// Picks an uncalled number 1..25 for the AI on its turn based on [difficulty].
  static int? pickAiCallNumber(
    BingoGameState state,
    String aiPlayerId,
    BingoDifficulty difficulty, {
    Random? rng,
  }) {
    final card = state.cards[aiPlayerId];
    if (card == null) return null;

    final uncalledIndices = <int>[];
    for (int i = 0; i < card.cells.length; i++) {
      if (!card.marked[i] && !state.drawnNumbers.contains(card.cells[i])) {
        uncalledIndices.add(i);
      }
    }
    if (uncalledIndices.isEmpty) return null;

    final random = rng ?? Random();
    if (difficulty == BingoDifficulty.easy ||
        (difficulty == BingoDifficulty.medium && random.nextBool())) {
      final pickIdx = uncalledIndices[random.nextInt(uncalledIndices.length)];
      return card.cells[pickIdx];
    }

    // Strategic scoring across rows/cols/diagonals (or active pattern)
    final candidateLines = _linesForPattern(state.pattern);
    int bestIndex = uncalledIndices.first;
    int bestScore = -1;

    for (final idx in uncalledIndices) {
      int score = 0;
      for (final line in candidateLines) {
        if (!line.contains(idx)) continue;
        final markedInLine = line.where((cell) => card.marked[cell]).length;
        // Immediate win line gets huge priority!
        if (markedInLine == line.length - 1) {
          score += 1000;
        } else {
          score += (markedInLine + 1) * (markedInLine + 1);
        }
      }
      if (score > bestScore) {
        bestScore = score;
        bestIndex = idx;
      }
    }

    return card.cells[bestIndex];
  }

  static List<List<int>> _linesForPattern(BingoPattern pattern) {
    switch (pattern) {
      case BingoPattern.fourCorners:
        return const [
          [0, 4, 20, 24]
        ];
      case BingoPattern.xPattern:
        return const [
          [0, 6, 12, 18, 24],
          [4, 8, 12, 16, 20],
        ];
      case BingoPattern.blackout:
      case BingoPattern.classic:
        return BingoCard.allStandardLines;
    }
  }
}
