import 'package:flutter/material.dart';

enum InkTool {
  pen,
  pencil,
  highlighter,
  eraser,
  ballpoint,
  fountain,
  gel,
  brush,
}

class InkStroke {
  List<Offset> points;
  List<double> pressures;

  Color color;
  double width;
  double opacity;

  InkTool tool;

  InkStroke({
    required this.points,
    required this.color,
    required this.width,
    required this.tool,
    List<double>? pressures,
    this.opacity = 1.0,
  }) : pressures =
           pressures ?? List<double>.filled(points.length, 0.5, growable: true);

  // Add a new handwriting point.

  void addPoint(Offset point, {double pressure = 0.5}) {
    points.add(point);

    pressures.add(pressure.clamp(0.0, 1.0).toDouble());
  }

  // Retrieve pressure safely.

  double pressureAt(int index) {
    if (index < 0 || index >= pressures.length) {
      return 0.5;
    }

    return pressures[index].clamp(0.0, 1.0).toDouble();
  }

  // Create an independent copy.

  InkStroke copy() {
    return InkStroke(
      points: List<Offset>.from(points),
      pressures: List<double>.from(pressures),
      color: color,
      width: width,
      opacity: opacity,
      tool: tool,
    );
  }

  // Convert handwriting into saved data.

  Map<String, dynamic> toJson() {
    return {
      'points': points.map((point) {
        return {'dx': point.dx, 'dy': point.dy};
      }).toList(),

      'pressures': pressures,

      'color': color.toARGB32(),

      'width': width,

      'opacity': opacity,

      'tool': tool.name,
    };
  }

  // Restore saved handwriting.

  factory InkStroke.fromJson(Map<String, dynamic> json) {
    final rawPoints = json['points'] as List? ?? [];

    final restoredPoints = rawPoints.map((point) {
      if (point is List) {
        return Offset(
          (point[0] as num).toDouble(),
          (point[1] as num).toDouble(),
        );
      }

      return Offset(
        ((point['dx'] ?? point['x'] ?? 0) as num).toDouble(),

        ((point['dy'] ?? point['y'] ?? 0) as num).toDouble(),
      );
    }).toList();

    final rawPressures = json['pressures'] as List? ?? [];

    final restoredPressures = List<double>.generate(restoredPoints.length, (
      index,
    ) {
      if (index >= rawPressures.length) {
        return 0.5;
      }

      return (rawPressures[index] as num).toDouble().clamp(0.0, 1.0).toDouble();
    });

    final savedTool = json['tool'];

    InkTool restoredTool = InkTool.pen;

    if (savedTool is int) {
      if (savedTool >= 0 && savedTool < InkTool.values.length) {
        restoredTool = InkTool.values[savedTool];
      }
    } else {
      restoredTool = InkTool.values.firstWhere(
        (tool) => tool.name == savedTool,
        orElse: () => InkTool.pen,
      );
    }

    return InkStroke(
      points: restoredPoints,

      pressures: restoredPressures,

      color: Color((json['color'] as num?)?.toInt() ?? 0xFF000000),

      width: (json['width'] as num?)?.toDouble() ?? 3.0,

      opacity:
          (json['opacity'] as num?)?.toDouble().clamp(0.0, 1.0).toDouble() ??
          1.0,

      tool: restoredTool,
    );
  }
}
