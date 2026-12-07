import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../../../core/session/client_session.dart';
import '../../models/game_model.dart';
import '../../registry/game_registry.dart';
import '../../services/platform_api_service.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';
import '../widgets/game_how_to_play_demo_dialog.dart';
import '../widgets/platform_app_bar.dart';
import '../widgets/playned_components.dart';

class PlatformRoomLobbyPage extends ConsumerStatefulWidget {
  final String roomCode;

  const PlatformRoomLobbyPage({
    super.key,
    required this.roomCode,
  });

  @override
  ConsumerState<PlatformRoomLobbyPage> createState() => _PlatformRoomLobbyPageState();
}

class _PlatformRoomLobbyPageState extends ConsumerState<PlatformRoomLobbyPage> {
  PlatformRoom? _room;
  GameMetadata? _game;
  bool _isLoading = true;
  String? _errorMessage;
  WebSocketChannel? _wsChannel;
  StreamSubscription? _wsSubscription;
  Timer? _fallbackPollTimer;

  @override
  void initState() {
    super.initState();
    _fetchRoomAndConnect();
  }

  @override
  void dispose() {
    _fallbackPollTimer?.cancel();
    _wsSubscription?.cancel();
    _wsChannel?.sink.close();
    super.dispose();
  }

  Future<void> _fetchRoomAndConnect() async {
    final api = ref.read(platformApiServiceProvider);
    final session = ref.read(clientSessionProvider);
    final playerId = session.playerId;
    final playerName = session.playerName;

    try {
      // First try to join or get room
      PlatformRoom room;
      try {
        room = await api.joinRoom(
          roomCode: widget.roomCode,
          playerName: playerName,
          playerId: playerId,
        );
      } catch (_) {
        room = await api.getRoom(widget.roomCode);
      }

      final game = PlayNedGameRegistry.getGame(room.gameId);

      if (mounted) {
        setState(() {
          _room = room;
          _game = game;
          _isLoading = false;
        });
      }

      // Check if match already started
      if (room.status == 'in_progress') {
        _launchGame(room);
        return;
      }

      // Connect WebSocket
      _wsChannel = api.connectWebSocket(widget.roomCode, playerId);
      if (_wsChannel != null) {
        _wsSubscription = _wsChannel!.stream.listen(
          (message) {
            try {
              final data = jsonDecode(message as String) as Map<String, dynamic>;
              _handleWebSocketEvent(data);
            } catch (_) {}
          },
          onError: (err) {
            _startFallbackPolling();
          },
        );
      } else {
        _startFallbackPolling();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = "Unable to connect to room '${widget.roomCode}'.";
          _isLoading = false;
        });
      }
    }
  }

  void _startFallbackPolling() {
    _fallbackPollTimer?.cancel();
    _fallbackPollTimer = Timer.periodic(const Duration(seconds: 2), (_) async {
      try {
        final api = ref.read(platformApiServiceProvider);
        final updated = await api.getRoom(widget.roomCode);
        if (mounted) {
          setState(() => _room = updated);
          if (updated.status == 'in_progress') {
            _fallbackPollTimer?.cancel();
            _launchGame(updated);
          }
        }
      } catch (_) {}
    });
  }

  void _handleWebSocketEvent(Map<String, dynamic> data) {
    final type = data['type'];
    if (data['room'] != null) {
      final updatedRoom = PlatformRoom.fromJson(data['room'] as Map<String, dynamic>);
      if (mounted) {
        setState(() => _room = updatedRoom);
      }

      if (type == 'GAME_STARTED' || updatedRoom.status == 'in_progress') {
        _launchGame(updatedRoom);
      }
    }
  }

  void _launchGame(PlatformRoom room) {
    if (!mounted) return;
    final gameId = room.gameId;
    if (gameId == 'hangman') {
      context.go('/multiplayer/game/${room.roomCode}?pid=${_getLocalPlayerId()}&name=${Uri.encodeComponent(_getLocalPlayerName())}');
    } else if (gameId == 'dots_and_boxes') {
      context.go('/games/dots_and_boxes/play?room=${room.roomCode}&pid=${_getLocalPlayerId()}');
    } else if (gameId == 'quoridor') {
      context.go('/games/quoridor/play?room=${room.roomCode}&pid=${_getLocalPlayerId()}');
    } else if (gameId == 'pentago') {
      context.go('/games/pentago/play?room=${room.roomCode}&pid=${_getLocalPlayerId()}');
    } else if (gameId == 'shut_the_box') {
      context.go('/games/shut_the_box/play?room=${room.roomCode}&pid=${_getLocalPlayerId()}');
    } else if (gameId == 'cricket') {
      context.go('/games/cricket/play?room=${room.roomCode}&pid=${_getLocalPlayerId()}');
    } else if (gameId == 'ultimate_tic_tac_toe') {
      context.go('/games/ultimate_tic_tac_toe/play?room=${room.roomCode}&pid=${_getLocalPlayerId()}');
    } else if (gameId == 'reversi') {
      context.go('/games/reversi/play?mode=online&room=${room.roomCode}&pid=${_getLocalPlayerId()}');
    } else if (gameId == 'bingo') {
      context.go('/games/bingo/play?mode=online&room=${room.roomCode}&pid=${_getLocalPlayerId()}');
    } else if (gameId == 'raja_mantri_chor_sipahi' || gameId == 'raja_mantri') {
      context.go('/games/raja_mantri_chor_sipahi/play?mode=online&room=${room.roomCode}&pid=${_getLocalPlayerId()}');
    } else if (gameId == 'bluff' || gameId == 'bluff_cheat') {
      context.go('/games/bluff/play?mode=online&room=${room.roomCode}&pid=${_getLocalPlayerId()}');
    } else if (gameId == 'spyfall') {
      context.go('/games/spyfall/play?mode=online&room=${room.roomCode}&pid=${_getLocalPlayerId()}');
    } else if (gameId == 'mafia' || gameId == 'werewolf') {
      context.go('/games/mafia/play?mode=online&room=${room.roomCode}&pid=${_getLocalPlayerId()}');
    } else if (gameId == 'higher_or_lower' || gameId == 'higher_lower') {
      context.go('/games/higher_or_lower/play?mode=online&room=${room.roomCode}&pid=${_getLocalPlayerId()}');
    } else if (gameId == 'deepdive') {
      context.go('/games/deepdive/multiplayer?room=${room.roomCode}&pid=${_getLocalPlayerId()}');
    } else if (gameId == 'perception_arena') {
      context.go('/games/perception_arena/multiplayer?room=${room.roomCode}&pid=${_getLocalPlayerId()}');
    }
  }

  String _getLocalPlayerId() {
    return ref.read(clientSessionProvider).playerId;
  }

  String _getLocalPlayerName() {
    return ref.read(clientSessionProvider).playerName;
  }

  void _toggleReady() async {
    if (_room == null) return;
    final pid = _getLocalPlayerId();
    final localPlayer = _room!.players.firstWhere((p) => p.playerId == pid, orElse: () => _room!.players.first);
    final targetReady = !localPlayer.isReady;

    try {
      final api = ref.read(platformApiServiceProvider);
      await api.setPlayerReady(roomCode: _room!.roomCode, playerId: pid, isReady: targetReady);
    } catch (_) {}
  }

  void _startMatch() async {
    if (_room == null) return;
    final pid = _getLocalPlayerId();
    try {
      final api = ref.read(platformApiServiceProvider);
      await api.startMatch(roomCode: _room!.roomCode, playerId: pid);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Cannot start match: $e")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: PlayNedTokens.background,
        appBar: PlatformAppBar(title: "ROOM ${widget.roomCode}"),
        body: const PlayNedBackgroundPattern(
          child: Center(child: CircularProgressIndicator(color: PlayNedTokens.brandGold)),
        ),
      );
    }

    if (_errorMessage != null || _room == null) {
      return Scaffold(
        backgroundColor: PlayNedTokens.background,
        appBar: const PlatformAppBar(title: "ROOM ERROR"),
        body: PlayNedBackgroundPattern(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: PlayNedCard(
                padding: const EdgeInsets.all(28),
                borderColor: PlayNedTokens.terracotta,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline_rounded, size: 42, color: PlayNedTokens.terracotta),
                    const SizedBox(height: 12),
                    Text(
                      _errorMessage ?? "Room not found",
                      style: GoogleFonts.fredoka(
                        color: PlayNedTokens.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 20),
                    PlayNedButton(
                      label: "RETURN HOME",
                      icon: Icons.home_rounded,
                      onPressed: () => context.go('/'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final room = _room!;
    final game = _game ?? PlayNedGameRegistry.allGames.first;
    final accent = game.accentColor;
    final localPid = _getLocalPlayerId();
    final isHost = room.hostPlayerId == localPid;
    final localPlayer = room.players.firstWhere((p) => p.playerId == localPid, orElse: () => room.players.first);

    return Scaffold(
      backgroundColor: PlayNedTokens.background,
      appBar: PlatformAppBar(title: "ROOM ${room.roomCode}"),
      body: PlayNedBackgroundPattern(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Room Code Card (Clay + Skeuomorphic Bezel)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: PlayNedTokens.clayDecoration(
                      color: PlayNedTokens.surface,
                      accentRim: PlayNedTokens.brandGold,
                      radius: PlayNedTokens.radiusXl,
                      depth: 6,
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          decoration: PlayNedTokens.neuDecoration(
                            recessed: true,
                            radius: PlayNedTokens.radiusPill,
                            accentBorder: PlayNedTokens.brandGold.withOpacity(0.5),
                          ),
                          child: Text(
                            "ROOM CODE",
                            style: GoogleFonts.fredoka(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.6,
                              color: PlayNedTokens.brandGold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              room.roomCode,
                              style: GoogleFonts.fredoka(
                                fontSize: 42,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 6.0,
                                color: PlayNedTokens.brandGold,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              decoration: PlayNedTokens.neuDecoration(
                                color: PlayNedTokens.surfaceElevated,
                                radius: 12,
                                accentBorder: PlayNedTokens.borderBright,
                              ),
                              child: IconButton(
                                icon: const Icon(Icons.copy_rounded, size: 20, color: PlayNedTokens.textPrimary),
                                tooltip: "Copy Room Code",
                                onPressed: () {
                                  Clipboard.setData(ClipboardData(text: room.roomCode));
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text("Room Code ${room.roomCode} copied!")),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: accent.withOpacity(0.14),
                            borderRadius: BorderRadius.circular(PlayNedTokens.radiusPill),
                            border: Border.all(color: accent.withOpacity(0.45), width: 1.4),
                          ),
                          child: Text(
                            "Selected Game: ${game.name}",
                            style: GoogleFonts.nunito(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: PlayNedTokens.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                      .animate()
                      .fadeIn(duration: 260.ms)
                      .scale(begin: const Offset(0.96, 0.96), end: const Offset(1, 1), duration: 260.ms, curve: Curves.easeOutBack),

                  const SizedBox(height: 22),

                  // Player List Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: accent.withOpacity(0.16),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: accent.withOpacity(0.45), width: 1.5),
                            ),
                            child: Icon(Icons.groups_rounded, size: 16, color: accent),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            "PLAYERS (${room.players.length} / ${room.maxPlayers})",
                            style: GoogleFonts.fredoka(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              color: PlayNedTokens.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      if (room.players.length < game.minPlayers)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: PlayNedTokens.brandGold.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(PlayNedTokens.radiusPill),
                            border: Border.all(color: PlayNedTokens.brandGold.withOpacity(0.5), width: 1.4),
                          ),
                          child: Text(
                            "Waiting for at least ${game.minPlayers} players...",
                            style: GoogleFonts.nunito(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: PlayNedTokens.brandGold,
                            ),
                          ),
                        ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Player Cards
                  ...room.players.map((p) {
                    final isMe = p.playerId == localPid;
                    final cardColor = isMe ? PlayNedTokens.brandGold : PlayNedTokens.borderBright;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: PlayNedTokens.surface,
                        borderRadius: BorderRadius.circular(PlayNedTokens.radiusMd),
                        border: Border.all(
                          color: isMe ? PlayNedTokens.brandGold.withOpacity(0.8) : cardColor,
                          width: 2,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: PlayNedTokens.cartoonOutline,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: p.isHost ? PlayNedTokens.brandGold : PlayNedTokens.surfaceElevated,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: p.isHost ? PlayNedTokens.cartoonOutline : accent.withOpacity(0.6),
                                    width: 2,
                                  ),
                                ),
                                child: Text(
                                  p.displayName.isNotEmpty ? p.displayName[0].toUpperCase() : 'P',
                                  style: GoogleFonts.fredoka(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: p.isHost ? PlayNedTokens.textInverse : PlayNedTokens.textPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        p.displayName,
                                        style: GoogleFonts.nunito(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w800,
                                          color: PlayNedTokens.textPrimary,
                                        ),
                                      ),
                                      if (isMe)
                                        Text(
                                          " (YOU)",
                                          style: GoogleFonts.fredoka(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: PlayNedTokens.brandGold,
                                          ),
                                        ),
                                    ],
                                  ),
                                  if (p.team != null)
                                    Text(
                                      p.team!,
                                      style: GoogleFonts.nunito(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: PlayNedTokens.textSecondary,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              if (p.isHost)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: PlayNedTokens.brandGold.withOpacity(0.18),
                                    borderRadius: BorderRadius.circular(PlayNedTokens.radiusPill),
                                    border: Border.all(color: PlayNedTokens.brandGold.withOpacity(0.6), width: 1.5),
                                  ),
                                  child: Text(
                                    "HOST",
                                    style: GoogleFonts.fredoka(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.8,
                                      color: PlayNedTokens.brandGold,
                                    ),
                                  ),
                                )
                              else
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: p.isReady
                                        ? PlayNedTokens.sageGreen.withOpacity(0.18)
                                        : PlayNedTokens.surfaceElevated,
                                    borderRadius: BorderRadius.circular(PlayNedTokens.radiusPill),
                                    border: Border.all(
                                      color: p.isReady
                                          ? PlayNedTokens.sageGreen.withOpacity(0.6)
                                          : PlayNedTokens.borderBright,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Text(
                                    p.isReady ? "READY" : "WAITING",
                                    style: GoogleFonts.fredoka(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.8,
                                      color: p.isReady ? PlayNedTokens.sageGreen : PlayNedTokens.textSecondary,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),

                  const SizedBox(height: 24),

                  // Actions: Host Start vs Guest Ready
                  if (isHost)
                    PlayNedButton(
                      width: double.infinity,
                      label: "START GAME",
                      icon: Icons.play_arrow_rounded,
                      variant: PlayNedButtonVariant.primary,
                      customAccent: PlayNedTokens.brandGold,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      onPressed: room.players.length >= game.minPlayers ? _startMatch : null,
                    )
                  else
                    PlayNedButton(
                      width: double.infinity,
                      label: localPlayer.isReady ? "SET NOT READY" : "I'M READY",
                      icon: localPlayer.isReady ? Icons.close_rounded : Icons.check_circle_rounded,
                      variant: localPlayer.isReady ? PlayNedButtonVariant.secondary : PlayNedButtonVariant.primary,
                      customAccent: localPlayer.isReady ? PlayNedTokens.borderBright : PlayNedTokens.sageGreen,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      onPressed: _toggleReady,
                    ),

                  const SizedBox(height: 16),

                  Center(
                    child: PlayNedButton(
                      label: "Watch ${game.name} Demo & Rules",
                      icon: Icons.ondemand_video_rounded,
                      variant: PlayNedButtonVariant.ghost,
                      customAccent: const Color(0xFF38BDF8),
                      onPressed: () => GameHowToPlayDemoDialog.show(context, game.id),
                    ),
                  ),

                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
