import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wordbloom/features/premium/entitlement_service.dart';
import 'package:wordbloom/features/premium/pro_upgrade_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final entitlement = EntitlementService.instance;

  final previousHitTestSetting = WidgetController.hitTestWarningShouldBeFatal;

  setUpAll(() {
    WidgetController.hitTestWarningShouldBeFatal = true;
  });

  tearDownAll(() {
    WidgetController.hitTestWarningShouldBeFatal = previousHitTestSetting;
  });

  setUp(() {
    entitlement.debugSetPro(false);
  });

  tearDown(() {
    entitlement.debugSetPro(false);
  });

  Future<void> configureScreen(
    WidgetTester tester, {
    Size size = const Size(400, 850),
  }) async {
    await tester.binding.setSurfaceSize(size);

    addTearDown(() {
      return tester.binding.setSurfaceSize(null);
    });
  }

  Future<void> openScreen(WidgetTester tester, {bool isPro = false}) async {
    entitlement.debugSetPro(isPro);

    await configureScreen(tester);

    await tester.pumpWidget(const MaterialApp(home: ProUpgradeScreen()));

    await tester.pumpAndSettle();
  }

  Future<void> tapDetails(WidgetTester tester) async {
    final details = find.text('Purchase details');

    await tester.ensureVisible(details);
    await tester.pumpAndSettle();

    expect(details.hitTestable(), findsOneWidget);

    await tester.tap(details.hitTestable());
    await tester.pumpAndSettle();
  }

  group('Pro upgrade screen', () {
    testWidgets('Free membership displays lifetime pricing', (tester) async {
      await openScreen(tester);

      expect(find.text('Grow without limits!'), findsOneWidget);
      expect(find.text(r'$2.99'), findsOneWidget);
      expect(find.text('Pay once. Grow forever.'), findsOneWidget);
      expect(find.text('Unlock Pro'), findsOneWidget);
      expect(find.text('Pro membership active'), findsNothing);
    });

    testWidgets('displays all four premium benefits', (tester) async {
      await openScreen(tester);

      for (final benefit in [
        'Unlimited practice',
        'All widget themes',
        'More words, more often',
        'Ad-free learning',
      ]) {
        expect(find.text(benefit), findsOneWidget);
      }
    });

    testWidgets('purchase is disabled before billing integration', (
      tester,
    ) async {
      await openScreen(tester);

      final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Unlock Pro'),
      );

      expect(button.onPressed, isNull);

      expect(find.text('Purchases coming soon.'), findsOneWidget);

      expect(entitlement.isPro, isFalse);
    });

    testWidgets('purchase details expand and collapse', (tester) async {
      await openScreen(tester);

      final paragraph = find.textContaining(
        'WordBloom Pro is a one-time purchase',
      );

      expect(paragraph, findsNothing);

      await tapDetails(tester);

      expect(paragraph, findsOneWidget);

      await tapDetails(tester);

      expect(paragraph, findsNothing);
    });

    testWidgets('restore purchase is disabled', (tester) async {
      await openScreen(tester);

      await tapDetails(tester);

      final restore = find.widgetWithText(TextButton, 'Restore purchase');

      expect(restore, findsOneWidget);

      final button = tester.widget<TextButton>(restore);

      expect(button.onPressed, isNull);
      expect(entitlement.isPro, isFalse);
    });

    testWidgets('Pro membership replaces purchase controls', (tester) async {
      await openScreen(tester, isPro: true);

      expect(find.text('Your garden is blooming!'), findsOneWidget);

      expect(find.text('Pro membership active'), findsOneWidget);

      expect(find.text(r'$2.99'), findsNothing);
      expect(find.text('Unlock Pro'), findsNothing);
      expect(find.text('Purchase details'), findsNothing);
    });

    testWidgets('responds to membership upgrade and downgrade', (tester) async {
      await openScreen(tester);

      expect(find.text('Unlock Pro'), findsOneWidget);

      entitlement.debugSetPro(true);
      await tester.pumpAndSettle();

      expect(find.text('Pro membership active'), findsOneWidget);

      expect(find.text('Unlock Pro'), findsNothing);

      entitlement.debugSetPro(false);
      await tester.pumpAndSettle();

      expect(find.text('Unlock Pro'), findsOneWidget);
      expect(find.text(r'$2.99'), findsOneWidget);

      expect(find.text('Pro membership active'), findsNothing);
    });

    testWidgets('small screen scrolls safely and supports navigation', (
      tester,
    ) async {
      await configureScreen(tester, size: const Size(320, 568));

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              return Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () {
                      ProUpgradeScreen.open(context);
                    },
                    child: const Text('Open Pro'),
                  ),
                ),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Open Pro'));
      await tester.pumpAndSettle();

      expect(find.byType(ProUpgradeScreen), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.scrollUntilVisible(
        find.text('Purchase details'),
        100,
        scrollable: find.byType(Scrollable),
      );

      await tapDetails(tester);

      await tester.scrollUntilVisible(
        find.text('Restore purchase'),
        100,
        scrollable: find.byType(Scrollable),
      );

      await tester.pumpAndSettle();

      expect(find.text('Restore purchase').hitTestable(), findsOneWidget);

      expect(tester.takeException(), isNull);

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.text('Open Pro'), findsOneWidget);
      expect(find.byType(ProUpgradeScreen), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
