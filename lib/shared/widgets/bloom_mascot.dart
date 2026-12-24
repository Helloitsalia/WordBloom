import 'package:material_ui/material_ui.dart';

enum MascotCharacter {
  cactus('desert_bloom'),
  blossom('blossom_cactus'),
  flame('cherry_flame'),
  bear('honey_bear'),
  owl('little_owl'),
  dragon('dragon_tales'),
  moon('starry_night'),
  flower('flower_field'),
  planet('cosmic_candy'),
  leaf('leaf');

  final String assetName;

  const MascotCharacter(this.assetName);
}

class BloomMascot extends StatelessWidget {
  final MascotCharacter character;
  final double size;

  const BloomMascot({super.key, required this.character, this.size = 32});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/decor/mascot_${character.assetName}.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
    );
  }
}
