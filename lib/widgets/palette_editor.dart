import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../core/constants/app_colors.dart';
import '../models/color_palette.dart';
import '../models/pen_settings.dart';
import '../services/color_manager.dart';
import 'color_swatch.dart';
import 'custom_color_picker.dart';

class PaletteEditor extends StatefulWidget {
  final PenSettings penSettings;
  final ColorPalette? existingPalette;

  const PaletteEditor({
    super.key,
    required this.penSettings,
    this.existingPalette,
  });

  @override
  State<PaletteEditor> createState() => _PaletteEditorState();
}

class _PaletteEditorState extends State<PaletteEditor> {
  final manager = ColorManager.instance;

  late TextEditingController nameController;

  late List<Color> selectedColors;

  String? errorMessage;

  bool get isEditing => widget.existingPalette != null;

  @override
  void initState() {
    super.initState();

    nameController = TextEditingController(
      text: widget.existingPalette?.name ?? '',
    );

    selectedColors = List<Color>.from(widget.existingPalette?.colors ?? []);
  }

  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }

  // ADD A COLOR

  void addColor(Color color) {
    final exists = selectedColors.any(
      (existing) => manager.sameColor(existing, color),
    );

    if (exists) return;

    setState(() {
      selectedColors.add(color);
      errorMessage = null;
    });
  }

  // REMOVE A COLOR

  void removeColor(Color color) {
    setState(() {
      selectedColors.removeWhere(
        (existing) => manager.sameColor(existing, color),
      );
    });
  }

  // OPEN CUSTOM COLOR PICKER

  Future<void> createColor() async {
    final color = await showDialog<Color>(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(20),

          child: CustomColorPicker(
            initialColor: selectedColors.isEmpty
                ? widget.penSettings.color
                : selectedColors.last,

            penSettings: widget.penSettings,
          ),
        );
      },
    );

    if (!mounted || color == null) return;

    addColor(color);
  }

  // SAVE PALETTE

  void savePalette() {
    final name = nameController.text.trim();

    if (name.isEmpty) {
      setState(() {
        errorMessage = 'Give your palette a name.';
      });

      return;
    }

    if (selectedColors.isEmpty) {
      setState(() {
        errorMessage = 'Add at least one color.';
      });

      return;
    }

    if (isEditing) {
      final id = widget.existingPalette!.id;

      manager.renamePalette(id, name);

      final oldColors = List<Color>.from(widget.existingPalette!.colors);

      for (final color in oldColors) {
        manager.removeColorFromPalette(id, color);
      }

      for (final color in selectedColors) {
        manager.addColorToPalette(id, color);
      }
    } else {
      manager.addPalette(
        ColorPalette(
          id: const Uuid().v4(),
          name: name,
          colors: List<Color>.from(selectedColors),
        ),
      );
    }

    Navigator.pop(context, true);
  }

  // SECTION TITLE

  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),

      child: Text(
        title,

        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.chocolate,
        ),
      ),
    );
  }

  // SELECTED COLOR TILE

  Widget selectedColorTile(Color color) {
    return Column(
      mainAxisSize: MainAxisSize.min,

      children: [
        InkColorSwatch(
          color: color,
          size: 44,
          onTap: () {},
          onLongPress: () {
            removeColor(color);
          },
        ),

        IconButton(
          tooltip: 'Remove color',

          onPressed: () {
            removeColor(color);
          },

          icon: const Icon(Icons.close, size: 16),
        ),
      ],
    );
  }

  // AVAILABLE COLORS

  Widget availableColors(List<Color> colors) {
    if (colors.isEmpty) {
      return const Text(
        'No colors here yet.',

        style: TextStyle(color: AppColors.mutedText, fontSize: 13),
      );
    }

    return Wrap(
      spacing: 10,
      runSpacing: 10,

      children: colors.map((color) {
        final selected = selectedColors.any(
          (existing) => manager.sameColor(existing, color),
        );

        return InkColorSwatch(
          color: color,
          selected: selected,

          onTap: () {
            if (selected) {
              removeColor(color);
            } else {
              addColor(color);
            }
          },
        );
      }).toList(),
    );
  }

  // MAIN INTERFACE

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 460,

      padding: const EdgeInsets.all(22),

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
                Expanded(
                  child: Text(
                    isEditing ? 'Edit your palette' : 'Create a palette',

                    style: const TextStyle(
                      fontFamily: 'serif',
                      fontSize: 27,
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
              'A collection of colors, uniquely yours.',

              style: TextStyle(fontSize: 13, color: AppColors.mutedText),
            ),

            const SizedBox(height: 24),

            sectionTitle('Palette name'),

            TextField(
              controller: nameController,
              maxLength: 40,

              decoration: InputDecoration(
                hintText: 'e.g. Sunday Studies',
                counterText: '',

                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 24),

            sectionTitle('Your colors (${selectedColors.length})'),

            if (selectedColors.isEmpty)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),

                child: Text(
                  'Choose colors below or create your own.',

                  style: TextStyle(color: AppColors.mutedText),
                ),
              ),

            Wrap(
              spacing: 10,
              runSpacing: 8,

              children: selectedColors.map(selectedColorTile).toList(),
            ),

            OutlinedButton.icon(
              onPressed: createColor,

              icon: const Icon(Icons.add_circle_outline),

              label: const Text('Create custom color'),
            ),

            const SizedBox(height: 24),

            sectionTitle('Favorite colors'),

            availableColors(manager.favoriteColors),

            const SizedBox(height: 24),

            sectionTitle('Recently used'),

            availableColors(manager.recentColors),

            const SizedBox(height: 24),

            sectionTitle('Explore curated palettes'),

            ...ColorPalette.defaults().map((palette) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 18),

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Text(
                      palette.name,

                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),

                    const SizedBox(height: 10),

                    availableColors(palette.colors),
                  ],
                ),
              );
            }),

            if (errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),

                child: Text(
                  errorMessage!,

                  style: const TextStyle(color: Colors.red),
                ),
              ),

            const Divider(),

            const SizedBox(height: 10),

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
                  onPressed: savePalette,

                  icon: const Icon(Icons.check),

                  label: Text(isEditing ? 'Save changes' : 'Save palette'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
