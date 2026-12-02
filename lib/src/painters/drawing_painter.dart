import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import '../controllers/drawing_controller.dart';
import '../helpers/shape_geometry.dart';
import '../models/drawing_theme.dart';
import '../models/drawn_shape.dart';
import '../models/enums.dart';
import '../models/line_segment.dart';

// Material icon glyphs drawn on the canvas. Declared here (same values as
// Icons.lock_rounded etc.) so the engine does not depend on the Material
// library; the MaterialIcons font ships with any app using
// `uses-material-design: true`.
const IconData _iconLock = IconData(0xf889, fontFamily: 'MaterialIcons');
const IconData _iconMove = IconData(0xf0035, fontFamily: 'MaterialIcons');
const IconData _iconResize = IconData(0xf0032, fontFamily: 'MaterialIcons');

/// Custom painter that renders all shapes, grid, selection indicators,
/// measurement lines, and previews on the canvas.
///
/// Uses a [revision] integer for efficient [shouldRepaint] comparison
/// instead of always returning true.
class DrawingPainter extends CustomPainter {
  final List<DrawnShape> shapes;
  final Offset? start;
  final Offset? end;
  final bool isDrawing;
  final ShapeType currentShape;
  final Color color;
  final double strokeWidth;
  final DrawMode mode;
  final Tool currentTool;
  final Offset? measurementStart;
  final Offset? measurementEnd;
  final DrawnShape? selectedShape;
  final InteractionMode interactionMode;
  final bool showGrid;
  final bool isResizing;
  final double canvasScale;
  final Offset canvasOffset;
  final double handleRadius;
  final int revision;
  final Offset? eraserPosition;
  final double eraserRadius;
  final Offset? magnetPosition;
  final double magnetRadius;
  final bool isMagnetActive;
  final List<LineSegment> activeGuides;

  /// Colors for background, grid and chrome.
  final DrawingTheme theme;

  /// Grid cell size in logical pixels.
  final double gridSize;

  /// Whether to draw selection boxes, guides, previews and tool cursors.
  /// Disabled for exports.
  final bool showChrome;

  /// Whether to fill the visible area with [DrawingTheme.backgroundColor].
  final bool paintBackground;

  /// Formats the length label of dimension shapes.
  final String Function(double pixels)? formatLength;

  DrawingPainter(
    this.shapes,
    this.start,
    this.end,
    this.isDrawing,
    this.currentShape,
    this.color,
    this.strokeWidth,
    this.mode,
    this.currentTool,
    this.measurementStart,
    this.measurementEnd,
    this.selectedShape, {
    this.interactionMode = InteractionMode.smart,
    this.showGrid = true,
    this.isResizing = false,
    this.canvasScale = 1.0,
    this.canvasOffset = Offset.zero,
    this.handleRadius = 12.0,
    this.revision = 0,
    this.eraserPosition,
    this.eraserRadius = 20.0,
    this.magnetPosition,
    this.magnetRadius = 50.0,
    this.isMagnetActive = false,
    this.activeGuides = const [],
    this.theme = DrawingTheme.light,
    this.gridSize = 20.0,
    this.showChrome = true,
    this.paintBackground = true,
    this.formatLength,
  });

