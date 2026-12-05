import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/ink_stroke.dart';

class InkPainter extends CustomPainter {
  final List<InkStroke> strokes;

  InkPainter({required this.strokes, Listenable? repaint})
    : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {
    for (final stroke in strokes) {
      if (stroke.points.isEmpty) continue;

      switch (stroke.tool) {
        case InkTool.pen:
        case InkTool.ballpoint:
          drawBallpoint(canvas, stroke);
          break;

        case InkTool.fountain:
          drawFountain(canvas, stroke);
          break;

        case InkTool.gel:
          drawGel(canvas, stroke);
          break;

        case InkTool.pencil:
          drawPencil(canvas, stroke);
          break;

        case InkTool.brush:
          drawBrush(canvas, stroke);
          break;

        case InkTool.highlighter:
          drawHighlighter(canvas, stroke);
          break;

        case InkTool.eraser:
          break;
      }
    }
  }

  // SMOOTH HANDWRITING PATH

  Path createSmoothPath(List<Offset> points) {
    final path = Path();

    if (points.isEmpty) return path;

    path.moveTo(points.first.dx, points.first.dy);

    if (points.length == 1) {
      return path;
    }

    if (points.length == 2) {
      path.lineTo(points.last.dx, points.last.dy);

      return path;
    }

    for (int i = 1; i < points.length - 1; i++) {
      final midpoint = (points[i] + points[i + 1]) / 2;

      path.quadraticBezierTo(
        points[i].dx,
        points[i].dy,
        midpoint.dx,
        midpoint.dy,
      );
    }

    path.lineTo(points.last.dx, points.last.dy);

    return path;
  }

  // CREATE INK PAINT

  Paint createPaint(
    InkStroke stroke, {
    double widthMultiplier = 1.0,
    double opacityMultiplier = 1.0,
  }) {
    return Paint()
      ..color = stroke.color.withValues(
        alpha: (stroke.color.a * stroke.opacity * opacityMultiplier)
            .clamp(0.0, 1.0)
            .toDouble(),
      )
      ..strokeWidth = stroke.width * widthMultiplier
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke
      ..isAntiAlias = true;
  }

  // DRAW A FIXED-WIDTH STROKE

  void drawFixedStroke(Canvas canvas, InkStroke stroke, Paint paint) {
    if (stroke.points.length == 1) {
      canvas.drawCircle(
        stroke.points.first,
        paint.strokeWidth / 2,
        Paint()
          ..color = paint.color
          ..style = PaintingStyle.fill
          ..isAntiAlias = true,
      );

      return;
    }

    canvas.drawPath(createSmoothPath(stroke.points), paint);
  }

  // BALLPOINT PEN

  void drawBallpoint(Canvas canvas, InkStroke stroke) {
    final paint = createPaint(stroke);

    drawFixedStroke(canvas, stroke, paint);
  }

  // GEL PEN

  void drawGel(Canvas canvas, InkStroke stroke) {
    final paint = createPaint(stroke, widthMultiplier: 1.15);

    drawFixedStroke(canvas, stroke, paint);
  }

  // PENCIL

  void drawPencil(Canvas canvas, InkStroke stroke) {
    final paint = createPaint(
      stroke,
      widthMultiplier: 0.8,
      opacityMultiplier: 0.65,
    );

    drawFixedStroke(canvas, stroke, paint);
  }

  // FOUNTAIN PEN

  void drawFountain(Canvas canvas, InkStroke stroke) {
    final points = stroke.points;

    if (points.isEmpty) return;

    final paint = createPaint(stroke)..style = PaintingStyle.fill;

    const nibAngle = math.pi / 4;

    final nibDirection = Offset(math.cos(nibAngle), math.sin(nibAngle));

    if (points.length == 1) {
      canvas.save();

      canvas.translate(points.first.dx, points.first.dy);

      canvas.rotate(nibAngle);

      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: stroke.width * 2,
          height: stroke.width * 0.35,
        ),
        paint,
      );

      canvas.restore();
      return;
    }

    final left = <Offset>[];
    final right = <Offset>[];

    for (int i = 0; i < points.length; i++) {
      final pressure = stroke.pressureAt(i);

      final progress = i / (points.length - 1);

      final taper = math.min(
        1.0,
        math.min(progress * 12 + 0.25, (1 - progress) * 10 + 0.2),
      );

      final width = stroke.width * (0.65 + pressure * 2.2) * taper;

      final nibOffset = nibDirection * (width / 2);

      left.add(points[i] + nibOffset);
      right.add(points[i] - nibOffset);
    }

    final outline = Path()..moveTo(left.first.dx, left.first.dy);

    for (int i = 1; i < left.length; i++) {
      outline.lineTo(left[i].dx, left[i].dy);
    }

    for (int i = right.length - 1; i >= 0; i--) {
      outline.lineTo(right[i].dx, right[i].dy);
    }

    outline.close();

    canvas.drawPath(outline, paint);
  }

  // BRUSH PEN

  void drawBrush(Canvas canvas, InkStroke stroke) {
    drawVariableStroke(
      canvas,
      stroke,
      minimumWidth: 0.25,
      maximumWidth: 2.8,
      useNibAngle: false,
    );
  }

  // PRESSURE-DEPENDENT STROKES

  void drawVariableStroke(
    Canvas canvas,
    InkStroke stroke, {
    required double minimumWidth,
    required double maximumWidth,
    required bool useNibAngle,
  }) {
    final points = stroke.points;

    final paint = createPaint(stroke);

    if (points.length == 1) {
      final pressure = stroke.pressureAt(0);

      final width =
          stroke.width *
          (minimumWidth + (maximumWidth - minimumWidth) * pressure);

      canvas.drawCircle(
        points.first,
        width / 2,
        Paint()
          ..color = paint.color
          ..style = PaintingStyle.fill
          ..isAntiAlias = true,
      );

      return;
    }

    double previousWidth = stroke.width;

    for (int i = 1; i < points.length; i++) {
      final start = points[i - 1];
      final end = points[i];

      final pressure = (stroke.pressureAt(i - 1) + stroke.pressureAt(i)) / 2;

      double multiplier =
          minimumWidth + (maximumWidth - minimumWidth) * pressure;

      if (useNibAngle) {
        final direction = end - start;

        final angle = math.atan2(direction.dy, direction.dx);

        final nibVariation = 0.65 + 0.7 * math.sin(angle - math.pi / 4).abs();

        multiplier *= nibVariation;
      }

      final targetWidth = stroke.width * multiplier;

      final smoothWidth = previousWidth * 0.35 + targetWidth * 0.65;

      paint.strokeWidth = math.max(0.3, smoothWidth);

      canvas.drawLine(start, end, paint);

      previousWidth = smoothWidth;
    }
  }

  // HIGHLIGHTER

  void drawHighlighter(Canvas canvas, InkStroke stroke) {
    final paint = createPaint(stroke, opacityMultiplier: 0.28);

    paint.strokeCap = StrokeCap.square;

    drawFixedStroke(canvas, stroke, paint);
  }

  @override
  bool shouldRepaint(covariant InkPainter oldDelegate) {
    return true;
  }
}
