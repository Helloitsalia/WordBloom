import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/widget_theme.dart';
import '../../data/services/widget_theme_preferences.dart';

class WidgetAppearanceScreen extends StatefulWidget {
  const WidgetAppearanceScreen({super.key});

  @override
  State<WidgetAppearanceScreen> createState() => _WidgetAppearanceScreenState();
}

class _WidgetAppearanceScreenState extends State<WidgetAppearanceScreen> {
  WidgetTheme _selected = WidgetTheme.themes.first;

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
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    try {
      final theme = await WidgetThemePreferences.loadTheme();

      if (!mounted) return;

      setState(() {
        _selected = theme;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() => _loading = false);
    }
  }

  Future<void> _saveTheme() async {
    setState(() => _saving = true);

    try {
      await WidgetThemePreferences.saveTheme(_selected);

      if (!mounted) return;

      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;

      setState(() => _saving = false);

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Could not save theme.')));
    }
  }

  Widget _decoration(WidgetTheme theme, {double size = 32}) {
    if (!_decoratedThemes.contains(theme.id)) {
      return const SizedBox.shrink();
    }

    return Image.asset(
      'assets/images/decor/widget_decor_${theme.id}.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
    );
  }

  Widget _preview(WidgetTheme theme, {bool compact = false}) {
    final foreground = Color(theme.foreground);
    final accent = Color(theme.accent);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 12 : 16),
      decoration: BoxDecoration(
        color: Color(theme.background),
        borderRadius: BorderRadius.circular(compact ? 16 : 24),
      ),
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
              _decoration(theme, size: compact ? 24 : 32),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            compact ? 'bloom' : 'serendipity',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: foreground,
              fontSize: compact ? 20 : 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            compact ? 'verb' : 'noun',
            style: TextStyle(color: foreground, fontSize: 11),
          ),
          if (!compact) ...[
            const SizedBox(height: 5),
            Text(
              'A happy discovery made by chance.',
              style: TextStyle(color: foreground, fontSize: 13),
            ),
          ],
        ],
      ),
    );
  }

  Widget _themeTile(WidgetTheme theme) {
    final selected = _selected.id == theme.id;

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: _saving ? null : () => setState(() => _selected = theme),
      child: Column(
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                _preview(theme, compact: true),
                if (selected)
                  Positioned(
                    bottom: 8,
                    right: 8,
                    child: Icon(
                      Icons.check_circle,
                      color: Color(theme.foreground),
                      size: 18,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            theme.name,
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
                        _preview(_selected),
                        const SizedBox(height: 10),
                        Text(
                          _selected.name,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppColors.sageDark,
                          ),
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          'Choose your theme',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.sageDark,
                          ),
                        ),
                        const SizedBox(height: 14),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: WidgetTheme.themes.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 16,
                                childAspectRatio: 1.15,
                              ),
                          itemBuilder: (context, index) {
                            return _themeTile(WidgetTheme.themes[index]);
                          },
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        onPressed: _saving ? null : _saveTheme,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.sagePrimary,
                        ),
                        child: Text(_saving ? 'Saving...' : 'Save theme'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
