import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hangman_reimagined/platform/models/game_model.dart';
import '../models/game_session.dart';
import '../models/rarity_result.dart';
import '../services/deepdive_api_service.dart';
import '../services/deepdive_websocket_service.dart';

final deepDiveSoloControllerProvider =
    ChangeNotifierProvider.autoDispose<DeepDiveSoloController>((ref) {
  final api = ref.read(deepDiveApiServiceProvider);
  final controller = DeepDiveSoloController(api);
  ref.onDispose(controller.dispose);
  return controller;
});

class DeepDiveSoloController extends ChangeNotifier {
  final DeepDiveApiService _api;

  DeepDiveSoloSession? session;
  AnswerRevealData? currentReveal;
  bool isLoading = false;
  bool isSubmitting = false;
  String? errorMessage;
  int remainingSeconds = 25;
  Timer? _countdownTimer;

  DeepDiveSoloController(this._api);

  Future<void> startSession({
    required String mode,
    required String playerId,
    required String playerName,
    String? category,
    String? difficulty,
    int numQuestions = 7,
    int answerTimer = 25,
    bool replay = false,
    String? challengeDate,
  }) async {
    isLoading = true;
    errorMessage = null;
    currentReveal = null;
    notifyListeners();

    try {
      session = await _api.startSoloSession(
        mode: mode,
        playerId: playerId,
        playerName: playerName,
        category: category,
        difficulty: difficulty,
        numQuestions: numQuestions,
        answerTimer: answerTimer,
        replay: replay,
        challengeDate: challengeDate,
      );
      _syncTimerFromSession();
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadExistingSession({
    required String sessionId,
    required String playerId,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      session = await _api.getSoloSession(sessionId: sessionId, playerId: playerId);
      _syncTimerFromSession();
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void _syncTimerFromSession() {
    _countdownTimer?.cancel();
    final q = session?.currentQuestion;
    if (q == null || session?.status != 'in_progress' || currentReveal != null) {
      return;
    }
    remainingSeconds = q.remainingSeconds.ceil().clamp(0, q.answerTimer);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (remainingSeconds <= 1) {
        remainingSeconds = 0;
        timer.cancel();
        notifyListeners();
        final s = session;
        if (s != null && !isSubmitting && currentReveal == null) {
          submitAnswer(playerId: '', answer: '', timedOut: true, fallbackSessionPlayer: true);
        }
      } else {
        remainingSeconds -= 1;
        notifyListeners();
      }
    });
  }

  String _lastPlayerId = '';

  void setPlayerId(String pid) {
    _lastPlayerId = pid;
  }

  Future<void> submitAnswer({
    required String playerId,
    required String answer,
    bool timedOut = false,
    bool fallbackSessionPlayer = false,
  }) async {
    final s = session;
    if (s == null || isSubmitting || currentReveal != null) return;
    final pid = fallbackSessionPlayer ? _lastPlayerId : playerId;
    if (pid.isEmpty) return;

    _countdownTimer?.cancel();
    isSubmitting = true;
    errorMessage = null;
    notifyListeners();

    try {
      final reveal = await _api.submitSoloAnswer(
        sessionId: s.sessionId,
        playerId: pid,
        answer: answer,
        timedOut: timedOut,
      );
      currentReveal = reveal;
      // Refresh session totals
      session = await _api.getSoloSession(sessionId: s.sessionId, playerId: pid);
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> nextQuestion(String playerId) async {
    final s = session;
    if (s == null || isLoading) return;

    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      currentReveal = null;
      session = await _api.advanceSoloQuestion(sessionId: s.sessionId, playerId: playerId);
      _syncTimerFromSession();
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> stopEndlessRun(String playerId) async {
    final s = session;
    if (s == null) return;
    _countdownTimer?.cancel();
    isLoading = true;
    notifyListeners();

    try {
      currentReveal = null;
      session = await _api.finishEndlessSession(sessionId: s.sessionId, playerId: playerId);
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }
}

final deepDiveMultiplayerControllerProvider =
    ChangeNotifierProvider.autoDispose<DeepDiveMultiplayerController>((ref) {
  final api = ref.read(deepDiveApiServiceProvider);
  final controller = DeepDiveMultiplayerController(api);
  ref.onDispose(controller.dispose);
  return controller;
});

class DeepDiveMultiplayerController extends ChangeNotifier {
  final DeepDiveApiService _api;
  final DeepDiveWebSocketService _ws = DeepDiveWebSocketService();

  PlatformRoom? room;
  bool isLoading = false;
  bool isConnected = false;
  bool isSubmitting = false;
  String? errorMessage;
  int remainingSeconds = 25;
  Timer? _countdownTimer;
  Timer? _pollTimer;
  String _localPlayerId = '';
  int _lastQuestionIdxTracked = -1;
  String _lastPhaseTracked = '';

  DeepDiveMultiplayerController(this._api);

  Future<void> connectToRoom({
    required String roomCode,
    required String playerId,
    required String playerName,
  }) async {
    _localPlayerId = playerId;
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      PlatformRoom fetched;
      try {
        fetched = await _api.joinMultiplayerRoom(
          roomCode: roomCode,
          playerName: playerName,
          playerId: playerId,
        );
      } catch (_) {
        fetched = await _api.getMultiplayerRoom(roomCode: roomCode, playerId: playerId);
      }
      room = fetched;
      _syncTimer();

      _ws.connect(
        roomCode: roomCode,
        playerId: playerId,
        onEvent: _handleWsEvent,
        onDisconnected: () {
          isConnected = false;
          _startFallbackPoll(roomCode, playerId);
          notifyListeners();
        },
      );
      isConnected = true;
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void _startFallbackPoll(String roomCode, String playerId) {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) async {
      try {
        final updated = await _api.getMultiplayerRoom(roomCode: roomCode, playerId: playerId);
        room = updated;
        _syncTimer();
        notifyListeners();
      } catch (_) {}
    });
  }

  void _handleWsEvent(Map<String, dynamic> event) {
    final type = event['type']?.toString() ?? '';
    if (type == 'ERROR') {
      errorMessage = event['message']?.toString() ?? 'Action rejected by server.';
      isSubmitting = false;
      notifyListeners();
      return;
    }
    if (event['room'] is Map<String, dynamic>) {
      room = PlatformRoom.fromJson(event['room'] as Map<String, dynamic>);
      isSubmitting = false;
      errorMessage = null;
      _syncTimer();
      notifyListeners();
    }
  }

  void _syncTimer() {
    final ms = room?.matchState;
    if (ms == null) {
      _countdownTimer?.cancel();
      return;
    }
    final phase = ms['phase']?.toString() ?? '';
    final idx = (ms['current_index'] as num?)?.toInt() ?? 0;

    if (phase != 'QUESTION_ACTIVE') {
      _countdownTimer?.cancel();
      _lastPhaseTracked = phase;
      _lastQuestionIdxTracked = idx;
      return;
    }

    final serverRem = (ms['remaining_seconds'] as num?)?.ceil() ??
        ((ms['answer_timer'] as num?)?.toInt() ?? 25);

    if (idx != _lastQuestionIdxTracked || phase != _lastPhaseTracked || _countdownTimer == null) {
      _lastQuestionIdxTracked = idx;
      _lastPhaseTracked = phase;
      remainingSeconds = serverRem.clamp(0, 120);
      _countdownTimer?.cancel();
      _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (remainingSeconds <= 1) {
          remainingSeconds = 0;
          timer.cancel();
          notifyListeners();
          _onTimerExpired();
        } else {
          remainingSeconds -= 1;
          notifyListeners();
        }
      });
    } else if ((remainingSeconds - serverRem).abs() >= 3) {
      remainingSeconds = serverRem.clamp(0, 120);
    }
  }

  void _onTimerExpired() {
    final r = room;
    if (r == null || r.matchState == null) return;
    final phase = r.matchState!['phase']?.toString();
    if (phase != 'QUESTION_ACTIVE') return;

    // Only submit timeout if not yet submitted, or ask server to resolve timeout
    final mySub = r.matchState!['my_submitted'] == true;
    if (!mySub) {
      submitAnswer('', timedOut: true);
    } else if (r.hostPlayerId == _localPlayerId) {
      Future.delayed(const Duration(seconds: 2), () {
        if (room?.matchState?['phase'] == 'QUESTION_ACTIVE') {
          _ws.resolveTimeout();
        }
      });
    }
  }

  void toggleReady(bool ready) {
    _ws.setReady(ready);
  }

  Future<void> updateSettings(Map<String, dynamic> settings) async {
    final r = room;
    if (r == null) return;
    if (isConnected) {
      _ws.updateSettings(settings);
    } else {
      room = await _api.updateRoomSettings(
        roomCode: r.roomCode,
        playerId: _localPlayerId,
        settings: settings,
      );
      notifyListeners();
    }
  }

  void startMatch() {
    _ws.startGame();
  }

  Future<void> submitAnswer(String answer, {bool timedOut = false}) async {
    final r = room;
    if (r == null || isSubmitting) return;
    isSubmitting = true;
    errorMessage = null;
    notifyListeners();

    if (isConnected) {
      _ws.submitAnswer(answer, timedOut: timedOut);
    } else {
      try {
        room = await _api.submitMultiplayerMove(
          roomCode: r.roomCode,
          playerId: _localPlayerId,
          move: {'action': 'submit_answer', 'answer': answer, 'timed_out': timedOut},
        );
      } catch (e) {
        errorMessage = e.toString().replaceFirst('Exception: ', '');
      } finally {
        isSubmitting = false;
        notifyListeners();
      }
    }
  }

  Future<void> nextQuestion() async {
    final r = room;
    if (r == null) return;
    if (isConnected) {
      _ws.nextQuestion();
    } else {
      room = await _api.submitMultiplayerMove(
        roomCode: r.roomCode,
        playerId: _localPlayerId,
        move: {'action': 'next_question'},
      );
      _syncTimer();
      notifyListeners();
    }
  }

  void rematch() {
    _ws.startGame();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _pollTimer?.cancel();
    _ws.disconnect();
    super.dispose();
  }
}
