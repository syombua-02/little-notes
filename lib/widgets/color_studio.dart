import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../models/color_palette.dart';
import '../models/pen_settings.dart';
import '../services/color_manager.dart';
import 'color_swatch.dart';
import 'custom_color_picker.dart';
import 'palette_editor.dart';
import 'pen_preview.dart';

class ColorStudio extends StatefulWidget {
  final PenSettings penSettings;

  const ColorStudio({super.key, required this.penSettings});

  @override
  State<ColorStudio> createState() => _ColorStudioState();
}

class _ColorStudioState extends State<ColorStudio> {
  final manager = ColorManager.instance;

  late Color selectedColor;

  int selectedTab = 0;

  final tabs = ['Favorites', 'Recent', 'Palettes', 'My palettes'];

  @override
  void initState() {
    super.initState();

    selectedColor = widget.penSettings.color;

    manager.addListener(refreshStudio);
  }

  @override
  void dispose() {
    manager.removeListener(refreshStudio);
    super.dispose();
  }

  void refreshStudio() {
    if (mounted) {
      setState(() {});
    }
  }

  String colorToHex(Color color) {
    return '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  // SELECT COLOR

  void selectColor(Color color) {
    setState(() {
      selectedColor = color;
    });
  }

  // APPLY COLOR

  void applyColor() {
    manager.addRecentColor(selectedColor);

    Navigator.pop(context, selectedColor);
  }

  // CUSTOM COLOR PICKER

  Future<void> openColorPicker() async {
    final result = await showDialog<Color>(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(16),
          child: CustomColorPicker(
            initialColor: selectedColor,
            penSettings: widget.penSettings,
          ),
        );
      },
    );

    if (!mounted || result == null) return;

    selectColor(result);
  }

  // CREATE OR EDIT PALETTE

  Future<void> openPaletteEditor({ColorPalette? palette}) async {
    await showDialog<bool>(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(16),
          child: PaletteEditor(
            penSettings: widget.penSettings,
            existingPalette: palette,
          ),
        );
      },
    );
  }

  // DELETE PALETTE

  Future<void> deletePalette(ColorPalette palette) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete palette?'),
          content: Text('Remove "${palette.name}" from your collection?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    manager.removePalette(palette.id);
  }

  // COLOR SWATCHES

  Widget buildSwatches(List<Color> colors) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: colors.map((color) {
        return InkColorSwatch(
          color: color,
          size: 42,
          selected: manager.sameColor(selectedColor, color),
          isFavorite: manager.isFavorite(color),
          onTap: () {
            selectColor(color);
          },
          onLongPress: () {
            manager.toggleFavorite(color);
          },
        );
      }).toList(),
    );
  }

  // EMPTY STATE

  Widget emptyState(IconData icon, String title, String description) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Icon(icon, size: 36, color: AppColors.dustyRose),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.chocolate,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AppColors.mutedText),
          ),
        ],
      ),
    );
  }

  // PALETTE CARD

  Widget paletteCard(ColorPalette palette) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  palette.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.chocolate,
                  ),
                ),
              ),
              if (!palette.isBuiltIn)
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') {
                      openPaletteEditor(palette: palette);
                    }

                    if (value == 'delete') {
                      deletePalette(palette);
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit palette')),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text('Delete palette'),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 12),
          buildSwatches(palette.colors),
        ],
      ),
    );
  }

  // FAVORITES TAB

  Widget buildFavorites() {
    if (manager.favoriteColors.isEmpty) {
      return emptyState(
        Icons.favorite_border,
        'Your favorite colors',
        'Tap the heart beside your selected color '
            'or long-press a color swatch to save it.',
      );
    }

    return buildSwatches(manager.favoriteColors);
  }

  // RECENT COLORS TAB

  Widget buildRecent() {
    if (manager.recentColors.isEmpty) {
      return emptyState(
        Icons.history,
        'Recently used colors',
        'Your recently selected ink colors '
            'will appear here.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: manager.clearRecentColors,
            child: const Text('Clear history'),
          ),
        ),
        buildSwatches(manager.recentColors),
      ],
    );
  }

  // CURATED PALETTES TAB

  Widget buildCuratedPalettes() {
    return Column(children: ColorPalette.defaults().map(paletteCard).toList());
  }

  // CUSTOM PALETTES TAB

  Widget buildCustomPalettes() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () {
              openPaletteEditor();
            },
            icon: const Icon(Icons.add),
            label: const Text('Create a palette'),
          ),
        ),
        const SizedBox(height: 16),
        if (manager.customPalettes.isEmpty)
          emptyState(
            Icons.palette_outlined,
            'Make it yours',
            'Create personal color collections '
                'for your subjects, moods and notes.',
          ),
        ...manager.customPalettes.map(paletteCard),
      ],
    );
  }

  // ACTIVE TAB

  Widget buildTabContent() {
    switch (selectedTab) {
      case 0:
        return buildFavorites();
      case 1:
        return buildRecent();
      case 2:
        return buildCuratedPalettes();
      case 3:
        return buildCustomPalettes();
      default:
        return buildFavorites();
    }
  }

  // TAB NAVIGATION

  Widget buildTabs() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(tabs.length, (index) {
          final selected = selectedTab == index;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(tabs[index]),
              selected: selected,
              selectedColor: AppColors.dustyRose.withValues(alpha: 0.3),
              onSelected: (_) {
                setState(() {
                  selectedTab = index;
                });
              },
            ),
          );
        }),
      ),
    );
  }

  // SELECTED COLOR PANEL

  Widget buildSelectedColor() {
    final favorite = manager.isFavorite(selectedColor);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: selectedColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Selected ink',
                  style: TextStyle(color: AppColors.mutedText, fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  colorToHex(selectedColor),
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 17,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: favorite ? 'Remove from favorites' : 'Add to favorites',
            onPressed: () {
              manager.toggleFavorite(selectedColor);
            },
            icon: Icon(
              favorite ? Icons.favorite : Icons.favorite_border,
              color: AppColors.burgundy,
            ),
          ),
          IconButton(
            tooltip: 'Customize color',
            onPressed: openColorPicker,
            icon: const Icon(Icons.colorize, color: AppColors.chocolate),
          ),
        ],
      ),
    );
  }

  // MAIN INTERFACE

  @override
  Widget build(BuildContext context) {
    final previewSettings = widget.penSettings.copy();

    previewSettings.color = selectedColor;

    return Container(
      width: 500,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.ivory,
        borderRadius: BorderRadius.circular(24),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Color Studio',
                    style: TextStyle(
                      fontFamily: 'serif',
                      fontSize: 30,
                      color: AppColors.burgundy,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const Text(
              'Every thought deserves its own color.',
              style: TextStyle(color: AppColors.mutedText, fontSize: 13),
            ),
            const SizedBox(height: 20),

            buildSelectedColor(),

            const SizedBox(height: 16),

            PenPreview(settings: previewSettings),

            const SizedBox(height: 16),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: openColorPicker,
                icon: const Icon(Icons.palette_outlined),
                label: const Text('Create custom color'),
              ),
            ),

            const SizedBox(height: 20),

            buildTabs(),

            const SizedBox(height: 20),

            buildTabContent(),

            const SizedBox(height: 20),

            const Divider(),

            Row(
              children: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: const Text('Cancel'),
                ),
                const Spacer(),
                ElevatedButton.icon(
                  onPressed: applyColor,
                  icon: const Icon(Icons.check),
                  label: const Text('Use this color'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
