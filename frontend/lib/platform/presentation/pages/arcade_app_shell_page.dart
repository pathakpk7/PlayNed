import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';
import '../../models/game_model.dart';
import '../../registry/game_registry.dart';
import '../../services/play_frequency_service.dart';
import '../../services/platform_api_service.dart';
import '../widgets/game_card.dart';
import '../widgets/platform_app_bar.dart';
import '../widgets/playned_components.dart';
import '../widgets/playned_glyph.dart';
import '../widgets/playned_motion_primitives.dart';
import '../widgets/release_center_dialog.dart';

/// Dedicated Standalone App Home Screen (Game-Only Launcher).
///
/// Shown when PlayNed runs as an installed/downloaded app (Android APK, Desktop
/// standalone, or installed PWA `?mode=app`). Focuses exclusively on launching,
/// searching, filtering, and hosting the games the platform provides—with no
/// website marketing copy or app-download prompts.
class ArcadeAppShellPage extends ConsumerStatefulWidget {
  const ArcadeAppShellPage({super.key});

  @override
  ConsumerState<ArcadeAppShellPage> createState() => _ArcadeAppShellPageState();
}

class _ArcadeAppShellPageState extends ConsumerState<ArcadeAppShellPage> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'All';
  String _searchQuery = '';
  List<GameMetadata> _games = PlayNedGameRegistry.allGames;

  @override
  void initState() {
    super.initState();
    _loadGames();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadGames() async {
    try {
      final list = await ref.read(platformApiServiceProvider).fetchGames();
      if (mounted && list.isNotEmpty) {
        setState(() => _games = list);
      }
    } catch (_) {}
  }

  void _openGame(GameMetadata game) {
    ref.read(playFrequencyProvider.notifier).recordPlay(game.id);
    context.push('/games/${game.id}');
  }

  void _showJoinRoom() {
    showDialog(
      context: context,
      builder: (_) => const JoinRoomDialog(),
    );
  }

  void _showCreateRoom() {
    showDialog(
      context: context,
      builder: (_) => const CreateRoomDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredGames = PlayNedGameRegistry.filterGames(
      _games,
      _selectedCategory,
      query: _searchQuery,
    );
    final frequentGames = ref
        .read(playFrequencyProvider.notifier)
        .topFrequentGames(_games, limit: 5);

    return Scaffold(
      backgroundColor: PlayNedTokens.background,
      appBar: PlatformAppBar(
        isAppMode: true,
        onGamesClick: () => setState(() {
          _selectedCategory = 'All';
          _searchQuery = '';
          _searchController.clear();
        }),
      ),
      body: PlayNedBackgroundPattern(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1440),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: PlayNedTokens.space24,
                  vertical: PlayNedTokens.space24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const PlayNedUpdateBanner(),
                    // Game-Only Launcher Header + Search + Room Actions
                    Container(
                      padding: const EdgeInsets.all(PlayNedTokens.space20),
                      decoration: PlayNedTokens.skeuoBezelDecoration(
                        accent: PlayNedTokens.brandGold,
                        radius: PlayNedTokens.radiusXl,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: PlayNedTokens.space16,
                            runSpacing: PlayNedTokens.space12,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            alignment: WrapAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 11, vertical: 4),
                                    decoration: PlayNedTokens.neuDecoration(
                                      recessed: true,
                                      radius: PlayNedTokens.radiusPill,
                                      accentBorder: PlayNedTokens.sageGreen
                                          .withOpacity(0.5),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const SkeuoLedIndicator(
                                            color: PlayNedTokens.sageGreen,
                                            size: 7),
                                        const SizedBox(width: 7),
                                        Text(
                                          'ARCADE LAUNCHER  •  ${_games.length} GAMES READY',
                                          style: GoogleFonts.fredoka(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: PlayNedTokens.sageGreen,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    'Pick a game & play',
                                    style: PlayNedTokens.sectionHeading
                                        .copyWith(fontSize: 30),
                                  ),
                                ],
                              ),
                              Wrap(
                                spacing: PlayNedTokens.space10,
                                runSpacing: PlayNedTokens.space10,
                                children: [
                                  PlayNedButton(
                                    label: 'Join match',
                                    glyph: PlayNedIconType.joinDoor,
                                    variant: PlayNedButtonVariant.outlined,
                                    customAccent: PlayNedTokens.brandElectric,
                                    onPressed: _showJoinRoom,
                                  ),
                                  PlayNedButton(
                                    label: 'Host room',
                                    glyph: PlayNedIconType.hostPlus,
                                    variant: PlayNedButtonVariant.primary,
                                    customAccent: PlayNedTokens.brandGold,
                                    onPressed: _showCreateRoom,
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: PlayNedTokens.space16),
                          // Search Input
                          Container(
                            decoration: PlayNedTokens.neuDecoration(
                              recessed: true,
                              color: PlayNedTokens.surfaceRecessed,
                              radius: PlayNedTokens.radiusMd,
                            ),
                            child: TextField(
                              controller: _searchController,
                              style: GoogleFonts.fredoka(
                                color: PlayNedTokens.textPrimary,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                              onChanged: (val) =>
                                  setState(() => _searchQuery = val),
                              decoration: InputDecoration(
                                hintText:
                                    'Search all ${_games.length} games (Bingo, Hand Cricket, Quoridor, Hangman...)',
                                hintStyle: PlayNedTokens.bodyMuted
                                    .copyWith(fontSize: 13.5),
                                prefixIcon: const Padding(
                                  padding: EdgeInsets.all(14),
                                  child: PlayNedGlyph(
                                    PlayNedIconType.browseGrid,
                                    size: 18,
                                    color: PlayNedTokens.brandGold,
                                  ),
                                ),
                                suffixIcon: _searchQuery.isNotEmpty
                                    ? IconButton(
                                        icon: const PlayNedGlyph(
                                          PlayNedIconType.close,
                                          size: 16,
                                          color: PlayNedTokens.textSecondary,
                                        ),
                                        onPressed: () {
                                          _searchController.clear();
                                          setState(() => _searchQuery = '');
                                        },
                                      )
                                    : null,
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 14),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Quick Launch Row (Recent / Frequent Picks)
                    if (_searchQuery.isEmpty && frequentGames.isNotEmpty) ...[
                      const SizedBox(height: PlayNedTokens.space24),
                      Text(
                        'Quick launch',
                        style: GoogleFonts.fredoka(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: PlayNedTokens.textPrimary,
                        ),
                      ),
                      const SizedBox(height: PlayNedTokens.space12),
                      RubberBandHorizontalStrip(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          child: Row(
                            children: frequentGames.map((g) {
                              return Padding(
                                padding: const EdgeInsets.only(
                                    right: PlayNedTokens.space12, bottom: 4),
                                child: ClayTactileSurface(
                                  onTap: () => _openGame(g),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 10),
                                    decoration: PlayNedTokens.clayDecoration(
                                      color: PlayNedTokens.surfaceElevated,
                                      accentRim: g.accentColor,
                                      radius: PlayNedTokens.radiusPill,
                                      depth: 3,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        PlayNedGlyph.forGame(
                                          g.id,
                                          size: 18,
                                          color: g.accentColor,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          g.name,
                                          style: GoogleFonts.fredoka(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                            color: PlayNedTokens.textPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: PlayNedTokens.space24),

                    // Category Filter Strip
                    RubberBandHorizontalStrip(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: PlayNedTokens.neuDecoration(
                            recessed: true,
                            radius: PlayNedTokens.radiusPill,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: PlayNedGameRegistry.categories.map((cat) {
                              final selected = _selectedCategory == cat;
                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 3),
                                child: ClayTactileSurface(
                                  onTap: () =>
                                      setState(() => _selectedCategory = cat),
                                  hoverLift: 2,
                                  child: AnimatedContainer(
                                    duration: PlayNedTokens.animDoherty,
                                    curve: PlayNedTokens.animSlowInOut,
                                    constraints:
                                        const BoxConstraints(minHeight: 38),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 8),
                                    decoration: selected
                                        ? PlayNedTokens.clayDecoration(
                                            color: PlayNedTokens.brandGold,
                                            accentRim:
                                                PlayNedTokens.brandGoldBright,
                                            radius: PlayNedTokens.radiusPill,
                                            depth: 3,
                                          )
                                        : BoxDecoration(
                                            color: Colors.transparent,
                                            borderRadius: BorderRadius.circular(
                                                PlayNedTokens.radiusPill),
                                          ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      cat,
                                      style: GoogleFonts.fredoka(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: selected
                                            ? PlayNedTokens.textInverse
                                            : PlayNedTokens.textSecondary,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: PlayNedTokens.space24),

                    // Direct Interactive Game Library Grid
                    if (filteredGames.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(PlayNedTokens.space32),
                        decoration: PlayNedTokens.neuDecoration(
                          recessed: true,
                          radius: PlayNedTokens.radiusLg,
                        ),
                        child: Column(
                          children: [
                            Text(
                              'No games match your filter',
                              style: GoogleFonts.fredoka(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: PlayNedTokens.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            PlayNedButton(
                              label: 'Show all games',
                              glyph: PlayNedIconType.browseGrid,
                              variant: PlayNedButtonVariant.primary,
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _selectedCategory = 'All';
                                  _searchQuery = '';
                                });
                              },
                            ),
                          ],
                        ),
                      )
                    else
                      LayoutBuilder(
                        builder: (context, constraints) {
                          int crossAxisCount = 1;
                          double childAspectRatio = 1.04;

                          if (constraints.maxWidth >= 1200) {
                            crossAxisCount = 4;
                            childAspectRatio = 0.86;
                          } else if (constraints.maxWidth >= 900) {
                            crossAxisCount = 3;
                            childAspectRatio = 0.90;
                          } else if (constraints.maxWidth >= 600) {
                            crossAxisCount = 2;
                            childAspectRatio = 1.00;
                          }

                          return GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: filteredGames.length,
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: crossAxisCount,
                              crossAxisSpacing: PlayNedTokens.space20,
                              mainAxisSpacing: PlayNedTokens.space20,
                              childAspectRatio: childAspectRatio,
                            ),
                            itemBuilder: (context, index) {
                              final game = filteredGames[index];
                              return PlayNedGameCard(
                                game: game,
                                onPlayPressed: () => _openGame(game),
                              )
                                  .animate()
                                  .fadeIn(
                                    delay: Duration(
                                        milliseconds:
                                            (index * 30).clamp(0, 240)),
                                    duration: PlayNedTokens.animDoherty,
                                    curve: PlayNedTokens.animSlowInOut,
                                  )
                                  .slideY(begin: 0.05, end: 0);
                            },
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
