import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hangman_reimagined/core/config/app_config.dart';
import 'package:hangman_reimagined/platform/models/game_model.dart';
import '../models/answer.dart';
import '../models/game_session.dart';
import '../models/player_score.dart';
import '../models/question.dart';
import '../models/rarity_result.dart';

final deepDiveApiServiceProvider = Provider<DeepDiveApiService>((ref) {
  return DeepDiveApiService();
});

class DeepDiveApiService {
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 12),
    ),
  );

  String _extractError(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['detail'] != null) {
        return data['detail'].toString();
      }
      return error.message ?? 'Network error communicating with server.';
    }
    return error.toString();
  }

  Future<List<DeepDiveGameMode>> fetchModes() async {
    try {
      final res = await _dio.get('/deepdive/modes');
      final list = res.data as List<dynamic>;
      return list.map((e) => DeepDiveGameMode.fromJson(e as Map<String, dynamic>)).toList();
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }

  Future<List<DeepDiveCategoryInfo>> fetchCategories() async {
    try {
      final res = await _dio.get('/deepdive/categories');
      final list = (res.data as Map<String, dynamic>)['categories'] as List<dynamic>;
      return list.map((e) => DeepDiveCategoryInfo.fromJson(e as Map<String, dynamic>)).toList();
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }

  Future<DeepDiveDailyOverview> fetchDailyOverview({
    required String playerId,
    String? challengeDate,
  }) async {
    try {
      final res = await _dio.get(
        '/deepdive/daily',
        queryParameters: {
          'player_id': playerId,
          if (challengeDate != null) 'challenge_date': challengeDate,
        },
      );
      return DeepDiveDailyOverview.fromJson(res.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }

  Future<DeepDiveSoloSession> startSoloSession({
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
    try {
      final res = await _dio.post(
        '/deepdive/sessions/start',
        data: {
          'mode': mode,
          'player_id': playerId,
          'player_name': playerName,
          if (category != null) 'category': category,
          if (difficulty != null && difficulty != 'all') 'difficulty': difficulty,
          'num_questions': numQuestions,
          'answer_timer': answerTimer,
          'replay': replay,
          if (challengeDate != null) 'challenge_date': challengeDate,
        },
      );
      return DeepDiveSoloSession.fromJson(res.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }

  Future<DeepDiveSoloSession> getSoloSession({
    required String sessionId,
    required String playerId,
  }) async {
    try {
      final res = await _dio.get(
        '/deepdive/sessions/$sessionId',
        queryParameters: {'player_id': playerId},
      );
      return DeepDiveSoloSession.fromJson(res.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }

  Future<AnswerRevealData> submitSoloAnswer({
    required String sessionId,
    required String playerId,
    required String answer,
    bool timedOut = false,
  }) async {
    try {
      final res = await _dio.post(
        '/deepdive/sessions/$sessionId/answer',
        data: {
          'player_id': playerId,
          'answer': answer,
          'timed_out': timedOut,
        },
      );
      return AnswerRevealData.fromSoloJson(res.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }

  Future<DeepDiveSoloSession> advanceSoloQuestion({
    required String sessionId,
    required String playerId,
  }) async {
    try {
      final res = await _dio.post(
        '/deepdive/sessions/$sessionId/next',
        data: {'player_id': playerId},
      );
      return DeepDiveSoloSession.fromJson(res.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }

  Future<DeepDiveSoloSession> finishEndlessSession({
    required String sessionId,
    required String playerId,
  }) async {
    try {
      final res = await _dio.post(
        '/deepdive/sessions/$sessionId/finish',
        data: {'player_id': playerId},
      );
      return DeepDiveSoloSession.fromJson(res.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }

  Future<List<DeepDiveLeaderboardEntry>> fetchLeaderboard({
    String scope = 'daily',
    String? challengeDate,
    List<String>? playerIds,
    int limit = 25,
  }) async {
    try {
      final res = await _dio.get(
        '/deepdive/leaderboard',
        queryParameters: {
          'scope': scope,
          if (challengeDate != null) 'challenge_date': challengeDate,
          if (playerIds != null && playerIds.isNotEmpty) 'player_ids': playerIds.join(','),
          'limit': limit,
        },
      );
      final list = (res.data as Map<String, dynamic>)['entries'] as List<dynamic>;
      return list.map((e) => DeepDiveLeaderboardEntry.fromJson(e as Map<String, dynamic>)).toList();
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }

  Future<DeepDivePlayerStats> fetchPlayerStats(String playerId) async {
    try {
      final res = await _dio.get('/deepdive/stats/$playerId');
      return DeepDivePlayerStats.fromJson(res.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }

  // Room helpers tailored for DeepDive multiplayer
  Future<PlatformRoom> createMultiplayerRoom({
    required String playerName,
    required String playerId,
    int maxPlayers = 8,
    Map<String, dynamic>? settings,
  }) async {
    try {
      final res = await _dio.post(
        '/rooms',
        data: {
          'game_id': 'deepdive',
          'player_name': playerName,
          'player_id': playerId,
          'room_type': 'online',
          'max_players': maxPlayers,
          'settings': settings ?? {'mode': 'friend_challenge', 'num_questions': 7, 'answer_timer': 25},
        },
      );
      return PlatformRoom.fromJson(res.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }

  Future<PlatformRoom> joinMultiplayerRoom({
    required String roomCode,
    required String playerName,
    required String playerId,
  }) async {
    try {
      final res = await _dio.post(
        '/rooms/${roomCode.toUpperCase().trim()}/join',
        data: {
          'player_name': playerName,
          'player_id': playerId,
        },
      );
      return PlatformRoom.fromJson(res.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }

  Future<PlatformRoom> getMultiplayerRoom({
    required String roomCode,
    required String playerId,
  }) async {
    try {
      final res = await _dio.get(
        '/rooms/${roomCode.toUpperCase().trim()}',
        queryParameters: {'player_id': playerId},
      );
      return PlatformRoom.fromJson(res.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }

  Future<PlatformRoom> updateRoomSettings({
    required String roomCode,
    required String playerId,
    required Map<String, dynamic> settings,
  }) async {
    try {
      final res = await _dio.patch(
        '/rooms/${roomCode.toUpperCase().trim()}/settings',
        data: {'player_id': playerId, 'settings': settings},
      );
      return PlatformRoom.fromJson(res.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }

  Future<PlatformRoom> submitMultiplayerMove({
    required String roomCode,
    required String playerId,
    required Map<String, dynamic> move,
  }) async {
    try {
      final res = await _dio.post(
        '/rooms/${roomCode.toUpperCase().trim()}/move',
        data: {'player_id': playerId, 'move': move},
      );
      return PlatformRoom.fromJson(res.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }
}
