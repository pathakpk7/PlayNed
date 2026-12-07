import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/core/session/client_session.dart';
import 'package:hangman_reimagined/platform/models/game_model.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/platform_app_bar.dart';
import 'package:hangman_reimagined/platform/services/platform_api_service.dart';
import 'package:hangman_reimagined/platform/services/update_manager_service.dart';
import '../config/perception_config.dart';
import '../services/perception_websocket_service.dart';
import '../widgets/perception_challenge_stage.dart';

class PerceptionMultiplayerScreen extends ConsumerStatefulWidget {
  final String roomCode;
  final String? localPlayerId;

  const PerceptionMultiplayerScreen({
    super.key,
    required this.roomCode,
    this.localPlayerId,
  });

  @override
  ConsumerState<PerceptionMultiplayerScreen> createState() => _PerceptionMultiplayerScreenState();
}

class _PerceptionMultiplayerScreenState extends ConsumerState<PerceptionMultiplayerScreen> {
  final PerceptionWebSocketService _ws = PerceptionWebSocketService();
  PlatformRoom? _room;
  Timer? _pollTimer;
  bool _loading = true;

  String get _pid => widget.localPlayerId ?? ref.read(clientSessionProvider).playerId;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(updateManagerProvider).setMatchActive(true);
    });
    _connect();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _ws.disconnect();
    try {
      ref.read(updateManagerProvider).setMatchActive(false);
    } catch (_) {}
    super.dispose();
  }

  Future<void> _connect() async {
    final api = ref.read(platformApiServiceProvider);
    try {
      final room = await api.getRoom(widget.roomCode);
      if (mounted) {
        setState(() {
          _room = room;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }

    _ws.connect(
      roomCode: widget.roomCode,
      playerId: _pid,
      onEvent: (event) {
        if (event['room'] != null && mounted) {
          setState(() {
            _room = PlatformRoom.fromJson(Map<String, dynamic>.from(event['room'] as Map));
          });
        }
      },
      onDisconnected: _startPolling,
    );
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) async {
      try {
        final updated = await ref.read(platformApiServiceProvider).getRoom(widget.roomCode);
        if (mounted) setState(() => _room = updated);
      } catch (_) {}
    });
  }

  @override
  Widget build(BuildContext context) {
    final matchState = _room?.matchState;
    final phase = matchState?['phase']?.toString() ?? 'ROUND_ACTIVE';
    final isHost = matchState?['host_player_id'] == _pid;
    final currentRound = matchState?['current_round'] as Map<String, dynamic>?;
    final mySubmitted = matchState?['my_submitted'] == true;
    final submittedIds = List<String>.from(matchState?['submitted_player_ids'] ?? []);
    final playerNames = Map<String, dynamic>.from(matchState?['player_names'] ?? {});
    final leaderboard = (matchState?['leaderboard'] as List<dynamic>? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    return Scaffold(
      backgroundColor: PerceptionConfig.bgCharcoal,
      appBar: PlatformAppBar(title: '${PerceptionConfig.arenaTitle} • ${widget.roomCode}'),
      body: _loading || matchState == null
          ? const Center(child: CircularProgressIndicator(color: PerceptionConfig.accentGold))
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 860),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Live Player Progress Strip
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: PerceptionConfig.surfaceDark,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: PerceptionConfig.borderSubtle),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Round ${(matchState['current_index'] ?? 0) + 1}/${matchState['total_rounds'] ?? 1}',
                                  style: GoogleFonts.fredoka(fontSize: 17, color: PerceptionConfig.warmIvory),
                                ),
                                Text(
                                  matchState['mode']?.toString().toUpperCase() ?? 'MULTIPLAYER',
                                  style: GoogleFonts.inter(
                                      fontSize: 11, fontWeight: FontWeight.w800, color: PerceptionConfig.accentGold),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: leaderboard.map((row) {
                                final pid = row['player_id'].toString();
                                final locked = submittedIds.contains(pid);
                                return Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: PerceptionConfig.surfaceCard,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: locked ? PerceptionConfig.emerald : PerceptionConfig.borderSubtle,
                                    ),
                                  ),
                                  child: Text(
                                    '${row['player_name']}: ${row['total_score']} ${locked ? '✓' : '…'}',
                                    style: GoogleFonts.inter(
                                        fontSize: 12,
                                        color: pid == _pid ? PerceptionConfig.accentGold : PerceptionConfig.warmIvory),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      if (phase == 'ROUND_ACTIVE' && currentRound != null)
                        mySubmitted
                            ? Container(
                                padding: const EdgeInsets.all(28),
                                decoration: BoxDecoration(
                                  color: PerceptionConfig.surfaceDark,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: PerceptionConfig.borderSubtle),
                                ),
                                child: Column(
                                  children: [
                                    const CircularProgressIndicator(color: PerceptionConfig.accentGold),
                                    const SizedBox(height: 14),
                                    Text('Answer Locked!',
                                        style: GoogleFonts.fredoka(fontSize: 20, color: PerceptionConfig.warmIvory)),
                                    Text(
                                      'Waiting for ${playerNames.length - submittedIds.length} player(s)...',
                                      style: GoogleFonts.inter(color: PerceptionConfig.mutedIvory),
                                    ),
                                  ],
                                ),
                              )
                            : Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: PerceptionConfig.surfaceDark,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: PerceptionConfig.borderSubtle),
                                ),
                                child: PerceptionChallengeStage(
                                  roundSpec: currentRound,
                                  onSubmit: (ans, rt) => _ws.submitAnswer(ans, responseTimeMs: rt),
                                ),
                              )
                      else if (phase == 'ROUND_REVEAL')
                        _buildRoundReveal(matchState, isHost)
                      else
                        _buildMatchResults(leaderboard, isHost),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildRoundReveal(Map<String, dynamic> matchState, bool isHost) {
    final reveal = Map<String, dynamic>.from(matchState['current_reveal'] ?? {});
    final results = (reveal['player_results'] as List<dynamic>? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: PerceptionConfig.surfaceDark,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: PerceptionConfig.accentGold.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Round Reveal', style: GoogleFonts.fredoka(fontSize: 22, color: PerceptionConfig.warmIvory)),
          const SizedBox(height: 12),
          ...results.map((r) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: PerceptionConfig.bgCharcoal,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: PerceptionConfig.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(r['player_name']?.toString() ?? '',
                            style: GoogleFonts.fredoka(fontSize: 16, color: PerceptionConfig.warmIvory)),
                        Text('+${r['score']} pts (${r['accuracy']}%)',
                            style: GoogleFonts.fredoka(fontSize: 16, color: PerceptionConfig.accentGold)),
                      ],
                    ),
                    Text(r['explanation']?.toString() ?? '',
                        style: GoogleFonts.inter(fontSize: 12, color: PerceptionConfig.mutedIvory)),
                  ],
                ),
              )),
          const SizedBox(height: 12),
          if (isHost)
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: PerceptionConfig.accentGold,
                foregroundColor: PerceptionConfig.bgCharcoal,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: _ws.nextRound,
              child: Text('NEXT ROUND', style: GoogleFonts.fredoka(fontWeight: FontWeight.w600)),
            )
          else
            Text('Waiting for host to advance...',
                textAlign: TextAlign.center, style: GoogleFonts.inter(color: PerceptionConfig.mutedIvory)),
        ],
      ),
    );
  }

  Widget _buildMatchResults(List<Map<String, dynamic>> leaderboard, bool isHost) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: PerceptionConfig.surfaceDark,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: PerceptionConfig.accentGold, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('FINAL ARENA RANKINGS',
              textAlign: TextAlign.center,
              style: GoogleFonts.dmSerifDisplay(fontSize: 30, color: PerceptionConfig.warmIvory)),
          const SizedBox(height: 16),
          ...leaderboard.map((row) => ListTile(
                leading: Text('#${row['rank']}',
                    style: GoogleFonts.fredoka(fontSize: 20, color: PerceptionConfig.accentGold)),
                title: Text(row['player_name']?.toString() ?? '',
                    style: GoogleFonts.fredoka(fontSize: 17, color: PerceptionConfig.warmIvory)),
                subtitle: Text('Avg Accuracy: ${row['average_accuracy']}%',
                    style: GoogleFonts.inter(fontSize: 12, color: PerceptionConfig.mutedIvory)),
                trailing: Text('${row['total_score']} pts',
                    style: GoogleFonts.fredoka(fontSize: 18, color: PerceptionConfig.accentGold)),
              )),
          const SizedBox(height: 18),
          Wrap(
            spacing: 12,
            alignment: WrapAlignment.center,
            children: [
              if (isHost)
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PerceptionConfig.accentGold,
                    foregroundColor: PerceptionConfig.bgCharcoal,
                  ),
                  onPressed: _ws.startGame,
                  icon: const Icon(Icons.replay_rounded),
                  label: const Text('Rematch'),
                ),
              OutlinedButton(
                onPressed: () => context.go('/games/perception_arena/hub'),
                child: const Text('Back to Perception Arena'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
