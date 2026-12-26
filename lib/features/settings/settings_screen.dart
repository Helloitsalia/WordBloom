import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../premium/entitlement_service.dart';

import '../../core/theme/app_colors.dart';
import '../../data/services/collection_preferences.dart';
import '../onboarding/onboarding_page.dart';
import 'widget_appearance_screen.dart';
import '../../shared/widgets/bloom_page_header.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late Future<Set<String>> _collectionsFuture;

  @override
  void initState() {
    super.initState();

    _collectionsFuture = CollectionPreferences.loadSelectedCollections();
  }

  List<String> _collectionLabels(Set<String> selected) {
    final labels = <String>[];

    if (selected.contains(CollectionPreferences.everydayEnglish)) {
      labels.add('Everyday English');
    }

    if (selected.contains(CollectionPreferences.bookworm)) {
      labels.add('Bookworm');
    }

    return labels;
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
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const WidgetAppearanceScreen()),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: AppColors.sageDark,
      ),
    );
  }

  Widget _buildChip(String label, Color foreground) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.sageBackground,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: foreground,
        ),
      ),
    );
  }

  Widget _buildSettingsCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color background,
    required Color foreground,
    required List<String> chips,
    required VoidCallback onTap,
  }) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: AppColors.sageBackground,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, color: foreground, size: 25),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: foreground,
                    size: 25,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: foreground,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                subtitle,
                style: TextStyle(fontSize: 13, color: foreground, height: 1.4),
              ),
              if (chips.isNotEmpty) ...[
                const SizedBox(height: 14),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: chips
                      .map((label) => _buildChip(label, foreground))
                      .toList(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return const BloomPageHeader(
      title: 'Settings',
      subtitle: 'Make WordBloom yours.',
    );
  }

  Widget _buildDebugMembership() {
    final entitlement = EntitlementService.instance;

    return ListenableBuilder(
      listenable: entitlement,
      builder: (context, child) {
        return Container(
          decoration: BoxDecoration(
            color: AppColors.sageCard,
            borderRadius: BorderRadius.circular(22),
          ),
          child: SwitchListTile(
            secondary: const Icon(
              Icons.workspace_premium_outlined,
              color: AppColors.sageDark,
            ),
            title: const Text('Simulate Pro membership'),
            subtitle: Text(
              entitlement.isPro
                  ? 'Current tier: Pro (debug only)'
                  : 'Current tier: Free (debug only)',
            ),
            value: entitlement.isPro,
            onChanged: (enabled) {
              entitlement.debugSetPro(enabled);
            },
          ),
        );
      },
    );
  }

  Widget _buildFooter() {
    return const Column(
      children: [
        Icon(Icons.eco_rounded, size: 30, color: AppColors.sagePrimary),
        SizedBox(height: 6),
        Text(
          'WordBloom',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w700,
            color: AppColors.sagePrimary,
          ),
        ),
        SizedBox(height: 4),
        Text(
          'Grow a little every day.',
          style: TextStyle(fontSize: 12, color: AppColors.sageSecondary),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          children: [
            _buildHeader(),
            const SizedBox(height: 28),

            _sectionTitle('Learning'),
            const SizedBox(height: 12),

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

                return _buildSettingsCard(
                  title: 'My learning collections',
                  subtitle: 'Choose the words you want to grow with.',
                  icon: Icons.auto_stories_outlined,
                  background: AppColors.sageCard,
                  foreground: AppColors.sageDark,
                  chips: _collectionLabels(selected),
                  onTap: () => _editCollections(selected),
                );
              },
            ),

            const SizedBox(height: 24),

            _sectionTitle('Personalization'),
            const SizedBox(height: 12),

            _buildSettingsCard(
              title: 'Widget appearance',
              subtitle: 'Give your home screen a little magic.',
              icon: Icons.palette_outlined,
              background: AppColors.lavender,
              foreground: AppColors.darkPlum,
              chips: const ['Daily Word', 'Streak', 'Garden'],
              onTap: _editWidgetTheme,
            ),

            if (kDebugMode) ...[
              const SizedBox(height: 24),
              _sectionTitle('Developer tools'),
              const SizedBox(height: 12),
              _buildDebugMembership(),
            ],

            const SizedBox(height: 36),
            _buildFooter(),
          ],
        ),
      ),
    );
  }
}
