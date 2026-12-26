import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/widget_theme.dart';
import '../../data/services/widget_service.dart';
import '../../data/services/widget_theme_preferences.dart';
import '../../data/services/widget_theme_policy.dart';
import '../premium/entitlement_service.dart';
import '../premium/pro_upgrade_screen.dart';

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
  bool _wordChanged = false;
  bool _gardenChanged = false;

  bool get _isPro => EntitlementService.instance.hasPremiumThemes;

  bool get _previewLocked =>
      !WidgetThemePolicy.canApply(_selectedWord.id, isPro: _isPro);

  bool get _canSave =>
      !_saving &&
      !EntitlementService.instance.isUpdatingDebugMembership &&
      !(_wordChanged && _previewLocked);

  void _membershipChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  static const _decoratedThemes = WidgetThemePolicy.premiumThemeIds;

  @override
  void initState() {
    super.initState();
    EntitlementService.instance.addListener(_membershipChanged);
    _loadThemes();
  }

  @override
  void dispose() {
    EntitlementService.instance.removeListener(_membershipChanged);
    super.dispose();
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
    if (!_canSave) return;

    setState(() => _saving = true);

    try {
      if (_wordChanged) {
        await WidgetThemePreferences.saveTheme(_selectedWord);
        await WidgetService.updateTheme(_selectedWord);
      }

      if (_gardenChanged) {
        await WidgetService.updateGardenTheme(_selectedGarden);
      }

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
      'assets/images/decor/mascot_$id.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
    );
  }

  Widget _categoryButton(WidgetCategory category, String label, IconData icon) {
    final selected = _category == category;

    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: _saving
            ? null
            : () => setState(() {
                if (category != WidgetCategory.word &&
                    _wordChanged &&
                    _previewLocked) {
                  _selectedWord = WidgetThemePreferences.currentTheme.value;
                  _wordChanged = false;
                }

                _category = category;
              }),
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

  Widget _wordPreview(WidgetTheme theme, {bool compact = false}) {
    final foreground = Color(theme.foreground);
    final accent = Color(theme.accent);
    final decorated = _decoratedThemes.contains(theme.id);

    final header = Row(
      children: [
        Text(
          'WordBloom',
          style: TextStyle(
            color: accent,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Text(
            'B1',
            style: TextStyle(
              color: foreground,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );

    final content = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        header,
        const SizedBox(height: 3),
        Text(
          'bloom',
          maxLines: 1,
          style: TextStyle(
            color: foreground,
            fontSize: compact ? 22 : 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          'To produce flowers.',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: foreground, fontSize: 11),
        ),
      ],
    );

    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Container(
          width: compact ? 165 : 261,
          height: 105,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Color(theme.background),
            borderRadius: BorderRadius.circular(16),
          ),
          child: compact
              ? Stack(
                  children: [
                    Positioned.fill(child: content),
                    if (decorated)
                      Positioned(
                        top: 0,
                        right: 0,
                        child: _decoration(theme.id, 40),
                      ),
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: content),
                    if (decorated) ...[
                      const SizedBox(width: 4),
                      _decoration(theme.id, 72),
                    ],
                  ],
                ),
        ),
      ),
    );
  }

  Widget _streakPreview() {
    const foreground = Color(0xFFC53649);

    return Center(
      child: Container(
        width: 110,
        height: 168,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: const Color(0xFFFFE9E1),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            const Text(
              '4',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: foreground,
              ),
            ),
            Expanded(child: Center(child: _decoration('cherry_flame', 94))),
            const Text(
              'Day streak',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: foreground,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _gardenPreview(String theme, {bool compact = false}) {
    final blossom = theme == 'blossom_cactus';

    final foreground = blossom
        ? const Color(0xFF85465F)
        : const Color(0xFF365A48);

    final accent = blossom ? const Color(0xFFCB83A3) : const Color(0xFF77936D);

    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Container(
          width: 110,
          height: 168,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: blossom ? const Color(0xFFFFE5F1) : const Color(0xFFEAF5D7),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              Text(
                '34',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: foreground,
                ),
              ),
              Expanded(child: Center(child: _decoration(theme, 80))),
              Text(
                'Planted',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: foreground,
                ),
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: 14 / 30,
                  minHeight: 5,
                  backgroundColor: accent.withValues(alpha: 0.25),
                  valueColor: AlwaysStoppedAnimation<Color>(accent),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '16 to 50',
                style: TextStyle(fontSize: 11, color: foreground),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _themeTile({
    required String name,
    required bool selected,
    required Widget preview,
    required VoidCallback onTap,
    bool premium = false,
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
                if (premium)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _isPro
                            ? Icons.workspace_premium_outlined
                            : Icons.lock_outline_rounded,
                        color: AppColors.sageDark,
                        size: 15,
                      ),
                    ),
                  ),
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
            if (_previewLocked) ...[
              const SizedBox(height: 8),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 16,
                    color: AppColors.sageDark,
                  ),
                  SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Preview freely. Unlock with Pro.',
                      style: TextStyle(fontSize: 12, color: AppColors.sageDark),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              TextButton.icon(
                onPressed:
                    _saving ||
                        EntitlementService.instance.isUpdatingDebugMembership
                    ? null
                    : () => ProUpgradeScreen.open(context),
                icon: const Icon(Icons.auto_awesome_rounded, size: 16),
                label: const Text('Explore WordBloom Pro'),
                style: TextButton.styleFrom(
                  backgroundColor: const Color(0xFFDFD0FA),
                  foregroundColor: const Color(0xFF63418D),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),
            _themeGrid(
              WidgetTheme.themes.map((theme) {
                return _themeTile(
                  name: theme.name,
                  selected: _selectedWord.id == theme.id,
                  preview: _wordPreview(theme, compact: true),
                  premium: WidgetThemePolicy.isPremium(theme.id),
                  onTap: () => setState(() {
                    _selectedWord = theme;
                    _wordChanged = true;
                  }),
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
                onTap: () => setState(() {
                  _selectedGarden = 'desert_bloom';
                  _gardenChanged = true;
                }),
              ),
              _themeTile(
                name: 'Blossom Cactus',
                selected: _selectedGarden == 'blossom_cactus',
                preview: _gardenPreview('blossom_cactus', compact: true),
                onTap: () => setState(() {
                  _selectedGarden = 'blossom_cactus';
                  _gardenChanged = true;
                }),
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
                        onPressed: _canSave ? _saveThemes : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.sagePrimary,
                        ),
                        child: Text(
                          _saving
                              ? 'Saving...'
                              : _wordChanged && _previewLocked
                              ? 'Pro membership required'
                              : 'Save appearance',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
