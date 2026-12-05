import 'package:flutter/material.dart';

class ColorPalette {
  final String id;
  String name;
  List<Color> colors;
  final bool isBuiltIn;

  ColorPalette({
    required this.id,
    required this.name,
    required this.colors,
    this.isBuiltIn = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'colors': colors.map((color) => color.toARGB32()).toList(),
      'isBuiltIn': isBuiltIn,
    };
  }

  factory ColorPalette.fromJson(Map<String, dynamic> json) {
    return ColorPalette(
      id: json['id'] as String,
      name: json['name'] as String,
      colors: (json['colors'] as List)
          .map((value) => Color((value as num).toInt()))
          .toList(),
      isBuiltIn: json['isBuiltIn'] ?? false,
    );
  }

  static List<ColorPalette> defaults() {
    return [
      ColorPalette(
        id: 'little_notes',
        name: 'Little Notes Signature',
        isBuiltIn: true,
        colors: const [
          Color(0xFF792D45),
          Color(0xFFD991AA),
          Color(0xFF49352D),
          Color(0xFFF5D76E),
          Color(0xFFF5EBDD),
          Color(0xFFB8A5D6),
        ],
      ),
      ColorPalette(
        id: 'soft_mornings',
        name: 'Soft Mornings',
        isBuiltIn: true,
        colors: const [
          Color(0xFFF4B8C5),
          Color(0xFFF6D5B5),
          Color(0xFFF9E79F),
          Color(0xFFB9D9C3),
          Color(0xFFB8D8EB),
          Color(0xFFD4C2E8),
        ],
      ),
      ColorPalette(
        id: 'dark_academia',
        name: 'Dark Academia',
        isBuiltIn: true,
        colors: const [
          Color(0xFF382923),
          Color(0xFF704536),
          Color(0xFF702632),
          Color(0xFF46553B),
          Color(0xFFB08D57),
          Color(0xFF303D50),
        ],
      ),
      ColorPalette(
        id: 'old_money',
        name: 'Quiet Luxury',
        isBuiltIn: true,
        colors: const [
          Color(0xFF2C3E50),
          Color(0xFF556B2F),
          Color(0xFF800020),
          Color(0xFF8B7355),
          Color(0xFFB5A89A),
          Color(0xFFE8DDCB),
        ],
      ),
      ColorPalette(
        id: 'garden',
        name: 'Secret Garden',
        isBuiltIn: true,
        colors: const [
          Color(0xFF53836A),
          Color(0xFF8FAF87),
          Color(0xFFA8CBB7),
          Color(0xFFD8A7B1),
          Color(0xFFB8A5D6),
          Color(0xFFEBCCA4),
        ],
      ),
      ColorPalette(
        id: 'everyday',
        name: 'Everyday Essentials',
        isBuiltIn: true,
        colors: const [
          Color(0xFF000000),
          Color(0xFF333333),
          Color(0xFF2455A4),
          Color(0xFFB83232),
          Color(0xFF287A48),
          Color(0xFF8059A8),
        ],
      ),
      ColorPalette(
        id: 'highlighter',
        name: 'Study Highlights',
        isBuiltIn: true,
        colors: const [
          Color(0xFFFFE066),
          Color(0xFFFFA8C5),
          Color(0xFFA8E6A3),
          Color(0xFFA0D8EF),
          Color(0xFFD0B3FF),
          Color(0xFFFFC18C),
        ],
      ),
    ];
  }
}
