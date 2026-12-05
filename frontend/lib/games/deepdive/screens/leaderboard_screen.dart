import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/core/session/client_session.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/platform_app_bar.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/playned_components.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';
import '../models/player_score.dart';
import '../services/deepdive_api_service.dart';
import '../widgets/leaderboard_widget.dart';

class DeepDiveLeaderboardScreen extends ConsumerStatefulWidget {
  const DeepDiveLeaderboardScreen({super.key});

  @override
  ConsumerState<DeepDiveLeaderboardScreen> createState() =>
      _DeepDiveLeaderboardScreenState();
}

class _DeepDiveLeaderboardScreenState
    extends ConsumerState<DeepDiveLeaderboardScreen> {
  String _scope = 'daily';
  List<DeepDiveLeaderboardEntry> _entries = [];
  bool _isLoading = true;

  static const _scopes = [
    ('daily', 'Daily'),
    ('weekly', 'Weekly'),
    ('monthly', 'Monthly'),
    ('all_time', 'All-Time'),
    ('endless', 'Endless'),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      final api = ref.read(deepDiveApiServiceProvider);
      final data = await api.fetchLeaderboard(scope: _scope);
      if (mounted) {
        setState(() {
          _entries = data;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(clientSessionProvider);

    return Scaffold(
      backgroundColor: PlayNedTokens.background,
      appBar: const PlatformAppBar(title: 'DeepDive • Leaderboards'),
      body: PlayNedBackgroundPattern(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(PlayNedTokens.space24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Global Rankings',
                    style: GoogleFonts.dmSerifDisplay(fontSize: 34, color: PlayNedTokens.textPrimary),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Server-authoritative rankings sorted by total rarity score, correct count, unique answers, and completion time.',
                    style: PlayNedTokens.bodyMuted,
                  ),
                  const SizedBox(height: PlayNedTokens.space20),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _scopes.map((s) {
                        final (id, label) = s;
                        final selected = _scope == id;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(label),
                            selected: selected,
                            selectedColor: const Color(0xFF0EA5E9).withOpacity(0.25),
                            onSelected: (_) {
                              setState(() => _scope = id);
                              _load();
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: PlayNedTokens.space20),
                  if (_isLoading)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(40),
                        child: CircularProgressIndicator(color: Color(0xFF0EA5E9)),
                      ),
                    )
                  else
                    DeepDiveLeaderboardWidget(
                      entries: _entries,
                      highlightPlayerId: session.playerId,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
