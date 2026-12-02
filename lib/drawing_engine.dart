/// # Industrial Drawing Engine
///
/// A modular, CustomPainter-based drawing engine for Flutter.
///
/// ## Features
/// - 16 shape types (freehand, line, arrow, rectangle, circle, triangle,
///   star, polygon, dimension, text, L/T/U/box profiles, rake, warp)
/// - Select, move, resize, rotate, duplicate, flip, lock, copy/paste shapes
/// - Real-world units for measurements and dimension labels
/// - SVG export, headless PNG export and JSON serialization
/// - Light, dark and blueprint themes ([DrawingTheme])
/// - Pinch/wheel zoom, pan, zoom-to-fit and viewer (read-only) mode
/// - Grid snapping, shape snapping and alignment guides
/// - Keyboard shortcuts for desktop and web
/// - Bounded undo/redo
/// - Zero dependencies beyond the Flutter SDK
///
/// ## Quick Start
/// ```dart
/// import 'package:industrial_drawing_flutter/industrial_drawing_flutter.dart';
///
/// final controller = DrawingController(
///   theme: DrawingTheme.blueprint,
///   config: DrawingConfig(pixelsPerUnit: 2, unitLabel: 'mm'),
/// );
///
/// // In your widget tree:
/// DrawingCanvas(controller: controller, canvasKey: GlobalKey())
///
/// // Export
/// final svg = controller.toSvg();
/// ```
library;

// Models
export 'src/models/enums.dart';
export 'src/models/drawn_shape.dart';
export 'src/models/line_segment.dart';
export 'src/models/drawing_theme.dart';

// Controller
export 'src/controllers/drawing_controller.dart';

// Helpers
export 'src/helpers/shape_recognition.dart';
export 'src/helpers/snap_helpers.dart';
export 'src/helpers/shape_geometry.dart';

// Export
export 'src/export/svg_exporter.dart';

// Painter
export 'src/painters/drawing_painter.dart';

// Widgets
export 'src/widgets/canvas.dart';
export 'src/widgets/drawing_toolbar.dart';
export 'src/widgets/property_panel.dart';
export 'src/widgets/canvas_controls.dart';
export 'src/widgets/drawing_header.dart';
