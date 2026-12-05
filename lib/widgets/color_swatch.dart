import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';

class InkColorSwatch extends StatelessWidget {
  final Color color;
  final bool selected;
  final bool isFavorite;
  final double size;

  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const InkColorSwatch({
    super.key,
    required this.color,
    required this.onTap,
    this.selected = false,
    this.isFavorite = false,
    this.size = 38,
    this.onLongPress,
  });

  String get hexCode {
    return '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  @override
  Widget build(BuildContext context) {
    final iconColor = color.computeLuminance() < 0.4
        ? Colors.white
        : AppColors.chocolate;

    return Tooltip(
      message: hexCode,

      child: GestureDetector(
        onTap: onTap,
        onLongPress: onLongPress,

        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),

          width: size,
          height: size,

          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,

            border: Border.all(
              color: selected ? AppColors.burgundy : AppColors.border,

              width: selected ? 3 : 1,
            ),
          ),

          child: Stack(
            alignment: Alignment.center,

            children: [
              if (selected)
                Icon(Icons.check, size: size * 0.45, color: iconColor),

              if (isFavorite && !selected)
                Icon(Icons.favorite, size: size * 0.38, color: iconColor),
            ],
          ),
        ),
      ),
    );
  }
}
