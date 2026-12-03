import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../models/ink_stroke.dart';
import '../models/pen_settings.dart';
import 'pen_preview.dart';

class PenSettingsPanel extends StatefulWidget {
  final Map<InkTool, PenSettings> settings;
  final InkTool selectedTool;
  final ValueChanged<PenSettings> onChanged;

  const PenSettingsPanel({
    super.key,
    required this.settings,
    required this.selectedTool,
    required this.onChanged,
  });

  @override
  State<PenSettingsPanel> createState() => _PenSettingsPanelState();
}

class _PenSettingsPanelState extends State<PenSettingsPanel> {
  late InkTool selectedTool;

  final List<InkTool> availableTools = [
    InkTool.ballpoint,
    InkTool.fountain,
    InkTool.gel,
    InkTool.pencil,
    InkTool.brush,
    InkTool.highlighter,
  ];

  final List<Color> colors = [
    Colors.black,
    const Color(0xFF49352D),
    const Color(0xFF792D45),
    const Color(0xFFD991AA),
    const Color(0xFF53836A),
    const Color(0xFF477C9B),
    const Color(0xFFD3A345),
    const Color(0xFF8059A8),
    const Color(0xFFD94C4C),
    const Color(0xFFF5D76E),
    const Color(0xFFA8CBB7),
    const Color(0xFFB8A5D6),
  ];

  @override
  void initState() {
    super.initState();

    selectedTool = availableTools.contains(widget.selectedTool)
        ? widget.selectedTool
        : InkTool.ballpoint;
  }

  PenSettings get currentSettings => widget.settings[selectedTool]!;

  bool get supportsPressure =>
      selectedTool == InkTool.fountain || selectedTool == InkTool.brush;

  void notifyChange() {
    widget.onChanged(currentSettings.copy());
  }

  // PEN ICONS

  IconData toolIcon(InkTool tool) {
    switch (tool) {
      case InkTool.pen:
      case InkTool.ballpoint:
        return Icons.edit_outlined;

      case InkTool.fountain:
        return Icons.draw_outlined;

      case InkTool.gel:
        return Icons.gesture;

      case InkTool.pencil:
        return Icons.create_outlined;

      case InkTool.brush:
        return Icons.brush_outlined;

      case InkTool.highlighter:
        return Icons.highlight_outlined;

      case InkTool.eraser:
        return Icons.auto_fix_normal;
    }
  }

  // PEN SELECTION CARD

