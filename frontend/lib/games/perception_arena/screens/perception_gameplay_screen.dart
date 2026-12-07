import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/core/session/client_session.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/platform_app_bar.dart';
import 'package:hangman_reimagined/platform/services/update_manager_service.dart';
import '../config/perception_config.dart';
import '../models/perception_models.dart';
import '../services/perception_api_service.dart';
import '../services/perception_audio_service.dart';
import '../widgets/perception_challenge_stage.dart';
import '../widgets/result_breakdown_card.dart';

class PerceptionGameplayScreen extends ConsumerStatefulWidget {
  final String mode;
  final String? gameId;
  final String difficulty;
  final int numRounds;
  final bool replay;
  final String? ghostCode;
  final String? tournamentId;

  const PerceptionGameplayScreen({
    super.key,
    required this.mode,
    this.gameId,
    this.difficulty = 'medium',
    this.numRounds = 3,
    this.replay = false,
    this.ghostCode,
    this.tournamentId,
  });

  @override
  ConsumerState<PerceptionGameplayScreen> createState() => _PerceptionGameplayScreenState();
}

class _PerceptionGameplayScreenState extends ConsumerState<PerceptionGameplayScreen> {
  PerceptionSession? _session;
  bool _loading = true;
  bool _submitting = false;
  String? _error;

