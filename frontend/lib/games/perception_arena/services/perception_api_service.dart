import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hangman_reimagined/core/config/app_config.dart';
import '../models/perception_models.dart';

final perceptionApiServiceProvider = Provider<PerceptionApiService>((ref) {
  return PerceptionApiService();
});

class PerceptionApiService {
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
      return error.message ?? 'Network error communicating with PlayNed server.';
    }
    return error.toString();
  }

  Future<Map<String, dynamic>> fetchConfig() async {
    final res = await _dio.get('/perception/config');
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> fetchDailyOverview({
    required String playerId,
    String? challengeDate,
  }) async {
    try {
      final res = await _dio.get('/perception/daily', queryParameters: {
        'player_id': playerId,
        if (challengeDate != null) 'challenge_date': challengeDate,
      });
      return Map<String, dynamic>.from(res.data as Map);
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }

  Future<Map<String, dynamic>> fetchWeekendOverview({required String playerId}) async {
    try {
      final res = await _dio.get('/perception/weekend', queryParameters: {'player_id': playerId});
      return Map<String, dynamic>.from(res.data as Map);
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }

  Future<PerceptionSession> startSession({
    required String mode,
    required String playerId,
    required String playerName,
    String? gameId,
    String difficulty = 'medium',
    int numRounds = 3,
    bool replay = false,
    String? challengeDate,
    String? ghostCode,
    String? tournamentId,
  }) async {
    try {
      final res = await _dio.post('/perception/sessions/start', data: {
        'mode': mode,
        'player_id': playerId,
        'player_name': playerName,
        if (gameId != null) 'game_id': gameId,
        'difficulty': difficulty,
        'num_rounds': numRounds,
        'replay': replay,
        if (challengeDate != null) 'challenge_date': challengeDate,
        if (ghostCode != null) 'ghost_code': ghostCode,
        if (tournamentId != null) 'tournament_id': tournamentId,
      });
      return PerceptionSession.fromJson(Map<String, dynamic>.from(res.data as Map));
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }

  Future<PerceptionSession> getSession({
    required String sessionId,
    required String playerId,
  }) async {
    try {
      final res = await _dio.get('/perception/sessions/$sessionId', queryParameters: {
        'player_id': playerId,
      });
      return PerceptionSession.fromJson(Map<String, dynamic>.from(res.data as Map));
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }

  Future<Map<String, dynamic>> submitAnswer({
    required String sessionId,
    required String playerId,
    required Map<String, dynamic> answer,
    int? responseTimeMs,
  }) async {
    try {
      final res = await _dio.post('/perception/sessions/$sessionId/submit', data: {
        'player_id': playerId,
        'answer': answer,
        if (responseTimeMs != null) 'response_time_ms': responseTimeMs,
      });
      return Map<String, dynamic>.from(res.data as Map);
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }

  Future<PerceptionSession> nextRound({
    required String sessionId,
    required String playerId,
  }) async {
    try {
      final res = await _dio.post('/perception/sessions/$sessionId/next', data: {
        'player_id': playerId,
      });
      return PerceptionSession.fromJson(Map<String, dynamic>.from(res.data as Map));
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }

  Future<PerceptionSession> finishSession({
    required String sessionId,
    required String playerId,
  }) async {
    try {
      final res = await _dio.post('/perception/sessions/$sessionId/finish', data: {
        'player_id': playerId,
      });
      return PerceptionSession.fromJson(Map<String, dynamic>.from(res.data as Map));
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }

  Future<PerceptionPlayerProfile> fetchProfile(String playerId) async {
    try {
      final res = await _dio.get('/perception/profile/$playerId');
      return PerceptionPlayerProfile.fromJson(Map<String, dynamic>.from(res.data as Map));
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }

  Future<Map<String, dynamic>> fetchLeaderboards({
    String scope = 'global',
    String? gameId,
    String? challengeDate,
    String? playerIds,
    int page = 1,
    int pageSize = 20,
  }) async {
    try {
      final res = await _dio.get('/perception/leaderboards', queryParameters: {
        'scope': scope,
        if (gameId != null) 'game_id': gameId,
        if (challengeDate != null) 'challenge_date': challengeDate,
        if (playerIds != null) 'player_ids': playerIds,
        'page': page,
        'page_size': pageSize,
      });
      return Map<String, dynamic>.from(res.data as Map);
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }

  Future<Map<String, dynamic>> createGhostChallenge({
    required String playerId,
    required String playerName,
    String difficulty = 'medium',
    List<String>? gameIds,
  }) async {
    try {
      final res = await _dio.post('/perception/ghost/create', data: {
        'player_id': playerId,
        'player_name': playerName,
        'difficulty': difficulty,
        if (gameIds != null) 'game_ids': gameIds,
      });
      return Map<String, dynamic>.from(res.data as Map);
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }

  Future<Map<String, dynamic>> fetchGhostInfo({
    required String ghostCode,
    required String playerId,
  }) async {
    try {
      final res = await _dio.get('/perception/ghost/$ghostCode', queryParameters: {
        'player_id': playerId,
      });
      return Map<String, dynamic>.from(res.data as Map);
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }

  Future<List<Map<String, dynamic>>> fetchTournaments() async {
    try {
      final res = await _dio.get('/perception/tournaments');
      return (res.data['tournaments'] as List<dynamic>? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }

  Future<Map<String, dynamic>> createTournament({
    required String title,
    required String createdBy,
    String format = 'points',
    String difficulty = 'medium',
    List<String>? gameIds,
  }) async {
    try {
      final res = await _dio.post('/perception/tournaments', data: {
        'title': title,
        'created_by': createdBy,
        'format': format,
        'difficulty': difficulty,
        if (gameIds != null) 'game_ids': gameIds,
      });
      return Map<String, dynamic>.from(res.data as Map);
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }

  Future<Map<String, dynamic>> registerTournament({
    required String tournamentId,
    required String playerId,
    required String playerName,
  }) async {
    try {
      final res = await _dio.post('/perception/tournaments/$tournamentId/register', data: {
        'player_id': playerId,
        'player_name': playerName,
      });
      return Map<String, dynamic>.from(res.data as Map);
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }
}
