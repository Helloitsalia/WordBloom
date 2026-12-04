
class WidgetTheme {
  final String id;
  final String name;
  final int background;
  final int foreground;
  final int accent;

  const WidgetTheme({
    required this.id,
    required this.name,
    required this.background,
    required this.foreground,
    required this.accent,
  });

  static const themes = <WidgetTheme>[
    WidgetTheme(
      id: 'original_bloom',
      name: 'Original Bloom',
      background: 0xFFDCE7D6,
      foreground: 0xFF365A48,
      accent: 0xFF70896A,
    ),
    WidgetTheme(
      id: 'dark_academia',
      name: 'Dark Academia',
      background: 0xFF302820,
      foreground: 0xFFE8D9BC,
      accent: 0xFFB69A76,
    ),
    WidgetTheme(
      id: 'cherry_blossom',
      name: 'Cherry Blossom',
      background: 0xFFF3DFE5,
      foreground: 0xFF8C5269,
      accent: 0xFFB57F93,
    ),
    WidgetTheme(
      id: 'midnight_library',
      name: 'Midnight Library',
      background: 0xFF202B3B,
      foreground: 0xFFE3E3E9,
      accent: 0xFFA8B6D0,
    ),
    WidgetTheme(
      id: 'vintage_paper',
      name: 'Vintage Paper',
      background: 0xFFEDE1C8,
      foreground: 0xFF654D35,
      accent: 0xFFA58A63,
    ),
    WidgetTheme(
      id: 'minimalist',
      name: 'Minimalist',
      background: 0xFFF1F1EF,
      foreground: 0xFF303030,
      accent: 0xFF888888,
    ),
    WidgetTheme(
      id: 'starry_night',
      name: 'Starry Night',
      background: 0xFF29234D,
      foreground: 0xFFF9E7A9,
      accent: 0xFFE1C875,
    ),
    WidgetTheme(
      id: 'honey_bear',
      name: 'Honey Bear',
      background: 0xFFFFDBA5,
      foreground: 0xFF80502E,
      accent: 0xFFB98142,
    ),
    WidgetTheme(
      id: 'little_owl',
      name: 'Little Owl',
      background: 0xFFC8DFCF,
      foreground: 0xFF355C50,
      accent: 0xFF729681,
    ),
    WidgetTheme(
      id: 'dragon_tales',
      name: 'Dragon Tales',
      background: 0xFFDFD0FA,
      foreground: 0xFF63418D,
      accent: 0xFF9576C2,
    ),
    WidgetTheme(
      id: 'flower_field',
      name: 'Flower Field',
      background: 0xFFF8D5E4,
      foreground: 0xFF963D65,
      accent: 0xFFC8799C,
    ),
    WidgetTheme(
      id: 'cosmic_candy',
      name: 'Cosmic Candy',
      background: 0xFFBCDDF8,
      foreground: 0xFF385D91,
      accent: 0xFF739ACB,
    ),
  ];

  static WidgetTheme fromId(String? id) {
    return themes.firstWhere(
      (theme) => theme.id == id,
      orElse: () => themes.first,
    );
  }
}
