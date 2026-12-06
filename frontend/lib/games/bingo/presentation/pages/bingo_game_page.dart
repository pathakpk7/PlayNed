import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../../platform/presentation/widgets/game_how_to_play_demo_dialog.dart';
import '../../../../platform/presentation/widgets/playned_components.dart';
import '../../../../platform/services/platform_api_service.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';
import '../../models/bingo_models.dart';
import '../../services/bingo_engine.dart';
import '../widgets/bingo_caller_widget.dart';
import '../widgets/bingo_card_widget.dart';
import '../widgets/bingo_history_widget.dart';
import '../widgets/bingo_result_dialog.dart';

class BingoGamePage extends ConsumerStatefulWidget {
  final String mode; // 'local', 'ai', 'online'
  final String? roomCode;
  final String? localPlayerId;
  final BingoPattern pattern;
  final BingoDifficulty difficulty;

  const BingoGamePage({
    super.key,
    this.mode = 'local',
    this.roomCode,
    this.localPlayerId,
    this.pattern = BingoPattern.classic,
    this.difficulty = BingoDifficulty.medium,
  });

  @override
  ConsumerState<BingoGamePage> createState() => _BingoGamePageState();
}

class _BingoGamePageState extends ConsumerState<BingoGamePage> {
  late BingoGameState _state;

  // Paper-and-pencil 1..25 Grid Setup Phase (local & ai modes)
  bool _isSetupPhase = false;
  int _setupStepPlayerIndex = 0; // 0 = P1, 1 = P2
  List<int?> _setupGridP1 = List<int?>.filled(25, null);
  List<int?> _setupGridP2 = List<int?>.filled(25, null);
  final List<int> _setupOrderP1 = [];
  final List<int> _setupOrderP2 = [];

  // Local Pass & Play tab + optional privacy shield
  int _activeLocalPlayerIndex = 0;
  bool _usePrivacyCover = false;
  bool _isBoardCovered = false;

  // Timers
  Timer? _aiTurnTimer;
  Timer? _resultDialogTimer;
  bool _isAiThinking = false;

  // Online WebSocket
  WebSocketChannel? _wsChannel;
  StreamSubscription? _wsSubscription;
  bool _isConnected = false;
  String? _opponentName;
  bool _opponentDisconnected = false;

  bool _statsRecorded = false;
  late DateTime _matchStartTime;

  static const Color _accent = PlayNedTokens.accentBingo;

  @override
  void initState() {
    super.initState();
    _matchStartTime = DateTime.now();
    _initializeMatch(enterSetup: widget.mode != 'online');

    if (widget.mode == 'online' && widget.roomCode != null) {
      _initOnlineMode();
    }
  }

  @override
  void dispose() {
    _aiTurnTimer?.cancel();
    _resultDialogTimer?.cancel();
    _wsSubscription?.cancel();
    _wsChannel?.sink.close();
    super.dispose();
  }

  void _initializeMatch({required bool enterSetup}) {
    _aiTurnTimer?.cancel();
    _resultDialogTimer?.cancel();
    _isAiThinking = false;

    final auth = ref.read(authProvider);
    final p1Name = auth.username ?? 'Player 1';
    final isAi = widget.mode == 'ai';
    final p2Name = isAi ? 'CPU Bot (${widget.difficulty.displayName})' : 'Player 2';

    _setupGridP1 = List<int?>.filled(25, null);
    _setupGridP2 = List<int?>.filled(25, null);
    _setupOrderP1.clear();
    _setupOrderP2.clear();
    _setupStepPlayerIndex = 0;
    _activeLocalPlayerIndex = 0;
    _isBoardCovered = false;
    _isSetupPhase = enterSetup;

    _state = BingoEngine.createInitialState(
      playerIds: const ['p1', 'p2'],
      playerNames: {'p1': p1Name, 'p2': p2Name},
      pattern: widget.pattern,
    );
    _statsRecorded = false;
    _matchStartTime = DateTime.now();
  }

  void _initOnlineMode() async {
    final api = ref.read(platformApiServiceProvider);
    final pid = widget.localPlayerId ?? 'p1';

    try {
      final room = await api.getRoom(widget.roomCode!);

      final opp = room.players.firstWhere(
        (p) => p.playerId != pid,
        orElse: () => room.players.first,
      );
      if (opp.playerId != pid) {
        _opponentName = opp.displayName;
      }

      if (room.matchState != null && mounted) {
        setState(() {
          _state = BingoGameState.fromJson(room.matchState!);
        });
      }

      _wsChannel = api.connectWebSocket(widget.roomCode!, pid);
      if (_wsChannel != null) {
        setState(() => _isConnected = true);
        _wsSubscription = _wsChannel!.stream.listen(
          (message) {
            try {
              final data = jsonDecode(message as String) as Map<String, dynamic>;
              _handleWebSocketEvent(data);
            } catch (_) {}
          },
          onDone: () {
            if (mounted) setState(() => _isConnected = false);
          },
          onError: (_) {
            if (mounted) setState(() => _isConnected = false);
          },
        );
      }
    } catch (_) {}
  }

