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

  Widget _buildSettingsCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color background,
    required Color foreground,
    required VoidCallback? onTap,
    bool featured = false,
    IconData trailingIcon = Icons.chevron_right_rounded,
  }) {
    return Material(
      color: featured ? background : Colors.white,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(featured ? 14 : 12),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: featured ? AppColors.sageBackground : background,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: foreground, size: 23),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: featured ? 17 : 15,
                        fontWeight: FontWeight.w700,
                        color: featured ? foreground : AppColors.sageDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.35,
                        color: featured ? foreground : AppColors.sageSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(trailingIcon, color: foreground, size: 22),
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
              ? 'Pro active - Lifetime access'
              : 'Explore Pro - Lifetime access',
          icon: isPro
              ? Icons.workspace_premium_rounded
              : Icons.auto_awesome_rounded,
          background: isPro ? const Color(0xFFC8DFCF) : const Color(0xFFDFD0FA),
          foreground: isPro ? const Color(0xFF355C50) : const Color(0xFF63418D),
          featured: true,
          onTap: () => ProUpgradeScreen.open(context),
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

  Future<void> _chooseRotation(WordRotationInterval selected) async {
    final entitlement = EntitlementService.instance;

    if (!entitlement.hasCustomWordRotation ||
        entitlement.isUpdatingDebugMembership ||
        _savingRotation) {
      return;
    }

    final choice = await showModalBottomSheet<WordRotationInterval>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: AppColors.sageBackground,
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.75,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionTitle('Word frequency'),
                  const SizedBox(height: 12),
                  for (final interval in WordRotationInterval.values)
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                      leading: Icon(
                        selected == interval
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                        color: AppColors.sagePrimary,
                      ),
                      title: Text('Every ${interval.hours} hours'),
                      subtitle: Text(
                        interval.wordsPerDay == 1
                            ? '1 word per day'
                            : '${interval.wordsPerDay} words per day',
                      ),
                      selected: selected == interval,
                      onTap: () {
                        Navigator.of(sheetContext).pop(interval);
                      },
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (!mounted || choice == null || choice == selected) return;

    await _saveRotation(choice);
  }

  Widget _buildWordFrequency() {
    final entitlement = EntitlementService.instance;

    return ListenableBuilder(
      listenable: entitlement,
      builder: (context, child) {
        final isPro = entitlement.hasCustomWordRotation;
        final busy = _savingRotation || entitlement.isUpdatingDebugMembership;

        if (!isPro) {
          return _buildSettingsCard(
            title: 'Word frequency',
            subtitle: 'Every 24 hours',
            icon: Icons.schedule_rounded,
            background: const Color(0xFFFFE1AF),
            foreground: const Color(0xFF88602E),
            trailingIcon: Icons.lock_outline_rounded,
            onTap: busy ? null : () => ProUpgradeScreen.open(context),
          );
        }

        return FutureBuilder<WordRotationInterval>(
          future: _rotationFuture,
          builder: (context, snapshot) {
            final selected = snapshot.data;
            final failed = snapshot.hasError;

            return _buildSettingsCard(
              title: 'Word frequency',
              subtitle: _savingRotation
                  ? 'Saving...'
                  : failed
                  ? 'Could not load. Try again.'
                  : selected == null
                  ? 'Loading...'
                  : 'Every ${selected.hours} hours',
              icon: Icons.schedule_rounded,
              background: const Color(0xFFFFE1AF),
              foreground: const Color(0xFF88602E),
              onTap: busy
                  ? null
                  : failed
                  ? () {
                      setState(() {
                        _rotationFuture =
                            WordRotationPreferences.loadPreferred();
                      });
                    }
                  : selected == null
                  ? null
                  : () => _chooseRotation(selected),
            );
          },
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
            const SizedBox(height: 20),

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
                  subtitle: _collectionLabels(selected).join(' - '),
                  icon: Icons.auto_stories_outlined,
                  background: const Color(0xFFCEE7B9),
                  foreground: const Color(0xFF3C6132),
                  onTap: () => _editCollections(selected),
                );
              },
            ),

            const SizedBox(height: 12),

            _buildWordFrequency(),

            const SizedBox(height: 20),

            _sectionTitle('Personalization'),
            const SizedBox(height: 12),

            _buildSettingsCard(
              title: 'Widget appearance',
              subtitle: 'Daily Word, Streak & Garden',
              icon: Icons.palette_outlined,
              background: const Color(0xFFDCD0F4),
              foreground: const Color(0xFF66518C),
              onTap: _editWidgetTheme,
            ),

            if (kDebugMode) ...[
              const SizedBox(height: 20),
              _sectionTitle('Developer tools'),
              const SizedBox(height: 12),
              _buildDebugMembership(),
            ],

            const SizedBox(height: 24),
            _buildFooter(),
          ],
        ),
      ),
    );
  }
}
