import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/widget_theme.dart';
import '../../data/services/collection_preferences.dart';
import '../../data/services/widget_theme_preferences.dart';
import '../onboarding/onboarding_page.dart';
import 'widget_appearance_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late Future<Set<String>> _collectionsFuture;
  late Future<WidgetTheme> _themeFuture;

  @override
  void initState() {
    super.initState();

    _collectionsFuture = CollectionPreferences.loadSelectedCollections();

    _themeFuture = WidgetThemePreferences.loadTheme();
  }

  String _collectionLabel(Set<String> selected) {
    final labels = <String>[];

    if (selected.contains(CollectionPreferences.everydayEnglish)) {
      labels.add('Everyday English');
    }

    if (selected.contains(CollectionPreferences.bookworm)) {
      labels.add('Bookworm');
    }

    return labels.join(' & ');
  }

  Future<void> _editCollections(Set<String> selected) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (pageContext) => OnboardingPage(
          isEditing: true,
          initialSelection: selected,
          onCompleted: () {
            Navigator.of(pageContext).pop(true);
          },
        ),
      ),
    );

    if (!mounted || changed != true) return;

    setState(() {
      _collectionsFuture = CollectionPreferences.loadSelectedCollections();
    });
  }

  Future<void> _editWidgetTheme() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const WidgetAppearanceScreen()),
    );

    if (!mounted || changed != true) return;

    setState(() {
      _themeFuture = WidgetThemePreferences.loadTheme();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.warmCream,
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: AppColors.warmCream,
        foregroundColor: AppColors.sageDark,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Learning',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.sageDark,
              ),
            ),
            const SizedBox(height: 16),
            FutureBuilder<Set<String>>(
              future: _collectionsFuture,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return TextButton(
                    onPressed: () {
                      setState(() {
                        _collectionsFuture =
                            CollectionPreferences.loadSelectedCollections();
                      });
                    },
                    child: const Text('Try again'),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final selected = snapshot.data!;

                return ListTile(
                  leading: const Icon(
                    Icons.auto_stories_outlined,
                    color: AppColors.sagePrimary,
                  ),
                  title: const Text('My learning collections'),
                  subtitle: Text(_collectionLabel(selected)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _editCollections(selected),
                );
              },
            ),
            const Divider(),
            const SizedBox(height: 24),
            const Text(
              'Personalization',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.sageDark,
              ),
            ),
            const SizedBox(height: 16),
            FutureBuilder<WidgetTheme>(
              future: _themeFuture,
              builder: (context, snapshot) {
                final theme = snapshot.data ?? WidgetTheme.themes.first;

                return ListTile(
                  leading: const Icon(
                    Icons.palette_outlined,
                    color: AppColors.sagePrimary,
                  ),
                  title: const Text('Widget appearance'),
                  subtitle: Text(theme.name),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _editWidgetTheme,
                );
              },
            ),
            const Divider(),
          ],
        ),
      ),
    );
  }
}
