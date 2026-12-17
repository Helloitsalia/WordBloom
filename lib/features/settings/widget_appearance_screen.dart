import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/widget_theme.dart';
import '../../data/services/widget_service.dart';
import '../../data/services/widget_theme_preferences.dart';

enum WidgetCategory { word, streak, garden }

class WidgetAppearanceScreen extends StatefulWidget {
  const WidgetAppearanceScreen({super.key});

  @override
  State<WidgetAppearanceScreen> createState() => _WidgetAppearanceScreenState();
}

class _WidgetAppearanceScreenState extends State<WidgetAppearanceScreen> {
  WidgetCategory _category = WidgetCategory.word;

  WidgetTheme _selectedWord = WidgetTheme.themes.first;
  String _selectedGarden = 'desert_bloom';

  bool _loading = true;
  bool _saving = false;

  static const _decoratedThemes = {
    'starry_night',
    'honey_bear',
    'little_owl',
    'dragon_tales',
    'flower_field',
    'cosmic_candy',
  };

  @override
  void initState() {
    super.initState();
    _loadThemes();
  }

  Future<void> _loadThemes() async {
    try {
      final word = await WidgetThemePreferences.loadTheme();
      final garden = await WidgetService.loadGardenTheme();

      if (!mounted) return;

      setState(() {
        _selectedWord = word;
        _selectedGarden = garden;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() => _loading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not load widget themes.')),
      );
    }
  }

  Future<void> _saveThemes() async {
    setState(() => _saving = true);

    try {
      await WidgetThemePreferences.saveTheme(_selectedWord);
      await WidgetService.updateTheme(_selectedWord);

      await WidgetService.updateGardenTheme(_selectedGarden);

      if (!mounted) return;

      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;

      setState(() => _saving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save widget themes.')),
      );
    }
  }

  Widget _decoration(String id, double size) {
    return Image.asset(
      'assets/images/decor/widget_decor_$id.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
    );
  }

  Widget _categoryButton(WidgetCategory category, String label, IconData icon) {
    final selected = _category == category;

    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: _saving ? null : () => setState(() => _category = category),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFDCE7D6) : const Color(0xFFF0EDE5),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Icon(icon, color: AppColors.sageDark),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.sageDark,
                  fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _previewContainer({
    required Color background,
    required Widget child,
    bool compact = false,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 12 : 16),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(compact ? 16 : 24),
      ),
      child: child,
    );
  }

  Widget _wordPreview(WidgetTheme theme, {bool compact = false}) {
    final foreground = Color(theme.foreground);
    final accent = Color(theme.accent);

    return _previewContainer(
      background: Color(theme.background),
      compact: compact,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'WordBloom',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: accent,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (_decoratedThemes.contains(theme.id))
                _decoration(theme.id, compact ? 24 : 36),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            compact ? 'bloom' : 'serendipity',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: foreground,
              fontSize: compact ? 20 : 26,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            compact ? 'B1 · verb' : 'C1 · noun',
            style: TextStyle(color: foreground, fontSize: 11),
          ),
          if (!compact) ...[
            const SizedBox(height: 6),
            Text(
              'A happy discovery made by chance.',
              style: TextStyle(color: foreground, fontSize: 13),
            ),
          ],
        ],
      ),
    );
  }

  Widget _streakPreview() {
    const foreground = Color(0xFFC53649);

    return Center(
      child: SizedBox(
        width: 160,
        height: 160,
        child: _previewContainer(
          background: const Color(0xFFFCE7EE),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'WordBloom',
                style: TextStyle(
                  color: Color(0xFFBC5363),
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      '4',
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        color: foreground,
                      ),
                    ),
                    const SizedBox(width: 6),
                    _decoration('cherry_flame', 48),
                  ],
                ),
              ),
              const Center(
                child: Text(
                  'Day streak',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: foreground,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _gardenPreview(String theme, {bool compact = false}) {
    final blossom = theme == 'blossom_cactus';

    final background = blossom
        ? const Color(0xFFFCE7EE)
        : const Color(0xFFF3E6D3);

    final foreground = blossom
        ? const Color(0xFF85465F)
        : const Color(0xFF365A48);

    final accent = blossom ? const Color(0xFFCB83A3) : const Color(0xFF77936D);

    final preview = _previewContainer(
      background: background,
      compact: compact,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'WordBloom',
            style: TextStyle(
              color: accent,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '34',
                  style: TextStyle(
                    fontSize: compact ? 24 : 30,
                    fontWeight: FontWeight.bold,
                    color: foreground,
                  ),
                ),
                const SizedBox(width: 4),
                _decoration(theme, compact ? 30 : 44),
              ],
            ),
          ),
          Center(
            child: Text(
              'Planted',
              style: TextStyle(
                fontSize: compact ? 10 : 12,
                fontWeight: FontWeight.bold,
                color: foreground,
              ),
            ),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: 14 / 30,
              minHeight: 6,
              backgroundColor: blossom
                  ? const Color(0xFFF1C9D9)
                  : const Color(0xFFDED1B9),
              valueColor: AlwaysStoppedAnimation<Color>(accent),
            ),
          ),
          if (!compact) ...[
            const SizedBox(height: 4),
            Center(
              child: Text(
                '16 more to 50',
                style: TextStyle(fontSize: 10, color: foreground),
              ),
            ),
          ],
        ],
      ),
    );

    if (compact) return preview;

    return Center(child: SizedBox(width: 160, height: 160, child: preview));
  }

  Widget _themeTile({
    required String name,
    required bool selected,
    required Widget preview,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: _saving ? null : onTap,
      child: Column(
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                preview,
                if (selected)
                  Positioned(
                    bottom: 6,
                    right: 6,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_circle,
                        color: AppColors.sageDark,
                        size: 18,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            name,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: AppColors.sageDark,
              fontWeight: selected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _themeGrid(List<Widget> children) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 16,
      childAspectRatio: 1.15,
      children: children,
    );
  }

  Widget _categoryContent() {
    switch (_category) {
      case WidgetCategory.word:
        return Column(
          children: [
            _wordPreview(_selectedWord),
            const SizedBox(height: 12),
            Text(_selectedWord.name),
            const SizedBox(height: 24),
            _themeGrid(
              WidgetTheme.themes.map((theme) {
                return _themeTile(
                  name: theme.name,
                  selected: _selectedWord.id == theme.id,
                  preview: _wordPreview(theme, compact: true),
                  onTap: () => setState(() => _selectedWord = theme),
                );
              }).toList(),
            ),
          ],
        );

      case WidgetCategory.streak:
        return Column(
          children: [
            _streakPreview(),
            const SizedBox(height: 12),
            const Text('Cherry Flame'),
            const SizedBox(height: 20),
            const Text(
              'A little spark to keep you learning.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.sageDark),
            ),
          ],
        );

      case WidgetCategory.garden:
        return Column(
          children: [
            _gardenPreview(_selectedGarden),
            const SizedBox(height: 12),
            Text(
              _selectedGarden == 'blossom_cactus'
                  ? 'Blossom Cactus'
                  : 'Desert Bloom',
            ),
            const SizedBox(height: 24),
            _themeGrid([
              _themeTile(
                name: 'Desert Bloom',
                selected: _selectedGarden == 'desert_bloom',
                preview: _gardenPreview('desert_bloom', compact: true),
                onTap: () => setState(() => _selectedGarden = 'desert_bloom'),
              ),
              _themeTile(
                name: 'Blossom Cactus',
                selected: _selectedGarden == 'blossom_cactus',
                preview: _gardenPreview('blossom_cactus', compact: true),
                onTap: () => setState(() => _selectedGarden = 'blossom_cactus'),
              ),
            ]),
          ],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.warmCream,
      appBar: AppBar(
        title: const Text('Widget appearance'),
        backgroundColor: AppColors.warmCream,
        foregroundColor: AppColors.sageDark,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        const Text(
                          'Make it yours',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: AppColors.sageDark,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Choose a little bloom for your home screen.',
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            _categoryButton(
                              WidgetCategory.word,
                              'Daily Word',
                              Icons.auto_stories_outlined,
                            ),
                            const SizedBox(width: 8),
                            _categoryButton(
                              WidgetCategory.streak,
                              'Streak',
                              Icons.local_fire_department_outlined,
                            ),
                            const SizedBox(width: 8),
                            _categoryButton(
                              WidgetCategory.garden,
                              'Garden',
                              Icons.eco_outlined,
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          'PREVIEW',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11,
                            letterSpacing: 1.5,
                            color: AppColors.sageDark,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _categoryContent(),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        onPressed: _saving ? null : _saveThemes,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.sagePrimary,
                        ),
                        child: Text(_saving ? 'Saving...' : 'Save appearance'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
