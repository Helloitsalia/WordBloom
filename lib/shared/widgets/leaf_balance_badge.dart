import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../features/garden/leaf_points_controller.dart';
import 'bloom_mascot.dart';

class LeafBalanceBadge extends StatefulWidget {
  const LeafBalanceBadge({super.key});

  @override
  State<LeafBalanceBadge> createState() => _LeafBalanceBadgeState();
}

class _LeafBalanceBadgeState extends State<LeafBalanceBadge> {
  final LeafPointsController _controller = LeafPointsController.instance;

  @override
  void initState() {
    super.initState();
    _controller.load();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, child) {
        final balance = _controller.isLoaded ? '${_controller.balance}' : '...';

        return Semantics(
          label: 'LeafPoints: $balance',
          excludeSemantics: true,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF5D7),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const BloomMascot(character: MascotCharacter.leaf, size: 34),
                const SizedBox(width: 5),
                Text(
                  balance,
                  style: const TextStyle(
                    color: AppColors.sageDark,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
