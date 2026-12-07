import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/core/session/client_session.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/platform_app_bar.dart';
import '../config/perception_config.dart';
import '../services/perception_api_service.dart';

class PerceptionDailyScreen extends ConsumerStatefulWidget {
  const PerceptionDailyScreen({super.key});

  @override
  ConsumerState<PerceptionDailyScreen> createState() => _PerceptionDailyScreenState();
}

class _PerceptionDailyScreenState extends ConsumerState<PerceptionDailyScreen> {
  Map<String, dynamic>? _data;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final pid = ref.read(clientSessionProvider).playerId;
      final res = await ref.read(perceptionApiServiceProvider).fetchDailyOverview(playerId: pid);
      if (mounted) {
        setState(() {
          _data = res;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final completed = _data?['completed'] == true;
    final gamesOrder = (_data?['gamesOrder'] as List<dynamic>? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final leaderboard = (_data?['leaderboard'] as List<dynamic>? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final prevResults = (_data?['previousResults'] as List<dynamic>? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    return Scaffold(
      backgroundColor: PerceptionConfig.bgCharcoal,
      appBar: const PlatformAppBar(title: 'Daily Perception Challenge'),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: PerceptionConfig.accentGold))
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: PerceptionConfig.surfaceDark,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: PerceptionConfig.accentGold.withOpacity(0.5)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'UTC CHALLENGE • ${_data?['challengeDate'] ?? ''}',
                              style: GoogleFonts.inter(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.1,
                                color: PerceptionConfig.accentGold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              completed
                                  ? 'Official Score: ${_data?['officialScore']} / 8,000'
                                  : '8 Challenges • One Official Daily Attempt',
                              style: GoogleFonts.dmSerifDisplay(fontSize: 32, color: PerceptionConfig.warmIvory),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 16,
                              runSpacing: 8,
                              children: [
                                _pill('Current Streak: ${_data?['currentStreak'] ?? 0}d'),
                                _pill('Best Streak: ${_data?['bestStreak'] ?? 0}d'),
                                if (_data?['globalRank'] != null) _pill('Global Rank: #${_data?['globalRank']}'),
                              ],
                            ),
                            const SizedBox(height: 18),
                            Wrap(
                              spacing: 12,
                              runSpacing: 10,
                              children: [
                                if (!completed)
                                  ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: PerceptionConfig.accentGold,
                                      foregroundColor: PerceptionConfig.bgCharcoal,
                                      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                                    ),
                                    onPressed: () => context
                                        .push('/games/perception_arena/play?mode=daily')
                                        .then((_) => _load()),
                                    icon: const Icon(Icons.play_arrow_rounded),
                                    label: Text('START OFFICIAL DAILY',
                                        style: GoogleFonts.fredoka(fontWeight: FontWeight.w600)),
                                  ),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: PerceptionConfig.warmIvory,
                                    side: const BorderSide(color: PerceptionConfig.borderSubtle),
                                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                                  ),
                                  onPressed: () => context
                                      .push('/games/perception_arena/play?mode=daily&replay=true')
                                      .then((_) => _load()),
                                  icon: const Icon(Icons.replay_rounded, size: 18),
                                  label: Text(completed ? 'Practice Replay (No Rank Change)' : 'Preview Order'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),
                      Text(
                        'TODAY\'S 8-GAME LINEUP',
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                          color: PerceptionConfig.accentGold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: gamesOrder.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final gid = entry.value['gameId']?.toString() ?? 'count';
                          final diff = entry.value['difficulty']?.toString() ?? 'medium';
                          final meta = PerceptionConfig.getChallengeMeta(gid);
                          return Container(
                            width: 175,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: PerceptionConfig.surfaceDark,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: PerceptionConfig.borderSubtle),
                            ),
                            child: Row(
                              children: [
                                Text('${idx + 1}. ',
                                    style: GoogleFonts.fredoka(color: PerceptionConfig.accentGold)),
                                Icon(meta['icon'] as IconData, color: meta['color'] as Color, size: 18),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(meta['name'] as String,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.fredoka(
                                              fontSize: 14, color: PerceptionConfig.warmIvory)),
                                      Text(PerceptionConfig.difficultyLabel(diff),
                                          style: GoogleFonts.inter(
                                              fontSize: 10.5, color: PerceptionConfig.mutedIvory)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),

                      if (prevResults.isNotEmpty) ...[
                        const SizedBox(height: 22),
                        Text(
                          'PREVIOUS DAILY RESULTS',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                            color: PerceptionConfig.sky,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...prevResults.map((r) => ListTile(
                              tileColor: PerceptionConfig.surfaceDark,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              title: Text('${r['challengeDate']}',
                                  style: GoogleFonts.fredoka(color: PerceptionConfig.warmIvory)),
                              subtitle: Text('Accuracy: ${r['averageAccuracy']}%',
                                  style: GoogleFonts.inter(fontSize: 12, color: PerceptionConfig.mutedIvory)),
                              trailing: Text('${r['totalScore']} / 8000',
                                  style: GoogleFonts.fredoka(color: PerceptionConfig.accentGold, fontSize: 16)),
                            )),
                      ],

                      const SizedBox(height: 22),
                      Text(
                        'TODAY\'S GLOBAL DAILY LEADERBOARD',
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                          color: PerceptionConfig.accentGold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (leaderboard.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: PerceptionConfig.surfaceDark,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text('Be the first to set today\'s daily benchmark!',
                              style: GoogleFonts.inter(color: PerceptionConfig.mutedIvory)),
                        )
                      else
                        ...leaderboard.map((row) => Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                color: PerceptionConfig.surfaceDark,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: PerceptionConfig.borderSubtle),
                              ),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 34,
                                    child: Text('#${row['rank']}',
                                        style: GoogleFonts.fredoka(
                                            color: PerceptionConfig.accentGold, fontSize: 16)),
                                  ),
                                  Expanded(
                                    child: Text(row['playerName']?.toString() ?? 'Player',
                                        style: GoogleFonts.inter(
                                            color: PerceptionConfig.warmIvory, fontWeight: FontWeight.w600)),
                                  ),
                                  Text('${row['accuracy']}% • ',
                                      style: GoogleFonts.inter(
                                          fontSize: 12, color: PerceptionConfig.mutedIvory)),
                                  Text('${row['score']}',
                                      style: GoogleFonts.fredoka(
                                          fontSize: 16, color: PerceptionConfig.accentGold)),
                                ],
                              ),
                            )),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _pill(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: PerceptionConfig.surfaceCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: PerceptionConfig.borderSubtle),
      ),
      child: Text(text, style: GoogleFonts.inter(fontSize: 12, color: PerceptionConfig.warmIvory)),
    );
  }
}
