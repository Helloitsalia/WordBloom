import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:wordbloom/features/settings/settings_screen.dart';
import 'package:wordbloom/features/premium/entitlement_service.dart';
import 'package:wordbloom/data/services/word_rotation_preferences.dart';
import 'package:wordbloom/data/services/word_rotation_service.dart';

final entitlement = EntitlementService.instance;

Future<void> openSettings(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(800, 1800));

  addTearDown(() async {
    await tester.binding.setSurfaceSize(null);
  });

  await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));

  await tester.pumpAndSettle();
}

Finder frequencyTile(int hours) {
  return find.widgetWithText(ListTile, 'Every $hours hours');
}

void expectSelected(WidgetTester tester, int hours) {
  final tile = tester.widget<ListTile>(frequencyTile(hours));

  expect(tile.selected, isTrue);
}

Future<void> selectFrequency(WidgetTester tester, int hours) async {
  final tile = frequencyTile(hours);

  await tester.ensureVisible(tile);
  await tester.tap(tile);
  await tester.pumpAndSettle();
}

Future<void> toggleMembership(WidgetTester tester) async {
  final membershipSwitch = find.byType(SwitchListTile);

  await tester.ensureVisible(membershipSwitch);
  await tester.tap(membershipSwitch);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    entitlement.debugSetPro(false);
    WordRotationPreferences.changes.value = 0;
  });

  tearDown(() {
    entitlement.debugSetPro(false);
  });

  group('Settings word frequency', () {
    testWidgets('Free displays locked 24-hour frequency', (tester) async {
      await openSettings(tester);

      expect(find.text('Word frequency'), findsOneWidget);
      expect(find.text('Every 24 hours'), findsOneWidget);

      expect(find.text('Custom frequency is a Pro feature.'), findsOneWidget);

      expect(find.text('Every 12 hours'), findsNothing);
      expect(find.text('Every 6 hours'), findsNothing);
      expect(find.text('Every 3 hours'), findsNothing);
    });

    testWidgets('Pro unlocks all four frequency options', (tester) async {
      await openSettings(tester);
      await toggleMembership(tester);

      expect(entitlement.isPro, isTrue);

      for (final hours in [24, 12, 6, 3]) {
        expect(frequencyTile(hours), findsOneWidget);
      }

      expect(find.text('Custom frequency is a Pro feature.'), findsNothing);
    });

    testWidgets('Pro selects 12 hours by default', (tester) async {
      await openSettings(tester);
      await toggleMembership(tester);

      expectSelected(tester, 12);

      for (final hours in [24, 6, 3]) {
        final tile = tester.widget<ListTile>(frequencyTile(hours));

        expect(tile.selected, isFalse);
      }
    });

    testWidgets('all four frequency choices persist', (tester) async {
      await openSettings(tester);
      await toggleMembership(tester);

      for (final interval in WordRotationInterval.values) {
        await selectFrequency(tester, interval.hours);

        expectSelected(tester, interval.hours);

        expect(await WordRotationPreferences.loadPreferred(), interval);
      }
    });

    testWidgets('downgrade restores locked Free frequency', (tester) async {
      await openSettings(tester);
      await toggleMembership(tester);
      await selectFrequency(tester, 3);

      await toggleMembership(tester);

      expect(entitlement.isPro, isFalse);
      expect(find.text('Every 24 hours'), findsOneWidget);
      expect(find.text('Every 3 hours'), findsNothing);

      expect(
        await WordRotationPreferences.loadEffective(isPro: entitlement.isPro),
        WordRotationInterval.hours24,
      );
    });

    testWidgets('re-upgrade restores previous Pro preference', (tester) async {
      await openSettings(tester);
      await toggleMembership(tester);
      await selectFrequency(tester, 6);

      await toggleMembership(tester);
      expect(entitlement.isPro, isFalse);

      await toggleMembership(tester);
      expect(entitlement.isPro, isTrue);

      expectSelected(tester, 6);
    });

    testWidgets('recreating Settings retains selected frequency', (
      tester,
    ) async {
      await openSettings(tester);
      await toggleMembership(tester);
      await selectFrequency(tester, 3);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();

      await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));

      await tester.pumpAndSettle();

      expectSelected(tester, 3);
    });

    testWidgets('saved preference cannot unlock Free options', (tester) async {
      SharedPreferences.setMockInitialValues({
        'wordbloom_word_rotation_hours': 3,
      });

      await openSettings(tester);

      expect(entitlement.isPro, isFalse);
      expect(find.text('Every 24 hours'), findsOneWidget);
      expect(find.text('Every 3 hours'), findsNothing);

      expect(find.text('Custom frequency is a Pro feature.'), findsOneWidget);
    });
  });
}
