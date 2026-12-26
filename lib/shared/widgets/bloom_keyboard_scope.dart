import 'package:material_ui/material_ui.dart';

class BloomKeyboardScope extends InheritedWidget {
  final bool isOpen;

  const BloomKeyboardScope({
    super.key,
    required this.isOpen,
    required super.child,
  });

  static bool isKeyboardOpen(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<BloomKeyboardScope>();

    return scope?.isOpen ?? (MediaQuery.viewInsetsOf(context).bottom > 0);
  }

  @override
  bool updateShouldNotify(BloomKeyboardScope oldWidget) {
    return oldWidget.isOpen != isOpen;
  }
}
