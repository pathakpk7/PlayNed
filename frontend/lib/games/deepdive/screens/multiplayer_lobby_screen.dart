import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/core/session/client_session.dart';
import 'package:hangman_reimagined/platform/models/game_model.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/platform_app_bar.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/playned_components.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';
import '../models/deepdive_room.dart';
import '../state/deepdive_controller.dart';

class DeepDiveMultiplayerLobbyScreen extends ConsumerStatefulWidget {
  final String roomCode;

  const DeepDiveMultiplayerLobbyScreen({
    super.key,
    required this.roomCode,
  });

  @override
  ConsumerState<DeepDiveMultiplayerLobbyScreen> createState() =>
      _DeepDiveMultiplayerLobbyScreenState();
}

class _DeepDiveMultiplayerLobbyScreenState
    extends ConsumerState<DeepDiveMultiplayerLobbyScreen> {
  bool _navigatedToMatch = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final session = ref.read(clientSessionProvider);
      ref.read(deepDiveMultiplayerControllerProvider).connectToRoom(
            roomCode: widget.roomCode,
            playerId: session.playerId,
            playerName: session.playerName,
          );
    });
  }

  void _copyRoomCode(String code) {
    Clipboard.setData(ClipboardData(text: code));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Room code $code copied!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(clientSessionProvider);
    final ctrl = ref.watch(deepDiveMultiplayerControllerProvider);
    final room = ctrl.room;

    if (room != null && room.status == 'in_progress' && !_navigatedToMatch) {
      _navigatedToMatch = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.go('/games/deepdive/multiplayer?room=${room.roomCode}&pid=${session.playerId}');
        }
      });
    }

    return Scaffold(
      backgroundColor: PlayNedTokens.background,
      appBar: PlatformAppBar(title: 'DeepDive Lobby • ${widget.roomCode.toUpperCase()}'),
      body: PlayNedBackgroundPattern(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: ctrl.isLoading && room == null
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF0EA5E9)))
                : room == null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(ctrl.errorMessage ?? 'Room not found.', style: const TextStyle(color: PlayNedTokens.terracotta)),
                            const SizedBox(height: 16),
                            PlayNedButton(label: 'Back', onPressed: () => context.go('/games/deepdive/modes')),
                          ],
                        ),
                      )
                    : _buildLobbyContent(room, session.playerId, ctrl),
          ),
        ),
      ),
    );
  }

  Widget _buildLobbyContent(
    PlatformRoom room,
    String localPid,
    DeepDiveMultiplayerController ctrl,
  ) {
    final isHost = room.hostPlayerId == localPid;
    final settings = DeepDiveRoomSettings.fromMap(room.settings);
    final localPlayer = room.players.firstWhere(
      (p) => p.playerId == localPid,
      orElse: () => room.players.first,
    );
    final canStart = isHost && room.players.length >= 2;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(PlayNedTokens.space24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Room Header
          Container(
            padding: const EdgeInsets.all(PlayNedTokens.space24),
            decoration: BoxDecoration(
              color: PlayNedTokens.surface,
              borderRadius: BorderRadius.circular(PlayNedTokens.radiusLg),
              border: Border.all(color: const Color(0xFF0EA5E9).withOpacity(0.4)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      settings.mode == 'party' ? 'MULTIPLAYER PARTY' : 'FRIEND CHALLENGE',
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                        color: const Color(0xFF38BDF8),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Room ${room.roomCode}',
                      style: GoogleFonts.dmSerifDisplay(fontSize: 32, color: PlayNedTokens.textPrimary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${room.players.length}/${room.maxPlayers} players • Need 2–8 players to dive',
                      style: PlayNedTokens.bodyMuted,
                    ),
                  ],
                ),
                PlayNedButton(
                  label: 'Copy Invite Code',
                  icon: Icons.copy,
                  variant: PlayNedButtonVariant.outlined,
                  customAccent: PlayNedTokens.brandGold,
                  onPressed: () => _copyRoomCode(room.roomCode),
                ),
              ],
            ),
          ),

          const SizedBox(height: PlayNedTokens.space20),

          LayoutBuilder(
            builder: (context, constraints) {
              final twoCol = constraints.maxWidth >= 760;
              final playerCard = _buildPlayerListCard(room, localPid);
              final settingsCard = _buildSettingsCard(settings, isHost, ctrl);

              if (twoCol) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: playerCard),
                    const SizedBox(width: PlayNedTokens.space20),
                    Expanded(child: settingsCard),
                  ],
                );
              }
              return Column(
                children: [
                  playerCard,
                  const SizedBox(height: PlayNedTokens.space20),
                  settingsCard,
                ],
              );
            },
          ),

          if (ctrl.errorMessage != null) ...[
            const SizedBox(height: 12),
            Text(ctrl.errorMessage!, style: const TextStyle(color: PlayNedTokens.terracotta)),
          ],

          const SizedBox(height: PlayNedTokens.space24),

          Row(
            children: [
              if (!isHost)
                Expanded(
                  child: PlayNedButton(
                    label: localPlayer.isReady ? 'Ready ✓ (Tap to Unready)' : 'Mark Ready',
                    variant: localPlayer.isReady
                        ? PlayNedButtonVariant.secondary
                        : PlayNedButtonVariant.primary,
                    customAccent: PlayNedTokens.sageGreen,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    onPressed: () => ctrl.toggleReady(!localPlayer.isReady),
                  ),
                ),
              if (isHost)
                Expanded(
                  child: PlayNedButton(
                    label: room.players.length < 2
                        ? 'Waiting for at least 1 more player...'
                        : 'Start DeepDive Match',
                    icon: Icons.play_arrow_rounded,
                    customAccent: const Color(0xFF0EA5E9),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    onPressed: canStart ? ctrl.startMatch : null,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerListCard(PlatformRoom room, String localPid) {
    return PlayNedCard(
      padding: const EdgeInsets.all(PlayNedTokens.space20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Players in Lobby',
            style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w700, color: PlayNedTokens.textPrimary),
          ),
          const SizedBox(height: 14),
          ...room.players.map((p) {
            final isMe = p.playerId == localPid;
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: PlayNedTokens.surfaceElevated,
                borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
                border: Border.all(
                  color: isMe ? const Color(0xFF0EA5E9).withOpacity(0.5) : PlayNedTokens.borderSubtle,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    p.isHost ? Icons.workspace_premium : Icons.person_outline,
                    size: 18,
                    color: p.isHost ? PlayNedTokens.brandGold : PlayNedTokens.textSecondary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${p.displayName}${isMe ? ' (You)' : ''}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: PlayNedTokens.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    p.isHost ? 'HOST' : (p.isReady ? 'READY' : 'WAITING'),
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: p.isHost
                          ? PlayNedTokens.brandGold
                          : (p.isReady ? PlayNedTokens.sageGreen : PlayNedTokens.textMuted),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildSettingsCard(
    DeepDiveRoomSettings settings,
    bool isHost,
    DeepDiveMultiplayerController ctrl,
  ) {
    return PlayNedCard(
      padding: const EdgeInsets.all(PlayNedTokens.space20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Match Rules',
                style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w700, color: PlayNedTokens.textPrimary),
              ),
              Text(
                isHost ? 'Host Editable' : 'Host Controlled',
                style: GoogleFonts.inter(fontSize: 11.5, color: PlayNedTokens.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Questions: ${settings.numQuestions}', style: PlayNedTokens.metadata),
          if (isHost)
            Slider(
              value: settings.numQuestions.toDouble(),
              min: 3,
              max: 12,
              divisions: 9,
              activeColor: const Color(0xFF0EA5E9),
              onChanged: (v) {
                ctrl.updateSettings({
                  ...settings.toMap(),
                  'num_questions': v.round(),
                });
              },
            ),
          const SizedBox(height: 8),
          Text('Timer per Question: ${settings.answerTimer}s', style: PlayNedTokens.metadata),
          if (isHost)
            Slider(
              value: settings.answerTimer.toDouble(),
              min: 15,
              max: 60,
              divisions: 9,
              activeColor: PlayNedTokens.brandGold,
              onChanged: (v) {
                ctrl.updateSettings({
                  ...settings.toMap(),
                  'answer_timer': v.round(),
                });
              },
            ),
          const SizedBox(height: 8),
          Text('Difficulty: ${settings.difficulty.toUpperCase()}', style: PlayNedTokens.metadata),
          if (isHost) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: ['all', 'easy', 'medium', 'hard'].map((d) {
                return ChoiceChip(
                  label: Text(d.toUpperCase()),
                  selected: settings.difficulty == d,
                  selectedColor: const Color(0xFF0EA5E9).withOpacity(0.25),
                  onSelected: (_) {
                    ctrl.updateSettings({
                      ...settings.toMap(),
                      'difficulty': d,
                    });
                  },
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}
