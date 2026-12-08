import '../../widgets/color_studio.dart';
import '../../services/color_manager.dart';

import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/app_colors.dart';
import '../../models/notebook.dart';
import '../../models/notebook_page.dart';
import '../../models/ink_stroke.dart';
import '../../models/pen_settings.dart';
import '../../widgets/pen_settings_panel.dart';
import '../../widgets/paper_painter.dart';
import '../../widgets/ink_painter.dart';

class WritingScreen extends StatefulWidget {
  final Notebook notebook;
  final Future<void> Function() onSave;

  const WritingScreen({
    super.key,
    required this.notebook,
    required this.onSave,
  });

  @override
  State<WritingScreen> createState() => _WritingScreenState();
}

class _WritingScreenState extends State<WritingScreen> {
  // NOTEBOOK SETTINGS

  int currentPageIndex = 0;

  InkTool selectedTool = InkTool.ballpoint;

  InkTool lastWritingTool = InkTool.ballpoint;

  final Map<InkTool, PenSettings> penSettings = PenSettings.defaults();

  PenSettings get currentPen => penSettings[selectedTool]!;

  Color get selectedColor => currentPen.color;

  set selectedColor(Color color) {
    currentPen.color = color;
  }

  double get penWidth => currentPen.width;

  set penWidth(double value) {
    currentPen.width = value;
  }

  double get maxPenWidth => selectedTool == InkTool.highlighter
      ? 40.0
      : selectedTool == InkTool.eraser
      ? 30.0
      : 15.0;

  void selectTool(InkTool tool) {
    selectedTool = tool == InkTool.pen ? InkTool.ballpoint : tool;

    if (selectedTool != InkTool.eraser &&
        selectedTool != InkTool.highlighter &&
        selectedTool != InkTool.pencil) {
      lastWritingTool = selectedTool;
    }

    navigationMode = false;
  }

