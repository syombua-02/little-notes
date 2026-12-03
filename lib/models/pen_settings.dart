import 'package:flutter/material.dart';

import 'ink_stroke.dart';

class PenSettings {
  final InkTool tool;

  Color color;
  double width;
  double opacity;
  bool pressureEnabled;

  PenSettings({
    required this.tool,
    required this.color,
    this.width = 3.0,
    this.opacity = 1.0,
    this.pressureEnabled = true,
  });

  String get name {
    switch (tool) {
      case InkTool.pen:
      case InkTool.ballpoint:
        return 'Ballpoint';

      case InkTool.fountain:
        return 'Fountain Pen';

      case InkTool.gel:
        return 'Gel Pen';

      case InkTool.pencil:
        return 'Pencil';

      case InkTool.brush:
        return 'Brush Pen';

      case InkTool.highlighter:
        return 'Highlighter';

      case InkTool.eraser:
        return 'Eraser';
    }
  }

  PenSettings copy() {
    return PenSettings(
      tool: tool,
      color: color,
      width: width,
      opacity: opacity,
      pressureEnabled: pressureEnabled,
    );
  }

  static Map<InkTool, PenSettings> defaults() {
    return {
      InkTool.ballpoint: PenSettings(
        tool: InkTool.ballpoint,
        color: Colors.black,
        width: 2.5,
        pressureEnabled: false,
      ),

      InkTool.fountain: PenSettings(
        tool: InkTool.fountain,
        color: const Color(0xFF49352D),
        width: 3.5,
      ),

      InkTool.gel: PenSettings(
        tool: InkTool.gel,
        color: const Color(0xFF792D45),
        width: 3.0,
        pressureEnabled: false,
      ),

      InkTool.pencil: PenSettings(
        tool: InkTool.pencil,
        color: const Color(0xFF555555),
        width: 2.0,
        pressureEnabled: false,
      ),

      InkTool.brush: PenSettings(
        tool: InkTool.brush,
        color: const Color(0xFF792D45),
        width: 5.0,
      ),

      InkTool.highlighter: PenSettings(
        tool: InkTool.highlighter,
        color: const Color(0xFFF5D76E),
        width: 15.0,
        opacity: 1.0,
        pressureEnabled: false,
      ),

      InkTool.eraser: PenSettings(
        tool: InkTool.eraser,
        color: Colors.transparent,
        width: 12.0,
        pressureEnabled: false,
      ),
    };
  }
}
