import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// Visual styling for the drawing surface: background, grid, selection
/// chrome, guides and tool cursors.
///
/// Set it on [DrawingController.theme]. Three presets ship with the package:
/// [DrawingTheme.light] (default), [DrawingTheme.dark] and
/// [DrawingTheme.blueprint].
///
/// ```dart
/// controller.theme = DrawingTheme.blueprint;
/// controller.theme = DrawingTheme.dark.copyWith(selectionColor: Colors.orange);
/// ```
@immutable
class DrawingTheme {
  /// Fill color behind the drawing.
  final Color backgroundColor;

  /// Color of the minor grid lines.
  final Color gridColor;

  /// Color of every 5th (major) grid line. Falls back to [gridColor] if null.
  final Color? majorGridColor;

  /// Width of the minor grid lines.
  final double gridStrokeWidth;

  /// Color of the selection box and handles.
  final Color selectionColor;

  /// Color of the selection box of a locked shape.
  final Color lockedColor;

  /// Color of the magnetic alignment guides and the magnet cursor.
  final Color guideColor;

  /// Color of the measurement tool line.
  final Color measurementColor;

  /// Color of the eraser cursor.
  final Color eraserColor;

  /// Font family for all text drawn on the canvas (text shapes, labels and
  /// dimension values). Null uses the platform default font.
  final String? fontFamily;

  /// Creates a theme. Defaults match [DrawingTheme.light].
  const DrawingTheme({
    this.backgroundColor = const Color(0xFFFFFFFF),
    this.gridColor = const Color(0xFFE0E0E0),
    this.majorGridColor = const Color(0xFFC7C7C7),
    this.gridStrokeWidth = 0.5,
    this.selectionColor = const Color(0xFF2196F3),
    this.lockedColor = const Color(0xFFF44336),
    this.guideColor = const Color(0xFFE040FB),
    this.measurementColor = const Color(0xFF2196F3),
    this.eraserColor = const Color(0xFFF44336),
    this.fontFamily,
  });

  /// White paper with a light grey grid (default).
  static const DrawingTheme light = DrawingTheme();

  /// Dark slate canvas for low-light environments.
  static const DrawingTheme dark = DrawingTheme(
    backgroundColor: Color(0xFF111827),
    gridColor: Color(0xFF1F2937),
    majorGridColor: Color(0xFF374151),
    selectionColor: Color(0xFF60A5FA),
    lockedColor: Color(0xFFF87171),
    guideColor: Color(0xFFF0ABFC),
    measurementColor: Color(0xFF60A5FA),
    eraserColor: Color(0xFFF87171),
  );

  /// Classic engineering blueprint: deep blue paper with a white grid.
  static const DrawingTheme blueprint = DrawingTheme(
    backgroundColor: Color(0xFF0B3D91),
    gridColor: Color(0x22FFFFFF),
    majorGridColor: Color(0x44FFFFFF),
    selectionColor: Color(0xFFFFD54F),
    lockedColor: Color(0xFFFF8A80),
    guideColor: Color(0xFFFFD54F),
    measurementColor: Color(0xFFFFD54F),
    eraserColor: Color(0xFFFF8A80),
  );

  /// Returns a copy with the given fields replaced.
  DrawingTheme copyWith({
    Color? backgroundColor,
    Color? gridColor,
    Color? majorGridColor,
    double? gridStrokeWidth,
    Color? selectionColor,
    Color? lockedColor,
    Color? guideColor,
    Color? measurementColor,
    Color? eraserColor,
    String? fontFamily,
  }) {
    return DrawingTheme(
      backgroundColor: backgroundColor ?? this.backgroundColor,
      gridColor: gridColor ?? this.gridColor,
      majorGridColor: majorGridColor ?? this.majorGridColor,
      gridStrokeWidth: gridStrokeWidth ?? this.gridStrokeWidth,
      selectionColor: selectionColor ?? this.selectionColor,
      lockedColor: lockedColor ?? this.lockedColor,
      guideColor: guideColor ?? this.guideColor,
      measurementColor: measurementColor ?? this.measurementColor,
      eraserColor: eraserColor ?? this.eraserColor,
      fontFamily: fontFamily ?? this.fontFamily,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is DrawingTheme &&
      other.backgroundColor == backgroundColor &&
      other.gridColor == gridColor &&
      other.majorGridColor == majorGridColor &&
      other.gridStrokeWidth == gridStrokeWidth &&
      other.selectionColor == selectionColor &&
      other.lockedColor == lockedColor &&
      other.guideColor == guideColor &&
      other.measurementColor == measurementColor &&
      other.eraserColor == eraserColor &&
      other.fontFamily == fontFamily;

  @override
  int get hashCode => Object.hash(
    backgroundColor,
    gridColor,
    majorGridColor,
    gridStrokeWidth,
    selectionColor,
    lockedColor,
    guideColor,
    measurementColor,
    eraserColor,
    fontFamily,
  );
}
