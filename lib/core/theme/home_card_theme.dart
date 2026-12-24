import 'package:material_ui/material_ui.dart';

import '../../data/models/widget_theme.dart';

class HomeCardTheme {
  final Color background;
  final Color foreground;
  final Color accent;
  final String? mascotId;

  const HomeCardTheme({
    required this.background,
    required this.foreground,
    required this.accent,
    this.mascotId,
  });

  static const double radius = 24;
  static const double padding = 14;

  static const decoratedThemes = {
    'starry_night',
    'honey_bear',
    'little_owl',
    'dragon_tales',
    'flower_field',
    'cosmic_candy',
  };

  factory HomeCardTheme.word(WidgetTheme theme) {
    return HomeCardTheme(
      background: Color(theme.background),
      foreground: Color(theme.foreground),
      accent: Color(theme.accent),
      mascotId: decoratedThemes.contains(theme.id) ? theme.id : null,
    );
  }

  factory HomeCardTheme.garden(String id) {
    final blossom = id == 'blossom_cactus';

    return HomeCardTheme(
      background: blossom ? const Color(0xFFFFE5F1) : const Color(0xFFEAF5D7),
      foreground: blossom ? const Color(0xFF85465F) : const Color(0xFF365A48),
      accent: blossom ? const Color(0xFFCB83A3) : const Color(0xFF77936D),
      mascotId: blossom ? 'blossom_cactus' : 'desert_bloom',
    );
  }

  Color get border => foreground.withValues(alpha: 0.14);

  BoxDecoration get decoration => BoxDecoration(
    color: background,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: border),
  );

  Widget mascot(double size) {
    if (mascotId == null) {
      return const SizedBox.shrink();
    }

    return Image.asset(
      'assets/images/decor/mascot_$mascotId.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
    );
  }
}