  void _handleWebSocketEvent(Map<String, dynamic> data) {
    final eventType = data['type'] as String?;
    if (eventType == 'STATE_UPDATED' || eventType == 'GAME_STARTED') {
      final roomData = data['room'] as Map<String, dynamic>?;
      if (roomData != null && roomData['match_state'] != null && mounted) {
        setState(() {
          _state = BingoGameState.fromJson(roomData['match_state']);
          _opponentDisconnected = false;
        });
        if (_state.isGameOver) {
          _handleGameOver();
        }
      }
    } else if (eventType == 'PLAYER_DISCONNECTED') {
      final pid = data['player_id'];
      if (pid != (widget.localPlayerId ?? 'p1') && mounted) {
        setState(() => _opponentDisconnected = true);
      }
    } else if (eventType == 'PLAYER_CONNECTED') {
      final pid = data['player_id'];
      if (pid != (widget.localPlayerId ?? 'p1') && mounted) {
        setState(() => _opponentDisconnected = false);
      }
    }
  }

  // --- Setup Phase Helpers ---

  List<int?> get _currentSetupGrid =>
      _setupStepPlayerIndex == 0 ? _setupGridP1 : _setupGridP2;

  List<int> get _currentSetupOrder =>
      _setupStepPlayerIndex == 0 ? _setupOrderP1 : _setupOrderP2;

  int? get _nextNumberToWrite {
    final placed = _currentSetupGrid.whereType<int>().toSet();
    for (int n = 1; n <= 25; n++) {
      if (!placed.contains(n)) return n;
    }
    return null;
  }

  bool get _isCurrentSetupComplete =>
      _currentSetupGrid.whereType<int>().length == 25;

  void _tapSetupSquare(int index) {
    HapticFeedback.selectionClick();
    setState(() {
      final grid = _currentSetupGrid;
      final order = _currentSetupOrder;

      if (grid[index] == null) {
        final nextNum = _nextNumberToWrite;
        if (nextNum != null) {
          grid[index] = nextNum;
          order.add(index);
        }
      } else if (order.isNotEmpty && order.last == index) {
        // Quick tap on last placed square acts as undo!
        grid[index] = null;
        order.removeLast();
      }
    });
  }

  void _undoSetupSquare() {
    HapticFeedback.selectionClick();
    setState(() {
      final grid = _currentSetupGrid;
      final order = _currentSetupOrder;
      if (order.isNotEmpty) {
        final lastIdx = order.removeLast();
        grid[lastIdx] = null;
      }
    });
  }

  void _clearSetupGrid() {
    HapticFeedback.lightImpact();
    setState(() {
      _currentSetupGrid.fillRange(0, 25, null);
      _currentSetupOrder.clear();
    });
  }

  void _shuffleSetupGrid() {
    HapticFeedback.mediumImpact();
    final nums = List<int>.generate(25, (i) => i + 1)..shuffle(Random());
    setState(() {
      for (int i = 0; i < 25; i++) {
        _currentSetupGrid[i] = nums[i];
      }
      _currentSetupOrder
        ..clear()
        ..addAll(List<int>.generate(25, (i) => i));
    });
  }

  void _fillRemainingRandomly() {
    HapticFeedback.lightImpact();
    final used = _currentSetupGrid.whereType<int>().toSet();
    final remaining = [for (int n = 1; n <= 25; n++) if (!used.contains(n)) n]
      ..shuffle(Random());
    setState(() {
      int rIdx = 0;
      for (int i = 0; i < 25; i++) {
        if (_currentSetupGrid[i] == null && rIdx < remaining.length) {
          _currentSetupGrid[i] = remaining[rIdx++];
          _currentSetupOrder.add(i);
        }
      }
    });
  }

  void _fillSequential1To25() {
    HapticFeedback.lightImpact();
    setState(() {
      for (int i = 0; i < 25; i++) {
        _currentSetupGrid[i] = i + 1;
      }
      _currentSetupOrder
        ..clear()
        ..addAll(List<int>.generate(25, (i) => i));
    });
  }

