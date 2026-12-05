import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/core/session/client_session.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/platform_app_bar.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/playned_components.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';
import '../models/player_score.dart';
import '../services/deepdive_api_service.dart';

class DeepDivePlayerStatisticsScreen extends ConsumerStatefulWidget {
  const DeepDivePlayerStatisticsScreen({super.key});

  @override
  ConsumerState<DeepDivePlayerStatisticsScreen> createState() =>
      _DeepDivePlayerStatisticsScreenState();
}

class _DeepDivePlayerStatisticsScreenState
    extends ConsumerState<DeepDivePlayerStatisticsScreen> {
  DeepDivePlayerStats? _stats;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      final session = ref.read(clientSessionProvider);
      final api = ref.read(deepDiveApiServiceProvider);
      final stats = await api.fetchPlayerStats(session.playerId);
      if (mounted) {
        setState(() {
          _stats = stats;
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
    final stats = _stats;

    return Scaffold(
      backgroundColor: PlayNedTokens.background,
      appBar: const PlatformAppBar(title: 'DeepDive • Statistics'),
      body: PlayNedBackgroundPattern(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF0EA5E9)))
                : stats == null
                    ? Center(child: PlayNedButton(label: 'Retry', onPressed: _load))
                    : SingleChildScrollView(
                        padding: const EdgeInsets.all(PlayNedTokens.space24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              '${session.playerName}\'s DeepDive Dossier',
                              style: GoogleFonts.dmSerifDisplay(fontSize: 32, color: PlayNedTokens.textPrimary),
                            ),
                            const SizedBox(height: PlayNedTokens.space20),
                            Wrap(
                              spacing: 14,
                              runSpacing: 14,
                              children: [
                                _StatTile('Games Played', '${stats.gamesPlayed}', const Color(0xFF38BDF8)),
                                _StatTile('Average Score', stats.averageScore.toStringAsFixed(1), PlayNedTokens.textPrimary),
                                _StatTile('Best 7Q Score', '${stats.bestScore}', PlayNedTokens.brandGold),
                                _StatTile('Daily Streak', '${stats.dailyStreak} days', PlayNedTokens.sageGreen),
                                _StatTile('Endless Best', '${stats.endlessBestScore} (${stats.endlessBestStreak}Q)', const Color(0xFF2DD4BF)),
                                _StatTile('Top Category', stats.mostSuccessfulCategory ?? '—', PlayNedTokens.brandGold),
                                _StatTile(
                                  'Rarest Answer Ever',
                                  stats.rarestAnswerEver != null
                                      ? '${stats.rarestAnswerEver} (${stats.rarestAnswerScore})'
                                      : '—',
                                  const Color(0xFF38BDF8),
                                ),
                              ],
                            ),
                            const SizedBox(height: PlayNedTokens.space28),
                            Text(
                              'Recent Expeditions',
                              style: GoogleFonts.dmSerifDisplay(fontSize: 22, color: PlayNedTokens.textPrimary),
                            ),
                            const SizedBox(height: 12),
                            if (stats.recentSessions.isEmpty)
                              PlayNedCard(
                                child: Text('Complete a DeepDive match to build your history.', style: PlayNedTokens.bodyMuted),
                              )
                            else
                              ...stats.recentSessions.map((s) {
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: PlayNedTokens.surface,
                                    borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
                                    border: Border.all(color: PlayNedTokens.borderSubtle),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${s['mode'].toString().toUpperCase()}${s['category'] != null ? ' • ${s['category']}' : ''}',
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w700,
                                              color: PlayNedTokens.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${s['correct_answers']} correct${s['rarest_answer'] != null ? ' • Rarest: ${s['rarest_answer']} (${s['rarest_score']})' : ''}',
                                            style: PlayNedTokens.bodyMuted.copyWith(fontSize: 12),
                                          ),
                                        ],
                                      ),
                                      Text(
                                        '${s['total_score']} pts',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                          color: PlayNedTokens.brandGold,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                          ],
                        ),
                      ),
          ),
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatTile(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 210,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: PlayNedTokens.surface,
        borderRadius: BorderRadius.circular(PlayNedTokens.radiusMd),
        border: Border.all(color: PlayNedTokens.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: GoogleFonts.inter(fontSize: 11.5, color: PlayNedTokens.textMuted)),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(fontSize: 17, fontWeight: FontWeight.w700, color: color),
          ),
        ],
      ),
    );
  }
}
