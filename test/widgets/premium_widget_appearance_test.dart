import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordbloom/data/models/widget_theme.dart';
import 'package:wordbloom/data/services/widget_theme_policy.dart';
import 'package:wordbloom/data/services/widget_theme_preferences.dart';
import 'package:wordbloom/data/services/widget_service.dart';
import 'package:wordbloom/features/premium/debug_membership_store.dart';
import 'package:wordbloom/features/premium/entitlement_service.dart';
import 'package:wordbloom/features/settings/widget_appearance_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final previousHitTestSetting = WidgetController.hitTestWarningShouldBeFatal;

  setUpAll(() {
    WidgetController.hitTestWarningShouldBeFatal = true;
  });

  tearDownAll(() {
    WidgetController.hitTestWarningShouldBeFatal = previousHitTestSetting;
  });

  final entitlement = EntitlementService.instance;
  final fallback = WidgetThemePolicy.fallbackTheme;

  const themeKey = 'wordbloom_widget_theme';

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    entitlement.debugSetPro(false);
    WidgetThemePreferences.currentTheme.value = fallback;
    WidgetService.currentGardenTheme.value = 'desert_bloom';
  });

  tearDown(() {
    entitlement.debugSetPro(false);
    WidgetThemePreferences.currentTheme.value = fallback;
    WidgetService.currentGardenTheme.value = 'desert_bloom';
  });

  Future<void> openAppearance(WidgetTester tester, {bool isPro = false}) async {
    await DebugMembershipStore.save(isPro);
    entitlement.debugSetPro(isPro);

    await tester.binding.setSurfaceSize(const Size(400, 1800));

    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const MaterialApp(home: WidgetAppearanceScreen()));

    await tester.pumpAndSettle();
  }

  ScrollableState outerScroll(WidgetTester tester) {
    final scrollable = find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;

    return tester.state<ScrollableState>(scrollable);
  }

  Future<void> returnToTop(WidgetTester tester) async {
    outerScroll(tester).position.jumpTo(0);
    await tester.pumpAndSettle();
  }

  Future<void> selectCategory(WidgetTester tester, String name) async {
    await returnToTop(tester);

    final category = find.text(name).hitTestable();

    expect(category, findsOneWidget);

    await tester.tap(category);
    await tester.pumpAndSettle();
    await returnToTop(tester);
  }

  Future<void> selectTheme(WidgetTester tester, String name) async {
    await returnToTop(tester);

    final tile = find.descendant(
      of: find.byType(GridView),
      matching: find.text(name),
    );

    expect(tile, findsOneWidget);

    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();

    expect(tile.hitTestable(), findsOneWidget);

    await tester.tap(tile.hitTestable());
    await tester.pumpAndSettle();

    await returnToTop(tester);

    final previewName = find.text(name);

    expect(previewName, findsNWidgets(2));
  }

  FilledButton saveButton(WidgetTester tester) {
    return tester.widget<FilledButton>(find.byType(FilledButton));
  }

  group('Premium widget appearance', () {
    testWidgets('free users can see all twelve themes', (tester) async {
      await openAppearance(tester);

      for (final theme in WidgetTheme.themes) {
        expect(find.text(theme.name), findsWidgets);
      }

      expect(find.byIcon(Icons.lock_outline_rounded), findsNWidgets(6));
    });

    testWidgets('free users can preview every premium theme', (tester) async {
      await openAppearance(tester);

      for (final id in WidgetThemePolicy.premiumThemeIds) {
        final theme = WidgetTheme.fromId(id);

        await selectTheme(tester, theme.name);

        expect(find.text('Preview freely. Unlock with Pro.'), findsOneWidget);

        expect(find.text(theme.name), findsNWidgets(2));

        expect(saveButton(tester).onPressed, isNull);
      }
    });

    testWidgets('premium preview does not change active theme', (tester) async {
      await openAppearance(tester);

      await selectTheme(tester, 'Starry Night');

      expect(WidgetThemePreferences.currentTheme.value.id, fallback.id);

      final prefs = await SharedPreferences.getInstance();

      expect(prefs.containsKey(themeKey), isFalse);
    });

    testWidgets('free theme remains selectable after locked preview', (
      tester,
    ) async {
      await openAppearance(tester);

      await selectTheme(tester, 'Starry Night');

      expect(saveButton(tester).onPressed, isNull);

      await selectTheme(tester, 'Dark Academia');

      expect(saveButton(tester).onPressed, isNotNull);
      expect(find.text('Save appearance'), findsOneWidget);
    });

    testWidgets('pro users see all six premium indicators', (tester) async {
      await openAppearance(tester, isPro: true);

      expect(find.byIcon(Icons.workspace_premium_outlined), findsNWidgets(6));

      expect(find.byIcon(Icons.lock_outline_rounded), findsNothing);
    });

    testWidgets('pro users can select every premium theme', (tester) async {
      await openAppearance(tester, isPro: true);

      for (final id in WidgetThemePolicy.premiumThemeIds) {
        final theme = WidgetTheme.fromId(id);

        await selectTheme(tester, theme.name);

        expect(saveButton(tester).onPressed, isNotNull);
      }
    });

    testWidgets('pro preview does not apply automatically', (tester) async {
      await openAppearance(tester, isPro: true);

      await selectTheme(tester, 'Cosmic Candy');

      expect(WidgetThemePreferences.currentTheme.value.id, fallback.id);
    });

    testWidgets('garden remains available after locked word preview', (
      tester,
    ) async {
      await openAppearance(tester);

      await selectTheme(tester, 'Starry Night');

      expect(saveButton(tester).onPressed, isNull);

      await selectCategory(tester, 'Garden');

      expect(find.text('Desert Bloom'), findsWidgets);
      expect(find.text('Blossom Cactus'), findsWidgets);

      await selectTheme(tester, 'Blossom Cactus');

      expect(saveButton(tester).onPressed, isNotNull);
    });

    testWidgets('returning to word category discards locked preview', (
      tester,
    ) async {
      await openAppearance(tester);

      await selectTheme(tester, 'Starry Night');

      await selectCategory(tester, 'Garden');

      await selectCategory(tester, 'Daily Word');

      expect(find.text(fallback.name), findsNWidgets(2));

      expect(find.text('Preview freely. Unlock with Pro.'), findsNothing);
    });

    testWidgets('downgraded preference is preserved during garden preview', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({themeKey: 'starry_night'});

      await openAppearance(tester);

      await selectCategory(tester, 'Garden');

      await selectTheme(tester, 'Blossom Cactus');

      final preferred = await WidgetThemePreferences.loadPreferredTheme();

      expect(preferred.id, 'starry_night');

      expect(saveButton(tester).onPressed, isNotNull);
    });

    testWidgets('membership upgrade unlocks current premium preview', (
      tester,
    ) async {
      await openAppearance(tester);

      await selectTheme(tester, 'Starry Night');

      expect(saveButton(tester).onPressed, isNull);

      await DebugMembershipStore.save(true);
      entitlement.debugSetPro(true);

      await tester.pumpAndSettle();

      expect(saveButton(tester).onPressed, isNotNull);
    });

    testWidgets('membership downgrade locks current premium preview', (
      tester,
    ) async {
      await openAppearance(tester, isPro: true);

      await selectTheme(tester, 'Starry Night');

      expect(saveButton(tester).onPressed, isNotNull);

      await DebugMembershipStore.save(false);
      entitlement.debugSetPro(false);

      await tester.pumpAndSettle();

      expect(saveButton(tester).onPressed, isNull);
    });
  });
}
