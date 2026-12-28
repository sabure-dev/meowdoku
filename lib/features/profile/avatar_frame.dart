import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/pets/pet_media_widgets.dart';
import '../../core/pets/pet_skin.dart';

/// Decorative ring frames available for the player's profile avatar.
enum AvatarFrame {
  classic(
    labelRu: 'Классика',
    colors: <Color>[Color(0xFFD8C2B4), Color(0xFFBFA08E)],
  ),
  gold(
    labelRu: 'Золото',
    colors: <Color>[Color(0xFFFFD54F), Color(0xFFDE9537)],
  ),
  mint(
    labelRu: 'Мята',
    colors: <Color>[Color(0xFF9BE1C1), Color(0xFF4FA29A)],
  ),
  lavender(
    labelRu: 'Лаванда',
    colors: <Color>[Color(0xFFD8B8F2), Color(0xFF7959AE)],
  ),
  sunset(
    labelRu: 'Закат',
    colors: <Color>[Color(0xFFFFB27D), Color(0xFFE06277)],
  ),
  rainbow(
    labelRu: 'Радуга',
    colors: <Color>[
      Color(0xFFF48FB1),
      Color(0xFFFFD54F),
      Color(0xFF81C784),
      Color(0xFF64B5F6),
      Color(0xFFBA68C8),
    ],
  );

  const AvatarFrame({
    required this.labelRu,
    required this.colors,
  });

  final String labelRu;
  final List<Color> colors;

  static AvatarFrame byName(String name) {
    return AvatarFrame.values.firstWhere(
      (f) => f.name == name,
      orElse: () => AvatarFrame.classic,
    );
  }
}

/// Circular profile avatar with customizable decorative frame and photo/pet.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.frame,
    required this.skin,
    this.customBytes,
    this.size = 44,
    this.borderWidth = 3.0,
  });

  final AvatarFrame frame;
  final PetSkin skin;
  final Uint8List? customBytes;
  final double size;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    final innerSize = size - borderWidth * 2;
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(borderWidth),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: frame.colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x186B4D44),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
        clipBehavior: Clip.antiAlias,
        child: customBytes != null && customBytes!.isNotEmpty
            ? Image.memory(
                customBytes!,
                width: innerSize,
                height: innerSize,
                fit: BoxFit.cover,
                gaplessPlayback: true,
              )
            : Padding(
                padding: EdgeInsets.all(innerSize * 0.08),
                child: PetHeadWidget(skin: skin, size: innerSize * 0.84),
              ),
      ),
    );
  }
}
