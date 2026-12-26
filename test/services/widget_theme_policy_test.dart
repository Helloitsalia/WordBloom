import 'package:flutter_test/flutter_test.dart';
import 'package:wordbloom/data/models/widget_theme.dart';
import 'package:wordbloom/data/services/widget_theme_policy.dart';

void main() {
  const premiumIds = {
    'starry_night',
    'honey_bear',
    'little_owl',
    'dragon_tales',
    'flower_field',
    'cosmic_candy',
  };

  group('WidgetThemePolicy', () {
    test('catalog contains twelve unique themes', () {
      expect(WidgetTheme.themes, hasLength(12));

      final ids = WidgetTheme.themes.map((theme) => theme.id).toSet();

      expect(ids, hasLength(12));
    });

    test('classifies exactly six premium themes', () {
      final premium = WidgetTheme.themes
          .where((theme) => WidgetThemePolicy.isPremium(theme.id))
          .map((theme) => theme.id)
          .toSet();

      expect(premium, premiumIds);
    });

    test('free membership has six available themes', () {
      final themes = WidgetThemePolicy.availableThemes(isPro: false);

      expect(themes, hasLength(6));

      for (final theme in themes) {
        expect(premiumIds.contains(theme.id), isFalse);
      }
    });

    test('pro membership has all twelve themes', () {
      expect(WidgetThemePolicy.availableThemes(isPro: true), hasLength(12));
    });

    test('free membership can apply every classic theme', () {
      for (final theme in WidgetTheme.themes) {
        if (!premiumIds.contains(theme.id)) {
          expect(WidgetThemePolicy.canApply(theme.id, isPro: false), isTrue);
        }
      }
    });

    test('free membership cannot apply premium themes', () {
      for (final id in premiumIds) {
        expect(WidgetThemePolicy.canApply(id, isPro: false), isFalse);
      }
    });

    test('pro membership can apply every known theme', () {
      for (final theme in WidgetTheme.themes) {
        expect(WidgetThemePolicy.canApply(theme.id, isPro: true), isTrue);
      }
    });

    test('unknown themes are rejected for both memberships', () {
      expect(
        WidgetThemePolicy.canApply('unknown_theme', isPro: false),
        isFalse,
      );

      expect(WidgetThemePolicy.canApply('unknown_theme', isPro: true), isFalse);
    });

    test('fallback theme is free', () {
      final fallback = WidgetThemePolicy.fallbackTheme;

      expect(WidgetThemePolicy.canApply(fallback.id, isPro: false), isTrue);
    });

    test('missing preference resolves to fallback', () {
      for (final isPro in [false, true]) {
        expect(
          WidgetThemePolicy.resolve(null, isPro: isPro).id,
          WidgetThemePolicy.fallbackTheme.id,
        );
      }
    });

    test('invalid preference resolves to fallback', () {
      for (final isPro in [false, true]) {
        expect(
          WidgetThemePolicy.resolve('unknown_theme', isPro: isPro).id,
          WidgetThemePolicy.fallbackTheme.id,
        );
      }
    });

    test('free preferences resolve without modification', () {
      for (final theme in WidgetTheme.themes) {
        if (!premiumIds.contains(theme.id)) {
          expect(
            WidgetThemePolicy.resolve(theme.id, isPro: false).id,
            theme.id,
          );
        }
      }
    });

    test('premium preferences fall back for free membership', () {
      for (final id in premiumIds) {
        expect(
          WidgetThemePolicy.resolve(id, isPro: false).id,
          WidgetThemePolicy.fallbackTheme.id,
        );
      }
    });

    test('premium preferences resolve for pro membership', () {
      for (final id in premiumIds) {
        expect(WidgetThemePolicy.resolve(id, isPro: true).id, id);
      }
    });

    test('downgrade and reupgrade resolve the same preference', () {
      const preferredId = 'starry_night';

      expect(
        WidgetThemePolicy.resolve(preferredId, isPro: true).id,
        preferredId,
      );

      expect(
        WidgetThemePolicy.resolve(preferredId, isPro: false).id,
        WidgetThemePolicy.fallbackTheme.id,
      );

      expect(
        WidgetThemePolicy.resolve(preferredId, isPro: true).id,
        preferredId,
      );
    });

    test('available theme collection is immutable', () {
      final themes = WidgetThemePolicy.availableThemes(isPro: true);

      expect(() => themes.clear(), throwsUnsupportedError);
    });
  });
}
