import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/ink_stroke.dart';
import '../models/pen_settings.dart';
import 'ink_painter.dart';

class PenPreview extends StatelessWidget {
  final PenSettings settings;

  const PenPreview({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 85,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFFFFCF6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5DDD5)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final points = <Offset>[];
          final pressures = <double>[];

          for (int i = 0; i <= 100; i++) {
            final progress = i / 100;

            final x = 20 + progress * (constraints.maxWidth - 40);

            final y = 42 + math.sin(progress * math.pi * 4) * 15;

            points.add(Offset(x, y));

            pressures.add(
              settings.pressureEnabled
                  ? 0.2 + math.sin(progress * math.pi) * 0.8
                  : 0.5,
            );
          }

          return CustomPaint(
            painter: InkPainter(
              strokes: [
                InkStroke(
                  points: points,
                  pressures: pressures,
                  color: settings.color,
                  width: settings.width,
                  opacity: settings.opacity,
                  tool: settings.tool,
                ),
              ],
            ),
            child: const SizedBox.expand(),
          );
        },
      ),
    );
  }
}
