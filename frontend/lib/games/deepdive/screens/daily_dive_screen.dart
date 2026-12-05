import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/core/session/client_session.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/platform_app_bar.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/playned_components.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';
import '../models/player_score.dart';
import '../services/deepdive_api_service.dart';
import '../widgets/leaderboard_widget.dart';

class DailyDiveScreen extends ConsumerStatefulWidget {
  const DailyDiveScreen({super.key});

  @override
  ConsumerState<DailyDiveScreen> createState() => _DailyDiveScreenState();
}

class _DailyDiveScreenState extends ConsumerState<DailyDiveScreen> {
  DeepDiveDailyOverview? _overview;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final session = ref.read(clientSessionProvider);
      final api = ref.read(deepDiveApiServiceProvider);
      final data = await api.fetchDailyOverview(playerId: session.playerId);
      if (mounted) {
        setState(() {
          _overview = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('Exception: ', '');
          _isLoading = false;
        });
      }
    }
  }

  void _copyShareResult(DeepDiveDailyOverview ov) {
    final text =
        'DeepDive Daily (${ov.challengeDate})\nScore: ${ov.previousScore ?? 0}/700 (${ov.previousCorrect ?? 0}/7 correct)\nStreak: ${ov.currentStreak} days\nPlay on PlayNed!';
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Daily Dive result copied to clipboard!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(clientSessionProvider);

    return Scaffold(
      backgroundColor: PlayNedTokens.background,
      appBar: const PlatformAppBar(title: 'DeepDive • Daily Dive'),
      body: PlayNedBackgroundPattern(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: PlayNedTokens.brandGold))
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_error!, style: const TextStyle(color: PlayNedTokens.terracotta)),
                            const SizedBox(height: 12),
                            PlayNedButton(label: 'Retry', onPressed: _load),
                          ],
                        ),
                      )
                    : SingleChildScrollView(
                        padding: const EdgeInsets.all(PlayNedTokens.space24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildDailyHero(_overview!),
                            const SizedBox(height: PlayNedTokens.space24),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Today\'s Daily Leaderboard (UTC)',
                                  style: GoogleFonts.dmSerifDisplay(fontSize: 24, color: PlayNedTokens.textPrimary),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.refresh, color: PlayNedTokens.textSecondary),
                                  onPressed: _load,
                                ),
                              ],
                            ),
                            const SizedBox(height: PlayNedTokens.space12),
                            DeepDiveLeaderboardWidget(
                              entries: _overview!.leaderboard,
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

  Widget _buildDailyHero(DeepDiveDailyOverview ov) {
    return Container(
      padding: const EdgeInsets.all(PlayNedTokens.space24),
      decoration: BoxDecoration(
        color: PlayNedTokens.surface,
        borderRadius: BorderRadius.circular(PlayNedTokens.radiusLg),
        border: Border.all(color: PlayNedTokens.brandGold.withOpacity(0.45), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: PlayNedTokens.brandGold.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
                ),
                child: Text(
                  'UTC DATE: ${ov.challengeDate}',
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: PlayNedTokens.brandGold,
                  ),
                ),
              ),
              Text(
                ov.completed ? 'COMPLETED TODAY' : 'READY TO PLAY',
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: ov.completed ? PlayNedTokens.sageGreen : const Color(0xFF38BDF8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Daily Dive Challenge',
            style: GoogleFonts.dmSerifDisplay(fontSize: 34, color: PlayNedTokens.textPrimary),
          ),
          const SizedBox(height: 6),
          Text(
            '${ov.totalQuestions} synchronized questions • ${ov.answerTimer}s timer • One official attempt per UTC day.',
            style: PlayNedTokens.bodyMuted,
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _MetricChip('Current Streak', '${ov.currentStreak} days', const Color(0xFF38BDF8)),
              _MetricChip('Best Streak', '${ov.bestStreak} days', PlayNedTokens.brandGold),
              _MetricChip('Personal Best', '${ov.personalBest} / 700', PlayNedTokens.sageGreen),
              if (ov.completed && ov.previousScore != null)
                _MetricChip('Today\'s Score', '${ov.previousScore} (${ov.previousCorrect}/7)', PlayNedTokens.textPrimary),
            ],
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              if (!ov.completed)
                PlayNedButton(
                  label: 'Start Today\'s Daily Dive',
                  icon: Icons.play_arrow_rounded,
                  customAccent: PlayNedTokens.brandGold,
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
                  onPressed: () async {
                    await context.push('/games/deepdive/play?mode=daily');
                    _load();
                  },
                )
              else ...[
                PlayNedButton(
                  label: 'Practice Replay (Unranked)',
                  icon: Icons.replay,
                  variant: PlayNedButtonVariant.outlined,
                  customAccent: const Color(0xFF0EA5E9),
                  onPressed: () => context.push('/games/deepdive/play?mode=daily&replay=true'),
                ),
                PlayNedButton(
                  label: 'Share Result',
                  icon: Icons.share_outlined,
                  variant: PlayNedButtonVariant.secondary,
                  onPressed: () => _copyShareResult(ov),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MetricChip(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: PlayNedTokens.surfaceElevated,
        borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
        border: Border.all(color: PlayNedTokens.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: GoogleFonts.inter(fontSize: 11, color: PlayNedTokens.textMuted)),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.plusJakartaSans(fontSize: 15, fontWeight: FontWeight.w700, color: color),
          ),
        ],
      ),
    );
  }
}
