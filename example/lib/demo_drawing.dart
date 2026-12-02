import 'package:flutter/material.dart';
import 'package:industrial_drawing_flutter/industrial_drawing_flutter.dart';

/// A sample engineering drawing (a machined bracket plate with a section
/// view and title block) built entirely from the package's shape types.
///
/// Used by the example app's "Load demo" action and by the screenshot
/// generator in `test/marketing_images_test.dart`.
///
/// [ink] is the line color (white for blueprint/dark themes, near-black for
/// light), [accent] is used for dimensions and annotations.
List<DrawnShape> buildDemoDrawing({Color ink = Colors.white, Color accent = const Color(0xFFFFD54F)}) {
  DrawnShape s(
    ShapeType t,
    Offset a,
    Offset b, {
    Color? color,
    double w = 2.2,
    DrawMode mode = DrawMode.stroke,
    int sides = 6,
    double opacity = 1,
  }) {
    return DrawnShape(a, b, t, color: color ?? ink, strokeWidth: w, mode: mode, polygonSides: sides, opacity: opacity);
  }

  DrawnShape circle(Offset c, double r, {double w = 2.2, Color? color}) =>
      s(ShapeType.circle, c - Offset(r, r), c + Offset(r, r), w: w, color: color);

  DrawnShape label(Offset at, String text, {double size = 14, FontWeight weight = FontWeight.w500, Color? color}) {
    return DrawnShape(
      at,
      at,
      ShapeType.text,
      color: color ?? ink,
      strokeWidth: 1,
      fontSize: size,
      fontWeight: weight,
      texts: {'Center': text},
      textPositions: {'Center': at},
    );
  }

  return [
    // ── Front view: bracket plate ──
    s(ShapeType.rectangle, const Offset(100, 120), const Offset(500, 360), w: 3),
    circle(const Offset(140, 160), 13),
    circle(const Offset(460, 160), 13),
    circle(const Offset(140, 320), 13),
    circle(const Offset(460, 320), 13),
    circle(const Offset(300, 240), 58, w: 3),
    circle(const Offset(300, 240), 34),
    s(ShapeType.polygon, const Offset(278, 218), const Offset(322, 262), w: 1.6, sides: 6),
    // centre lines
    s(ShapeType.line, const Offset(220, 240), const Offset(380, 240), w: 0.9, color: accent),
    s(ShapeType.line, const Offset(300, 160), const Offset(300, 320), w: 0.9, color: accent),

    // ── Dimensions ──
    s(ShapeType.dimension, const Offset(100, 90), const Offset(500, 90), w: 1.4, color: accent),
    s(ShapeType.dimension, const Offset(530, 120), const Offset(530, 360), w: 1.4, color: accent),
    s(ShapeType.dimension, const Offset(242, 390), const Offset(358, 390), w: 1.4, color: accent),

    // ── Section A-A: L-angle and U-channel profiles ──
    s(ShapeType.lShape, const Offset(620, 120), const Offset(760, 250), w: 2.4),
    s(ShapeType.lShape, const Offset(620, 120), const Offset(760, 250), mode: DrawMode.fill, opacity: 0.18),
    s(ShapeType.uShape, const Offset(620, 280), const Offset(760, 360), w: 2.4),
    s(ShapeType.uShape, const Offset(620, 280), const Offset(760, 360), mode: DrawMode.fill, opacity: 0.18),
    label(const Offset(640, 92), 'SECTION A-A', size: 13, weight: FontWeight.w700, color: accent),

    // ── Callout ──
    s(ShapeType.arrow, const Offset(420, 450), const Offset(345, 285), w: 1.8, color: accent),
    label(const Offset(400, 455), 'Ø68 BORE  ±0.05', size: 13, weight: FontWeight.w700, color: accent),

    // ── Title block ──
    s(ShapeType.rectangle, const Offset(600, 400), const Offset(800, 500), w: 1.6),
    s(ShapeType.line, const Offset(600, 434), const Offset(800, 434), w: 1),
    s(ShapeType.line, const Offset(600, 467), const Offset(800, 467), w: 1),
    label(const Offset(612, 409), 'BRACKET PLATE', size: 15, weight: FontWeight.w800),
    label(const Offset(612, 442), 'MAT: AL 6061-T6', size: 12),
    label(const Offset(612, 475), 'SCALE 1:2   REV B', size: 12),
  ];
}

/// Adds the demo drawing to [controller] as a single undoable step.
void loadDemoDrawing(DrawingController controller) {
  final dark = controller.theme.backgroundColor.computeLuminance() < 0.5;
  controller.saveStateForUndo();
  controller.drawnShapes
    ..clear()
    ..addAll(
      buildDemoDrawing(
        ink: dark ? Colors.white : const Color(0xFF1F2937),
        accent: dark ? const Color(0xFFFFD54F) : const Color(0xFF2563EB),
      ),
    );
  controller.updateState();
  controller.zoomToFit();
}