  /// Creates a painter directly from a [DrawingController].
  ///
  /// [showGrid] is combined with [DrawingController.showGrid].
  factory DrawingPainter.fromController(
    DrawingController c, {
    bool showGrid = true,
    bool showChrome = true,
    DrawingTheme? theme,
  }) {
    return DrawingPainter(
      c.drawnShapes,
      c.startPoint,
      c.endPoint,
      c.isDrawing,
      c.currentShape,
      c.strokeColor,
      c.strokeWidth,
      c.drawMode,
      c.currentTool,
      c.measurementStart,
      c.measurementEnd,
      c.selectedShape,
      interactionMode: c.interactionMode,
      showGrid: showGrid && c.showGrid,
      isResizing: c.isResizing,
      canvasScale: c.canvasScale,
      canvasOffset: c.canvasOffset,
      handleRadius: c.handleRadius,
      revision: c.revision,
      eraserPosition: c.eraserPosition,
      eraserRadius: c.config.eraserRadius,
      magnetPosition: c.magnetPosition,
      magnetRadius: c.magnetRadius,
      isMagnetActive: c.isMagnetActive,
      activeGuides: c.activeGuides,
      theme: theme ?? c.theme,
      gridSize: c.config.gridSize,
      showChrome: showChrome,
      formatLength: c.config.formatLength,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(canvasOffset.dx, canvasOffset.dy);
    final center = Offset(size.width / 2, size.height / 2);
    canvas.translate(center.dx, center.dy);
    canvas.scale(canvasScale);
    canvas.translate(-center.dx, -center.dy);

    // The region of the drawing that is visible on screen, so background
    // and grid cover it no matter how far the user pans or zooms.
    final visible = Rect.fromPoints(
      (Offset.zero - canvasOffset - center) / canvasScale + center,
      (Offset(size.width, size.height) - canvasOffset - center) / canvasScale + center,
    );

    if (paintBackground) {
      canvas.drawRect(visible, Paint()..color = theme.backgroundColor);
    }

    if (showGrid) _drawGrid(canvas, visible);

    // Non-text shapes first, then text on top
    for (final shape in shapes.where((s) => s.type != ShapeType.text)) {
      _drawShape(canvas, shape);
    }
    for (final shape in shapes.where((s) => s.type == ShapeType.text)) {
      _drawShape(canvas, shape);
    }

    if (showChrome) {
      // Preview shape while drawing
      if (isDrawing && start != null && end != null && currentTool == Tool.draw && currentShape != ShapeType.freehand) {
        _drawShape(
          canvas,
          DrawnShape(
            start!,
            end!,
            currentShape,
            color: color.withValues(alpha: 0.5),
            strokeWidth: strokeWidth,
            mode: mode,
          ),
        );
      }

      // Measurement line
      if (currentTool == Tool.measure && measurementStart != null && measurementEnd != null) {
        _drawMeasurementLine(canvas);
      }

      // Selection indicator
      if (selectedShape != null) _drawSelectionIndicator(canvas, selectedShape!);

      // Eraser cursor
      if (currentTool == Tool.eraser && eraserPosition != null) {
        _drawEraserCursor(canvas);
      }

      // Magnet brush cursor
      if (currentTool == Tool.magnet && magnetPosition != null) {
        _drawMagnetCursor(canvas);
      }

      // Alignment guides
      if (activeGuides.isNotEmpty) {
        _drawAlignmentGuides(canvas);
      }
    }

    canvas.restore();
  }

  void _drawGrid(Canvas canvas, Rect visible) {
    // Skip minor lines when zoomed out so far they would turn into noise.
    final step = gridSize * canvasScale < 4 ? gridSize * 5 : gridSize;
    final minor = Paint()
      ..color = theme.gridColor
      ..strokeWidth = theme.gridStrokeWidth / canvasScale;
    final major = Paint()
      ..color = theme.majorGridColor ?? theme.gridColor
      ..strokeWidth = theme.gridStrokeWidth * 1.6 / canvasScale;
    final majorStep = gridSize * 5;
    bool isMajor(double v) => ((v / majorStep).round() * majorStep - v).abs() < 0.001;

    for (double x = (visible.left / step).floorToDouble() * step; x <= visible.right; x += step) {
      canvas.drawLine(Offset(x, visible.top), Offset(x, visible.bottom), isMajor(x) ? major : minor);
    }
    for (double y = (visible.top / step).floorToDouble() * step; y <= visible.bottom; y += step) {
      canvas.drawLine(Offset(visible.left, y), Offset(visible.right, y), isMajor(y) ? major : minor);
    }
  }

  void _drawShape(Canvas canvas, DrawnShape s) {
    final c = s.color.withValues(alpha: s.color.a * s.opacity);
    final stroke = Paint()
      ..color = c
      ..strokeWidth = s.strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()
      ..color = c
      ..style = PaintingStyle.fill;
    final main = s.mode == DrawMode.fill ? fill : stroke;

    final shapeCenter = Rect.fromPoints(s.start, s.end).center;
    canvas.save();
    canvas.translate(shapeCenter.dx, shapeCenter.dy);
    canvas.rotate(s.rotation);
    canvas.translate(-shapeCenter.dx, -shapeCenter.dy);

    final circle = ShapeGeometry.circle(s);
    if (circle != null) canvas.drawCircle(circle.$1, circle.$2, main);

    final contours = ShapeGeometry.contours(s);
    final inherit = contours.where((c) => c.fill == ContourFill.inherit);
    if (inherit.isNotEmpty) canvas.drawPath(ShapeGeometry.toPath(inherit), main);
    final never = contours.where((c) => c.fill == ContourFill.never);
    if (never.isNotEmpty) canvas.drawPath(ShapeGeometry.toPath(never), stroke);
    final always = contours.where((c) => c.fill == ContourFill.always);
    if (always.isNotEmpty) canvas.drawPath(ShapeGeometry.toPath(always), fill);

    if (s.type == ShapeType.dimension) {
      final dist = (s.end - s.start).distance;
      final mid = Offset((s.start.dx + s.end.dx) / 2, (s.start.dy + s.end.dy) / 2);
      final label = formatLength?.call(dist) ?? dist.toStringAsFixed(1);
      _drawText(canvas, Offset(mid.dx, mid.dy - 16), label, c, 11, FontStyle.normal, FontWeight.w500);
    }

    // Text content and attached labels
    s.texts.forEach((key, label) {
      _drawText(canvas, s.textPositions[key] ?? s.start, label, c, s.fontSize, s.fontStyle, s.fontWeight);
    });

    canvas.restore();
  }

  void _drawEraserCursor(Canvas canvas) {
    final cursorPaint = Paint()
      ..color = theme.eraserColor.withValues(alpha: 0.2)
      ..style = PaintingStyle.fill;
    final borderPaint = Paint()
      ..color = theme.eraserColor.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(eraserPosition!, eraserRadius, cursorPaint);
    canvas.drawCircle(eraserPosition!, eraserRadius, borderPaint);
  }

  void _drawMeasurementLine(Canvas canvas) {
    final p = Paint()
      ..color = theme.measurementColor
      ..strokeWidth = 2.0 / canvasScale;
    canvas.drawLine(measurementStart!, measurementEnd!, p);
    canvas.drawCircle(measurementStart!, 4, p);
    canvas.drawCircle(measurementEnd!, 4, p);
  }

  void _drawText(
    Canvas canvas,
    Offset pos,
    String text,
    Color color,
    double fontSize,
    FontStyle fontStyle,
    FontWeight fontWeight,
  ) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontStyle: fontStyle,
          fontWeight: fontWeight,
          fontFamily: theme.fontFamily,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, pos);
  }

  void _drawSelectionIndicator(Canvas canvas, DrawnShape s) {
    final sel = theme.selectionColor;
    final strokePaint = Paint()
      ..color = sel
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final glowPaint = Paint()
      ..color = sel.withValues(alpha: 0.2)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final hPaint = Paint()
      ..color = sel
      ..style = PaintingStyle.fill;

    Rect bounds;
    if (s.type == ShapeType.freehand && s.pathPoints != null && s.pathPoints!.isNotEmpty) {
      bounds = s.bounds;
    } else if (s.type == ShapeType.text) {
      double minX = double.infinity, minY = double.infinity;
      double maxX = double.negativeInfinity, maxY = double.negativeInfinity;
      s.texts.forEach((key, label) {
        final pos = s.textPositions[key] ?? s.start;
        final tp = TextPainter(
          text: TextSpan(
            text: label,
            style: TextStyle(fontSize: s.fontSize),
          ),
          textDirection: ui.TextDirection.ltr,
        )..layout();
        minX = math.min(minX, pos.dx);
        minY = math.min(minY, pos.dy);
        maxX = math.max(maxX, pos.dx + tp.width);
        maxY = math.max(maxY, pos.dy + tp.height);
      });
      bounds = Rect.fromLTRB(minX, minY, maxX, maxY);
    } else {
      bounds = Rect.fromPoints(s.start, s.end);
    }

    final boundsCenter = bounds.center;

    if (s.isLocked) {
      final scaled = bounds.inflate(7);
      final dashed = _createDashedRect(scaled, 5, 4);

      canvas.save();
      canvas.translate(boundsCenter.dx, boundsCenter.dy);
      canvas.rotate(s.rotation);
      canvas.translate(-boundsCenter.dx, -boundsCenter.dy);

      final lockStrokePaint = Paint()
        ..color = theme.lockedColor
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke;
      final lockGlowPaint = Paint()
        ..color = theme.lockedColor.withValues(alpha: 0.2)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;

      canvas.drawPath(dashed, lockGlowPaint);
      canvas.drawPath(dashed, lockStrokePaint);

      _drawIconOnCanvas(canvas, boundsCenter, _iconLock, 22, theme.lockedColor);

      canvas.restore();
      return;
    }

    if (s.type == ShapeType.warp &&
        s.pathPoints != null &&
        s.pathPoints!.length >= 8 &&
        interactionMode == InteractionMode.warp) {
      final borderPath = Path()..moveTo(s.pathPoints![0].dx, s.pathPoints![0].dy);
      for (int i = 1; i < 8; i++) {
        borderPath.lineTo(s.pathPoints![i].dx, s.pathPoints![i].dy);
      }
      borderPath.close();

      canvas.drawPath(borderPath, glowPaint);
      canvas.drawPath(borderPath, strokePaint);

      for (int i = 0; i < 8; i++) {
        canvas.drawCircle(s.pathPoints![i], handleRadius, hPaint);
      }
      _drawIconOnCanvas(canvas, boundsCenter, _iconMove, 22, sel);

      if (s.texts.isNotEmpty) {
        s.texts.forEach((key, _) {
          final pos = s.textPositions[key] ?? s.start;
          canvas.drawLine(
            boundsCenter,
            pos,
            Paint()
              ..color = sel.withValues(alpha: 0.5)
              ..strokeWidth = 1.5,
          );
          canvas.drawCircle(pos, handleRadius, hPaint);
        });
      }
      return;
    }

    final scaled = bounds.inflate(7);
    final dashed = _createDashedRect(scaled, 5, 4);

    canvas.save();
    canvas.translate(boundsCenter.dx, boundsCenter.dy);
    canvas.rotate(s.rotation);
    canvas.translate(-boundsCenter.dx, -boundsCenter.dy);

    canvas.drawPath(dashed, glowPaint);
    canvas.drawPath(dashed, strokePaint);

    for (final corner in [scaled.topLeft, scaled.topRight, scaled.bottomLeft, scaled.bottomRight]) {
      canvas.drawCircle(corner, handleRadius, hPaint);
      if (corner == scaled.bottomRight || corner == scaled.bottomLeft) {
        _drawIconOnCanvas(canvas, corner, _iconResize, 10, const Color(0xFFFFFFFF));
      }
    }
    _drawIconOnCanvas(canvas, boundsCenter, _iconMove, 22, sel);

    canvas.restore();

    if (s.texts.isNotEmpty && s.type != ShapeType.text) {
      s.texts.forEach((key, _) {
        final pos = s.textPositions[key] ?? s.start;
        canvas.drawLine(
          boundsCenter,
          pos,
          Paint()
            ..color = sel.withValues(alpha: 0.5)
            ..strokeWidth = 1.5,
        );
        canvas.drawCircle(pos, handleRadius, hPaint);
      });
    }
  }

  void _drawIconOnCanvas(Canvas canvas, Offset center, IconData icon, double size, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(fontSize: size, fontFamily: icon.fontFamily, package: icon.fontPackage, color: color),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  Path _createDashedRect(Rect rect, double dashW, double dashS) {
    final p = Path();
    p.addPath(_addDashedLine(rect.topLeft, rect.topRight, dashW, dashS), Offset.zero);
    p.addPath(_addDashedLine(rect.topRight, rect.bottomRight, dashW, dashS), Offset.zero);
    p.addPath(_addDashedLine(rect.bottomRight, rect.bottomLeft, dashW, dashS), Offset.zero);
    p.addPath(_addDashedLine(rect.bottomLeft, rect.topLeft, dashW, dashS), Offset.zero);
    return p;
  }

  Path _addDashedLine(Offset start, Offset end, double dashW, double dashS) {
    final path = Path();
    final totalLen = (end - start).distance;
    if (totalLen == 0) return path;
    final dir = Offset((end.dx - start.dx) / totalLen, (end.dy - start.dy) / totalLen);
    double d = 0.0;
    while (d < totalLen) {
      final from = Offset(start.dx + dir.dx * d, start.dy + dir.dy * d);
      final toD = math.min(d + dashW, totalLen);
      final to = Offset(start.dx + dir.dx * toD, start.dy + dir.dy * toD);
      path.moveTo(from.dx, from.dy);
      path.lineTo(to.dx, to.dy);
      d += dashW + dashS;
    }
    return path;
  }

  @override
  bool shouldRepaint(covariant DrawingPainter old) => old.revision != revision;

  void _drawMagnetCursor(Canvas canvas) {
    // Outer glow
    final glowPaint = Paint()
      ..color = theme.guideColor.withValues(alpha: 0.12)
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    canvas.drawCircle(magnetPosition!, magnetRadius, glowPaint);

    // Fill (subtle)
    final fillPaint = Paint()
      ..color = theme.guideColor.withValues(alpha: isMagnetActive ? 0.08 : 0.04)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(magnetPosition!, magnetRadius, fillPaint);

    // Border ring
    final borderPaint = Paint()
      ..color = theme.guideColor.withValues(alpha: isMagnetActive ? 0.7 : 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(magnetPosition!, magnetRadius, borderPaint);

    // Center dot
    final centerPaint = Paint()
      ..color = theme.guideColor.withValues(alpha: 0.6)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(magnetPosition!, 3, centerPaint);
  }

  void _drawAlignmentGuides(Canvas canvas) {
    for (final guide in activeGuides) {
      // Dashed magenta line
      final dashPath = _addDashedLine(guide.start, guide.end, 6, 4);
      final guidePaint = Paint()
        ..color = theme.guideColor.withValues(alpha: 0.7)
        ..strokeWidth = 1.0
        ..style = PaintingStyle.stroke;
      canvas.drawPath(dashPath, guidePaint);

      // Glow effect
      final glowPaint = Paint()
        ..color = theme.guideColor.withValues(alpha: 0.2)
        ..strokeWidth = 3.0
        ..style = PaintingStyle.stroke
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
      canvas.drawPath(dashPath, glowPaint);

      // Small diamonds at endpoints
      _drawGuideDiamond(canvas, guide.start);
      _drawGuideDiamond(canvas, guide.end);
    }
  }

  void _drawGuideDiamond(Canvas canvas, Offset center) {
    const size = 4.0;
    final path = Path()
      ..moveTo(center.dx, center.dy - size)
      ..lineTo(center.dx + size, center.dy)
      ..lineTo(center.dx, center.dy + size)
      ..lineTo(center.dx - size, center.dy)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = theme.guideColor.withValues(alpha: 0.8)
        ..style = PaintingStyle.fill,
    );
  }
}