  Future<void> openPenSettings() async {
    if (isDrawing) return;

    await showDialog<void>(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(20),
          child: PenSettingsPanel(
            settings: penSettings,
            selectedTool: selectedTool,
            onChanged: (settings) {
              if (!mounted) return;

              setState(() {
                penSettings[settings.tool] = settings.copy();

                selectTool(settings.tool);
              });
            },
          ),
        );
      },
    );
  }

  double readPressure(PointerEvent event) {
    if (!currentPen.pressureEnabled) {
      return 0.5;
    }

    final isStylus =
        event.kind == PointerDeviceKind.stylus ||
        event.kind == PointerDeviceKind.invertedStylus;

    if (!isStylus) return 0.5;

    final range = event.pressureMax - event.pressureMin;

    if (range <= 0) return 0.5;

    return ((event.pressure - event.pressureMin) / range)
        .clamp(0.0, 1.0)
        .toDouble();
  }

  bool stylusOnly = true;
  bool showPages = false;
  bool showToolbar = true;
  bool navigationMode = false;

  bool isSaving = false;
  bool saveFailed = false;
  bool pendingSave = false;

  // ZOOM SETTINGS

  static const double pageWidth = 800;
  static const double pageHeight = 1100;

  double zoomLevel = 1.0;

  Offset pageOffset = Offset.zero;

  Size viewportSize = Size.zero;

  final Map<int, Offset> touchPoints = {};

  double initialPinchDistance = 0;
  double initialZoom = 1.0;

  Offset pinchAnchor = Offset.zero;

  // HANDWRITING SETTINGS

  int? activePointer;

  InkStroke? currentStroke;

  InkTool? activeTool;

  final List<List<InkStroke>> undoHistory = [];

  final List<List<InkStroke>> redoHistory = [];

  final List<Color> inkColors = [
    Colors.black,
    AppColors.chocolate,
    AppColors.burgundy,
    const Color(0xFFD991AA),
    const Color(0xFF53836A),
    const Color(0xFF477C9B),
    const Color(0xFFD3A345),
    const Color(0xFF8059A8),
    const Color(0xFFD94C4C),
  ];

  NotebookPage get currentPage => widget.notebook.pages[currentPageIndex];

  bool get isDrawing => activePointer != null;

  // PAGE DIMENSIONS

  double get fitScale {
    return math.min(
      viewportSize.width / pageWidth,
      viewportSize.height / pageHeight,
    );
  }

  double get actualScale => fitScale * zoomLevel;

  Offset get pageCenter {
    return Offset(viewportSize.width / 2, viewportSize.height / 2);
  }

  // SAVING

  Future<void> savePage() async {
    if (isSaving) {
      pendingSave = true;
      return;
    }

    if (!mounted) return;

    setState(() {
      isSaving = true;
      saveFailed = false;
    });

    try {
      do {
        pendingSave = false;
        await widget.onSave();
      } while (pendingSave);
    } catch (_) {
      if (mounted) {
        setState(() {
          saveFailed = true;
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  // UNDO AND REDO HISTORY

  List<InkStroke> copyStrokes() {
    return List<InkStroke>.from(currentPage.strokes);
  }

  void recordHistory() {
    undoHistory.add(copyStrokes());

    if (undoHistory.length > 40) {
      undoHistory.removeAt(0);
    }

    redoHistory.clear();
  }

  void undo() {
    if (undoHistory.isEmpty || isDrawing) return;

    setState(() {
      redoHistory.add(copyStrokes());

      currentPage.strokes = undoHistory.removeLast();
    });

    savePage();
  }

  void redo() {
    if (redoHistory.isEmpty || isDrawing) return;

    setState(() {
      undoHistory.add(copyStrokes());

      currentPage.strokes = redoHistory.removeLast();
    });

    savePage();
  }

  // ZOOM ENGINE

  Offset constrainOffset(Offset offset, double zoom) {
    final width = pageWidth * fitScale * zoom;

    final height = pageHeight * fitScale * zoom;

    final maxX = math.max(0.0, (width - viewportSize.width) / 2);

    final maxY = math.max(0.0, (height - viewportSize.height) / 2);

    return Offset(
      offset.dx.clamp(-maxX, maxX).toDouble(),
      offset.dy.clamp(-maxY, maxY).toDouble(),
    );
  }

  void changeZoom(double value) {
    if (isDrawing) return;

    final newZoom = value.clamp(1.0, 4.0).toDouble();

    if (newZoom == 1.0) {
      resetZoom();
      return;
    }

    final ratio = newZoom / zoomLevel;

    setState(() {
      pageOffset = constrainOffset(pageOffset * ratio, newZoom);

      zoomLevel = newZoom;
    });
  }

  void resetZoom() {
    if (isDrawing) return;

    setState(() {
      zoomLevel = 1.0;
      pageOffset = Offset.zero;
    });
  }

  // TOUCH NAVIGATION

  bool isNavigationPointer(PointerEvent event) {
    return event.kind == PointerDeviceKind.touch &&
        (stylusOnly || navigationMode);
  }

  void initializePinch() {
    if (touchPoints.length != 2) {
      initialPinchDistance = 0;
      return;
    }

    final points = touchPoints.values.toList();

    initialPinchDistance = (points[0] - points[1]).distance;

    initialZoom = zoomLevel;

    final midpoint = (points[0] + points[1]) / 2;

    pinchAnchor = (midpoint - pageCenter - pageOffset) / zoomLevel;
  }

  void handleTouchDown(PointerDownEvent event) {
    if (isDrawing) return;

    touchPoints[event.pointer] = event.localPosition;

    initializePinch();
  }

  void handleTouchMove(PointerMoveEvent event) {
    if (isDrawing) return;

    if (!touchPoints.containsKey(event.pointer)) {
      return;
    }

    final previous = touchPoints[event.pointer]!;

    touchPoints[event.pointer] = event.localPosition;

    // ONE FINGER PAN

    if (touchPoints.length == 1) {
      if (zoomLevel <= 1) return;

      setState(() {
        pageOffset = constrainOffset(
          pageOffset + event.localPosition - previous,
          zoomLevel,
        );
      });
    }

    // TWO FINGER PINCH

    if (touchPoints.length == 2 && initialPinchDistance > 0) {
      final points = touchPoints.values.toList();

      final distance = (points[0] - points[1]).distance;

      final midpoint = (points[0] + points[1]) / 2;

      final newZoom = (initialZoom * distance / initialPinchDistance)
          .clamp(1.0, 4.0)
          .toDouble();

      setState(() {
        zoomLevel = newZoom;

        pageOffset = newZoom == 1.0
            ? Offset.zero
            : constrainOffset(
                midpoint - pageCenter - pinchAnchor * newZoom,
                newZoom,
              );
      });
    }
  }

  void handleTouchEnd(int pointer) {
    if (!touchPoints.containsKey(pointer)) {
      return;
    }

    touchPoints.remove(pointer);

    initializePinch();
  }

  // HANDWRITING ENGINE

  void startDrawing(PointerDownEvent event) {
    if (isDrawing || navigationMode) return;

    final isStylus =
        event.kind == PointerDeviceKind.stylus ||
        event.kind == PointerDeviceKind.invertedStylus;

    if (stylusOnly && !isStylus) return;

    touchPoints.clear();
    initialPinchDistance = 0;

    setState(() {
      activePointer = event.pointer;

      activeTool = selectedTool;

      recordHistory();

      if (activeTool == InkTool.eraser) {
        eraseAt(event.localPosition);
        return;
      }

      currentStroke = InkStroke(
        points: [event.localPosition],
        color: selectedColor,
        width: penWidth,
        opacity: currentPen.opacity,
        pressures: [readPressure(event)],
        tool: activeTool!,
      );

      currentPage.strokes.add(currentStroke!);
    });
  }

  void continueDrawing(PointerMoveEvent event) {
    if (event.pointer != activePointer) return;

    setState(() {
      if (activeTool == InkTool.eraser) {
        eraseAt(event.localPosition);
      } else {
        currentStroke?.addPoint(
          event.localPosition,
          pressure: readPressure(event),
        );
      }
    });
  }

  void finishDrawing(int pointer) {
    if (pointer != activePointer) return;

    setState(() {
      activePointer = null;
      currentStroke = null;
      activeTool = null;
    });

    savePage();
  }

  // ERASER

  double distanceToSegment(Offset point, Offset start, Offset end) {
    final segment = end - start;

    final lengthSquared = segment.dx * segment.dx + segment.dy * segment.dy;

    if (lengthSquared == 0) {
      return (point - start).distance;
    }

    final projection =
        ((point.dx - start.dx) * segment.dx +
            (point.dy - start.dy) * segment.dy) /
        lengthSquared;

    final t = projection.clamp(0.0, 1.0).toDouble();

    final closest = start + segment * t;

    return (point - closest).distance;
  }

  void eraseAt(Offset position) {
    currentPage.strokes.removeWhere((stroke) {
      final radius = penWidth + stroke.width / 2;

      if (stroke.points.length == 1) {
        return (stroke.points.first - position).distance <= radius;
      }

      for (int i = 1; i < stroke.points.length; i++) {
        if (distanceToSegment(
              position,
              stroke.points[i - 1],
              stroke.points[i],
            ) <=
            radius) {
          return true;
        }
      }

      return false;
    });
  }

  // PAGE MANAGEMENT

  void addPage() {
    if (isDrawing) return;

    setState(() {
      widget.notebook.pages.add(
        NotebookPage(id: const Uuid().v4(), paperType: currentPage.paperType),
      );

      currentPageIndex = widget.notebook.pages.length - 1;

      undoHistory.clear();
      redoHistory.clear();

      zoomLevel = 1.0;
      pageOffset = Offset.zero;
    });

    savePage();
  }

  void selectPage(int index) {
    if (isDrawing) return;

    setState(() {
      currentPageIndex = index;

      undoHistory.clear();
      redoHistory.clear();

      zoomLevel = 1.0;
      pageOffset = Offset.zero;
    });
  }

  void changePaper(PaperType type) {
    if (isDrawing) return;

    setState(() {
      currentPage.paperType = type;
    });

    savePage();
  }

  Future<void> clearPage() async {
    if (isDrawing) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Clear this page?'),
          content: const Text(
            'All handwriting on this page will '
            'be removed. You can undo this change '
            'during this session.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Clear page'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      recordHistory();
      currentPage.strokes.clear();
    });

    savePage();
  }

  // TOOL BUTTONS

  Widget toolButton(InkTool tool, IconData icon, String tooltip) {
    final selected = selectedTool == tool && !navigationMode;

    return Container(
      decoration: BoxDecoration(
        color: selected
            ? AppColors.dustyRose.withValues(alpha: 0.35)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
      ),
      child: IconButton(
        tooltip: tooltip,
        onPressed: isDrawing
            ? null
            : () {
                setState(() {
                  selectTool(tool);
                });
              },
        icon: Icon(
          icon,
          color: selected ? AppColors.burgundy : AppColors.chocolate,
        ),
      ),
    );
  }

  Future<void> openColorStudio() async {
    if (isDrawing) return;

    final tool = lastWritingTool;

    final settings = penSettings[tool]!.copy();

    final color = await showDialog<Color>(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(16),
          child: ColorStudio(penSettings: settings),
        );
      },
    );

    if (!mounted || color == null || isDrawing) return;

    setState(() {
      selectedTool = tool;
      selectedColor = color;
      navigationMode = false;
    });
  }

  Widget colorStudioButton() {
    return Tooltip(
      message: 'Open Color Studio',
      child: InkWell(
        onTap: isDrawing ? null : openColorStudio,
        borderRadius: BorderRadius.circular(30),
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.burgundy, width: 1.5),
            gradient: const SweepGradient(
              colors: [
                Color(0xFFD991AA),
                Color(0xFFF5D76E),
                Color(0xFF53836A),
                Color(0xFF477C9B),
                Color(0xFF8059A8),
                Color(0xFFD991AA),
              ],
            ),
          ),
          child: const Icon(Icons.add, size: 20, color: Colors.white),
        ),
      ),
    );
  }

  Widget colorButton(Color color) {
    final selected = selectedColor == color;

    return GestureDetector(
      onTap: () {
        if (isDrawing) return;

        setState(() {
          if (selectedTool == InkTool.eraser) {
            selectTool(lastWritingTool);
          }

          selectedColor = color;
          ColorManager.instance.addRecentColor(color);
          navigationMode = false;
        });
      },
      child: Container(
        width: 30,
        height: 30,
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
                size: 16,
                color: color.computeLuminance() < 0.35
                    ? Colors.white
                    : AppColors.chocolate,
              )
            : null,
      ),
    );
  }

  // WRITING TOOLBAR

  Widget buildToolbar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1049352D),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Wrap(
            spacing: 5,
            runSpacing: 5,
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              toolButton(
                lastWritingTool,
                Icons.edit_outlined,
                penSettings[lastWritingTool]!.name,
              ),

              IconButton(
                tooltip: 'Pen settings',
                onPressed: isDrawing ? null : openPenSettings,
                icon: const Icon(Icons.tune, color: AppColors.burgundy),
              ),

              toolButton(InkTool.pencil, Icons.create_outlined, 'Pencil'),

              toolButton(
                InkTool.highlighter,
                Icons.highlight_outlined,
                'Highlighter',
              ),

              toolButton(InkTool.eraser, Icons.auto_fix_normal, 'Eraser'),

              IconButton(
                tooltip: 'Move and zoom page',
                onPressed: isDrawing
                    ? null
                    : () {
                        setState(() {
                          navigationMode = !navigationMode;
                        });
                      },
                icon: Icon(
                  Icons.pan_tool_outlined,
                  color: navigationMode
                      ? AppColors.burgundy
                      : AppColors.chocolate,
                ),
              ),

              IconButton(
                tooltip: 'Undo',
                onPressed: undoHistory.isEmpty || isDrawing ? null : undo,
                icon: const Icon(Icons.undo),
              ),

              IconButton(
                tooltip: 'Redo',
                onPressed: redoHistory.isEmpty || isDrawing ? null : redo,
                icon: const Icon(Icons.redo),
              ),

              PopupMenuButton<PaperType>(
                tooltip: 'Paper template',
                icon: const Icon(Icons.grid_on_outlined),
                onSelected: changePaper,
                itemBuilder: (context) {
                  return PaperType.values.map((type) {
                    return PopupMenuItem<PaperType>(
                      value: type,
                      child: Text(
                        '${type.name[0].toUpperCase()}'
                        '${type.name.substring(1)} paper',
                      ),
                    );
                  }).toList();
                },
              ),

              IconButton(
                tooltip: stylusOnly ? 'Allow finger drawing' : 'S Pen only',
                onPressed: isDrawing
                    ? null
                    : () {
                        setState(() {
                          stylusOnly = !stylusOnly;

                          touchPoints.clear();
                          initialPinchDistance = 0;
                        });
                      },
                icon: Icon(
                  stylusOnly ? Icons.draw : Icons.touch_app_outlined,
                  color: stylusOnly ? AppColors.burgundy : AppColors.chocolate,
                ),
              ),

              IconButton(
                tooltip: 'Clear page',
                onPressed: clearPage,
                icon: const Icon(Icons.delete_sweep_outlined),
              ),
            ],
          ),

          const Divider(),

          Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [...inkColors.map(colorButton), colorStudioButton()],
          ),

          Row(
            children: [
              const SizedBox(width: 10),

              Text(
                selectedTool == InkTool.eraser ? 'Eraser size' : 'Thickness',
              ),

              Expanded(
                child: Slider(
                  value: penWidth.clamp(0.5, maxPenWidth).toDouble(),
                  min: 0.5,
                  max: maxPenWidth,
                  activeColor: AppColors.burgundy,
                  onChanged: isDrawing
                      ? null
                      : (value) {
                          setState(() {
                            penWidth = value;
                          });
                        },
                ),
              ),

              Text(penWidth.toStringAsFixed(1)),

              const SizedBox(width: 12),
            ],
          ),
        ],
      ),
    );
  }

  // PAGE SIDEBAR

  Widget buildPageSidebar() {
    return Container(
      width: 92,
      padding: const EdgeInsets.all(8),
      decoration: const BoxDecoration(
        border: Border(right: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        children: [
          const Text('Pages', style: TextStyle(fontWeight: FontWeight.w600)),

          const SizedBox(height: 12),

          Expanded(
            child: ListView.builder(
              itemCount: widget.notebook.pages.length,
              itemBuilder: (context, index) {
                final page = widget.notebook.pages[index];

                final selected = currentPageIndex == index;

                return GestureDetector(
                  onTap: () => selectPage(index),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    child: Column(
                      children: [
                        Container(
                          height: 88,
                          width: 64,
                          decoration: BoxDecoration(
                            color: AppColors.porcelain,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: selected
                                  ? AppColors.burgundy
                                  : AppColors.border,
                              width: selected ? 2 : 1,
                            ),
                          ),
                          child: ClipRect(
                            child: FittedBox(
                              fit: BoxFit.contain,
                              child: SizedBox(
                                width: pageWidth,
                                height: pageHeight,
                                child: CustomPaint(
                                  painter: PaperPainter(
                                    paperType: page.paperType,
                                  ),
                                  foregroundPainter: InkPainter(
                                    strokes: page.strokes,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 5),

                        Text(
                          '${index + 1}',
                          style: TextStyle(
                            fontSize: 12,
                            color: selected
                                ? AppColors.burgundy
                                : AppColors.mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          IconButton(
            tooltip: 'Add page',
            onPressed: addPage,
            icon: const Icon(
              Icons.add_circle_outline,
              color: AppColors.burgundy,
            ),
          ),
        ],
      ),
    );
  }

  // ZOOM CONTROLS

  Widget buildZoomControls() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Zoom out',
            onPressed: isDrawing
                ? null
                : () {
                    changeZoom(zoomLevel - 0.25);
                  },
            icon: const Icon(Icons.remove_circle_outline),
          ),

          Expanded(
            child: Slider(
              value: zoomLevel,
              min: 1,
              max: 4,
              activeColor: AppColors.burgundy,
              onChanged: isDrawing ? null : changeZoom,
            ),
          ),

          IconButton(
            tooltip: 'Zoom in',
            onPressed: isDrawing
                ? null
                : () {
                    changeZoom(zoomLevel + 0.25);
                  },
            icon: const Icon(Icons.add_circle_outline),
          ),

          SizedBox(width: 48, child: Text('${(zoomLevel * 100).round()}%')),

          TextButton(onPressed: resetZoom, child: const Text('Fit')),
        ],
      ),
    );
  }

  // CUSTOM WRITING CANVAS

  Widget buildCanvas() {
    return LayoutBuilder(
      builder: (context, constraints) {
        viewportSize = Size(constraints.maxWidth, constraints.maxHeight);

        final scale = actualScale;

        if (scale <= 0) {
          return const SizedBox.shrink();
        }

        final scaledWidth = pageWidth * scale;

        final scaledHeight = pageHeight * scale;

        final visibleOffset = constrainOffset(pageOffset, zoomLevel);

        return ClipRect(
          child: Container(
            color: const Color(0xFFEDE8E0),

            child: Listener(
              behavior: HitTestBehavior.opaque,

              onPointerDown: (event) {
                if (isNavigationPointer(event)) {
                  handleTouchDown(event);
                }
              },

              onPointerMove: (event) {
                if (touchPoints.containsKey(event.pointer)) {
                  handleTouchMove(event);
                }
              },

              onPointerUp: (event) {
                handleTouchEnd(event.pointer);
              },

              onPointerCancel: (event) {
                handleTouchEnd(event.pointer);
              },

              child: Stack(
                fit: StackFit.expand,
                clipBehavior: Clip.hardEdge,

                children: [
                  Positioned(
                    left:
                        (viewportSize.width - scaledWidth) / 2 +
                        visibleOffset.dx,

                    top:
                        (viewportSize.height - scaledHeight) / 2 +
                        visibleOffset.dy,

                    width: scaledWidth,

                    height: scaledHeight,

                    child: FittedBox(
                      fit: BoxFit.fill,

                      child: SizedBox(
                        width: pageWidth,
                        height: pageHeight,

                        child: Container(
                          color: AppColors.porcelain,

                          child: ClipRect(
                            child: Listener(
                              behavior: HitTestBehavior.opaque,

                              onPointerDown: (event) {
                                if (!isNavigationPointer(event) &&
                                    !navigationMode) {
                                  startDrawing(event);
                                }
                              },

                              onPointerMove: (event) {
                                if (!isNavigationPointer(event)) {
                                  continueDrawing(event);
                                }
                              },

                              onPointerUp: (event) {
                                finishDrawing(event.pointer);
                              },

                              onPointerCancel: (event) {
                                finishDrawing(event.pointer);
                              },

                              child: CustomPaint(
                                painter: PaperPainter(
                                  paperType: currentPage.paperType,
                                ),

                                foregroundPainter: InkPainter(
                                  strokes: currentPage.strokes,
                                ),

                                child: const SizedBox.expand(),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // BOTTOM STATUS BAR

  Widget buildStatusBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Text(
            'Page ${currentPageIndex + 1} '
            'of ${widget.notebook.pages.length}',
            style: const TextStyle(fontSize: 12, color: AppColors.mutedText),
          ),

          const Spacer(),

          Text(
            '${currentPage.paperType.name} paper'
            ' • ${currentPen.name}',
            style: const TextStyle(fontSize: 12, color: AppColors.mutedText),
          ),

          const SizedBox(width: 12),

          Icon(
            saveFailed
                ? Icons.error_outline
                : isSaving
                ? Icons.sync
                : Icons.check_circle_outline,
            size: 16,
            color: saveFailed ? Colors.red : const Color(0xFF53836A),
          ),

          const SizedBox(width: 5),

          Text(
            saveFailed
                ? 'Save failed'
                : isSaving
                ? 'Saving...'
                : 'Saved',
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }

  // MAIN SCREEN

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.notebook.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),

        actions: [
          IconButton(
            tooltip: showToolbar ? 'Expand writing area' : 'Show toolbar',

            onPressed: isDrawing
                ? null
                : () {
                    setState(() {
                      showToolbar = !showToolbar;

                      if (!showToolbar) {
                        showPages = false;
                      }
                    });
                  },

            icon: Icon(showToolbar ? Icons.fullscreen : Icons.fullscreen_exit),
          ),

          IconButton(
            tooltip: 'Toggle page sidebar',

            onPressed: isDrawing
                ? null
                : () {
                    setState(() {
                      showPages = !showPages;
                    });
                  },

            icon: const Icon(Icons.view_sidebar_outlined),
          ),

          IconButton(
            tooltip: 'Add page',
            onPressed: addPage,
            icon: const Icon(Icons.note_add_outlined),
          ),

          IconButton(
            tooltip: 'Save notebook',

            onPressed: isDrawing || isSaving ? null : savePage,

            icon: Icon(
              saveFailed ? Icons.error_outline : Icons.save_outlined,

              color: saveFailed ? Colors.red : AppColors.burgundy,
            ),
          ),

          const SizedBox(width: 8),
        ],
      ),

      body: Column(
        children: [
          if (showToolbar) buildToolbar(),

          Expanded(
            child: Row(
              children: [
                if (showPages) buildPageSidebar(),

                Expanded(child: RepaintBoundary(child: buildCanvas())),
              ],
            ),
          ),

          buildZoomControls(),

          buildStatusBar(),
        ],
      ),
    );
  }
}
