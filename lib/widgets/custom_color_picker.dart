import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';

import '../core/constants/app_colors.dart';
import '../models/pen_settings.dart';
import 'pen_preview.dart';

class CustomColorPicker extends StatefulWidget {
  final Color initialColor;
  final PenSettings penSettings;

  const CustomColorPicker({
    super.key,
    required this.initialColor,
    required this.penSettings,
  });

  @override
  State<CustomColorPicker> createState() => _CustomColorPickerState();
}

class _CustomColorPickerState extends State<CustomColorPicker> {
  late Color selectedColor;

  late TextEditingController hexController;

  String? hexError;

  @override
  void initState() {
    super.initState();

    selectedColor = widget.initialColor;

    hexController = TextEditingController(text: colorToHex(selectedColor));
  }

  @override
  void dispose() {
    hexController.dispose();
    super.dispose();
  }

  // CONVERT COLOR TO HEX

  String colorToHex(Color color) {
    return '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  // UPDATE SELECTED COLOR

  void updateColor(Color color) {
    setState(() {
      selectedColor = color;

      hexController.text = colorToHex(color);

      hexError = null;
    });
  }

  // MANUAL HEX INPUT

  void updateFromHex(String value) {
    final cleaned = value.trim().replaceAll('#', '');

    if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(cleaned)) {
      setState(() {
        hexError = 'Enter a valid 6-digit HEX code';
      });

      return;
    }

    final number = int.parse(cleaned, radix: 16);

    setState(() {
      selectedColor = Color(0xFF000000 | number);

      hexError = null;
    });
  }

  // COPY HEX CODE

  Future<void> copyHex() async {
    await Clipboard.setData(ClipboardData(text: colorToHex(selectedColor)));

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('HEX code copied'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  // COLOR COMPARISON CARD

  Widget colorCard(String title, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 12, color: AppColors.mutedText),
          ),

          const SizedBox(height: 8),

          Container(
            height: 55,

            decoration: BoxDecoration(
              color: color,

              borderRadius: BorderRadius.circular(12),

              border: Border.all(color: AppColors.border),
            ),
          ),

          const SizedBox(height: 6),

          Text(colorToHex(color), style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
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

  // MAIN INTERFACE

  @override
  Widget build(BuildContext context) {
    final previewSettings = widget.penSettings.copy();

    previewSettings.color = selectedColor;

    return Container(
      width: 440,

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
            // HEADER

            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Color Studio',

                    style: TextStyle(
                      fontFamily: 'serif',
                      fontSize: 28,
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
              'A little color changes everything.',

              style: TextStyle(color: AppColors.mutedText, fontSize: 13),
            ),

            const SizedBox(height: 24),

            // COLOR PICKER
            sectionTitle('Create your color'),

            ColorPicker(
              pickerColor: selectedColor,

              onColorChanged: updateColor,

              enableAlpha: false,

              displayThumbColor: true,

              labelTypes: const [],

              pickerAreaHeightPercent: 0.65,

              pickerAreaBorderRadius: BorderRadius.circular(14),
            ),

            const SizedBox(height: 20),

            // HEX INPUT
            sectionTitle('HEX color code'),

            TextField(
              controller: hexController,

              onChanged: updateFromHex,

              textCapitalization: TextCapitalization.characters,

              maxLength: 7,

              decoration: InputDecoration(
                hintText: '#792D45',

                errorText: hexError,

                counterText: '',

                prefixIcon: const Icon(Icons.tag),

                suffixIcon: IconButton(
                  tooltip: 'Copy HEX code',

                  onPressed: copyHex,

                  icon: const Icon(Icons.copy_outlined),
                ),

                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 24),

            // COLOR COMPARISON
            sectionTitle('Color comparison'),

            Row(
              children: [
                colorCard('Current', widget.initialColor),

                const SizedBox(width: 14),

                colorCard('Selected', selectedColor),
              ],
            ),

            const SizedBox(height: 24),

            // HANDWRITING PREVIEW
            sectionTitle('Ink preview'),

            PenPreview(settings: previewSettings),

            const SizedBox(height: 24),

            const Divider(),

            const SizedBox(height: 10),

            // ACTION BUTTONS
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
                  onPressed: hexError != null
                      ? null
                      : () {
                          Navigator.pop(context, selectedColor);
                        },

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
