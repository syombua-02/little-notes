import 'package:flutter/material.dart';

import '../models/color_palette.dart';

class ColorManager extends ChangeNotifier {
  static final ColorManager instance = ColorManager._();

  ColorManager._();

  static const int maxRecentColors = 12;

  final List<Color> _recentColors = [];

  final List<Color> _favoriteColors = [];

  final List<ColorPalette> _customPalettes = [];

  // GETTERS

  List<Color> get recentColors => List.unmodifiable(_recentColors);

  List<Color> get favoriteColors => List.unmodifiable(_favoriteColors);

  List<ColorPalette> get customPalettes => List.unmodifiable(_customPalettes);

  List<ColorPalette> get allPalettes => [
    ...ColorPalette.defaults(),
    ..._customPalettes,
  ];

  // COMPARE COLORS

  bool sameColor(Color first, Color second) {
    return first.toARGB32() == second.toARGB32();
  }

  // RECENT COLORS

  void addRecentColor(Color color) {
    _recentColors.removeWhere((existing) => sameColor(existing, color));

    _recentColors.insert(0, color);

    if (_recentColors.length > maxRecentColors) {
      _recentColors.removeLast();
    }

    notifyListeners();
  }

  void removeRecentColor(Color color) {
    _recentColors.removeWhere((existing) => sameColor(existing, color));

    notifyListeners();
  }

  void clearRecentColors() {
    _recentColors.clear();

    notifyListeners();
  }

  // FAVORITE COLORS

  bool isFavorite(Color color) {
    return _favoriteColors.any((existing) => sameColor(existing, color));
  }

  void addFavorite(Color color) {
    if (isFavorite(color)) return;

    _favoriteColors.insert(0, color);

    notifyListeners();
  }

  void removeFavorite(Color color) {
    _favoriteColors.removeWhere((existing) => sameColor(existing, color));

    notifyListeners();
  }

  void toggleFavorite(Color color) {
    if (isFavorite(color)) {
      removeFavorite(color);
    } else {
      addFavorite(color);
    }
  }

  // CUSTOM PALETTES

  void addPalette(ColorPalette palette) {
    if (palette.isBuiltIn) return;

    if (_customPalettes.any((existing) => existing.id == palette.id)) {
      return;
    }

    _customPalettes.add(palette);

    notifyListeners();
  }

  void removePalette(String id) {
    _customPalettes.removeWhere((palette) => palette.id == id);

    notifyListeners();
  }

  void renamePalette(String id, String name) {
    final cleanedName = name.trim();

    if (cleanedName.isEmpty) return;

    for (final palette in _customPalettes) {
      if (palette.id == id) {
        palette.name = cleanedName;

        notifyListeners();
        return;
      }
    }
  }

  void addColorToPalette(String id, Color color) {
    for (final palette in _customPalettes) {
      if (palette.id == id) {
        final exists = palette.colors.any(
          (existing) => sameColor(existing, color),
        );

        if (!exists) {
          palette.colors.add(color);

          notifyListeners();
        }

        return;
      }
    }
  }

  void removeColorFromPalette(String id, Color color) {
    for (final palette in _customPalettes) {
      if (palette.id == id) {
        palette.colors.removeWhere((existing) => sameColor(existing, color));

        notifyListeners();
        return;
      }
    }
  }

  // SERIALIZATION

  Map<String, dynamic> toJson() {
    return {
      'recentColors': _recentColors.map((color) => color.toARGB32()).toList(),

      'favoriteColors': _favoriteColors
          .map((color) => color.toARGB32())
          .toList(),

      'customPalettes': _customPalettes
          .map((palette) => palette.toJson())
          .toList(),
    };
  }

  // RESTORE SAVED COLORS

  void restore(Map<String, dynamic> json) {
    _recentColors.clear();
    _favoriteColors.clear();
    _customPalettes.clear();

    final recent = json['recentColors'] as List? ?? [];

    final favorites = json['favoriteColors'] as List? ?? [];

    final palettes = json['customPalettes'] as List? ?? [];

    _recentColors.addAll(
      recent
          .take(maxRecentColors)
          .map((value) => Color((value as num).toInt())),
    );

    _favoriteColors.addAll(
      favorites.map((value) => Color((value as num).toInt())),
    );

    _customPalettes.addAll(
      palettes.map(
        (value) => ColorPalette.fromJson(Map<String, dynamic>.from(value)),
      ),
    );

    notifyListeners();
  }
}