  Widget buildToolCard(InkTool tool) {
    final selected = selectedTool == tool;

    final settings = widget.settings[tool]!;

    return InkWell(
      borderRadius: BorderRadius.circular(12),

      onTap: () {
        setState(() {
          selectedTool = tool;
        });

        notifyChange();
      },

      child: Container(
        width: 100,
        height: 82,

        padding: const EdgeInsets.all(8),

        decoration: BoxDecoration(
          color: selected
              ? AppColors.dustyRose.withValues(alpha: 0.25)
              : AppColors.porcelain,

          borderRadius: BorderRadius.circular(12),

          border: Border.all(
            color: selected ? AppColors.burgundy : AppColors.border,

            width: selected ? 1.5 : 1,
          ),
        ),

        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,

          children: [
            Icon(toolIcon(tool), size: 26, color: AppColors.burgundy),

            const SizedBox(height: 7),

            Text(
              settings.name,

              textAlign: TextAlign.center,

              style: TextStyle(
                fontSize: 12,

                fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // COLOR SELECTION

  Widget buildColorButton(Color color) {
    final selected = currentSettings.color == color;

    return GestureDetector(
      onTap: () {
        setState(() {
          currentSettings.color = color;
        });

        notifyChange();
      },

      child: Container(
        width: 34,
        height: 34,

        decoration: BoxDecoration(
          color: color,

          shape: BoxShape.circle,

          border: Border.all(
            color: selected ? AppColors.burgundy : AppColors.border,

            width: selected ? 3 : 1,
          ),
        ),

        child: selected
            ? Icon(
                Icons.check,
                size: 18,

                color: color.computeLuminance() < 0.4
                    ? Colors.white
                    : AppColors.chocolate,
              )
            : null,
      ),
    );
  }

  // SECTION HEADINGS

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

  // RESET PEN SETTINGS

  void resetSettings() {
    final defaults = PenSettings.defaults();

    setState(() {
      widget.settings[selectedTool] = defaults[selectedTool]!.copy();
    });

    notifyChange();
  }

  // MAIN SETTINGS PANEL

  @override
  Widget build(BuildContext context) {
    final maxWidth = selectedTool == InkTool.highlighter ? 40.0 : 15.0;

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
                    'Your writing tools',

                    style: TextStyle(
                      fontFamily: 'serif',
                      fontSize: 26,
                      color: AppColors.burgundy,
                    ),
                  ),
                ),

                IconButton(
                  tooltip: 'Close settings',

                  onPressed: () {
                    Navigator.pop(context);
                  },

                  icon: const Icon(Icons.close),
                ),
              ],
            ),

            const Text(
              'Make every little detail yours.',

              style: TextStyle(color: AppColors.mutedText, fontSize: 13),
            ),

            const SizedBox(height: 24),

            // PEN SELECTION
            sectionTitle('Writing instrument'),

            Wrap(
              spacing: 10,
              runSpacing: 10,

              children: availableTools.map(buildToolCard).toList(),
            ),

            const SizedBox(height: 24),

            // LIVE PREVIEW
            sectionTitle('Ink preview'),

            PenPreview(settings: currentSettings),

            const SizedBox(height: 24),

            // THICKNESS
            Row(
              children: [
                const Text(
                  'Thickness',

                  style: TextStyle(fontWeight: FontWeight.w600),
                ),

                const Spacer(),

                Text(currentSettings.width.toStringAsFixed(1)),
              ],
            ),

            Slider(
              value: currentSettings.width.clamp(0.5, maxWidth).toDouble(),

              min: 0.5,
              max: maxWidth,

              activeColor: AppColors.burgundy,

              onChanged: (value) {
                setState(() {
                  currentSettings.width = value;
                });

                notifyChange();
              },
            ),

            // OPACITY
            Row(
              children: [
                const Text(
                  'Opacity',

                  style: TextStyle(fontWeight: FontWeight.w600),
                ),

                const Spacer(),

                Text('${(currentSettings.opacity * 100).round()}%'),
              ],
            ),

            Slider(
              value: currentSettings.opacity,

              min: 0.1,
              max: 1.0,

              activeColor: AppColors.burgundy,

              onChanged: (value) {
                setState(() {
                  currentSettings.opacity = value;
                });

                notifyChange();
              },
            ),

            // PRESSURE SENSITIVITY
            if (supportsPressure)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,

                title: const Text('Pressure sensitivity'),

                subtitle: const Text('Vary ink thickness with S Pen pressure.'),

                value: currentSettings.pressureEnabled,

                onChanged: (value) {
                  setState(() {
                    currentSettings.pressureEnabled = value;
                  });

                  notifyChange();
                },
              ),

            const SizedBox(height: 18),

            // INK COLORS
            sectionTitle('Ink color'),

            Wrap(
              spacing: 10,
              runSpacing: 10,

              children: colors.map(buildColorButton).toList(),
            ),

            const SizedBox(height: 24),

            const Divider(),

            const SizedBox(height: 10),

            // ACTION BUTTONS
            Row(
              children: [
                TextButton.icon(
                  onPressed: resetSettings,

                  icon: const Icon(Icons.refresh),

                  label: const Text('Reset pen'),
                ),

                const Spacer(),

                ElevatedButton(
                  onPressed: () {
                    notifyChange();

                    Navigator.pop(context);
                  },

                  child: const Text('Done'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
