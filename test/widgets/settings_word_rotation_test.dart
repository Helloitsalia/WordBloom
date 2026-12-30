import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:wordbloom/features/settings/settings_screen.dart';
import 'package:wordbloom/features/premium/entitlement_service.dart';
import 'package:wordbloom/features/premium/pro_upgrade_screen.dart';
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

Future<void> tapFrequencyRow(WidgetTester tester) async {
  final row = find.text('Word frequency');

  expect(row, findsOneWidget);
  await tester.ensureVisible(row);
  await tester.tap(row);
  await tester.pumpAndSettle();
}

Future<void> openFrequencySheet(WidgetTester tester) async {
  await tapFrequencyRow(tester);

  expect(find.byType(BottomSheet), findsOneWidget);
}

Future<void> closeFrequencySheet(WidgetTester tester) async {
  final sheet = find.byType(BottomSheet);

  expect(sheet, findsOneWidget);

  Navigator.of(tester.element(sheet)).pop();
  await tester.pumpAndSettle();

  expect(sheet, findsNothing);
}

Finder frequencyTile(int hours) {
  return find.descendant(
    of: find.byType(BottomSheet),
    matching: find.widgetWithText(ListTile, 'Every $hours hours'),
  );
}

Future<void> expectSelected(WidgetTester tester, int hours) async {
  expect(find.text('Every $hours hours'), findsOneWidget);

  await openFrequencySheet(tester);

  for (final candidate in [24, 12, 6, 3]) {
    final finder = frequencyTile(candidate);

    expect(finder, findsOneWidget);

    final tile = tester.widget<ListTile>(finder);

    expect(tile.selected, candidate == hours);
  }

  await closeFrequencySheet(tester);
}

Future<void> selectFrequency(WidgetTester tester, int hours) async {
  await openFrequencySheet(tester);

  final tile = frequencyTile(hours);

  expect(tile, findsOneWidget);

  await tester.ensureVisible(tile);
  await tester.tap(tile);
  await tester.pumpAndSettle();

  expect(find.byType(BottomSheet), findsNothing);
  expect(find.text('Every $hours hours'), findsOneWidget);
}

void expectFreeLocked() {
  expect(find.text('Word frequency'), findsOneWidget);
  expect(find.text('Every 24 hours'), findsOneWidget);
  expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
  expect(find.text('Every 12 hours'), findsNothing);
  expect(find.text('Every 6 hours'), findsNothing);
  expect(find.text('Every 3 hours'), findsNothing);
  expect(find.byType(BottomSheet), findsNothing);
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

      expectFreeLocked();
    });

    testWidgets('Pro unlocks all four frequency options', (tester) async {
      await openSettings(tester);
      await toggleMembership(tester);

      expect(entitlement.isPro, isTrue);
      expect(find.byIcon(Icons.lock_outline_rounded), findsNothing);

      await openFrequencySheet(tester);

      for (final hours in [24, 12, 6, 3]) {
        expect(frequencyTile(hours), findsOneWidget);
      }

      await closeFrequencySheet(tester);
    });

    testWidgets('Pro selects 12 hours by default', (tester) async {
      await openSettings(tester);
      await toggleMembership(tester);

      await expectSelected(tester, 12);
    });

    testWidgets('all four frequency choices persist', (tester) async {
      await openSettings(tester);
      await toggleMembership(tester);

      for (final interval in WordRotationInterval.values) {
        await selectFrequency(tester, interval.hours);
        await expectSelected(tester, interval.hours);

        expect(await WordRotationPreferences.loadPreferred(), interval);
      }
    });

    testWidgets('downgrade restores locked Free frequency', (tester) async {
      await openSettings(tester);
      await toggleMembership(tester);
      await selectFrequency(tester, 3);
      await toggleMembership(tester);

      expect(entitlement.isPro, isFalse);
      expectFreeLocked();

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
      expectFreeLocked();

      await toggleMembership(tester);
      expect(entitlement.isPro, isTrue);

      await expectSelected(tester, 6);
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

      await expectSelected(tester, 3);
    });

    testWidgets('saved preference cannot unlock Free options', (tester) async {
      SharedPreferences.setMockInitialValues({
        'wordbloom_word_rotation_hours': 3,
      });

      await openSettings(tester);

      expect(entitlement.isPro, isFalse);
      expectFreeLocked();
    });

    testWidgets('locked Free frequency opens Pro upgrade screen', (
      tester,
    ) async {
      await openSettings(tester);

      expectFreeLocked();

      await tapFrequencyRow(tester);

      expect(find.byType(ProUpgradeScreen), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      expect(entitlement.isPro, isFalse);
    });

    testWidgets('dismissing selector preserves previous preference', (
      tester,
    ) async {
      await openSettings(tester);
      await toggleMembership(tester);
      await selectFrequency(tester, 6);

      final previous = await WordRotationPreferences.loadPreferred();

      await openFrequencySheet(tester);
      await closeFrequencySheet(tester);

      expect(await WordRotationPreferences.loadPreferred(), previous);

      await expectSelected(tester, 6);
    });
  });
}
