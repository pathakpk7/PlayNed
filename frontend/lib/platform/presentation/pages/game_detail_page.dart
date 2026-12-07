import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/session/client_session.dart';
import '../../models/game_model.dart';
import '../../registry/game_registry.dart';
import '../../services/platform_api_service.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';
import '../widgets/game_card_visuals.dart';
import '../widgets/game_how_to_play_demo_dialog.dart';
import '../widgets/platform_app_bar.dart';
import '../widgets/playned_components.dart';

class GameDetailPage extends ConsumerStatefulWidget {
  final String gameId;

  const GameDetailPage({
    super.key,
    required this.gameId,
  });

  @override
  ConsumerState<GameDetailPage> createState() => _GameDetailPageState();
}

class _GameDetailPageState extends ConsumerState<GameDetailPage> {
  GameMetadata? _game;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _game = PlayNedGameRegistry.getGame(widget.gameId);
  }

  void _startLocalPlay() {
    if (_game == null) return;
    if (_game!.id == 'hangman') {
      _showHangmanModeSelector();
    } else if (_game!.id == 'dots_and_boxes') {
      context.push('/games/dots_and_boxes/play?mode=local');
    } else if (_game!.id == 'quoridor') {
      context.push('/games/quoridor/play?mode=local');
    } else if (_game!.id == 'pentago') {
      context.push('/games/pentago/play?mode=local');
    } else if (_game!.id == 'shut_the_box') {
      context.push('/games/shut_the_box/play?mode=local');
    } else if (_game!.id == 'cricket') {
      _showCricketModeSelector();
    } else if (_game!.id == 'reversi') {
      context.push('/games/reversi/hub');
    } else if (_game!.id == 'ultimate_tic_tac_toe' || _game!.id == 'ultimate-tic-tac-toe') {
      _showUltimateTicTacToeModeSelector();
    } else if (_game!.id == 'bingo') {
      _showBingoModeSelector();
    } else if (_game!.id == 'raja_mantri_chor_sipahi' || _game!.id == 'raja_mantri') {
      _showRajaMantriModeSelector();
    } else if (_game!.id == 'bluff' || _game!.id == 'bluff_cheat') {
      _showBluffModeSelector();
    } else if (_game!.id == 'spyfall') {
      _showSpyfallModeSelector();
    } else if (_game!.id == 'mafia' || _game!.id == 'werewolf') {
      _showMafiaModeSelector();
    } else if (_game!.id == 'higher_or_lower' || _game!.id == 'higher_lower') {
      _showHigherOrLowerModeSelector();
    } else if (_game!.id == 'deepdive') {
      context.push('/games/deepdive/hub');
    } else if (_game!.id == 'perception_arena') {
      context.push('/games/perception_arena/hub');
    }
  }

  void _showCricketModeSelector() {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: PlayNedTokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PlayNedTokens.radiusLg),
          side: const BorderSide(color: PlayNedTokens.brandGold, width: 1.5),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: Padding(
            padding: const EdgeInsets.all(PlayNedTokens.space24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.sports_cricket, color: PlayNedTokens.brandGold, size: 22),
                        const SizedBox(width: 10),
                        Text("SELECT CRICKET MODE", style: PlayNedTokens.gameTitle),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 18, color: PlayNedTokens.textSecondary),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: PlayNedTokens.space16),
                _buildModeTile(
                  ctx: ctx,
                  icon: Icons.gavel,
                  title: "IPL Mini Auction (NEW & FEATURED)",
                  subtitle: "10-Franchise War Room, ₹120 Cr Purse, Marquee Icons & Live Bidding Wars",
                  onTap: () {
                    Navigator.pop(ctx);
                    context.push('/games/cricket/auction');
                  },
                ),
                const SizedBox(height: PlayNedTokens.space10),
                _buildModeTile(
                  ctx: ctx,
                  icon: Icons.sports_cricket,
                  title: "Super Over Duel",
                  subtitle: "Tactical 6-ball innings with custom batter & bowler matchups",
                  onTap: () {
                    Navigator.pop(ctx);
                    context.push('/games/cricket/super-over?mode=local');
                  },
                ),
                const SizedBox(height: PlayNedTokens.space10),
                _buildModeTile(
                  ctx: ctx,
                  icon: Icons.analytics_outlined,
                  title: "Stat Clash",
                  subtitle: "Draft a 5-player squad to reach statistical milestones without busting",
                  onTap: () {
                    Navigator.pop(ctx);
                    context.push('/games/cricket/stat-clash');
                  },
                ),
                const SizedBox(height: PlayNedTokens.space10),
                _buildModeTile(
                  ctx: ctx,
                  icon: Icons.hub_outlined,
                  title: "Cricket Hub Arena",
                  subtitle: "Browse all cricket game modes, rules, and live leaderboards",
                  onTap: () {
                    Navigator.pop(ctx);
                    context.push('/games/cricket/hub');
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showUltimateTicTacToeModeSelector() {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: PlayNedTokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PlayNedTokens.radiusLg),
          side: const BorderSide(color: PlayNedTokens.border, width: 1.5),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.all(PlayNedTokens.space24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("SELECT MATCH MODE", style: PlayNedTokens.gameTitle),
                    IconButton(
                      icon: const Icon(Icons.close, size: 18, color: PlayNedTokens.textSecondary),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: PlayNedTokens.space16),
                _buildModeTile(
                  ctx: ctx,
                  icon: Icons.smart_toy_outlined,
                  title: "Solo vs AI (Classic Rules)",
                  subtitle: "Sharpen routing strategy against an AI bot. Moves route to target blocks.",
                  onTap: () {
                    Navigator.pop(ctx);
                    context.push('/games/ultimate_tic_tac_toe/play?mode=ai&rule_mode=classic');
                  },
                ),
                const SizedBox(height: PlayNedTokens.space10),
                _buildModeTile(
                  ctx: ctx,
                  icon: Icons.lock_open_rounded,
                  title: "Solo vs AI (Free Play Mode)",
                  subtitle: "Play freely in ANY open block on every turn without restrictions!",
                  onTap: () {
                    Navigator.pop(ctx);
                    context.push('/games/ultimate_tic_tac_toe/play?mode=ai&rule_mode=free');
                  },
                ),
                const SizedBox(height: PlayNedTokens.space10),
                _buildModeTile(
                  ctx: ctx,
                  icon: Icons.people_outline,
                  title: "Pass & Play - Classic Rules",
                  subtitle: "Turn-based local match using official routing rules",
                  onTap: () {
                    Navigator.pop(ctx);
                    context.push('/games/ultimate_tic_tac_toe/play?mode=local&rule_mode=classic');
                  },
                ),
                const SizedBox(height: PlayNedTokens.space10),
                _buildModeTile(
                  ctx: ctx,
                  icon: Icons.sports_esports_outlined,
                  title: "Pass & Play - Free Choice (Play Anywhere)",
                  subtitle: "No block restrictions! Both players can choose any block on every turn.",
                  onTap: () {
                    Navigator.pop(ctx);
                    context.push('/games/ultimate_tic_tac_toe/play?mode=local&rule_mode=free');
                  },
                ),
                const SizedBox(height: PlayNedTokens.space14),
                Center(
                  child: TextButton.icon(
                    icon: const Icon(Icons.play_circle_outline, color: Color(0xFF38BDF8), size: 18),
                    label: Text(
                      "Watch How to Play Demo",
                      style: GoogleFonts.inter(color: const Color(0xFF38BDF8), fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    onPressed: () {
                      Navigator.pop(ctx);
                      GameHowToPlayDemoDialog.show(context, 'ultimate_tic_tac_toe');
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showBingoModeSelector() {
    String selectedPattern = 'classic';
    String selectedDifficulty = 'medium';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return Dialog(
            backgroundColor: PlayNedTokens.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(PlayNedTokens.radiusLg),
              side: const BorderSide(color: PlayNedTokens.brandGold, width: 1.5),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: Padding(
                padding: const EdgeInsets.all(PlayNedTokens.space24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.grid_on, color: PlayNedTokens.brandGold, size: 22),
                            const SizedBox(width: 10),
                            Text("SELECT BINGO MODE", style: PlayNedTokens.gameTitle),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 18, color: PlayNedTokens.textSecondary),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: PlayNedTokens.space12),

                    // Win Pattern Selector
                    Text(
                      "WINNING PATTERN",
                      style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w700, color: PlayNedTokens.textSecondary, letterSpacing: 0.8),
                    ),
                    const SizedBox(height: 6),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildPatternChoiceChip(
                            label: "5 in a Row",
                            value: "classic",
                            selected: selectedPattern == "classic",
                            onSelected: (v) => setDialogState(() => selectedPattern = "classic"),
                          ),
                          const SizedBox(width: 6),
                          _buildPatternChoiceChip(
                            label: "Four Corners",
                            value: "fourCorners",
                            selected: selectedPattern == "fourCorners",
                            onSelected: (v) => setDialogState(() => selectedPattern = "fourCorners"),
                          ),
                          const SizedBox(width: 6),
                          _buildPatternChoiceChip(
                            label: "X Pattern",
                            value: "xPattern",
                            selected: selectedPattern == "xPattern",
                            onSelected: (v) => setDialogState(() => selectedPattern = "xPattern"),
                          ),
                          const SizedBox(width: 6),
                          _buildPatternChoiceChip(
                            label: "Blackout",
                            value: "blackout",
                            selected: selectedPattern == "blackout",
                            onSelected: (v) => setDialogState(() => selectedPattern = "blackout"),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: PlayNedTokens.space16),

                    // Mode 1: 1 vs Computer with Difficulty
                    Container(
                      padding: const EdgeInsets.all(PlayNedTokens.space12),
                      decoration: BoxDecoration(
                        color: PlayNedTokens.surfaceElevated,
                        borderRadius: BorderRadius.circular(PlayNedTokens.radiusMd),
                        border: Border.all(color: PlayNedTokens.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.smart_toy_outlined, color: PlayNedTokens.brandGold, size: 20),
                                  const SizedBox(width: 8),
                                  Text("1 vs Computer", style: PlayNedTokens.buttonLabel.copyWith(color: PlayNedTokens.textPrimary)),
                                ],
                              ),
                              Row(
                                children: ["easy", "medium", "hard"].map((diff) {
                                  final isSel = selectedDifficulty == diff;
                                  return Padding(
                                    padding: const EdgeInsets.only(left: 4.0),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(4),
                                      onTap: () => setDialogState(() => selectedDifficulty = diff),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: isSel ? PlayNedTokens.brandGold : PlayNedTokens.surface,
                                          borderRadius: BorderRadius.circular(4),
                                          border: Border.all(color: isSel ? PlayNedTokens.brandGold : PlayNedTokens.borderSubtle),
                                        ),
                                        child: Text(
                                          diff.toUpperCase(),
                                          style: GoogleFonts.spaceMono(
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                            color: isSel ? PlayNedTokens.textInverse : PlayNedTokens.textMuted,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text("Fill your 1–25 grid and take turns calling against CPU Bot.", style: PlayNedTokens.bodyMuted.copyWith(fontSize: 11)),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: PlayNedTokens.brandGold,
                                foregroundColor: PlayNedTokens.textInverse,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm)),
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                elevation: 0,
                              ),
                              onPressed: () {
                                Navigator.pop(ctx);
                                context.push('/games/bingo/play?mode=ai&pattern=$selectedPattern&difficulty=$selectedDifficulty');
                              },
                              child: Text("PLAY VS CPU", style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w800)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: PlayNedTokens.space12),

                    // Mode 2: 1 vs 1 Local (Pass & Play)
                    _buildModeTile(
                      ctx: ctx,
                      icon: Icons.people_outline,
                      title: "1 vs 1 — Local (Pass & Play)",
                      subtitle: "Both players fill 1–25 grids, take turns calling, and cross off 5 in a row",
                      onTap: () {
                        Navigator.pop(ctx);
                        context.push('/games/bingo/play?mode=local&pattern=$selectedPattern');
                      },
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPatternChoiceChip({
    required String label,
    required String value,
    required bool selected,
    required ValueChanged<bool> onSelected,
  }) {
    return ChoiceChip(
      label: Text(label),
      labelStyle: GoogleFonts.inter(
        fontSize: 11,
        fontWeight: selected ? FontWeight.bold : FontWeight.w500,
        color: selected ? PlayNedTokens.textInverse : PlayNedTokens.textSecondary,
      ),
      selected: selected,
      selectedColor: PlayNedTokens.brandGold,
      backgroundColor: PlayNedTokens.surfaceElevated,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(PlayNedTokens.radiusPill),
        side: BorderSide(color: selected ? PlayNedTokens.brandGold : PlayNedTokens.borderSubtle),
      ),
      onSelected: onSelected,
    );
  }

  void _showRajaMantriModeSelector() {
    int selectedRounds = 5;
    final p1Ctrl = TextEditingController(text: 'Player 1');
    final p2Ctrl = TextEditingController(text: 'Player 2');
    final p3Ctrl = TextEditingController(text: 'Player 3');
    final p4Ctrl = TextEditingController(text: 'Player 4');

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return Dialog(
            backgroundColor: PlayNedTokens.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(PlayNedTokens.radiusLg),
              side: const BorderSide(color: Color(0xFFD97706), width: 1.5),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Padding(
                padding: const EdgeInsets.all(PlayNedTokens.space24),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.military_tech, color: Color(0xFFD97706), size: 22),
                              const SizedBox(width: 10),
                              Text("SETUP 4P LOCAL MATCH", style: PlayNedTokens.gameTitle),
                            ],
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 18, color: PlayNedTokens.textSecondary),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                      const SizedBox(height: PlayNedTokens.space12),

                      Text(
                        "MATCH LENGTH",
                        style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w700, color: PlayNedTokens.textSecondary, letterSpacing: 0.8),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [1, 5, 10].map((r) {
                          final isSel = selectedRounds == r;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8.0),
                            child: ChoiceChip(
                              label: Text('$r ${r == 1 ? "Round" : "Rounds"}'),
                              selected: isSel,
                              selectedColor: const Color(0xFFD97706),
                              backgroundColor: PlayNedTokens.surfaceElevated,
                              labelStyle: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: isSel ? PlayNedTokens.textInverse : PlayNedTokens.textPrimary,
                              ),
                              onSelected: (_) => setDialogState(() => selectedRounds = r),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),

                      Text(
                        "ENTER 4 PLAYER NAMES",
                        style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w700, color: PlayNedTokens.textSecondary, letterSpacing: 0.8),
                      ),
                      const SizedBox(height: 8),
                      ...[
                        {'ctrl': p1Ctrl, 'hint': 'Player 1'},
                        {'ctrl': p2Ctrl, 'hint': 'Player 2'},
                        {'ctrl': p3Ctrl, 'hint': 'Player 3'},
                        {'ctrl': p4Ctrl, 'hint': 'Player 4'},
                      ].map((item) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: TextField(
                            controller: item['ctrl'] as TextEditingController,
                            style: GoogleFonts.inter(fontSize: 12, color: PlayNedTokens.textPrimary),
                            decoration: InputDecoration(
                              isDense: true,
                              filled: true,
                              fillColor: PlayNedTokens.surfaceElevated,
                              hintText: item['hint'] as String,
                              hintStyle: GoogleFonts.inter(color: PlayNedTokens.textMuted, fontSize: 12),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
                                borderSide: const BorderSide(color: PlayNedTokens.border),
                              ),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: 16),

                      SizedBox(
                        width: double.infinity,
                        height: 44,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFD97706),
                            foregroundColor: PlayNedTokens.textInverse,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm)),
                          ),
                          onPressed: () {
                            Navigator.pop(ctx);
                            final p1 = p1Ctrl.text.trim().isEmpty ? 'Player 1' : p1Ctrl.text.trim();
                            final p2 = p2Ctrl.text.trim().isEmpty ? 'Player 2' : p2Ctrl.text.trim();
                            final p3 = p3Ctrl.text.trim().isEmpty ? 'Player 3' : p3Ctrl.text.trim();
                            final p4 = p4Ctrl.text.trim().isEmpty ? 'Player 4' : p4Ctrl.text.trim();
                            context.push(
                              '/games/raja_mantri_chor_sipahi/play?mode=local&rounds=$selectedRounds&p1=${Uri.encodeComponent(p1)}&p2=${Uri.encodeComponent(p2)}&p3=${Uri.encodeComponent(p3)}&p4=${Uri.encodeComponent(p4)}',
                            );
                          },
                          child: Text(
                            "START 4P LOCAL MATCH",
                            style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showBluffModeSelector() {
    int selectedPlayerCount = 3;
    final controllers = List.generate(
      6,
      (i) => TextEditingController(text: 'Player ${i + 1}'),
    );

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return Dialog(
            backgroundColor: PlayNedTokens.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(PlayNedTokens.radiusLg),
              side: const BorderSide(color: Color(0xFF8B5CF6), width: 1.5),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Padding(
                padding: const EdgeInsets.all(PlayNedTokens.space24),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.style, color: Color(0xFF8B5CF6), size: 22),
                              const SizedBox(width: 10),
                              Text("SETUP LOCAL BLUFF MATCH", style: PlayNedTokens.gameTitle),
                            ],
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 18, color: PlayNedTokens.textSecondary),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                      const SizedBox(height: PlayNedTokens.space12),

                      Text(
                        "NUMBER OF PLAYERS (3–6)",
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: PlayNedTokens.textSecondary,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [3, 4, 5, 6].map((count) {
                          final isSelected = selectedPlayerCount == count;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text('$count Players'),
                              labelStyle: GoogleFonts.spaceMono(
                                fontSize: 11,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                                color: isSelected ? Colors.white : PlayNedTokens.textSecondary,
                              ),
                              selected: isSelected,
                              selectedColor: const Color(0xFF8B5CF6),
                              backgroundColor: PlayNedTokens.surfaceElevated,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(PlayNedTokens.radiusPill),
                                side: BorderSide(
                                  color: isSelected ? const Color(0xFF8B5CF6) : PlayNedTokens.borderSubtle,
                                ),
                              ),
                              onSelected: (_) {
                                setDialogState(() => selectedPlayerCount = count);
                              },
                            ),
                          );
                        }).toList(),
                      ),

                      const SizedBox(height: PlayNedTokens.space16),

                      Text(
                        "PLAYER NAMES",
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: PlayNedTokens.textSecondary,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 8),

                      for (int i = 0; i < selectedPlayerCount; i++) ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: TextField(
                            controller: controllers[i],
                            style: GoogleFonts.inter(fontSize: 12, color: PlayNedTokens.textPrimary),
                            decoration: InputDecoration(
                              labelText: "Player ${i + 1} Name",
                              labelStyle: GoogleFonts.inter(fontSize: 11, color: PlayNedTokens.textSecondary),
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              filled: true,
                              fillColor: PlayNedTokens.surfaceElevated,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
                                borderSide: const BorderSide(color: PlayNedTokens.borderSubtle),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
                                borderSide: const BorderSide(color: Color(0xFF8B5CF6)),
                              ),
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: PlayNedTokens.space16),

                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF8B5CF6),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(PlayNedTokens.radiusMd),
                            ),
                          ),
                          onPressed: () {
                            Navigator.pop(ctx);
                            final qParams = <String, String>{
                              'mode': 'local',
                              'players': selectedPlayerCount.toString(),
                            };
                            for (int i = 0; i < selectedPlayerCount; i++) {
                              final name = controllers[i].text.trim().isEmpty
                                  ? 'Player ${i + 1}'
                                  : controllers[i].text.trim();
                              qParams['p${i + 1}'] = name;
                            }
                            final uri = Uri(
                              path: '/games/bluff/play',
                              queryParameters: qParams,
                            );
                            context.push(uri.toString());
                          },
                          child: Text(
                            "START $selectedPlayerCount-PLAYER MATCH",
                            style: GoogleFonts.spaceMono(fontSize: 12, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showSpyfallModeSelector() {
    int selectedPlayerCount = 4;
    int selectedDuration = 8;
    int selectedRounds = 3;
    final controllers = List.generate(
      8,
      (i) => TextEditingController(text: 'Agent ${i + 1}'),
    );

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          return Dialog(
            backgroundColor: PlayNedTokens.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(PlayNedTokens.radiusLg),
              side: const BorderSide(color: PlayNedTokens.accentSpyfall, width: 1.5),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540, maxHeight: 680),
              child: Padding(
                padding: const EdgeInsets.all(PlayNedTokens.space24),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.fingerprint, color: PlayNedTokens.accentSpyfall, size: 24),
                              const SizedBox(width: PlayNedTokens.space10),
                              Text("SETUP LOCAL SPYFALL MISSION", style: PlayNedTokens.gameTitle.copyWith(fontSize: 16)),
                            ],
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, color: PlayNedTokens.textSecondary, size: 20),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                      const SizedBox(height: PlayNedTokens.space6),
                      Text(
                        "Pass-and-play social deduction for 3 to 8 agents on one device.",
                        style: PlayNedTokens.gameTagline,
                      ),
                      const SizedBox(height: PlayNedTokens.space16),

                      // Player Count Selection
                      Text("NUMBER OF AGENTS (3–8)", style: PlayNedTokens.sectionHeader.copyWith(fontSize: 12)),
                      const SizedBox(height: PlayNedTokens.space8),
                      Row(
                        children: [3, 4, 5, 6, 7, 8].map((count) {
                          final isSelected = selectedPlayerCount == count;
                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 2),
                              child: InkWell(
                                onTap: () => setModalState(() => selectedPlayerCount = count),
                                borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                  decoration: BoxDecoration(
                                    color: isSelected ? PlayNedTokens.accentSpyfall : PlayNedTokens.surfaceElevated,
                                    borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
                                    border: Border.all(
                                      color: isSelected ? PlayNedTokens.accentSpyfall : PlayNedTokens.border,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    "$count",
                                    style: GoogleFonts.spaceMono(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                      color: isSelected ? Colors.white : PlayNedTokens.textPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: PlayNedTokens.space16),

                      // Discussion Timer Duration
                      Text("ROUND DURATION", style: PlayNedTokens.sectionHeader.copyWith(fontSize: 12)),
                      const SizedBox(height: PlayNedTokens.space8),
                      Row(
                        children: [5, 8, 10].map((mins) {
                          final isSelected = selectedDuration == mins;
                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 3),
                              child: InkWell(
                                onTap: () => setModalState(() => selectedDuration = mins),
                                borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                  decoration: BoxDecoration(
                                    color: isSelected ? PlayNedTokens.accentSpyfall.withOpacity(0.2) : PlayNedTokens.surfaceElevated,
                                    borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
                                    border: Border.all(
                                      color: isSelected ? PlayNedTokens.accentSpyfall : PlayNedTokens.border,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    "$mins MINS",
                                    style: GoogleFonts.spaceMono(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 11,
                                      color: isSelected ? PlayNedTokens.accentSpyfall : PlayNedTokens.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: PlayNedTokens.space16),

                      // Total Rounds
                      Text("TOTAL ROUNDS", style: PlayNedTokens.sectionHeader.copyWith(fontSize: 12)),
                      const SizedBox(height: PlayNedTokens.space8),
                      Row(
                        children: [1, 3, 5].map((rounds) {
                          final isSelected = selectedRounds == rounds;
                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 3),
                              child: InkWell(
                                onTap: () => setModalState(() => selectedRounds = rounds),
                                borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                  decoration: BoxDecoration(
                                    color: isSelected ? PlayNedTokens.accentSpyfall.withOpacity(0.2) : PlayNedTokens.surfaceElevated,
                                    borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
                                    border: Border.all(
                                      color: isSelected ? PlayNedTokens.accentSpyfall : PlayNedTokens.border,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    "$rounds ${rounds == 1 ? 'ROUND' : 'ROUNDS'}",
                                    style: GoogleFonts.spaceMono(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 11,
                                      color: isSelected ? PlayNedTokens.accentSpyfall : PlayNedTokens.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: PlayNedTokens.space16),

                      // Agent Names
                      Text("AGENT ALIASES", style: PlayNedTokens.sectionHeader.copyWith(fontSize: 12)),
                      const SizedBox(height: PlayNedTokens.space8),
                      for (int i = 0; i < selectedPlayerCount; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: PlayNedTokens.space8),
                          child: TextField(
                            controller: controllers[i],
                            style: GoogleFonts.spaceGrotesk(fontSize: 13, color: PlayNedTokens.textPrimary),
                            decoration: InputDecoration(
                              labelText: "Agent ${i + 1}",
                              labelStyle: GoogleFonts.spaceMono(fontSize: 11, color: PlayNedTokens.textMuted),
                              isDense: true,
                              filled: true,
                              fillColor: PlayNedTokens.surfaceElevated,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
                                borderSide: const BorderSide(color: PlayNedTokens.border),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
                                borderSide: const BorderSide(color: PlayNedTokens.border),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
                                borderSide: const BorderSide(color: PlayNedTokens.accentSpyfall),
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: PlayNedTokens.space16),

                      SizedBox(
                        width: double.infinity,
                        height: 44,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: PlayNedTokens.accentSpyfall,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(PlayNedTokens.radiusMd),
                            ),
                          ),
                          onPressed: () {
                            Navigator.pop(ctx);
                            final qParams = <String, String>{
                              'mode': 'local',
                              'players': selectedPlayerCount.toString(),
                              'duration': selectedDuration.toString(),
                              'rounds': selectedRounds.toString(),
                            };
                            for (int i = 0; i < selectedPlayerCount; i++) {
                              final name = controllers[i].text.trim().isEmpty
                                  ? 'Agent ${i + 1}'
                                  : controllers[i].text.trim();
                              qParams['p${i + 1}'] = name;
                            }
                            final uri = Uri(
                              path: '/games/spyfall/play',
                              queryParameters: qParams,
                            );
                            context.push(uri.toString());
                          },
                          child: Text(
                            "START $selectedPlayerCount-AGENT MISSION",
                            style: GoogleFonts.spaceMono(fontSize: 12, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showMafiaModeSelector() {
    int selectedPlayerCount = 6;
    int selectedDiscussionSeconds = 120;
    bool includeJester = false;
    bool includeBodyguard = false;
    bool allowSelfHeal = false;

    final controllers = List.generate(
      12,
      (i) => TextEditingController(text: 'Citizen ${i + 1}'),
    );

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          return Dialog(
            backgroundColor: PlayNedTokens.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(PlayNedTokens.radiusLg),
              side: const BorderSide(color: PlayNedTokens.accentMafia, width: 1.5),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560, maxHeight: 720),
              child: Padding(
                padding: const EdgeInsets.all(PlayNedTokens.space24),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.groups_2_rounded, color: PlayNedTokens.accentMafia, size: 24),
                              const SizedBox(width: PlayNedTokens.space10),
                              Text("SETUP LOCAL MAFIA GAME", style: PlayNedTokens.gameTitle.copyWith(fontSize: 16)),
                            ],
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, color: PlayNedTokens.textSecondary, size: 20),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                      const SizedBox(height: PlayNedTokens.space6),
                      Text(
                        "Pass-and-play social deduction for 5 to 12 citizens on one device.",
                        style: PlayNedTokens.gameTagline,
                      ),
                      const SizedBox(height: PlayNedTokens.space16),

                      // Player count selector
                      Text("NUMBER OF PLAYERS", style: PlayNedTokens.bodyMuted.copyWith(fontSize: 10, fontWeight: FontWeight.bold)),
                      const SizedBox(height: PlayNedTokens.space8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: List.generate(8, (i) {
                          final count = i + 5; // 5 to 12
                          final isSelected = selectedPlayerCount == count;
                          return ChoiceChip(
                            label: Text('$count Players'),
                            selected: isSelected,
                            onSelected: (val) {
                              if (val) setModalState(() => selectedPlayerCount = count);
                            },
                            selectedColor: PlayNedTokens.accentMafia,
                            backgroundColor: PlayNedTokens.surfaceElevated,
                            labelStyle: GoogleFonts.spaceMono(
                              color: isSelected ? Colors.white : PlayNedTokens.textSecondary,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              fontSize: 11,
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: PlayNedTokens.space16),

                      // Discussion Timer selector
                      Text("DISCUSSION TIME LIMIT", style: PlayNedTokens.bodyMuted.copyWith(fontSize: 10, fontWeight: FontWeight.bold)),
                      const SizedBox(height: PlayNedTokens.space8),
                      Row(
                        children: [60, 90, 120, 180].map((sec) {
                          final isSelected = selectedDiscussionSeconds == sec;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text('${sec}s'),
                              selected: isSelected,
                              onSelected: (val) {
                                if (val) setModalState(() => selectedDiscussionSeconds = sec);
                              },
                              selectedColor: PlayNedTokens.accentMafia,
                              backgroundColor: PlayNedTokens.surfaceElevated,
                              labelStyle: GoogleFonts.spaceMono(
                                color: isSelected ? Colors.white : PlayNedTokens.textSecondary,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                fontSize: 11,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: PlayNedTokens.space16),

                      // Role Options
                      Text("OPTIONAL RULES", style: PlayNedTokens.bodyMuted.copyWith(fontSize: 10, fontWeight: FontWeight.bold)),
                      const SizedBox(height: PlayNedTokens.space8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text('Include Jester', style: GoogleFonts.spaceMono(color: PlayNedTokens.textPrimary, fontSize: 12)),
                        subtitle: Text('Neutral role that wins alone if exiled by town vote.', style: GoogleFonts.spaceMono(color: PlayNedTokens.textMuted, fontSize: 10)),
                        value: includeJester,
                        activeColor: PlayNedTokens.brandGold,
                        onChanged: (val) => setModalState(() => includeJester = val),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text('Include Bodyguard', style: GoogleFonts.spaceMono(color: PlayNedTokens.textPrimary, fontSize: 12)),
                        subtitle: Text('Protects a player at night by blocking elimination.', style: GoogleFonts.spaceMono(color: PlayNedTokens.textMuted, fontSize: 10)),
                        value: includeBodyguard,
                        activeColor: PlayNedTokens.sageGreen,
                        onChanged: (val) => setModalState(() => includeBodyguard = val),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text('Doctor Self-Heal', style: GoogleFonts.spaceMono(color: PlayNedTokens.textPrimary, fontSize: 12)),
                        subtitle: Text('Allow the Doctor to target and protect themselves at night.', style: GoogleFonts.spaceMono(color: PlayNedTokens.textMuted, fontSize: 10)),
                        value: allowSelfHeal,
                        activeColor: PlayNedTokens.accentDots,
                        onChanged: (val) => setModalState(() => allowSelfHeal = val),
                      ),
                      const SizedBox(height: PlayNedTokens.space16),

                      // Player Names
                      Text("CITIZEN NAMES", style: PlayNedTokens.bodyMuted.copyWith(fontSize: 10, fontWeight: FontWeight.bold)),
                      const SizedBox(height: PlayNedTokens.space8),
                      ...List.generate(selectedPlayerCount, (i) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: TextField(
                            controller: controllers[i],
                            style: GoogleFonts.spaceMono(color: PlayNedTokens.textPrimary, fontSize: 12),
                            decoration: InputDecoration(
                              prefixIcon: const Icon(Icons.person, color: PlayNedTokens.textMuted, size: 16),
                              labelText: 'Player ${i + 1}',
                              labelStyle: GoogleFonts.spaceMono(color: PlayNedTokens.textMuted, fontSize: 11),
                              filled: true,
                              fillColor: PlayNedTokens.surfaceElevated,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: PlayNedTokens.space20),

                      // Start Game Button
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: PlayNedTokens.accentMafia,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          onPressed: () {
                            Navigator.pop(ctx);
                            final qParams = <String, String>{
                              'mode': 'local',
                              'players': selectedPlayerCount.toString(),
                              'discussion': selectedDiscussionSeconds.toString(),
                              'jester': includeJester.toString(),
                              'bodyguard': includeBodyguard.toString(),
                              'self_heal': allowSelfHeal.toString(),
                            };
                            for (int i = 0; i < selectedPlayerCount; i++) {
                              final name = controllers[i].text.trim().isEmpty
                                  ? 'Citizen ${i + 1}'
                                  : controllers[i].text.trim();
                              qParams['p${i + 1}'] = name;
                            }
                            final uri = Uri(
                              path: '/games/mafia/play',
                              queryParameters: qParams,
                            );
                            context.push(uri.toString());
                          },
                          child: Text(
                            "START $selectedPlayerCount-CITIZEN MATCH",
                            style: GoogleFonts.spaceMono(fontSize: 12, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showHigherOrLowerModeSelector() {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: PlayNedTokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PlayNedTokens.radiusLg),
          side: const BorderSide(color: Color(0xFF6366F1), width: 1.5),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.all(PlayNedTokens.space24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          const Icon(Icons.unfold_more, color: Color(0xFF6366F1), size: 22),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              "SELECT HIGHER OR LOWER MODE",
                              overflow: TextOverflow.ellipsis,
                              style: PlayNedTokens.gameTitle,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 18, color: PlayNedTokens.textSecondary),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: PlayNedTokens.space16),
                _buildModeTile(
                  ctx: ctx,
                  icon: Icons.smart_toy_outlined,
                  title: "Solo vs Predictor AI",
                  subtitle: "Challenge the probability bot across 20 rounds of number predictions",
                  onTap: () {
                    Navigator.pop(ctx);
                    context.push('/games/higher_or_lower/play?mode=ai');
                  },
                ),
                const SizedBox(height: PlayNedTokens.space10),
                _buildModeTile(
                  ctx: ctx,
                  icon: Icons.people_outline,
                  title: "Pass & Play (Local 1v1)",
                  subtitle: "Two players take turns predicting on the same device",
                  onTap: () {
                    Navigator.pop(ctx);
                    context.push('/games/higher_or_lower/play?mode=local');
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showHangmanModeSelector() {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: PlayNedTokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PlayNedTokens.radiusLg),
          side: const BorderSide(color: PlayNedTokens.border, width: 1.5),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.all(PlayNedTokens.space24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("SELECT HANGMAN MODE", style: PlayNedTokens.gameTitle),
                    IconButton(
                      icon: const Icon(Icons.close, size: 18, color: PlayNedTokens.textSecondary),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: PlayNedTokens.space16),
                _buildModeTile(
                  ctx: ctx,
                  icon: Icons.play_circle_filled,
                  title: "Classic Mode (100 Levels)",
                  subtitle: "Level-based progression with 5 hearts, hints & Word DNA",
                  onTap: () {
                    Navigator.pop(ctx);
                    context.push('/game/classic?level=1');
                  },
                ),
                const SizedBox(height: PlayNedTokens.space10),
                _buildModeTile(
                  ctx: ctx,
                  icon: Icons.timer_outlined,
                  title: "Timed Mode (60s Blitz)",
                  subtitle: "Fast-paced countdown deduction challenge",
                  onTap: () {
                    Navigator.pop(ctx);
                    context.push('/game/timed?duration=60');
                  },
                ),
                const SizedBox(height: PlayNedTokens.space10),
                _buildModeTile(
                  ctx: ctx,
                  icon: Icons.hub_outlined,
                  title: "Hangman Mode Hub",
                  subtitle: "Daily Challenge, 12 Categories, Level Map & Codex",
                  onTap: () {
                    Navigator.pop(ctx);
                    context.push('/games/hangman/hub');
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModeTile({
    required BuildContext ctx,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: PlayNedTokens.surfaceElevated,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(PlayNedTokens.radiusMd),
        side: const BorderSide(color: PlayNedTokens.borderSubtle),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlayNedTokens.radiusMd)),
        leading: Icon(icon, color: PlayNedTokens.brandGold),
        title: Text(title, style: PlayNedTokens.buttonLabel.copyWith(fontSize: 13, color: PlayNedTokens.textPrimary)),
        subtitle: Text(subtitle, style: PlayNedTokens.bodyMuted.copyWith(fontSize: 11)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 12, color: PlayNedTokens.textSecondary),
        onTap: onTap,
      ),
    );
  }

  void _createOnlineRoom() async {
    if (_game == null) return;
    setState(() => _isLoading = true);

    try {
      final session = ref.read(clientSessionProvider);
      final api = ref.read(platformApiServiceProvider);
      final hostName = session.playerName;
      final hostId = session.playerId;

      final room = await api.createRoom(
        gameId: _game!.id,
        playerName: hostName,
        playerId: hostId,
        maxPlayers: _game!.maxPlayers,
      );

      if (mounted) {
        if (_game!.id == 'deepdive') {
          context.push('/games/deepdive/lobby/${room.roomCode}');
        } else {
          context.push('/room/${room.roomCode}');
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to create room: $e")),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final game = _game;
    if (game == null) {
      return Scaffold(
        backgroundColor: PlayNedTokens.background,
        appBar: const PlatformAppBar(title: "Game Not Found"),
        body: Center(
          child: Text("Requested game does not exist on PlayNed.", style: PlayNedTokens.bodyMuted),
        ),
      );
    }

    final accent = game.accentColor;

    return Scaffold(
      backgroundColor: PlayNedTokens.background,
      appBar: PlatformAppBar(title: game.name),
      body: PlayNedBackgroundPattern(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: PlayNedTokens.space24,
                vertical: PlayNedTokens.space24,
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isWidescreen = constraints.maxWidth >= 880;

                  // 1. Hero Artwork & Details Card (Claymorphism + Skeuomorphic Bezel)
                  final heroCard = Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(PlayNedTokens.space24),
                    decoration: PlayNedTokens.clayDecoration(
                      color: PlayNedTokens.surface,
                      accentRim: accent,
                      radius: PlayNedTokens.radiusXl,
                      depth: 6,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Badges Row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            GameCategoryBadge(category: game.category, accentColor: accent),
                            PlayerCountBadge(minPlayers: game.minPlayers, maxPlayers: game.maxPlayers),
                          ],
                        ),

                        const SizedBox(height: PlayNedTokens.space16),

                        // Tactile 2D Visual Banner inside concave neumorphic screen frame
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: PlayNedTokens.neuDecoration(
                            recessed: true,
                            color: PlayNedTokens.surfaceRecessed,
                            radius: PlayNedTokens.radiusMd,
                            accentBorder: accent.withOpacity(0.55),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(PlayNedTokens.radiusSm),
                            child: GameCardVisual(
                              gameId: game.id,
                              accentColor: accent,
                              isHovered: true,
                            ),
                          ),
                        ),

                        const SizedBox(height: PlayNedTokens.space16),

                        // Title & Tagline
                        Text(
                          game.name,
                          style: GoogleFonts.fredoka(
                            fontSize: 30,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
                            color: PlayNedTokens.textPrimary,
                          ),
                        ),
                        const SizedBox(height: PlayNedTokens.space6),
                        Text(
                          game.tagline,
                          style: PlayNedTokens.body.copyWith(
                            color: accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: PlayNedTokens.space12),
                        Text(
                          game.description,
                          style: PlayNedTokens.bodyMuted.copyWith(fontSize: 13.5, height: 1.5),
                        ),

                        const SizedBox(height: PlayNedTokens.space20),

                        // Meta Badges Row
                        Wrap(
                          spacing: PlayNedTokens.space12,
                          runSpacing: PlayNedTokens.space8,
                          children: [
                            _MetaBadge(
                              icon: Icons.group_rounded,
                              label: "${game.minPlayers}–${game.maxPlayers} players",
                              color: accent,
                            ),
                            _MetaBadge(
                              icon: Icons.timer_rounded,
                              label: "~${game.estimatedDurationMinutes} min match",
                              color: accent,
                            ),
                            _MetaBadge(
                              icon: Icons.devices_rounded,
                              label: "Local & online multiplayer",
                              color: accent,
                            ),
                          ],
                        ),
                      ],
                    ),
                  )
                      .animate()
                      .fadeIn(duration: 280.ms)
                      .slideY(begin: 0.04, end: 0, duration: 280.ms, curve: Curves.easeOutBack);

                  // 2. Actions & Rules Right Panel
                  final actionsAndRulesPanel = Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Play Actions
                      Row(
                        children: [
                          Expanded(
                            child: PlayNedButton(
                              label: game.id == 'deepdive'
                                  ? "Enter DeepDive"
                                  : (game.id == 'perception_arena' ? "Enter Perception Arena" : "Pass & play"),
                              icon: Icons.play_circle_fill,
                              variant: PlayNedButtonVariant.primary,
                              customAccent: accent,
                              padding: const EdgeInsets.symmetric(vertical: PlayNedTokens.space16),
                              onPressed: _startLocalPlay,
                            ),
                          ),
                          const SizedBox(width: PlayNedTokens.space12),
                          Expanded(
                            child: PlayNedButton(
                              label: "Create online room",
                              icon: Icons.wifi_rounded,
                              variant: PlayNedButtonVariant.outlined,
                              customAccent: PlayNedTokens.brandGold,
                              isLoading: _isLoading,
                              padding: const EdgeInsets.symmetric(vertical: PlayNedTokens.space16),
                              onPressed: _createOnlineRoom,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: PlayNedTokens.space12),
                      PlayNedButton(
                        label: "Watch how-to-play demo",
                        icon: Icons.play_lesson_rounded,
                        variant: PlayNedButtonVariant.secondary,
                        customAccent: const Color(0xFF38BDF8),
                        padding: const EdgeInsets.symmetric(vertical: PlayNedTokens.space14),
                        onPressed: () => GameHowToPlayDemoDialog.show(context, game.id),
                      ),

                      const SizedBox(height: PlayNedTokens.space20),

                      // How to Play & Game Rules Card
                      PlayNedCard(
                        padding: const EdgeInsets.all(PlayNedTokens.space20),
                        borderColor: PlayNedTokens.borderBright,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: PlayNedTokens.brandGold.withOpacity(0.16),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: PlayNedTokens.brandGold.withOpacity(0.45),
                                          width: 1.5,
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.menu_book_rounded,
                                        size: 16,
                                        color: PlayNedTokens.brandGold,
                                      ),
                                    ),
                                    const SizedBox(width: PlayNedTokens.space10),
                                    Text(
                                      "Rules and gameplay",
                                      style: GoogleFonts.fredoka(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w700,
                                        color: PlayNedTokens.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                                InkWell(
                                  onTap: () => GameHowToPlayDemoDialog.show(context, game.id),
                                  borderRadius: BorderRadius.circular(PlayNedTokens.radiusPill),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF38BDF8).withOpacity(0.14),
                                      borderRadius: BorderRadius.circular(PlayNedTokens.radiusPill),
                                      border: Border.all(
                                        color: const Color(0xFF38BDF8).withOpacity(0.45),
                                        width: 1.5,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.ondemand_video_rounded,
                                          size: 14,
                                          color: Color(0xFF38BDF8),
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          "View Demo",
                                          style: GoogleFonts.nunito(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                            color: const Color(0xFF38BDF8),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: PlayNedTokens.space16),
                            ...game.rulesSummary.asMap().entries.map((entry) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: PlayNedTokens.space12),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 24,
                                      height: 24,
                                      margin: const EdgeInsets.only(top: 1, right: 10),
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: accent.withOpacity(0.18),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: accent.withOpacity(0.65),
                                          width: 1.5,
                                        ),
                                      ),
                                      child: Text(
                                        "${entry.key + 1}",
                                        style: GoogleFonts.fredoka(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: accent,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Text(
                                        entry.value,
                                        style: PlayNedTokens.bodyMuted.copyWith(
                                          fontSize: 13.5,
                                          height: 1.45,
                                          color: PlayNedTokens.textPrimary.withOpacity(0.9),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ],
                  )
                      .animate()
                      .fadeIn(delay: 60.ms, duration: 280.ms)
                      .slideY(begin: 0.04, end: 0, delay: 60.ms, duration: 280.ms, curve: Curves.easeOutBack);

                  if (isWidescreen) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 6, child: heroCard),
                        const SizedBox(width: PlayNedTokens.space24),
                        Expanded(flex: 5, child: actionsAndRulesPanel),
                      ],
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      heroCard,
                      const SizedBox(height: PlayNedTokens.space20),
                      actionsAndRulesPanel,
                      const SizedBox(height: PlayNedTokens.space24),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MetaBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _MetaBadge({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: PlayNedTokens.space12, vertical: PlayNedTokens.space6),
      decoration: BoxDecoration(
        color: PlayNedTokens.surfaceElevated,
        borderRadius: BorderRadius.circular(PlayNedTokens.radiusPill),
        border: Border.all(color: color.withOpacity(0.4), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: PlayNedTokens.cartoonOutline.withOpacity(0.65),
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: PlayNedTokens.space6),
          Text(
            label,
            style: PlayNedTokens.metadata.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: PlayNedTokens.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
