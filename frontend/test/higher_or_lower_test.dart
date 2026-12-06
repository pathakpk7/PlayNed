import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hangman_reimagined/core/router/app_router.dart';
import 'package:hangman_reimagined/games/higher_or_lower/presentation/pages/higher_or_lower_game_page.dart';
import 'package:hangman_reimagined/platform/registry/game_registry.dart';

void main() {
  group('Higher or Lower Routing & Gameplay Tests', () {
    test('PlayNedGameRegistry resolves higher_or_lower and aliases', () {
      final primary = PlayNedGameRegistry.getGame('higher_or_lower');
      final aliasUnderscore = PlayNedGameRegistry.getGame('higher_lower');
      final aliasDash = PlayNedGameRegistry.getGame('higher-or-lower');

      expect(primary, isNotNull);
      expect(primary!.id, 'higher_or_lower');
      expect(primary.name, 'Higher or Lower');
      expect(aliasUnderscore?.id, 'higher_or_lower');
      expect(aliasDash?.id, 'higher_or_lower');
    });

    testWidgets('GameDetailPage launches HigherOrLowerGamePage in Local Pass & Play mode', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      appRouter.go('/games/higher_or_lower');
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            routerConfig: appRouter,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Requested game does not exist on PlayNed.'), findsNothing);
      expect(find.text('Higher or Lower'), findsWidgets);
      expect(find.text('Pass & play'), findsOneWidget);

      await tester.tap(find.text('Pass & play'));
      await tester.pumpAndSettle();

      expect(find.text('SELECT HIGHER OR LOWER MODE'), findsOneWidget);
      await tester.tap(find.text('Pass & Play (Local 1v1)'));
      await tester.pumpAndSettle();

      expect(find.byType(HigherOrLowerGamePage), findsOneWidget);
      expect(find.text('CURRENT NUMBER'), findsOneWidget);
      expect(find.text('HIGHER'), findsOneWidget);
      expect(find.text('LOWER'), findsOneWidget);
    });

    testWidgets('GameDetailPage launches HigherOrLowerGamePage in Solo vs AI mode', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      appRouter.go('/games/higher_or_lower');
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            routerConfig: appRouter,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Pass & play'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Solo vs Predictor AI'));
      await tester.pumpAndSettle();

      expect(find.byType(HigherOrLowerGamePage), findsOneWidget);
      expect(find.text('Predictor AI'), findsOneWidget);

      await tester.tap(find.text('HIGHER'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      expect(find.text('CURRENT NUMBER'), findsOneWidget);
    });
  });
}