  void _confirmSetupStep() {
    if (!_isCurrentSetupComplete) return;
    HapticFeedback.mediumImpact();

    if (widget.mode == 'local' && _setupStepPlayerIndex == 0) {
      setState(() {
        _setupStepPlayerIndex = 1;
      });
      return;
    }

    final p1Cells = _setupGridP1.whereType<int>().toList();
    final p2Cells = widget.mode == 'local'
        ? _setupGridP2.whereType<int>().toList()
        : BingoEngine.generateCard().cells;

    final auth = ref.read(authProvider);
    final p1Name = auth.username ?? 'Player 1';
    final p2Name = widget.mode == 'ai'
        ? 'CPU Bot (${widget.difficulty.displayName})'
        : 'Player 2';

    setState(() {
      _state = BingoEngine.createInitialState(
        playerIds: const ['p1', 'p2'],
        playerNames: {'p1': p1Name, 'p2': p2Name},
        pattern: widget.pattern,
        customCards: {'p1': p1Cells, 'p2': p2Cells},
      );
      _isSetupPhase = false;
      _activeLocalPlayerIndex = 0;
      _matchStartTime = DateTime.now();
    });
  }

  // --- Active Gameplay Actions ---

  void _callNumber(int number) {
    if (_isSetupPhase || _state.isGameOver || _isAiThinking) return;

    final activePid = _state.currentTurnPlayerId;
    if (widget.mode == 'ai' && activePid != 'p1') return;
    if (widget.mode == 'online') {
      final localPid = widget.localPlayerId ?? 'p1';
      if (activePid != localPid) return;
      if (_wsChannel != null) {
        HapticFeedback.mediumImpact();
        _wsChannel!.sink.add(jsonEncode({
          'type': 'MOVE',
          'move': {'action': 'call_number', 'number': number},
        }));
      }
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() {
      _state = BingoEngine.callNumber(_state, activePid, number);
      if (widget.mode == 'local' && !_state.isGameOver) {
        _activeLocalPlayerIndex = _state.turnIndex;
        if (_usePrivacyCover) {
          _isBoardCovered = true;
        }
      }
    });

    if (_state.isGameOver) {
      _handleGameOver();
      return;
    }

    // In AI mode: if player didn't just complete Bingo, let CPU Bot take its turn!
    if (widget.mode == 'ai' &&
        !_state.eligibleBingoPlayers.contains('p1') &&
        _state.currentTurnPlayerId == 'p2') {
      _scheduleAiTurn();
    }
  }

  void _scheduleAiTurn() {
    _aiTurnTimer?.cancel();
    setState(() => _isAiThinking = true);

    _aiTurnTimer = Timer(widget.difficulty.reactionDelay, () {
      if (!mounted || _state.isGameOver) return;

      // If AI already has 5 in a row, shout Bingo!
      if (_state.eligibleBingoPlayers.contains('p2')) {
        setState(() {
          _isAiThinking = false;
          _state = BingoEngine.shoutBingo(_state, 'p2');
        });
        _handleGameOver();
        return;
      }

      final pick = BingoEngine.pickAiCallNumber(_state, 'p2', widget.difficulty);
      if (pick == null) {
        setState(() => _isAiThinking = false);
        return;
      }

      setState(() {
        _state = BingoEngine.callNumber(_state, 'p2', pick);
        _isAiThinking = false;
      });

      if (_state.isGameOver) {
        _handleGameOver();
        return;
      }

      // If AI's own call completed AI's 5-in-a-row, AI shouts Bingo right after!
      if (_state.eligibleBingoPlayers.contains('p2') &&
          !_state.eligibleBingoPlayers.contains('p1')) {
        _aiTurnTimer = Timer(const Duration(milliseconds: 260), () {
          if (!mounted || _state.isGameOver) return;
          setState(() {
            _state = BingoEngine.shoutBingo(_state, 'p2');
          });
          _handleGameOver();
        });
      }
    });
  }

  void _shoutBingo(String playerId) {
    if (_state.isGameOver) return;
    HapticFeedback.heavyImpact();

    if (widget.mode == 'online') {
      if (_wsChannel != null) {
        _wsChannel!.sink.add(jsonEncode({
          'type': 'MOVE',
          'move': {'action': 'call_bingo'},
        }));
      }
      return;
    }

    _aiTurnTimer?.cancel();
    setState(() {
      _isAiThinking = false;
      _state = BingoEngine.shoutBingo(_state, playerId);
    });

    if (_state.isGameOver) {
      _handleGameOver();
    }
  }

