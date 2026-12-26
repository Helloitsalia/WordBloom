import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordbloom/data/models/widget_theme.dart';
import 'package:wordbloom/data/services/widget_theme_policy.dart';
import 'package:wordbloom/data/services/widget_theme_preferences.dart';
import 'package:wordbloom/features/premium/debug_membership_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const themeKey = 'wordbloom_widget_theme';

  final fallback = WidgetThemePolicy.fallbackTheme;
  final premium = WidgetTheme.fromId('starry_night');

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    WidgetThemePreferences.currentTheme.value = fallback;
  });

  tearDown(() {
    WidgetThemePreferences.currentTheme.value = fallback;
  });

  group('WidgetThemePreferences', () {
    test('missing preference loads fallback theme', () async {
      final theme = await WidgetThemePreferences.loadTheme();

      expect(theme.id, fallback.id);
    });

    test('free member can save all six classic themes', () async {
      final themes = WidgetThemePolicy.availableThemes(isPro: false);

      for (final theme in themes) {
        await WidgetThemePreferences.saveTheme(theme);

        final preferred = await WidgetThemePreferences.loadPreferredTheme();

        final effective = await WidgetThemePreferences.loadTheme();

        expect(preferred.id, theme.id);
        expect(effective.id, theme.id);
      }
    });

    test('free member cannot save any premium theme', () async {
      for (final id in WidgetThemePolicy.premiumThemeIds) {
        await expectLater(
          WidgetThemePreferences.saveTheme(WidgetTheme.fromId(id)),
          throwsStateError,
        );
      }

      final prefs = await SharedPreferences.getInstance();

      expect(prefs.containsKey(themeKey), isFalse);
    });

    test('rejected premium save preserves existing preference', () async {
      await WidgetThemePreferences.saveTheme(fallback);

      await expectLater(
        WidgetThemePreferences.saveTheme(premium),
        throwsStateError,
      );

      final preferred = await WidgetThemePreferences.loadPreferredTheme();

      expect(preferred.id, fallback.id);

      expect(WidgetThemePreferences.currentTheme.value.id, fallback.id);
    });

    test('pro member can save all twelve themes', () async {
      await DebugMembershipStore.save(true);

      for (final theme in WidgetTheme.themes) {
        await WidgetThemePreferences.saveTheme(theme);

        final effective = await WidgetThemePreferences.loadTheme();

        expect(effective.id, theme.id);
      }
    });

    test('downgrade preserves stored premium preference', () async {
      await DebugMembershipStore.save(true);
      await WidgetThemePreferences.saveTheme(premium);

      await DebugMembershipStore.save(false);

      final effective = await WidgetThemePreferences.loadTheme();

      final preferred = await WidgetThemePreferences.loadPreferredTheme();

      final prefs = await SharedPreferences.getInstance();

      expect(effective.id, fallback.id);
      expect(preferred.id, premium.id);
      expect(prefs.getString(themeKey), premium.id);
    });

    test('reupgrade restores preferred premium theme', () async {
      await DebugMembershipStore.save(true);
      await WidgetThemePreferences.saveTheme(premium);

      await DebugMembershipStore.save(false);
      await WidgetThemePreferences.loadTheme();

      await DebugMembershipStore.save(true);

      final restored = await WidgetThemePreferences.loadTheme();

      expect(restored.id, premium.id);
    });

    test('stored premium preference does not grant access', () async {
      SharedPreferences.setMockInitialValues({themeKey: premium.id});

      final effective = await WidgetThemePreferences.loadTheme();

      expect(effective.id, fallback.id);
    });

    test('invalid stored theme resolves to fallback', () async {
      SharedPreferences.setMockInitialValues({themeKey: 'invalid_theme'});

      final effective = await WidgetThemePreferences.loadTheme();

      expect(effective.id, fallback.id);
    });

    test('incorrect preference type resolves to fallback', () async {
      SharedPreferences.setMockInitialValues({themeKey: 123});

      final effective = await WidgetThemePreferences.loadTheme();

      expect(effective.id, fallback.id);
    });

    test('effective theme notifier updates on membership reload', () async {
      await DebugMembershipStore.save(true);
      await WidgetThemePreferences.saveTheme(premium);

      expect(WidgetThemePreferences.currentTheme.value.id, premium.id);

      await DebugMembershipStore.save(false);
      await WidgetThemePreferences.loadTheme();

      expect(WidgetThemePreferences.currentTheme.value.id, fallback.id);

      await DebugMembershipStore.save(true);
      await WidgetThemePreferences.loadTheme();

      expect(WidgetThemePreferences.currentTheme.value.id, premium.id);
    });

    test('explicit free selection replaces old premium preference', () async {
      await DebugMembershipStore.save(true);
      await WidgetThemePreferences.saveTheme(premium);

      await DebugMembershipStore.save(false);
      await WidgetThemePreferences.saveTheme(fallback);

      await DebugMembershipStore.save(true);

      final restored = await WidgetThemePreferences.loadTheme();

      expect(restored.id, fallback.id);
    });
  });
}
