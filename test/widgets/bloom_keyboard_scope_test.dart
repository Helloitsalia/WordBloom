import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wordbloom/shared/widgets/bloom_keyboard_scope.dart';

class _KeyboardProbe extends StatelessWidget {
  const _KeyboardProbe();

  @override
  Widget build(BuildContext context) {
    final isOpen = BloomKeyboardScope.isKeyboardOpen(context);

    return Text(isOpen ? 'Keyboard open' : 'Keyboard closed');
  }
}

void main() {
  group('BloomKeyboardScope', () {
    testWidgets('preserves keyboard visibility when local insets are removed', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: BloomKeyboardScope(
            isOpen: true,
            child: MediaQuery(data: MediaQueryData(), child: _KeyboardProbe()),
          ),
        ),
      );

      expect(find.text('Keyboard open'), findsOneWidget);
    });

    testWidgets('updates descendants when keyboard visibility changes', (
      tester,
    ) async {
      final keyboardOpen = ValueNotifier<bool>(false);
      addTearDown(keyboardOpen.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: ValueListenableBuilder<bool>(
            valueListenable: keyboardOpen,
            builder: (context, isOpen, child) {
              return BloomKeyboardScope(isOpen: isOpen, child: child!);
            },
            child: const _KeyboardProbe(),
          ),
        ),
      );

      expect(find.text('Keyboard closed'), findsOneWidget);

      keyboardOpen.value = true;
      await tester.pump();

      expect(find.text('Keyboard open'), findsOneWidget);

      keyboardOpen.value = false;
      await tester.pump();

      expect(find.text('Keyboard closed'), findsOneWidget);
    });

    testWidgets('falls back to MediaQuery when no scope exists', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(viewInsets: EdgeInsets.only(bottom: 300)),
            child: _KeyboardProbe(),
          ),
        ),
      );

      expect(find.text('Keyboard open'), findsOneWidget);

      await tester.pumpWidget(
        const MaterialApp(
          home: MediaQuery(data: MediaQueryData(), child: _KeyboardProbe()),
        ),
      );

      expect(find.text('Keyboard closed'), findsOneWidget);
    });

    testWidgets('explicit scope takes precedence over local insets', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: BloomKeyboardScope(
            isOpen: false,
            child: MediaQuery(
              data: MediaQueryData(viewInsets: EdgeInsets.only(bottom: 300)),
              child: _KeyboardProbe(),
            ),
          ),
        ),
      );

      expect(find.text('Keyboard closed'), findsOneWidget);
    });
  });
}
