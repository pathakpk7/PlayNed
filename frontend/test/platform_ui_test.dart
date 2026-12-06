import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hangman_reimagined/core/router/app_router.dart';
import 'package:hangman_reimagined/core/theme/app_theme.dart';
import 'package:hangman_reimagined/platform/models/game_model.dart';
import 'package:hangman_reimagined/platform/presentation/pages/game_detail_page.dart';
import 'package:hangman_reimagined/platform/presentation/pages/platform_home_page.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/app_download_dialog.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/depth_carousel.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/flex_carousel.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/game_card.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/playned_components.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/playned_glyph.dart';
import 'package:hangman_reimagined/platform/presentation/widgets/playned_motion_primitives.dart';
import 'package:hangman_reimagined/platform/registry/game_registry.dart';
import 'package:hangman_reimagined/platform/services/play_frequency_service.dart';

void main() {
  group('PlayNed Claymorphic + Neumorphic + Skeuomorphic Platform Tests', () {
    testWidgets('PlatformHomePage renders complete website sections, download hub, and frequent picks on desktop',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      appRouter.go('/');
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            theme: AppTheme.darkTheme,
            routerConfig: appRouter,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PlatformHomePage), findsOneWidget);
      expect(find.text('PLAYFUL 2D ARCADE'), findsOneWidget);
      expect(find.text('⚡ ${PlayNedGameRegistry.allGames.length} GAMES READY'), findsOneWidget);
      expect(find.text('Your frequent picks'), findsOneWidget);
      expect(find.text('Quick play'), findsNothing);
      expect(find.text('About the PlayNed platform'), findsOneWidget);
      expect(find.text('Download the PlayNed App'), findsOneWidget);
      expect(find.text('Download App'), findsWidgets);
      expect(find.byType(PlayNedGlyph), findsWidgets);
      expect(find.byType(FlexCarousel<GameMetadata>), findsOneWidget);
      expect(find.byType(DepthCarousel<GameMetadata>), findsNothing);
      expect(find.byType(PlayNedGameCard), findsWidgets);
      expect(find.byType(ClayTactileSurface), findsWidgets);
      expect(find.byTooltip('Next game'), findsOneWidget);

      // Test navigating the FlexCarousel next arrow & switching to Grid view
      await tester.ensureVisible(find.byTooltip('Next game'));
      await tester.tap(find.byTooltip('Next game'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Grid'));
      await tester.tap(find.text('Grid'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Next game'), findsNothing);
    });

    testWidgets('PlatformHomePage uses FlexCarousel on tablet and DepthCarousel on mobile only',
        (tester) async {
      // Tablet viewport (>= 768px) -> FlexCarousel
      tester.view.physicalSize = const Size(820, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      appRouter.go('/');
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            theme: AppTheme.darkTheme,
            routerConfig: appRouter,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(FlexCarousel<GameMetadata>), findsOneWidget);
      expect(find.byType(DepthCarousel<GameMetadata>), findsNothing);
      expect(find.text('Quick play'), findsNothing);

      // Mobile viewport (< 768px) -> DepthCarousel only
      tester.view.physicalSize = const Size(400, 850);
      await tester.pumpAndSettle();

      expect(find.byType(PlatformHomePage), findsOneWidget);
      expect(find.text('PLAYFUL 2D ARCADE'), findsOneWidget);
      expect(find.text('Download the PlayNed App'), findsOneWidget);
      expect(find.byType(DepthCarousel<GameMetadata>), findsOneWidget);
      expect(find.byType(FlexCarousel<GameMetadata>), findsNothing);
      expect(find.byTooltip('Next slide'), findsOneWidget);
      expect(find.text('Quick play'), findsNothing);
    });

    testWidgets('Category chip filters PlatformHomePage game cards', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      appRouter.go('/');
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            theme: AppTheme.darkTheme,
            routerConfig: appRouter,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final sportsChip = find.text('Sports');
      expect(sportsChip, findsOneWidget);
      await tester.ensureVisible(sportsChip);
      await tester.tap(sportsChip);
      await tester.pumpAndSettle();

      final expectedSportsCount = PlayNedGameRegistry.allGames
          .where((g) => g.category.toLowerCase().contains('sports'))
          .length;
      expect(find.byType(PlayNedGameCard), findsNWidgets(expectedSportsCount));
    });

    testWidgets('AppDownloadDialog switches targets with ArcMotionSwitcher and shows Peak-End celebration',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: PlayNedButton(
                    label: 'Download App',
                    onPressed: () => AppDownloadDialog.show(context),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Download App'));
      await tester.pumpAndSettle();

      expect(find.text('Download PlayNed App'), findsOneWidget);
      expect(find.text('Android App (APK / TWA)'), findsOneWidget);

      await tester.tap(find.text('Desktop'));
      await tester.pumpAndSettle();
      expect(find.text('Desktop Arcade App'), findsOneWidget);

      await tester.tap(find.text('Install / Get App'));
      await tester.pumpAndSettle();

      // Peak-end celebration card renders cleanly
      expect(find.byType(PeakEndCelebrationCard), findsOneWidget);
      expect(find.text('PlayNed App Pack Ready!'), findsOneWidget);
    });

    test('PlayFrequencyNotifier tracks and surfaces most played games first', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await container.read(playFrequencyProvider.notifier).recordPlay('quoridor');
      await container.read(playFrequencyProvider.notifier).recordPlay('quoridor');
      await container.read(playFrequencyProvider.notifier).recordPlay('quoridor');
      await container.read(playFrequencyProvider.notifier).recordPlay('quoridor');
      await container.read(playFrequencyProvider.notifier).recordPlay('quoridor');

      final top = container
          .read(playFrequencyProvider.notifier)
          .topFrequentGames(PlayNedGameRegistry.allGames, limit: 4);
      expect(top.first.id, 'quoridor');
    });

    testWidgets('GameDetailPage renders clay-neu hero card and numbered rules cleanly',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      appRouter.go('/games/cricket');
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            theme: AppTheme.darkTheme,
            routerConfig: appRouter,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(GameDetailPage), findsOneWidget);
      expect(find.text('Cricket Hub'), findsWidgets);
      expect(find.text('Pass & play'), findsOneWidget);
      expect(find.text('Create online room'), findsOneWidget);
      expect(find.text('Watch how-to-play demo'), findsOneWidget);
      expect(find.text('Rules and gameplay'), findsOneWidget);
      expect(find.text('1'), findsWidgets);
    });

    testWidgets('JoinRoomDialog opens with bouncy animation and settles cleanly',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: PlayNedButton(
                    label: 'Open Join',
                    onPressed: () => showDialog(
                      context: context,
                      builder: (_) => const JoinRoomDialog(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Join'));
      await tester.pumpAndSettle();

      expect(find.text('Join a match'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Join a match'), findsNothing);
    });
  });
}