  void _reshuffleOnlineCardBeforeStart() {
    if (widget.mode != 'online' || _state.drawnNumbers.isNotEmpty) return;
    final newCells = BingoEngine.generateCard().cells;
    if (_wsChannel != null) {
      HapticFeedback.lightImpact();
      _wsChannel!.sink.add(jsonEncode({
        'type': 'MOVE',
        'move': {'action': 'set_card', 'cells': newCells},
      }));
    }
  }

  void _handleGameOver() {
    if (_statsRecorded) return;
    _statsRecorded = true;

    final auth = ref.read(authProvider);
    final userId = auth.userId;
    if (userId != null) {
      final isLocalWinner = _state.winnerId == (widget.localPlayerId ?? 'p1');
      final outcome = _state.winnerId == 'tie'
          ? 'tie'
          : (isLocalWinner ? 'win' : 'loss');

      final api = ref.read(platformApiServiceProvider);
      api
          .recordGameResult(
            userId: userId,
            gameId: 'bingo',
            sectionId: widget.mode == 'ai'
                ? 'solo_ai'
                : (widget.mode == 'online' ? 'multiplayer' : 'classic'),
            outcome: outcome,
            score: _state.drawnNumbers.length,
            extraStatsUpdate: {
              'pattern': _state.pattern.displayName,
              'numbers_called': _state.drawnNumbers.length,
              'mode': widget.mode,
            },
          )
          .catchError((_) => null);
    }

    _resultDialogTimer?.cancel();
    _resultDialogTimer = Timer(const Duration(milliseconds: 350), () {
      if (mounted) {
        _showResultDialog();
      }
    });
  }

