import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../premium/entitlement_service.dart';
import '../premium/pro_upgrade_screen.dart';
import '../../data/services/word_rotation_preferences.dart';
import '../../data/services/word_rotation_service.dart';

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

  late Future<WordRotationInterval> _rotationFuture;
  bool _savingRotation = false;

  @override
  void initState() {
    super.initState();

    _collectionsFuture = CollectionPreferences.loadSelectedCollections();
    _rotationFuture = WordRotationPreferences.loadPreferred();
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

  Widget _buildMembershipCard() {
    final entitlement = EntitlementService.instance;

    return ListenableBuilder(
      listenable: entitlement,
      builder: (context, child) {
        final isPro = entitlement.isPro;

        return _buildSettingsCard(
          title: 'WordBloom Pro',
          subtitle: isPro
              ? 'Your garden is blooming without limits!'
              : 'A little more magic for your learning garden.',
          icon: isPro
              ? Icons.workspace_premium_rounded
              : Icons.auto_awesome_rounded,
          background: isPro ? const Color(0xFFC8DFCF) : const Color(0xFFDFD0FA),
          foreground: isPro ? const Color(0xFF355C50) : const Color(0xFF63418D),
          chips: isPro
              ? const ['Pro active']
              : const ['Explore Pro', 'Lifetime access'],
          onTap: () {
            ProUpgradeScreen.open(context);
          },
        );
      },
    );
  }

  Widget _buildHeader() {
    return const BloomPageHeader(
      title: 'Settings',
      subtitle: 'Make WordBloom yours.',
    );
  }

  Future<void> _saveRotation(WordRotationInterval interval) async {
    final entitlement = EntitlementService.instance;

    if (!entitlement.hasCustomWordRotation ||
        entitlement.isUpdatingDebugMembership ||
        _savingRotation) {
      return;
    }

    setState(() {
      _savingRotation = true;
    });

    try {
      await WordRotationPreferences.savePreferred(
        interval,
        isPro: entitlement.isPro,
      );

      if (!mounted) return;

      setState(() {
        _rotationFuture = Future.value(interval);
      });
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save word frequency. Please try again.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _savingRotation = false;
        });
      }
    }
  }

  Widget _buildWordFrequency() {
    final entitlement = EntitlementService.instance;

    return ListenableBuilder(
      listenable: entitlement,
      builder: (context, child) {
        final isPro = entitlement.hasCustomWordRotation;

        return Material(
          color: AppColors.sageCard,
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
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
                      child: const Icon(
                        Icons.schedule_rounded,
                        color: AppColors.sageDark,
                        size: 25,
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      isPro
                          ? Icons.workspace_premium_outlined
                          : Icons.lock_outline_rounded,
                      color: AppColors.sageDark,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  'Word frequency',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.sageDark,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  isPro
                      ? 'Choose how often a new word blooms.'
                      : 'A new word every 24 hours.',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.sageDark,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                if (!isPro) ...[
                  const Row(
                    children: [
                      Icon(
                        Icons.check_circle_outline,
                        color: AppColors.sagePrimary,
                      ),
                      SizedBox(width: 10),
                      Text('Every 24 hours'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Custom frequency is a Pro feature.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.sageSecondary,
                    ),
                  ),
                ] else
                  FutureBuilder<WordRotationInterval>(
                    future: _rotationFuture,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return TextButton(
                          onPressed: () {
                            setState(() {
                              _rotationFuture =
                                  WordRotationPreferences.loadPreferred();
                            });
                          },
                          child: const Text('Try again'),
                        );
                      }

                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final selected = snapshot.data!;
                      final busy =
                          _savingRotation ||
                          entitlement.isUpdatingDebugMembership;

                      return Column(
                        children: [
                          for (final interval in WordRotationInterval.values)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              enabled: !busy,
                              leading: Icon(
                                selected == interval
                                    ? Icons.radio_button_checked
                                    : Icons.radio_button_unchecked,
                                color: AppColors.sagePrimary,
                              ),
                              title: Text(
                                'Every ${interval.hours} hours',
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: AppColors.sageDark,
                                ),
                              ),
                              subtitle: Text(
                                interval.wordsPerDay == 1
                                    ? '1 word per day'
                                    : '${interval.wordsPerDay} words per day',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.sageSecondary,
                                ),
                              ),
                              selected: selected == interval,
                              onTap: busy || selected == interval
                                  ? null
                                  : () => _saveRotation(interval),
                            ),
                          if (_savingRotation) const LinearProgressIndicator(),
                        ],
                      );
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDebugMembership() {
    final entitlement = EntitlementService.instance;

    return ListenableBuilder(
      listenable: entitlement,
      builder: (context, child) {
        return Material(
          color: AppColors.sageCard,
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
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
            onChanged: _savingRotation || entitlement.isUpdatingDebugMembership
                ? null
                : (enabled) async {
                    try {
                      await entitlement.setPersistentDebugMembership(enabled);
                    } catch (error) {
                      if (!context.mounted) return;

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Could not update debug membership.'),
                        ),
                      );
                    }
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
            const SizedBox(height: 20),

            _buildMembershipCard(),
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

            const SizedBox(height: 12),

            _buildWordFrequency(),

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
