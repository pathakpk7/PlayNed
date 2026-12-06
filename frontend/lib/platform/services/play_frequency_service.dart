import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/game_model.dart';

/// Tracks Frequency of Use (UX Principle 18) across PlayNed games so
/// frequently launched titles rise automatically into the quick-resume bar.
class PlayFrequencyNotifier extends StateNotifier<Map<String, int>> {
  static const _prefsKey = 'playned_game_play_counts_v1';

  PlayFrequencyNotifier() : super(const {
        'bingo': 4,
        'cricket': 3,
        'hangman': 2,
        'quoridor': 1,
      }) {
    _hydrate();
  }

  Future<void> _hydrate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        final parsed = decoded.map((k, v) => MapEntry(k, (v as num).toInt()));
        if (parsed.isNotEmpty) {
          state = parsed;
        }
      }
    } catch (_) {
      // Safe fallback in environments without platform channels
    }
  }

  Future<void> recordPlay(String gameId) async {
    final next = Map<String, int>.from(state);
    next[gameId] = (next[gameId] ?? 0) + 1;
    state = next;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, jsonEncode(next));
    } catch (_) {}
  }

  List<GameMetadata> topFrequentGames(List<GameMetadata> all, {int limit = 4}) {
    final sorted = List<GameMetadata>.from(all)
      ..sort((a, b) {
        final ca = state[a.id] ?? 0;
        final cb = state[b.id] ?? 0;
        return cb.compareTo(ca);
      });
    return sorted.take(limit).toList();
  }
}

final playFrequencyProvider =
    StateNotifierProvider<PlayFrequencyNotifier, Map<String, int>>(
  (ref) => PlayFrequencyNotifier(),
);
