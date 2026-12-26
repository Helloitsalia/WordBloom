import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../shared/widgets/bloom_mascot.dart';
import 'entitlement_service.dart';

class ProUpgradeScreen extends StatelessWidget {
  const ProUpgradeScreen({super.key});

  static Future<void> open(BuildContext context) async {
    await Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => const ProUpgradeScreen()));
  }

  Widget _buildHero(bool isPro) {
    return Column(
      children: [
        SizedBox(
          width: 160,
          height: 100,
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              const BloomMascot(character: MascotCharacter.cactus, size: 82),
              const Positioned(
                top: 0,
                child: Icon(
                  Icons.workspace_premium_rounded,
                  size: 25,
                  color: Color(0xFFB98142),
                ),
              ),
              for (final sparkle in const [
                (left: 18.0, top: 20.0, size: 18.0),
                (left: 6.0, top: 58.0, size: 12.0),
                (left: 38.0, top: 4.0, size: 9.0),
                (left: 122.0, top: 22.0, size: 17.0),
                (left: 140.0, top: 58.0, size: 12.0),
                (left: 112.0, top: 5.0, size: 9.0),
              ])
                Positioned(
                  left: sparkle.left,
                  top: sparkle.top,
                  child: Icon(
                    Icons.auto_awesome,
                    size: sparkle.size,
                    color: const Color(0xFFE1B85C),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          isPro ? 'Your garden is blooming!' : 'Grow without limits!',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppColors.sageDark,
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildBenefit({
    required String title,
    required String description,
    required MascotCharacter character,
    required Color background,
    required Color foreground,
  }) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: foreground.withValues(alpha: 0.12)),
      ),
      child: Row(
        children: [
          BloomMascot(character: character, size: 26),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: foreground,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.2,
                    color: foreground,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(Icons.check_circle_outline_rounded, color: foreground, size: 14),
        ],
      ),
    );
  }

  Widget _buildPurchaseSection(bool isPro) {
    return Column(
      children: [
        if (isPro) ...[
          const Icon(
            Icons.check_circle_rounded,
            color: AppColors.sagePrimary,
            size: 32,
          ),
          const SizedBox(height: 8),
          const Text(
            'Pro membership active',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.sageDark,
            ),
          ),
        ] else ...[
          const Text(
            '\$2.99',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: AppColors.sageDark,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Pay once. Grow forever.',
            style: TextStyle(fontSize: 14, color: AppColors.sageSecondary),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: null,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 48),
                disabledBackgroundColor: AppColors.sageCard,
                disabledForegroundColor: AppColors.sageSecondary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text('Unlock Pro'),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Purchases coming soon.',
            style: TextStyle(fontSize: 12, color: AppColors.sageSecondary),
          ),
          const ExpansionTile(
            initiallyExpanded: false,
            shape: Border(),
            collapsedShape: Border(),
            tilePadding: EdgeInsets.symmetric(horizontal: 12),
            childrenPadding: EdgeInsets.only(bottom: 8),
            iconColor: AppColors.sageSecondary,
            collapsedIconColor: AppColors.sageSecondary,
            title: Text(
              'Purchase details',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppColors.sageSecondary),
            ),
            children: [
              Text(
                'WordBloom Pro is a one-time purchase that gives you '
                'lifetime access to all Pro features, with no subscriptions '
                'or recurring fees. The planned launch price is \$2.99.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.5,
                  color: AppColors.sageSecondary,
                ),
              ),
              TextButton(onPressed: null, child: Text('Restore purchase')),
            ],
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final entitlement = EntitlementService.instance;

    return Scaffold(
      backgroundColor: AppColors.sageBackground,
      appBar: AppBar(
        centerTitle: false,
        titleSpacing: 0,
        title: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  BloomMascot(character: MascotCharacter.cactus, size: 34),
                  SizedBox(width: 8),
                  Text.rich(
                    TextSpan(
                      text: 'Word',
                      style: TextStyle(
                        color: AppColors.sageDark,
                        fontSize: 25,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.8,
                      ),
                      children: [
                        TextSpan(
                          text: 'Bloom',
                          style: TextStyle(color: AppColors.sagePrimary),
                        ),
                      ],
                    ),
                    semanticsLabel: 'WordBloom',
                  ),
                ],
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFDFD0FA),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'PRO',
                  style: TextStyle(
                    color: Color(0xFF63418D),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: entitlement,
          builder: (context, child) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
              children: [
                _buildHero(entitlement.isPro),
                const SizedBox(height: 10),
                _buildBenefit(
                  title: 'Unlimited practice',
                  description: 'Learn without daily limits.',
                  character: MascotCharacter.owl,
                  background: const Color(0xFFC8DFCF),
                  foreground: const Color(0xFF355C50),
                ),
                const SizedBox(height: 6),
                _buildBenefit(
                  title: 'All widget themes',
                  description: 'Six exclusive illustrated themes.',
                  character: MascotCharacter.flower,
                  background: const Color(0xFFF8D5E4),
                  foreground: const Color(0xFF963D65),
                ),
                const SizedBox(height: 6),
                _buildBenefit(
                  title: 'More words, more often',
                  description: 'Every 3, 6, 12 or 24 hours.',
                  character: MascotCharacter.planet,
                  background: const Color(0xFFBCDDF8),
                  foreground: const Color(0xFF385D91),
                ),
                const SizedBox(height: 6),
                _buildBenefit(
                  title: 'Ad-free learning',
                  description: 'Enjoy learning without ads.',
                  character: MascotCharacter.bear,
                  background: const Color(0xFFFFDBA5),
                  foreground: const Color(0xFF80502E),
                ),
                const SizedBox(height: 12),
                _buildPurchaseSection(entitlement.isPro),
              ],
            );
          },
        ),
      ),
    );
  }
}