  PerceptionRoundResult? _lastResult;
  bool _isNewPb = false;
  int _prevBest = 0;
  int _xpAwarded = 0;
  List<Map<String, dynamic>> _unlocked = [];

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(updateManagerProvider).setMatchActive(true);
    });
    _startNewSession();
  }

  @override
  void dispose() {
    try {
      ref.read(updateManagerProvider).setMatchActive(false);
    } catch (_) {}
    super.dispose();
  }

  Future<void> _startNewSession() async {
    setState(() {
      _loading = true;
      _error = null;
      _lastResult = null;
    });

    final client = ref.read(clientSessionProvider);
    try {
      final sess = await ref.read(perceptionApiServiceProvider).startSession(
            mode: widget.mode,
            playerId: client.playerId,
            playerName: client.playerName,
            gameId: widget.gameId,
            difficulty: widget.difficulty,
            numRounds: widget.numRounds,
            replay: widget.replay,
            ghostCode: widget.ghostCode,
            tournamentId: widget.tournamentId,
          );
      if (mounted) {
        setState(() {
          _session = sess;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('Exception: ', '');
          _loading = false;
        });
      }
    }
  }

  Future<void> _handleSubmit(Map<String, dynamic> answer, int responseTimeMs) async {
    if (_session == null || _submitting) return;
    setState(() => _submitting = true);

    final client = ref.read(clientSessionProvider);
    final api = ref.read(perceptionApiServiceProvider);
    try {
      final resp = await api.submitAnswer(
        sessionId: _session!.sessionId,
        playerId: client.playerId,
        answer: answer,
        responseTimeMs: responseTimeMs,
      );

      final result = PerceptionRoundResult.fromJson(Map<String, dynamic>.from(resp['result'] as Map));
      if (result.accuracy >= 65.0) {
        ref.read(perceptionPreferencesProvider).playSuccess();
      } else {
        ref.read(perceptionPreferencesProvider).playError();
      }

      final updated = await api.getSession(sessionId: _session!.sessionId, playerId: client.playerId);
      if (!mounted) return;
      setState(() {
        _session = updated;
        _lastResult = result;
        _isNewPb = resp['isNewPersonalBest'] == true;
        _prevBest = (resp['previousBestScore'] ?? 0) as int;
        _xpAwarded = (resp['xpAwarded'] ?? 0) as int;
        _unlocked = (resp['newlyUnlockedAchievements'] as List<dynamic>? ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _submitting = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  Future<void> _advanceNext() async {
    if (_session == null) return;
    final client = ref.read(clientSessionProvider);
    try {
      final updated = await ref.read(perceptionApiServiceProvider).nextRound(
            sessionId: _session!.sessionId,
            playerId: client.playerId,
          );
      if (mounted) {
        setState(() {
          _session = updated;
          _lastResult = null;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  Future<void> _finishSession() async {
    if (_session == null) return;
    final client = ref.read(clientSessionProvider);
    try {
      final updated = await ref.read(perceptionApiServiceProvider).finishSession(
            sessionId: _session!.sessionId,
            playerId: client.playerId,
          );
      if (mounted) {
        setState(() {
          _session = updated;
          _lastResult = null;
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(perceptionPreferencesProvider);

    return Scaffold(
      backgroundColor: PerceptionConfig.bgCharcoal,
      appBar: PlatformAppBar(
        title: PerceptionConfig.arenaTitle,
        actions: [
          IconButton(
            tooltip: prefs.soundEnabled ? 'Mute' : 'Unmute',
            icon: Icon(
              prefs.soundEnabled ? Icons.volume_up_rounded : Icons.volume_off_rounded,
              color: PerceptionConfig.warmIvory,
            ),
            onPressed: () => ref.read(perceptionPreferencesProvider).toggleSound(),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: PerceptionConfig.accentGold));
    }
    if (_error != null || _session == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error ?? 'Unable to load session',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(color: PerceptionConfig.coral, fontSize: 15)),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: () => context.pop(), child: const Text('Back')),
            ],
          ),
        ),
      );
    }

    final sess = _session!;
    final isCompleted = sess.status == 'completed';

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top HUD Bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: PerceptionConfig.surfaceDark,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: PerceptionConfig.borderSubtle),
                ),
                child: Wrap(
                  spacing: 14,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      sess.totalRounds != null
                          ? 'Round ${sess.currentIndex + 1}/${sess.totalRounds}'
                          : 'Round ${sess.currentIndex + 1} • ${sess.mode.toUpperCase()}',
                      style: GoogleFonts.fredoka(fontSize: 16, color: PerceptionConfig.warmIvory),
                    ),
                    if (sess.mode == 'survival')
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.favorite_rounded, color: PerceptionConfig.coral, size: 18),
                          const SizedBox(width: 6),
                          Text(
                            '${sess.hp}/${sess.maxHp} HP • Lvl ${sess.survivalLevel}',
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w700,
                              color: sess.hp > 35 ? PerceptionConfig.warmIvory : PerceptionConfig.coral,
                            ),
                          ),
                        ],
                      ),
                    Text(
                      'Score: ${sess.totalScore} • Avg ${sess.averageAccuracy.toStringAsFixed(1)}%',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w700,
                        color: PerceptionConfig.accentGold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Active Challenge Stage OR Round Result OR Final Summary
              if (_lastResult != null && !isCompleted)
                ResultBreakdownCard(
                  result: _lastResult!,
                  isNewPersonalBest: _isNewPb,
                  previousBestScore: _prevBest,
                  xpAwarded: _xpAwarded,
                  unlockedAchievements: _unlocked,
                  hasNextRound: true,
                  onNext: _advanceNext,
                  onFinish: (sess.mode == 'unlimited') ? _finishSession : null,
                )
              else if (isCompleted)
                _buildFinalSummary(sess)
              else if (sess.currentRound != null)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: PerceptionConfig.surfaceDark,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: PerceptionConfig.borderSubtle),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildRoundBadge(sess.currentRound!),
                      const SizedBox(height: 14),
                      PerceptionChallengeStage(
                        roundSpec: sess.currentRound!,
                        disabled: _submitting,
                        onSubmit: _handleSubmit,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRoundBadge(Map<String, dynamic> roundSpec) {
    final gid = roundSpec['gameId']?.toString() ?? 'count';
    final diff = roundSpec['difficulty']?.toString() ?? 'medium';
    final meta = PerceptionConfig.getChallengeMeta(gid);
    final color = meta['color'] as Color;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(meta['icon'] as IconData, color: color, size: 20),
            const SizedBox(width: 8),
            Text(
              meta['name'] as String,
              style: GoogleFonts.fredoka(fontSize: 18, color: PerceptionConfig.warmIvory),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: PerceptionConfig.difficultyColor(diff).withOpacity(0.18),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            PerceptionConfig.difficultyLabel(diff),
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: PerceptionConfig.difficultyColor(diff),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFinalSummary(PerceptionSession sess) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: PerceptionConfig.surfaceDark,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: PerceptionConfig.accentGold.withOpacity(0.55), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_lastResult != null) ...[
            ResultBreakdownCard(
              result: _lastResult!,
              isNewPersonalBest: _isNewPb,
              previousBestScore: _prevBest,
              xpAwarded: _xpAwarded,
              unlockedAchievements: _unlocked,
              hasNextRound: false,
            ),
            const SizedBox(height: 18),
          ],
          Text(
            sess.mode == 'survival' && sess.hp <= 0 ? 'SURVIVAL RUN ENDED' : 'CHALLENGE COMPLETE',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.3,
              color: PerceptionConfig.accentGold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${sess.totalScore} PTS',
            textAlign: TextAlign.center,
            style: GoogleFonts.dmSerifDisplay(fontSize: 44, color: PerceptionConfig.warmIvory),
          ),
          Text(
            'Average Accuracy: ${sess.averageAccuracy.toStringAsFixed(1)}% • '
            'Rounds: ${sess.completedRounds} • Total XP: +${sess.totalXp}',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(fontSize: 13, color: PerceptionConfig.mutedIvory),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: PerceptionConfig.accentGold,
                  foregroundColor: PerceptionConfig.bgCharcoal,
                ),
                onPressed: _startNewSession,
                icon: const Icon(Icons.replay_rounded, size: 18),
                label: const Text('Play Again'),
              ),
              if (sess.ghostCode != null)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: PerceptionConfig.sky,
                    side: const BorderSide(color: PerceptionConfig.sky),
                  ),
                  onPressed: () => context.push('/games/perception_arena/modes?tab=ghost&code=${sess.ghostCode}'),
                  icon: const Icon(Icons.compare_arrows_rounded, size: 18),
                  label: const Text('Compare Ghost Result'),
                ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: PerceptionConfig.warmIvory,
                  side: const BorderSide(color: PerceptionConfig.borderSubtle),
                ),
                onPressed: () => context.go('/games/perception_arena/hub'),
                icon: const Icon(Icons.home_outlined, size: 18),
                label: const Text('Arena Hub'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