  void _showResultDialog() {
    final localPid = widget.localPlayerId ?? 'p1';
    final isWinnerLocal = _state.winnerId == localPid;
    final isTie = _state.winnerId == 'tie';
    final duration = DateTime.now().difference(_matchStartTime);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => BingoResultDialog(
        winnerName: _state.winnerName ?? 'Winner',
        isWinnerLocalPlayer: isWinnerLocal,
        isTie: isTie,
        patternName: _state.winningPattern ?? _state.pattern.displayName,
        numbersDrawn: _state.drawnNumbers.length,
        matchDuration: duration,
        accentColor: _accent,
        onRematch: () {
          Navigator.pop(ctx);
          _rematch();
        },
        onBackToGames: () {
          Navigator.pop(ctx);
          context.go('/games/bingo');
        },
      ),
    );
  }

  void _rematch() {
    if (widget.mode == 'online') {
      _wsChannel?.sink.add(jsonEncode({'type': 'REMATCH'}));
    } else {
      setState(() {
        _initializeMatch(enterSetup: true);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final localPid = widget.localPlayerId ?? 'p1';
    final otherPid =
        _state.playerIds.firstWhere((id) => id != localPid, orElse: () => 'p2');

    final player1Card = _state.cards['p1'] ?? _state.cards.values.first;
    final player2Card = _state.cards['p2'] ??
        (_state.cards.length > 1 ? _state.cards.values.last : player1Card);

    final localCard = _state.cards[localPid] ?? player1Card;
    final opponentCard = _state.cards[otherPid] ?? player2Card;

    final p1Name = _state.playerNames['p1'] ?? 'Player 1';
    final p2Name = _state.playerNames['p2'] ?? 'Player 2';

    return Scaffold(
      backgroundColor: PlayNedTokens.background,
      appBar: AppBar(
        backgroundColor: PlayNedTokens.surface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              size: 18, color: PlayNedTokens.textSecondary),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/games/bingo');
            }
          },
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _accent,
                borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
                border: Border.all(color: PlayNedTokens.cartoonOutline, width: 1.8),
              ),
              child: Text(
                'BINGO 1–25',
                style: GoogleFonts.fredoka(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: PlayNedTokens.textInverse,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                _state.pattern.displayName.toUpperCase(),
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.fredoka(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: PlayNedTokens.textSecondary,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ],
        ),
        actions: [
          if (widget.mode == 'local' && !_isSetupPhase)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: IconButton(
                icon: Icon(
                  _usePrivacyCover
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                  color: _usePrivacyCover ? _accent : PlayNedTokens.textSecondary,
                ),
                tooltip: _usePrivacyCover
                    ? 'Privacy Cover ON (Hides card on pass)'
                    : 'Privacy Cover OFF',
                onPressed: () => setState(() {
                  _usePrivacyCover = !_usePrivacyCover;
                  if (!_usePrivacyCover) _isBoardCovered = false;
                }),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.help_outline_rounded,
                color: PlayNedTokens.brandGold),
            tooltip: "Demo & Rules",
            onPressed: () => GameHowToPlayDemoDialog.show(context, 'bingo'),
          ),
          if (widget.mode == 'online')
            Padding(
              padding: const EdgeInsets.only(right: 16.0),
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _isConnected
                        ? PlayNedTokens.sageGreen.withOpacity(0.18)
                        : PlayNedTokens.terracotta.withOpacity(0.18),
                    borderRadius:
                        BorderRadius.circular(PlayNedTokens.radiusPill),
                    border: Border.all(
                      color: _isConnected
                          ? PlayNedTokens.sageGreen
                          : PlayNedTokens.terracotta,
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    _isConnected ? 'ROOM: ${widget.roomCode}' : 'OFFLINE',
                    style: GoogleFonts.fredoka(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _isConnected
                          ? PlayNedTokens.sageGreen
                          : PlayNedTokens.terracotta,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: PlayNedBackgroundPattern(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (_opponentDisconnected && widget.mode == 'online') {
                return _buildDisconnectedBanner();
              }

              if (_isSetupPhase) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(PlayNedTokens.space16),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: _buildSetupView(p1Name, p2Name),
                    ),
                  ),
                );
              }

              final isDesktop = constraints.maxWidth >= 960;
              return SingleChildScrollView(
                padding: const EdgeInsets.all(PlayNedTokens.space16),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1120),
                    child: isDesktop
                        ? _buildDesktopLayout(
                            localCard, opponentCard, p1Name, p2Name, localPid)
                        : _buildMobileLayout(
                            localCard, opponentCard, p1Name, p2Name, localPid),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildSetupView(String p1Name, String p2Name) {
    final activeSetupName = _setupStepPlayerIndex == 0 ? p1Name : p2Name;
    final grid = _currentSetupGrid;
    final nextNum = _nextNumberToWrite;
    final placedCount = grid.whereType<int>().length;
    final isComplete = _isCurrentSetupComplete;

    return PlayNedCard(
      padding: const EdgeInsets.all(PlayNedTokens.space20),
      borderColor: _accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$activeSetupName: Fill Your 5×5 Grid'.toUpperCase(),
                      style: GoogleFonts.fredoka(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: PlayNedTokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Write each number 1 to 25 once in any square (no repeats!).',
                      style: PlayNedTokens.bodyMuted.copyWith(fontSize: 13),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isComplete
                      ? PlayNedTokens.sageGreen
                      : _accent,
                  borderRadius: BorderRadius.circular(PlayNedTokens.radiusPill),
                  border: Border.all(
                      color: PlayNedTokens.cartoonOutline, width: 1.8),
                ),
                child: Text(
                  isComplete ? 'READY 25/25' : 'NEXT: #$nextNum',
                  style: GoogleFonts.fredoka(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: PlayNedTokens.textInverse,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: PlayNedTokens.space16),

          // Quick Setup Actions
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              PlayNedButton(
                label: 'Shuffle 1–25',
                icon: Icons.shuffle_rounded,
                variant: PlayNedButtonVariant.primary,
                customAccent: _accent,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                onPressed: _shuffleSetupGrid,
              ),
              if (placedCount > 0 && !isComplete)
                PlayNedButton(
                  label: 'Fill Rest Randomly',
                  icon: Icons.auto_fix_high_rounded,
                  variant: PlayNedButtonVariant.outlined,
                  customAccent: PlayNedTokens.brandElectric,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  onPressed: _fillRemainingRandomly,
                ),
              PlayNedButton(
                label: '1 → 25 Order',
                icon: Icons.format_list_numbered_rounded,
                variant: PlayNedButtonVariant.secondary,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                onPressed: _fillSequential1To25,
              ),
              PlayNedButton(
                label: 'Undo',
                icon: Icons.undo_rounded,
                variant: PlayNedButtonVariant.secondary,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                onPressed: _currentSetupOrder.isNotEmpty ? _undoSetupSquare : null,
              ),
              PlayNedButton(
                label: 'Clear',
                icon: Icons.delete_sweep_rounded,
                variant: PlayNedButtonVariant.ghost,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                onPressed: placedCount > 0 ? _clearSetupGrid : null,
              ),
            ],
          ),
          const SizedBox(height: PlayNedTokens.space16),

          // Interactive 5x5 Setup Grid
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 5,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 1.0,
                ),
                itemCount: 25,
                itemBuilder: (context, idx) {
                  final val = grid[idx];
                  final isFilled = val != null;
                  final isLastPlaced = _currentSetupOrder.isNotEmpty &&
                      _currentSetupOrder.last == idx;

                  return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _tapSetupSquare(idx),
                      borderRadius:
                          BorderRadius.circular(PlayNedTokens.radiusSm),
                      child: AnimatedContainer(
                        duration: PlayNedTokens.animMicro,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isFilled
                              ? _accent.withOpacity(0.24)
                              : PlayNedTokens.surfaceElevated,
                          borderRadius:
                              BorderRadius.circular(PlayNedTokens.radiusSm),
                          border: Border.all(
                            color: isLastPlaced
                                ? PlayNedTokens.brandGoldBright
                                : (isFilled ? _accent : PlayNedTokens.borderBright),
                            width: isLastPlaced ? 2.4 : 1.8,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: PlayNedTokens.cartoonOutline,
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                        child: isFilled
                            ? Text(
                                '$val',
                                style: GoogleFonts.fredoka(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  color: PlayNedTokens.textPrimary,
                                ),
                              )
                            : Text(
                                '+',
                                style: GoogleFonts.fredoka(
                                  fontSize: 18,
                                  color: PlayNedTokens.textMuted.withOpacity(0.55),
                                ),
                              ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          const SizedBox(height: PlayNedTokens.space20),

          PlayNedButton(
            width: double.infinity,
            label: widget.mode == 'local' && _setupStepPlayerIndex == 0
                ? 'LOCK GRID & SETUP PLAYER 2'
                : 'START MATCH!',
            icon: Icons.play_arrow_rounded,
            variant: PlayNedButtonVariant.primary,
            customAccent: PlayNedTokens.sageGreen,
            padding: const EdgeInsets.symmetric(vertical: 15),
            onPressed: isComplete ? _confirmSetupStep : null,
          ),
        ],
      ),
    );
  }

  Widget _buildDisconnectedBanner() {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: PlayNedTokens.surface,
          borderRadius: BorderRadius.circular(PlayNedTokens.radiusLg),
          border: Border.all(color: PlayNedTokens.terracotta, width: 2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded,
                size: 40, color: PlayNedTokens.terracotta),
            const SizedBox(height: 12),
            Text(
              'Opponent Disconnected',
              style: PlayNedTokens.gameTitle
                  .copyWith(color: PlayNedTokens.terracotta),
            ),
            const SizedBox(height: 8),
            Text(
              _opponentName != null
                  ? 'Waiting for $_opponentName to reconnect to room ${widget.roomCode}...'
                  : 'Waiting for opponent to reconnect to room ${widget.roomCode}...',
              style: PlayNedTokens.bodyMuted,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            PlayNedButton(
              label: 'EXIT ROOM',
              variant: PlayNedButtonVariant.secondary,
              onPressed: () => context.go('/games/bingo'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDesktopLayout(
    BingoCard localCard,
    BingoCard opponentCard,
    String p1Name,
    String p2Name,
    String localPid,
  ) {
    final activeViewPid = widget.mode == 'local'
        ? (_activeLocalPlayerIndex == 0 ? 'p1' : 'p2')
        : localPid;
    final activeViewCard = widget.mode == 'local'
        ? (_activeLocalPlayerIndex == 0 ? localCard : opponentCard)
        : localCard;
    final activeViewName = widget.mode == 'local'
        ? (_activeLocalPlayerIndex == 0 ? p1Name : p2Name)
        : p1Name;

    final isActiveViewTurn = !_state.isGameOver &&
        !_isAiThinking &&
        _state.currentTurnPlayerId == activeViewPid;
    final canShoutBingo = _state.eligibleBingoPlayers.contains(activeViewPid);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 5,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (widget.mode == 'local') _buildLocalPlayerTabs(p1Name, p2Name),
              const SizedBox(height: 10),
              _buildCardOrCover(
                activeViewCard: activeViewCard,
                activeViewName: activeViewName,
                isActiveViewTurn: isActiveViewTurn,
              ),
              if (widget.mode == 'online' && _state.drawnNumbers.isEmpty) ...[
                const SizedBox(height: 12),
                PlayNedButton(
                  label: 'Shuffle My 1–25 Grid',
                  icon: Icons.shuffle_rounded,
                  variant: PlayNedButtonVariant.secondary,
                  onPressed: _reshuffleOnlineCardBeforeStart,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: PlayNedTokens.space24),
        Expanded(
          flex: 5,
          child: Column(
            children: [
              BingoCallerWidget(
                currentNumber: _state.currentNumber,
                drawCount: _state.drawnNumbers.length,
                totalPoolCount: 25,
                turnStatusText: _buildTurnStatusText(p1Name, p2Name),
                isLocalTurn: isActiveViewTurn,
                canShoutBingo: canShoutBingo,
                onShoutBingo: () => _shoutBingo(activeViewPid),
                isGameOver: _state.isGameOver,
                accentColor: _accent,
              ),
              const SizedBox(height: PlayNedTokens.space16),
              if (widget.mode != 'local') ...[
                _buildOpponentProgressCard(opponentCard, p2Name),
                const SizedBox(height: PlayNedTokens.space16),
              ],
              BingoHistoryWidget(
                drawnNumbers: _state.drawnNumbers,
                latestNumber: _state.currentNumber,
                accentColor: _accent,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobileLayout(
    BingoCard localCard,
    BingoCard opponentCard,
    String p1Name,
    String p2Name,
    String localPid,
  ) {
    final activeViewPid = widget.mode == 'local'
        ? (_activeLocalPlayerIndex == 0 ? 'p1' : 'p2')
        : localPid;
    final activeViewCard = widget.mode == 'local'
        ? (_activeLocalPlayerIndex == 0 ? localCard : opponentCard)
        : localCard;
    final activeViewName = widget.mode == 'local'
        ? (_activeLocalPlayerIndex == 0 ? p1Name : p2Name)
        : p1Name;

    final isActiveViewTurn = !_state.isGameOver &&
        !_isAiThinking &&
        _state.currentTurnPlayerId == activeViewPid;
    final canShoutBingo = _state.eligibleBingoPlayers.contains(activeViewPid);

    return Column(
      children: [
        BingoCallerWidget(
          currentNumber: _state.currentNumber,
          drawCount: _state.drawnNumbers.length,
          totalPoolCount: 25,
          turnStatusText: _buildTurnStatusText(p1Name, p2Name),
          isLocalTurn: isActiveViewTurn,
          canShoutBingo: canShoutBingo,
          onShoutBingo: () => _shoutBingo(activeViewPid),
          isGameOver: _state.isGameOver,
          accentColor: _accent,
        ),
        const SizedBox(height: PlayNedTokens.space12),
        if (widget.mode != 'local') ...[
          _buildOpponentProgressCard(opponentCard, p2Name),
          const SizedBox(height: PlayNedTokens.space12),
        ],
        if (widget.mode == 'local') ...[
          _buildLocalPlayerTabs(p1Name, p2Name),
          const SizedBox(height: PlayNedTokens.space8),
        ],
        _buildCardOrCover(
          activeViewCard: activeViewCard,
          activeViewName: activeViewName,
          isActiveViewTurn: isActiveViewTurn,
        ),
        if (widget.mode == 'online' && _state.drawnNumbers.isEmpty) ...[
          const SizedBox(height: 12),
          PlayNedButton(
            label: 'Shuffle My 1–25 Grid',
            icon: Icons.shuffle_rounded,
            variant: PlayNedButtonVariant.secondary,
            onPressed: _reshuffleOnlineCardBeforeStart,
          ),
        ],
        const SizedBox(height: PlayNedTokens.space16),
        BingoHistoryWidget(
          drawnNumbers: _state.drawnNumbers,
          latestNumber: _state.currentNumber,
          accentColor: _accent,
        ),
      ],
    );
  }

  Widget _buildCardOrCover({
    required BingoCard activeViewCard,
    required String activeViewName,
    required bool isActiveViewTurn,
  }) {
    if (_usePrivacyCover && _isBoardCovered && widget.mode == 'local') {
      return Container(
        constraints: const BoxConstraints(maxWidth: 440, minHeight: 340),
        padding: const EdgeInsets.all(PlayNedTokens.space24),
        decoration: BoxDecoration(
          color: PlayNedTokens.surface,
          borderRadius: BorderRadius.circular(PlayNedTokens.radiusLg),
          border: Border.all(color: _accent, width: 2.2),
          boxShadow: [
            BoxShadow(
              color: PlayNedTokens.shadowLip(_accent, 0.5),
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.shield_rounded, size: 48, color: _accent),
            const SizedBox(height: 12),
            Text(
              'PASS DEVICE TO ${activeViewName.toUpperCase()}',
              textAlign: TextAlign.center,
              style: GoogleFonts.fredoka(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: PlayNedTokens.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _state.lastAction,
              textAlign: TextAlign.center,
              style: PlayNedTokens.bodyMuted,
            ),
            const SizedBox(height: 20),
            PlayNedButton(
              label: 'REVEAL MY GRID',
              icon: Icons.visibility_rounded,
              customAccent: _accent,
              onPressed: () => setState(() => _isBoardCovered = false),
            ),
          ],
        ),
      );
    }

    return BingoCardWidget(
      card: activeViewCard,
      playerTitle: activeViewName,
      isInteractive: isActiveViewTurn,
      onNumberTap: isActiveViewTurn ? _callNumber : null,
      accentColor: _accent,
      winningCells: _state.winningCells,
      lastCalledNumber: _state.currentNumber,
    );
  }

  String _buildTurnStatusText(String p1Name, String p2Name) {
    if (_state.isGameOver) {
      return _state.lastAction;
    }
    if (_isAiThinking) {
      return '$p2Name is choosing a number...';
    }
    final turnName =
        _state.playerNames[_state.currentTurnPlayerId] ?? _state.currentTurnPlayerId;
    if (_state.eligibleBingoPlayers.isNotEmpty) {
      final eligibleNames = _state.eligibleBingoPlayers
          .map((id) => _state.playerNames[id] ?? id)
          .join(' & ');
      return '5 in a row ready for $eligibleNames! Tap SHOUT BINGO! (or $turnName calls next)';
    }
    if (_state.drawnNumbers.isEmpty) {
      return "$turnName's turn first — tap any square (1–25) on your grid!";
    }
    return "${_state.lastAction} Next turn: $turnName.";
  }

  Widget _buildLocalPlayerTabs(String p1Name, String p2Name) {
    final p1Eligible = _state.eligibleBingoPlayers.contains('p1');
    final p2Eligible = _state.eligibleBingoPlayers.contains('p2');

    return Container(
      constraints: const BoxConstraints(maxWidth: 440),
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: PlayNedTokens.surfaceElevated,
        borderRadius: BorderRadius.circular(PlayNedTokens.radiusMd),
        border: Border.all(color: PlayNedTokens.borderBright, width: 1.8),
      ),
      child: Row(
        children: [
          _buildTabButton(
            label: p1Name,
            isSelected: _activeLocalPlayerIndex == 0,
            isTurn: _state.currentTurnPlayerId == 'p1',
            hasBingoReady: p1Eligible,
            onTap: () => setState(() => _activeLocalPlayerIndex = 0),
          ),
          const SizedBox(width: 6),
          _buildTabButton(
            label: p2Name,
            isSelected: _activeLocalPlayerIndex == 1,
            isTurn: _state.currentTurnPlayerId == 'p2',
            hasBingoReady: p2Eligible,
            onTap: () => setState(() => _activeLocalPlayerIndex = 1),
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton({
    required String label,
    required bool isSelected,
    required bool isTurn,
    required bool hasBingoReady,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? (hasBingoReady ? PlayNedTokens.sageGreen : _accent)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
            border: isSelected
                ? Border.all(color: PlayNedTokens.cartoonOutline, width: 1.6)
                : null,
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isTurn)
                Container(
                  width: 7,
                  height: 7,
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? PlayNedTokens.textInverse
                        : PlayNedTokens.sageGreen,
                    shape: BoxShape.circle,
                  ),
                ),
              Flexible(
                child: Text(
                  hasBingoReady
                      ? '${label.toUpperCase()} • BINGO!'
                      : label.toUpperCase(),
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.fredoka(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isSelected
                        ? PlayNedTokens.textInverse
                        : PlayNedTokens.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOpponentProgressCard(BingoCard opponentCard, String opponentName) {
    final markedCount = opponentCard.markedCount;
    final progress = markedCount / 25.0;
    final lines = opponentCard.completedLinesCount;

    return Container(
      constraints: const BoxConstraints(maxWidth: 440),
      padding: const EdgeInsets.all(PlayNedTokens.space14),
      decoration: BoxDecoration(
        color: PlayNedTokens.surface,
        borderRadius: BorderRadius.circular(PlayNedTokens.radiusMd),
        border: Border.all(color: PlayNedTokens.borderBright, width: 1.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    widget.mode == 'ai'
                        ? Icons.smart_toy_rounded
                        : Icons.person_rounded,
                    size: 16,
                    color: _accent,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    opponentName.toUpperCase(),
                    style: GoogleFonts.fredoka(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: PlayNedTokens.textPrimary,
                    ),
                  ),
                ],
              ),
              Text(
                '$markedCount/25 CROSSED • $lines LINES',
                style: GoogleFonts.fredoka(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: _accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(PlayNedTokens.radiusPill),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: PlayNedTokens.surfaceElevated,
              valueColor: AlwaysStoppedAnimation<Color>(_accent),
            ),
          ),
        ],
      ),
    );
  }
}
