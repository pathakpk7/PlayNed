import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/game_model.dart';
import '../../registry/game_registry.dart';
import '../../services/app_download_service.dart';
import '../../services/play_frequency_service.dart';
import '../../services/platform_api_service.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';
import '../widgets/app_download_dialog.dart';
import '../widgets/depth_carousel.dart';
import '../widgets/game_card.dart';
import '../widgets/platform_app_bar.dart';
import '../widgets/playned_components.dart';
import '../widgets/playned_logo.dart';
import '../widgets/playned_motion_primitives.dart';

class PlatformHomePage extends ConsumerStatefulWidget {
  const PlatformHomePage({super.key});

  @override
  ConsumerState<PlatformHomePage> createState() => _PlatformHomePageState();
}

class _PlatformHomePageState extends ConsumerState<PlatformHomePage> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _exploreKey = GlobalKey();
  final GlobalKey _quickPlayKey = GlobalKey();
  final GlobalKey _aboutKey = GlobalKey();
  final GlobalKey _downloadKey = GlobalKey();

  String _selectedCategory = 'All';
  bool _useDepthCarousel = true;
  int _focusedDepthIndex = 0;
  List<GameMetadata> _games = PlayNedGameRegistry.allGames;

  final List<String> _categories = const [
    'All',
    'Trivia',
    'Board',
    'Strategy',
    'Word & Puzzle',
    'Sports',
    'Casual',
  ];

  @override
  void initState() {
    super.initState();
    _loadGames();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadGames() async {
    try {
      final api = ref.read(platformApiServiceProvider);
      final list = await api.fetchGames();
      if (mounted && list.isNotEmpty) {
        setState(() {
          _games = list;
        });
      }
    } catch (_) {}
  }

  void _scrollToKey(GlobalKey key) {
    final targetContext = key.currentContext;
    if (targetContext != null) {
      Scrollable.ensureVisible(
        targetContext,
        duration: PlayNedTokens.animPage,
        curve: PlayNedTokens.animSlowInOut,
      );
    }
  }

  void _openGame(GameMetadata game) {
    ref.read(playFrequencyProvider.notifier).recordPlay(game.id);
    context.push('/games/${game.id}');
  }

  List<GameMetadata> _getFilteredGames() {
    if (_selectedCategory == 'All') return _games;
    return _games.where((g) {
      final cat = g.category.toLowerCase();
      switch (_selectedCategory) {
        case 'Trivia':
          return cat.contains('trivia') || g.id == 'deepdive';
        case 'Board':
          return cat.contains('board') ||
              g.id == 'quoridor' ||
              g.id == 'pentago' ||
              g.id == 'dots_and_boxes' ||
              g.id == 'reversi';
        case 'Strategy':
          return cat.contains('strat') ||
              g.id == 'quoridor' ||
              g.id == 'pentago' ||
              g.id == 'cricket' ||
              g.id == 'ultimate_tic_tac_toe' ||
              g.id == 'deepdive';
        case 'Word & Puzzle':
          return cat.contains('word') ||
              cat.contains('puzzle') ||
              g.id == 'hangman';
        case 'Sports':
          return cat.contains('sport') || g.id == 'cricket';
        case 'Casual':
          return cat.contains('casual') ||
              g.id == 'shut_the_box' ||
              g.id == 'dots_and_boxes' ||
              g.id == 'bingo' ||
              g.id == 'higher_or_lower';
        default:
          return cat.contains(_selectedCategory.toLowerCase());
      }
    }).toList();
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

  void _showDownloadDialog([AppDownloadTarget? target]) {
    AppDownloadDialog.show(context, initialTarget: target);
  }

  @override
  Widget build(BuildContext context) {
    final filteredGames = _getFilteredGames();
    final playCounts = ref.watch(playFrequencyProvider);
    final frequentGames =
        ref.read(playFrequencyProvider.notifier).topFrequentGames(_games, limit: 4);

    return Scaffold(
      backgroundColor: PlayNedTokens.background,
      appBar: PlatformAppBar(
        onGamesClick: () => _scrollToKey(_exploreKey),
        onQuickPlayClick: () => _scrollToKey(_quickPlayKey),
        onAboutClick: () => _scrollToKey(_aboutKey),
        onDownloadClick: () => _scrollToKey(_downloadKey),
      ),
      body: PlayNedBackgroundPattern(
        child: SingleChildScrollView(
          controller: _scrollController,
          physics: const BouncingScrollPhysics(),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1440),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: PlayNedTokens.space24,
                  vertical: PlayNedTokens.space28,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. HERO SECTION (Clay + Neu + Skeuo Console)
                    _buildHeroSection(context),

                    const SizedBox(height: PlayNedTokens.space48),

                    // 2. FREQUENCY OF USE: MOST PLAYED & QUICK RESUME
                    _buildFrequentPicksSection(context, frequentGames, playCounts),

                    const SizedBox(height: PlayNedTokens.space48),

                    // 3. QUICK PLAY STRIP (Hick's Law curated shortcuts)
                    _buildQuickPlaySection(context),

                    const SizedBox(height: PlayNedTokens.space64),

                    // 4. EXPLORE COMPLETE ARCADE CATALOG
                    _buildExploreSection(context, filteredGames),

                    const SizedBox(height: PlayNedTokens.space64),

                    // 5. ABOUT THE PLAYNED PLATFORM (Complete Platform Website)
                    _buildAboutPlatformSection(context),

                    const SizedBox(height: PlayNedTokens.space64),

                    // 6. DOWNLOAD PLAYNED APP SECTION (Play on Device / Mobile / Desktop)
                    _buildDownloadAppSection(context),

                    const SizedBox(height: PlayNedTokens.space64),

                    // 7. MULTIPLAYER ROOMS SECTION
                    _buildMultiplayerSection(context),

                    const SizedBox(height: PlayNedTokens.space64),

                    // 8. WEBSITE FOOTER
                    _buildFooter(context),

                    const SizedBox(height: PlayNedTokens.space24),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // --- 1. HERO SECTION ---
  Widget _buildHeroSection(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isDesktop = width >= PlayNedTokens.breakpointLg;
    final isMobile = width < PlayNedTokens.breakpointSm;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? PlayNedTokens.space48 : PlayNedTokens.space20,
        vertical: isDesktop ? PlayNedTokens.space40 : PlayNedTokens.space28,
      ),
      decoration: PlayNedTokens.clayDecoration(
        color: PlayNedTokens.surface,
        accentRim: PlayNedTokens.borderBright,
        radius: PlayNedTokens.radiusXl,
        depth: 8,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 7,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Principle 1 (Exaggeration) + Principle 17 (Solid drawing) stickers
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
                      decoration: PlayNedTokens.clayDecoration(
                        color: PlayNedTokens.surfaceElevated,
                        accentRim: PlayNedTokens.brandGold,
                        radius: PlayNedTokens.radiusPill,
                        depth: 3,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SkeuoLedIndicator(color: PlayNedTokens.brandGold, size: 8),
                          const SizedBox(width: 8),
                          Text(
                            "PLAYFUL 2D ARCADE",
                            style: GoogleFonts.fredoka(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: PlayNedTokens.brandGoldBright,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
                      decoration: PlayNedTokens.neuDecoration(
                        recessed: true,
                        radius: PlayNedTokens.radiusPill,
                        accentBorder: PlayNedTokens.brandElectric.withOpacity(0.6),
                      ),
                      child: Text(
                        "⚡ ${_games.length} GAMES READY",
                        style: GoogleFonts.fredoka(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: PlayNedTokens.brandElectric,
                        ),
                      ),
                    ),
                  ],
                )
                    .animate()
                    .fadeIn(duration: PlayNedTokens.animDoherty)
                    .slideY(begin: 0.14, end: 0, curve: PlayNedTokens.animSlowInOut),

                const SizedBox(height: PlayNedTokens.space20),

                Text(
                  "One platform, endless ways to play",
                  style: (isDesktop
                          ? PlayNedTokens.heroDisplay
                          : GoogleFonts.fredoka(
                              fontSize: isMobile ? 30 : 38,
                              fontWeight: FontWeight.w700,
                              height: 1.1,
                              color: PlayNedTokens.textPrimary,
                            ))
                      .copyWith(color: PlayNedTokens.textPrimary),
                )
                    .animate()
                    .fadeIn(delay: 60.ms, duration: PlayNedTokens.animStandard, curve: PlayNedTokens.animOvershoot)
                    .slideY(begin: 0.10, end: 0),

                const SizedBox(height: PlayNedTokens.space16),

                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 590),
                  child: Text(
                    "PlayNed is your tactile multiplayer arcade for classic 1–25 Bingo, Hand Cricket 0–6, Quoridor, Hangman, Spyfall, and 15+ handcrafted games. Play straight in your browser or download the PlayNed app directly onto your phone or desktop.",
                    style: PlayNedTokens.body.copyWith(
                      color: PlayNedTokens.textSecondary,
                      fontSize: isDesktop ? 15.5 : 14,
                      height: 1.55,
                    ),
                  ),
                )
                    .animate()
                    .fadeIn(delay: 110.ms, duration: PlayNedTokens.animStandard)
                    .slideY(begin: 0.08, end: 0),

                const SizedBox(height: PlayNedTokens.space28),

                // Principle 8 (Fitts's law) + Principle 13 (Von Restorff effect)
                Wrap(
                  spacing: PlayNedTokens.space12,
                  runSpacing: PlayNedTokens.space12,
                  children: [
                    PlayNedButton(
                      label: "Download App",
                      icon: Icons.install_mobile_rounded,
                      variant: PlayNedButtonVariant.primary,
                      customAccent: PlayNedTokens.brandGold,
                      onPressed: () => _showDownloadDialog(AppDownloadTarget.androidPackage),
                    ),
                    PlayNedButton(
                      label: "Browse games",
                      icon: Icons.grid_view_rounded,
                      variant: PlayNedButtonVariant.secondary,
                      customAccent: PlayNedTokens.brandElectric,
                      onPressed: () => _scrollToKey(_exploreKey),
                    ),
                    PlayNedButton(
                      label: "Join match",
                      icon: Icons.meeting_room_outlined,
                      variant: PlayNedButtonVariant.outlined,
                      customAccent: PlayNedTokens.brandElectric,
                      onPressed: _showJoinRoom,
                    ),
                    PlayNedButton(
                      label: "Host room",
                      icon: Icons.add_circle_outline_rounded,
                      variant: PlayNedButtonVariant.outlined,
                      customAccent: PlayNedTokens.sageGreen,
                      onPressed: _showCreateRoom,
                    ),
                  ],
                )
                    .animate()
                    .fadeIn(delay: 160.ms, duration: PlayNedTokens.animDoherty)
                    .slideY(begin: 0.08, end: 0),

                const SizedBox(height: PlayNedTokens.space20),

                // Skeuomorphic device support pills
                Wrap(
                  spacing: 14,
                  runSpacing: 8,
                  children: [
                    _PlatformMicroBadge(
                      icon: Icons.android_rounded,
                      label: "Android APK & Play Ready",
                      onTap: () => _showDownloadDialog(AppDownloadTarget.androidPackage),
                    ),
                    _PlatformMicroBadge(
                      icon: Icons.language_rounded,
                      label: "Instant Browser PWA",
                      onTap: () => _showDownloadDialog(AppDownloadTarget.pwaInstall),
                    ),
                    _PlatformMicroBadge(
                      icon: Icons.laptop_mac_rounded,
                      label: "Desktop Standalone",
                      onTap: () => _showDownloadDialog(AppDownloadTarget.desktopApp),
                    ),
                  ],
                ),
              ],
            ),
          ),

          if (isDesktop) ...[
            const SizedBox(width: PlayNedTokens.space40),
            Expanded(
              flex: 5,
              child: _HeroInteractiveShowcase(
                games: _games,
                onGameSelect: _openGame,
              )
                  .animate()
                  .fadeIn(delay: 140.ms, duration: PlayNedTokens.animStandard)
                  .scale(
                    begin: const Offset(0.94, 0.94),
                    end: const Offset(1, 1),
                    curve: PlayNedTokens.animOvershoot,
                  ),
            ),
          ],
        ],
      ),
    );
  }

  // --- 2. FREQUENCY OF USE: TOP FREQUENTLY PLAYED ---
  Widget _buildFrequentPicksSection(
    BuildContext context,
    List<GameMetadata> frequentGames,
    Map<String, int> playCounts,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(
          title: "Your frequent picks",
          subtitle: "Ordered dynamically by how often you launch each title",
        ),
        const SizedBox(height: PlayNedTokens.space16),
        RubberBandHorizontalStrip(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: frequentGames.asMap().entries.map((entry) {
                final idx = entry.key;
                final g = entry.value;
                final count = playCounts[g.id] ?? 1;
                return Padding(
                  padding: const EdgeInsets.only(right: PlayNedTokens.space14, bottom: 6),
                  child: ClayTactileSurface(
                    onTap: () => _openGame(g),
                    child: Container(
                      width: 224,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: PlayNedTokens.clayDecoration(
                        color: PlayNedTokens.surfaceElevated,
                        accentRim: g.accentColor,
                        radius: PlayNedTokens.radiusMd,
                        depth: 4,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: PlayNedTokens.neuDecoration(
                              recessed: true,
                              radius: 12,
                              accentBorder: g.accentColor.withOpacity(0.5),
                            ),
                            child: Icon(g.icon, color: g.accentColor, size: 20),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  g.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.fredoka(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: PlayNedTokens.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    SkeuoLedIndicator(color: g.accentColor, size: 6),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        "$count launches",
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.nunito(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: PlayNedTokens.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                      .animate()
                      .fadeIn(delay: Duration(milliseconds: idx * 45), duration: PlayNedTokens.animDoherty)
                      .slideX(begin: 0.08, end: 0, curve: PlayNedTokens.animSlowInOut),
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  // --- 3. QUICK PLAY SECTION ---
  Widget _buildQuickPlaySection(BuildContext context) {
    return Column(
      key: _quickPlayKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(
          title: "Quick play",
          subtitle: "Jump straight into a match without room creation",
        ),
        const SizedBox(height: PlayNedTokens.space20),
        RubberBandHorizontalStrip(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: PlayNedTokens.space14, bottom: 6),
                  child: _FeaturedAuctionQuickCard(
                    onTap: () {
                      ref.read(playFrequencyProvider.notifier).recordPlay('cricket');
                      context.push('/games/cricket/auction');
                    },
                  ),
                ),
                ..._games.asMap().entries.map((entry) {
                  final game = entry.value;
                  return Padding(
                    padding: const EdgeInsets.only(right: PlayNedTokens.space14, bottom: 6),
                    child: _QuickPlayCard(
                      game: game,
                      onTap: () => _openGame(game),
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // --- 4. EXPLORE GAMES & CATEGORIES (3D DepthCarousel + Grid Toggle) ---
  Widget _buildExploreSection(BuildContext context, List<GameMetadata> filteredGames) {
    final safeFocusedIndex =
        filteredGames.isEmpty ? 0 : _focusedDepthIndex.clamp(0, filteredGames.length - 1);
    final focusedGame =
        filteredGames.isNotEmpty ? filteredGames[safeFocusedIndex] : null;

    return Column(
      key: _exploreKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: "Explore games",
          subtitle: "Browse the 3D Depth Stack or switch to classic Grid view",
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: PlayNedTokens.neuDecoration(
              recessed: true,
              radius: PlayNedTokens.radiusPill,
            ),
            child: Text(
              "${filteredGames.length} titles available",
              style: GoogleFonts.fredoka(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: PlayNedTokens.brandGoldBright,
              ),
            ),
          ),
        ),

        const SizedBox(height: PlayNedTokens.space20),

        // Category Switcher + View Mode Toggle (Hick's Law & Rubber-Band Pull)
        Wrap(
          spacing: PlayNedTokens.space12,
          runSpacing: PlayNedTokens.space12,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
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
                    children: _categories.map((cat) {
                      final isSelected = _selectedCategory == cat;
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: ClayTactileSurface(
                          onTap: () => setState(() {
                            _selectedCategory = cat;
                            _focusedDepthIndex = 0;
                          }),
                          hoverLift: 2,
                          hoverScale: 1.03,
                          child: AnimatedContainer(
                            duration: PlayNedTokens.animDoherty,
                            curve: PlayNedTokens.animSlowInOut,
                            constraints: const BoxConstraints(minHeight: 40),
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                            decoration: isSelected
                                ? PlayNedTokens.clayDecoration(
                                    color: PlayNedTokens.brandGold,
                                    accentRim: PlayNedTokens.brandGoldBright,
                                    radius: PlayNedTokens.radiusPill,
                                    depth: 3,
                                  )
                                : BoxDecoration(
                                    color: Colors.transparent,
                                    borderRadius: BorderRadius.circular(PlayNedTokens.radiusPill),
                                  ),
                            alignment: Alignment.center,
                            child: Text(
                              cat,
                              style: GoogleFonts.fredoka(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: isSelected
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

            // View Mode Toggle: 3D Depth Stack vs Grid
            Container(
              padding: const EdgeInsets.all(5),
              decoration: PlayNedTokens.neuDecoration(
                recessed: true,
                radius: PlayNedTokens.radiusPill,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _ViewModePill(
                    label: '3D Stack',
                    icon: Icons.layers_rounded,
                    selected: _useDepthCarousel,
                    onTap: () => setState(() => _useDepthCarousel = true),
                  ),
                  const SizedBox(width: 4),
                  _ViewModePill(
                    label: 'Grid',
                    icon: Icons.grid_view_rounded,
                    selected: !_useDepthCarousel,
                    onTap: () => setState(() => _useDepthCarousel = false),
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: PlayNedTokens.space24),

        if (_useDepthCarousel && filteredGames.isNotEmpty) ...[
          // 3D DepthCarousel Games Stage
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: PlayNedTokens.space16),
            decoration: PlayNedTokens.neuDecoration(
              recessed: true,
              color: PlayNedTokens.surfaceRecessed,
              radius: PlayNedTokens.radiusXl,
              accentBorder: focusedGame?.accentColor.withOpacity(0.45),
            ),
            child: DepthCarousel<GameMetadata>(
              items: filteredGames,
              cardWidth: 300,
              cardHeight: 370,
              radius: PlayNedTokens.radiusLg,
              tint: const Color(0xFF05060A),
              depth: 220,
              spread: 90,
              tilt: 22,
              tiltDirection: AxisDirection.right,
              perspective: 1400,
              visibleCards: 4,
              falloff: 0.2,
              blur: 6,
              duration: const Duration(milliseconds: 700),
              loop: true,
              showControls: true,
              showIndicators: true,
              onChange: (idx, _) => setState(() => _focusedDepthIndex = idx),
              onFocusedCardTap: (_, game) => _openGame(game),
              itemBuilder: (context, game, index, isFocused) {
                return PlayNedGameCard(
                  game: game,
                  onPlayPressed: () => _openGame(game),
                );
              },
            ),
          ),

          if (focusedGame != null) ...[
            const SizedBox(height: PlayNedTokens.space16),
            ArcMotionSwitcher(
              arcHeight: 8,
              child: Container(
                key: ValueKey('focused-deck-${focusedGame.id}'),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                decoration: PlayNedTokens.clayDecoration(
                  color: PlayNedTokens.surfaceElevated,
                  accentRim: focusedGame.accentColor,
                  radius: PlayNedTokens.radiusLg,
                  depth: 4,
                ),
                child: Wrap(
                  spacing: PlayNedTokens.space16,
                  runSpacing: PlayNedTokens.space12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(9),
                          decoration: PlayNedTokens.neuDecoration(
                            recessed: true,
                            radius: 12,
                            accentBorder: focusedGame.accentColor.withOpacity(0.6),
                          ),
                          child: Icon(focusedGame.icon,
                              size: 20, color: focusedGame.accentColor),
                        ),
                        const SizedBox(width: 12),
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${focusedGame.name}  •  ${safeFocusedIndex + 1} of ${filteredGames.length}',
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.fredoka(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w700,
                                  color: PlayNedTokens.textPrimary,
                                ),
                              ),
                              Text(
                                focusedGame.tagline,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: PlayNedTokens.bodyMuted.copyWith(fontSize: 12.5),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    PlayNedButton(
                      label: 'Open ${focusedGame.name}',
                      icon: Icons.play_arrow_rounded,
                      variant: PlayNedButtonVariant.primary,
                      customAccent: focusedGame.accentColor,
                      onPressed: () => _openGame(focusedGame),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ] else
          // Responsive Claymorphic Grid with Staggered Entrances (Principle 3)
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
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: PlayNedTokens.space20,
                  mainAxisSpacing: PlayNedTokens.space20,
                  childAspectRatio: childAspectRatio,
                ),
                itemBuilder: (context, index) {
                  final game = filteredGames[index];
                  return PlayNedGameCard(game: game)
                      .animate()
                      .fadeIn(
                        delay: Duration(milliseconds: (index * 35).clamp(0, 280)),
                        duration: PlayNedTokens.animDoherty,
                        curve: PlayNedTokens.animSlowInOut,
                      )
                      .slideY(begin: 0.06, end: 0);
                },
              );
            },
          ),
      ],
    );
  }

  // --- 5. ABOUT THE PLAYNED PLATFORM ---
  Widget _buildAboutPlatformSection(BuildContext context) {
    const pillars = [
      (
        icon: Icons.extension_rounded,
        color: PlayNedTokens.brandGold,
        title: '15+ Handcrafted Classics',
        body:
            'From Classic 1–25 Bingo and 0–6 Hand Cricket to Quoridor, Pentago, Bluff, and DeepDive trivia—all inside one cohesive arcade.',
      ),
      (
        icon: Icons.devices_rounded,
        color: PlayNedTokens.brandElectric,
        title: 'Play Online, AI, or Pass & Play',
        body:
            'Every table supports instant WebSocket multiplayer rooms, smart adaptive AI bots, and zero-setup same-device Pass & Play.',
      ),
      (
        icon: Icons.touch_app_rounded,
        color: PlayNedTokens.terracotta,
        title: 'Tactile Arcade Craft',
        body:
            'Built with physical clay depth, neumorphic controls, responsive <220ms feedback, squash-and-stretch buttons, and joyful Peak-End finishes.',
      ),
    ];

    return Container(
      key: _aboutKey,
      padding: const EdgeInsets.all(PlayNedTokens.space28),
      decoration: PlayNedTokens.neuDecoration(
        color: PlayNedTokens.surface,
        radius: PlayNedTokens.radiusXl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: "About the PlayNed platform",
            subtitle:
                "Built to feel like a physical tabletop & handheld game box—zero clutter, instant rules, shared across every screen",
          ),
          const SizedBox(height: PlayNedTokens.space24),
          LayoutBuilder(
            builder: (context, c) {
              final isWide = c.maxWidth >= PlayNedTokens.breakpointMd;
              final cards = pillars.asMap().entries.map((entry) {
                final i = entry.key;
                final p = entry.value;
                return PlayNedCard(
                  borderColor: p.color,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(11),
                        decoration: PlayNedTokens.neuDecoration(
                          recessed: true,
                          radius: 14,
                          accentBorder: p.color.withOpacity(0.55),
                        ),
                        child: Icon(p.icon, color: p.color, size: 22),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        p.title,
                        style: GoogleFonts.fredoka(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: PlayNedTokens.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        p.body,
                        style: PlayNedTokens.bodyMuted.copyWith(fontSize: 13),
                      ),
                    ],
                  ),
                )
                    .animate()
                    .fadeIn(delay: Duration(milliseconds: i * 50), duration: PlayNedTokens.animDoherty)
                    .slideY(begin: 0.05, end: 0);
              }).toList();

              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: cards
                      .map((card) => Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              child: card,
                            ),
                          ))
                      .toList(),
                );
              }
              return Column(
                children: cards
                    .map((card) => Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: card,
                        ))
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  // --- 6. DOWNLOAD APP ON YOUR DEVICE SECTION ---
  Widget _buildDownloadAppSection(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= PlayNedTokens.breakpointLg;

    return Container(
      key: _downloadKey,
      padding: EdgeInsets.all(isDesktop ? PlayNedTokens.space32 : PlayNedTokens.space20),
      decoration: PlayNedTokens.skeuoBezelDecoration(
        accent: PlayNedTokens.brandGold,
        radius: PlayNedTokens.radiusXl,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= PlayNedTokens.breakpointMd;

          final leftPitch = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: PlayNedTokens.clayDecoration(
                  color: PlayNedTokens.brandGold,
                  accentRim: PlayNedTokens.brandGoldBright,
                  radius: PlayNedTokens.radiusPill,
                  depth: 3,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.download_for_offline_rounded,
                        size: 15, color: PlayNedTokens.textInverse),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        "TAKE PLAYNED ON YOUR DEVICE",
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.fredoka(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: PlayNedTokens.textInverse,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: PlayNedTokens.space16),
              Text(
                "Download the PlayNed App",
                style: PlayNedTokens.sectionHeading.copyWith(fontSize: 32),
              ),
              const SizedBox(height: 8),
              Text(
                "Install PlayNed directly on Android, iPhone/iPad, or Desktop so every game opens fullscreen from your home screen—even offline in local Pass & Play and VS AI modes.",
                style: PlayNedTokens.bodyMuted.copyWith(fontSize: 14, height: 1.55),
              ),
              const SizedBox(height: PlayNedTokens.space20),

              // 3 Focused Download Cards (Hick's Law)
              ...AppDownloadService.targets.map((target) {
                final icon = target.target == AppDownloadTarget.androidPackage
                    ? Icons.android_rounded
                    : (target.target == AppDownloadTarget.pwaInstall
                        ? Icons.phonelink_setup_rounded
                        : Icons.laptop_windows_rounded);
                final accent = target.target == AppDownloadTarget.androidPackage
                    ? PlayNedTokens.sageGreen
                    : (target.target == AppDownloadTarget.pwaInstall
                        ? PlayNedTokens.brandGold
                        : PlayNedTokens.brandElectric);

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ClayTactileSurface(
                    onTap: () => _showDownloadDialog(target.target),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: PlayNedTokens.clayDecoration(
                        color: PlayNedTokens.surfaceElevated,
                        accentRim: accent,
                        radius: PlayNedTokens.radiusMd,
                        depth: 4,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: PlayNedTokens.neuDecoration(
                              recessed: true,
                              radius: 12,
                              accentBorder: accent.withOpacity(0.6),
                            ),
                            child: Icon(icon, color: accent, size: 22),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  target.title,
                                  style: GoogleFonts.fredoka(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: PlayNedTokens.textPrimary,
                                  ),
                                ),
                                Text(
                                  target.subtitle,
                                  style: PlayNedTokens.bodyMuted.copyWith(fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(Icons.arrow_forward_rounded, color: accent, size: 20),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          );

          // Skeuomorphic Physical Handheld / Mobile Device Chassis Preview
          final deviceMockup = Container(
            padding: const EdgeInsets.all(14),
            decoration: PlayNedTokens.skeuoBezelDecoration(
              accent: PlayNedTokens.brandElectric,
              radius: 34,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Earpiece & Camera Notch (Skeuomorphism)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 46,
                      height: 6,
                      decoration: PlayNedTokens.neuDecoration(
                        recessed: true,
                        radius: 6,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const SkeuoLedIndicator(color: PlayNedTokens.brandElectric, size: 7),
                  ],
                ),
                const SizedBox(height: 12),
                // Concave OLED Screen Display
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: PlayNedTokens.neuDecoration(
                    recessed: true,
                    color: PlayNedTokens.surfaceRecessed,
                    radius: 22,
                    accentBorder: PlayNedTokens.borderBright.withOpacity(0.45),
                  ),
                  child: Column(
                    children: [
                      const PlayNedLogo(size: 32, showText: true),
                      const SizedBox(height: 12),
                      Text(
                        "READY ON YOUR DEVICE",
                        style: GoogleFonts.fredoka(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: PlayNedTokens.brandGoldBright,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: [
                          _MiniAppChip(label: "Bingo 1–25", color: PlayNedTokens.accentBingo),
                          _MiniAppChip(label: "Hand Cricket", color: PlayNedTokens.accentCricket),
                          _MiniAppChip(label: "Quoridor", color: PlayNedTokens.accentQuoridor),
                          _MiniAppChip(label: "Hangman", color: PlayNedTokens.accentHangman),
                        ],
                      ),
                      const SizedBox(height: 18),
                      PlayNedButton(
                        width: double.infinity,
                        label: "Install / Download Now",
                        icon: Icons.download_rounded,
                        variant: PlayNedButtonVariant.primary,
                        customAccent: PlayNedTokens.brandGold,
                        onPressed: () => _showDownloadDialog(AppDownloadTarget.pwaInstall),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // Tactile Home Bar
                Container(
                  width: 84,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.22),
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ],
            ),
          );

          if (wide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(flex: 6, child: leftPitch),
                const SizedBox(width: PlayNedTokens.space32),
                Expanded(flex: 5, child: deviceMockup),
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              leftPitch,
              const SizedBox(height: PlayNedTokens.space24),
              deviceMockup,
            ],
          );
        },
      ),
    );
  }

  // --- 7. MULTIPLAYER SECTION ---
  Widget _buildMultiplayerSection(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(PlayNedTokens.space28),
      decoration: PlayNedTokens.clayDecoration(
        color: PlayNedTokens.surface,
        accentRim: PlayNedTokens.brandElectric,
        radius: PlayNedTokens.radiusXl,
        depth: 7,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: "Play with friends anywhere",
            subtitle: "Instant cross-platform rooms with zero downloads or configuration",
          ),
          const SizedBox(height: PlayNedTokens.space24),
          LayoutBuilder(
            builder: (context, stepConstraints) {
              final stepCards = [
                _buildFeatureItem(
                  stepNumber: "1",
                  accent: PlayNedTokens.brandGold,
                  icon: Icons.add_circle_outline_rounded,
                  title: "Host a table",
                  description:
                      "Select your game and generate a private 6-character room code instantly.",
                ),
                _buildFeatureItem(
                  stepNumber: "2",
                  accent: PlayNedTokens.brandElectric,
                  icon: Icons.share_rounded,
                  title: "Invite your circle",
                  description:
                      "Send the code or link to your friends on Android, laptop, or tablet.",
                ),
                _buildFeatureItem(
                  stepNumber: "3",
                  accent: PlayNedTokens.sageGreen,
                  icon: Icons.bolt_rounded,
                  title: "Play in real time",
                  description:
                      "Synchronized turns, live WebSocket state, and instant rematching.",
                ),
              ];

              if (stepConstraints.maxWidth >= PlayNedTokens.breakpointMd) {
                return Row(
                  children: stepCards
                      .map((c) => Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              child: c,
                            ),
                          ))
                      .toList(),
                );
              }
              return Column(
                children: stepCards
                    .map((c) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: c,
                        ))
                    .toList(),
              );
            },
          ),
          const SizedBox(height: PlayNedTokens.space24),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: PlayNedTokens.space12,
            runSpacing: PlayNedTokens.space10,
            children: [
              PlayNedButton(
                label: "Join with code",
                variant: PlayNedButtonVariant.outlined,
                customAccent: PlayNedTokens.brandElectric,
                onPressed: _showJoinRoom,
              ),
              PlayNedButton(
                label: "Start new match",
                variant: PlayNedButtonVariant.primary,
                onPressed: _showCreateRoom,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureItem({
    required String stepNumber,
    required Color accent,
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Container(
      padding: const EdgeInsets.all(PlayNedTokens.space20),
      decoration: PlayNedTokens.neuDecoration(
        recessed: true,
        radius: PlayNedTokens.radiusMd,
        accentBorder: accent.withOpacity(0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: PlayNedTokens.clayDecoration(
                  color: accent,
                  accentRim: Colors.white,
                  radius: 15,
                  depth: 3,
                ),
                child: Text(
                  stepNumber,
                  style: GoogleFonts.fredoka(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: PlayNedTokens.textInverse,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Icon(icon, size: 22, color: accent),
            ],
          ),
          const SizedBox(height: PlayNedTokens.space14),
          Text(
            title,
            style: GoogleFonts.fredoka(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: PlayNedTokens.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            style: PlayNedTokens.bodyMuted.copyWith(fontSize: 13, height: 1.45),
          ),
        ],
      ),
    );
  }

  // --- 8. WEBSITE FOOTER ---
  Widget _buildFooter(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(PlayNedTokens.space20),
      decoration: PlayNedTokens.neuDecoration(
        recessed: true,
        radius: PlayNedTokens.radiusLg,
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: PlayNedTokens.space16,
        runSpacing: PlayNedTokens.space12,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: PlayNedTokens.space12,
            runSpacing: 6,
            children: [
              const PlayNedLogo(size: 24, showText: true, fontSize: 13),
              Text(
                "Cross-platform multiplayer & tabletop arcade",
                style: GoogleFonts.nunito(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: PlayNedTokens.textMuted,
                ),
              ),
            ],
          ),
          Wrap(
            spacing: PlayNedTokens.space16,
            runSpacing: 8,
            children: [
              _FooterLink(label: "Games", onTap: () => _scrollToKey(_exploreKey)),
              _FooterLink(label: "About", onTap: () => _scrollToKey(_aboutKey)),
              _FooterLink(label: "Download App", onTap: () => _showDownloadDialog()),
              _FooterLink(label: "Settings", onTap: () => context.push('/settings')),
            ],
          ),
        ],
      ),
    );
  }
}

class _PlatformMicroBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _PlatformMicroBadge({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ClayTactileSurface(
      onTap: onTap,
      hoverLift: 2,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: PlayNedTokens.neuDecoration(
          recessed: true,
          radius: PlayNedTokens.radiusPill,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: PlayNedTokens.brandGold),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.nunito(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: PlayNedTokens.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniAppChip extends StatelessWidget {
  final String label;
  final Color color;

  const _MiniAppChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: PlayNedTokens.clayDecoration(
        color: PlayNedTokens.surfaceElevated,
        accentRim: color,
        radius: PlayNedTokens.radiusPill,
        depth: 2,
      ),
      child: Text(
        label,
        style: GoogleFonts.fredoka(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _FooterLink extends StatefulWidget {
  final String label;
  final VoidCallback onTap;

  const _FooterLink({required this.label, required this.onTap});

  @override
  State<_FooterLink> createState() => _FooterLinkState();
}

class _FooterLinkState extends State<_FooterLink> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Text(
          widget.label,
          style: GoogleFonts.fredoka(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: _isHovered ? PlayNedTokens.brandGoldBright : PlayNedTokens.textMuted,
          ),
        ),
      ),
    );
  }
}

/// Interactive Skeuomorphic Handheld Showcase using ArcMotionSwitcher (Principle 12)
class _HeroInteractiveShowcase extends StatefulWidget {
  final List<GameMetadata> games;
  final ValueChanged<GameMetadata> onGameSelect;

  const _HeroInteractiveShowcase({
    required this.games,
    required this.onGameSelect,
  });

  @override
  State<_HeroInteractiveShowcase> createState() => _HeroInteractiveShowcaseState();
}

class _HeroInteractiveShowcaseState extends State<_HeroInteractiveShowcase> {
  int _activeIndex = 0;

  @override
  Widget build(BuildContext context) {
    if (widget.games.isEmpty) return const SizedBox.shrink();
    final spotlightGames = widget.games.take(4).toList();
    final activeGame = spotlightGames[_activeIndex % spotlightGames.length];

    return Container(
      padding: const EdgeInsets.all(PlayNedTokens.space20),
      decoration: PlayNedTokens.skeuoBezelDecoration(
        accent: activeGame.accentColor,
        radius: PlayNedTokens.radiusXl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: PlayNedTokens.neuDecoration(
                  recessed: true,
                  radius: PlayNedTokens.radiusPill,
                  accentBorder: activeGame.accentColor.withOpacity(0.7),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SkeuoLedIndicator(color: activeGame.accentColor, size: 7),
                    const SizedBox(width: 7),
                    Text(
                      "Featured Spotlight",
                      style: GoogleFonts.fredoka(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                children: List.generate(
                  spotlightGames.length,
                  (idx) => GestureDetector(
                    onTap: () => setState(() => _activeIndex = idx),
                    child: AnimatedContainer(
                      duration: PlayNedTokens.animDoherty,
                      curve: PlayNedTokens.animOvershoot,
                      margin: const EdgeInsets.only(left: 6),
                      width: _activeIndex == idx ? 24 : 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: _activeIndex == idx
                            ? activeGame.accentColor
                            : PlayNedTokens.surfaceHover,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.2),
                          width: 1,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: PlayNedTokens.space16),

          // Concave Skeuomorphic Screen Housing + Parabolic Arc Transition
          Container(
            padding: const EdgeInsets.all(PlayNedTokens.space16),
            decoration: PlayNedTokens.neuDecoration(
              recessed: true,
              color: PlayNedTokens.surfaceRecessed,
              radius: PlayNedTokens.radiusMd,
              accentBorder: activeGame.accentColor.withOpacity(0.35),
            ),
            child: ArcMotionSwitcher(
              arcHeight: 14,
              child: KeyedSubtree(
                key: ValueKey(activeGame.id),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: PlayNedTokens.clayDecoration(
                            color: Color.lerp(PlayNedTokens.surfaceElevated, activeGame.accentColor, 0.25)!,
                            accentRim: activeGame.accentColor,
                            radius: 14,
                            depth: 3,
                          ),
                          child: Icon(activeGame.icon, size: 24, color: activeGame.accentColor),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                activeGame.name,
                                style: GoogleFonts.fredoka(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w700,
                                  color: PlayNedTokens.textPrimary,
                                ),
                              ),
                              Text(
                                activeGame.category,
                                style: GoogleFonts.nunito(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: activeGame.accentColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      activeGame.description,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: PlayNedTokens.bodyMuted.copyWith(height: 1.5),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            "${activeGame.minPlayers}–${activeGame.maxPlayers} Players • ~${activeGame.estimatedDurationMinutes} min",
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.nunito(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: PlayNedTokens.textMuted,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        PlayNedButton(
                          label: "Play now",
                          icon: Icons.play_arrow_rounded,
                          variant: PlayNedButtonVariant.primary,
                          customAccent: activeGame.accentColor,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          onPressed: () => widget.onGameSelect(activeGame),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Quick Play Claymorphic Card
class _QuickPlayCard extends StatelessWidget {
  final GameMetadata game;
  final VoidCallback onTap;

  const _QuickPlayCard({required this.game, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final g = game;
    return ClayTactileSurface(
      onTap: onTap,
      child: Container(
        width: 196,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: PlayNedTokens.clayDecoration(
          color: PlayNedTokens.surface,
          accentRim: g.accentColor,
          radius: PlayNedTokens.radiusMd,
          depth: 4,
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: PlayNedTokens.neuDecoration(
                recessed: true,
                radius: 10,
                accentBorder: g.accentColor.withOpacity(0.55),
              ),
              child: Icon(g.icon, size: 18, color: g.accentColor),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    g.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.fredoka(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: PlayNedTokens.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    "~${g.estimatedDurationMinutes} min",
                    style: GoogleFonts.nunito(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: PlayNedTokens.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Featured IPL Mini Auction Quick Play Card (Von Restorff gold glow)
class _FeaturedAuctionQuickCard extends StatelessWidget {
  final VoidCallback onTap;

  const _FeaturedAuctionQuickCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ClayTactileSurface(
      onTap: onTap,
      child: Container(
        width: 214,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: PlayNedTokens.clayDecoration(
          color: const Color(0xFF282012),
          accentRim: PlayNedTokens.brandGold,
          radius: PlayNedTokens.radiusMd,
          depth: 4,
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: PlayNedTokens.clayDecoration(
                color: PlayNedTokens.brandGold,
                accentRim: Colors.white,
                radius: 10,
                depth: 2,
              ),
              child: const Icon(Icons.gavel_rounded, size: 18, color: PlayNedTokens.textInverse),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "IPL Auction",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.fredoka(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: PlayNedTokens.brandGoldBright,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    "War Room • ₹120 Cr",
                    style: GoogleFonts.nunito(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: PlayNedTokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ViewModePill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ViewModePill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ClayTactileSurface(
      onTap: onTap,
      hoverLift: 2,
      child: AnimatedContainer(
        duration: PlayNedTokens.animDoherty,
        curve: PlayNedTokens.animSlowInOut,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: selected
            ? PlayNedTokens.clayDecoration(
                color: PlayNedTokens.brandElectric,
                accentRim: Colors.white,
                radius: PlayNedTokens.radiusPill,
                depth: 3,
              )
            : BoxDecoration(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(PlayNedTokens.radiusPill),
              ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: selected ? PlayNedTokens.textInverse : PlayNedTokens.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.fredoka(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: selected ? PlayNedTokens.textInverse : PlayNedTokens.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
