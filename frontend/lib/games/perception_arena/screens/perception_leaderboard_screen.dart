import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/core/session/client_session.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/platform_app_bar.dart';
import '../config/perception_config.dart';
import '../models/perception_models.dart';
import '../services/perception_api_service.dart';

class PerceptionLeaderboardScreen extends ConsumerStatefulWidget {
  const PerceptionLeaderboardScreen({super.key});

  @override
  ConsumerState<PerceptionLeaderboardScreen> createState() => _PerceptionLeaderboardScreenState();
}

class _PerceptionLeaderboardScreenState extends ConsumerState<PerceptionLeaderboardScreen> {
  static const List<Map<String, String>> _scopes = [
    {'id': 'global', 'label': 'Global'},
    {'id': 'daily', 'label': 'Daily'},
    {'id': 'weekly', 'label': 'Weekly'},
    {'id': 'monthly', 'label': 'Monthly'},
    {'id': 'survival', 'label': 'Survival'},
    {'id': 'game', 'label': 'By Game'},
    {'id': 'friends', 'label': 'Friends'},
  ];

  String _scope = 'global';
  String _selectedGame = 'count';
  int _page = 1;
  int _totalPages = 1;
  List<PerceptionLeaderboardEntry> _entries = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final pid = ref.read(clientSessionProvider).playerId;
    try {
      final res = await ref.read(perceptionApiServiceProvider).fetchLeaderboards(
            scope: _scope,
            gameId: _scope == 'game' ? _selectedGame : null,
            playerIds: _scope == 'friends' ? pid : null,
            page: _page,
            pageSize: 15,
          );
      if (!mounted) return;
      setState(() {
        _entries = (res['entries'] as List<dynamic>? ?? [])
            .map((e) => PerceptionLeaderboardEntry.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        _totalPages = (res['totalPages'] ?? 1) as int;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PerceptionConfig.bgCharcoal,
      appBar: const PlatformAppBar(title: 'Perception Leaderboards'),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _scopes.map((s) {
                    final selected = _scope == s['id'];
                    return ChoiceChip(
                      label: Text(s['label']!),
                      selected: selected,
                      selectedColor: PerceptionConfig.accentGold,
                      labelStyle: GoogleFonts.inter(
                        fontWeight: FontWeight.w700,
                        color: selected ? PerceptionConfig.bgCharcoal : PerceptionConfig.warmIvory,
                      ),
                      onSelected: (_) {
                        setState(() {
                          _scope = s['id']!;
                          _page = 1;
                        });
                        _load();
                      },
                    );
                  }).toList(),
                ),
                if (_scope == 'game') ...[
                  const SizedBox(height: 10),
                  DropdownButton<String>(
                    value: _selectedGame,
                    dropdownColor: PerceptionConfig.surfaceCard,
                    style: GoogleFonts.fredoka(color: PerceptionConfig.warmIvory),
                    items: PerceptionConfig.challengeCatalog
                        .map((c) => DropdownMenuItem(value: c['id'] as String, child: Text(c['name'] as String)))
                        .toList(),
                    onChanged: (v) {
                      setState(() {
                        _selectedGame = v ?? 'count';
                        _page = 1;
                      });
                      _load();
                    },
                  ),
                ],
                const SizedBox(height: 16),
                Expanded(
                  child: _loading
                      ? const Center(child: CircularProgressIndicator(color: PerceptionConfig.accentGold))
                      : _entries.isEmpty
                          ? Center(
                              child: Text('No entries found for this leaderboard.',
                                  style: GoogleFonts.inter(color: PerceptionConfig.mutedIvory)),
                            )
                          : ListView.builder(
                              itemCount: _entries.length,
                              itemBuilder: (_, idx) {
                                final e = _entries[idx];
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  decoration: BoxDecoration(
                                    color: PerceptionConfig.surfaceDark,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: PerceptionConfig.borderSubtle),
                                  ),
                                  child: Row(
                                    children: [
                                      SizedBox(
                                        width: 40,
                                        child: Text('#${e.rank}',
                                            style: GoogleFonts.fredoka(
                                                fontSize: 18, color: PerceptionConfig.accentGold)),
                                      ),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(e.playerName,
                                                style: GoogleFonts.inter(
                                                    fontWeight: FontWeight.w700,
                                                    color: PerceptionConfig.warmIvory)),
                                            Text(
                                              '${e.mode.toUpperCase()} • ${e.accuracy.toStringAsFixed(1)}% acc'
                                              '${e.mode == 'survival' ? ' • Lvl ${e.levelReached}' : ''}',
                                              style: GoogleFonts.inter(
                                                  fontSize: 11.5, color: PerceptionConfig.mutedIvory),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Text('${e.score} pts',
                                          style: GoogleFonts.fredoka(
                                              fontSize: 18, color: PerceptionConfig.accentGold)),
                                    ],
                                  ),
                                );
                              },
                            ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      onPressed: _page > 1
                          ? () {
                              setState(() => _page--);
                              _load();
                            }
                          : null,
                      icon: const Icon(Icons.chevron_left_rounded, color: PerceptionConfig.warmIvory),
                    ),
                    Text('Page $_page of $_totalPages',
                        style: GoogleFonts.inter(color: PerceptionConfig.mutedIvory)),
                    IconButton(
                      onPressed: _page < _totalPages
                          ? () {
                              setState(() => _page++);
                              _load();
                            }
                          : null,
                      icon: const Icon(Icons.chevron_right_rounded, color: PerceptionConfig.warmIvory),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
