# Industrial Drawing for Flutter

[![Pub Version](https://img.shields.io/pub/v/industrial_drawing_flutter?style=for-the-badge)](https://pub.dev/packages/industrial_drawing_flutter)
[![Pub Points](https://img.shields.io/pub/points/industrial_drawing_flutter?style=for-the-badge)](https://pub.dev/packages/industrial_drawing_flutter/score)
[![License](https://img.shields.io/github/license/akhilnasim1123/industrial-drawing?style=for-the-badge)](LICENSE)
[![Platforms](https://img.shields.io/badge/platforms-android%20%7C%20ios%20%7C%20web%20%7C%20desktop-blue?style=for-the-badge&logo=flutter)](https://flutter.dev)

A **zero-dependency**, CAD-style vector drawing engine for Flutter. Build
engineering sketchers, site-survey tools, whiteboards and annotation apps with
precision tools, real-world units, SVG export and blueprint themes — all
rendered with a single `CustomPainter`.

<p align="center">
  <img src="screenshots/demo.gif" width="720" alt="Animated demo: drawing a bracket plate, switching themes and zooming" />
</p>

<p align="center">
  <img src="screenshots/app_tablet.png" width="720" alt="Example app on a tablet with the blueprint theme" />
</p>

---

## ✨ Features

| | |
| :-- | :-- |
| 🧰 **16 shape types** | Freehand, line, arrow, rectangle, circle, triangle, star, polygon, dimension, text, L / T / U / box profiles, rake, warp |
| 📐 **Real-world units** | `pixelsPerUnit` + `unitLabel` drive the measure tool and dimension labels (`25.0 mm`, `3.2 in`…) |
| 🖨 **SVG & PNG export** | `toSvg()` for vector output; `exportContentAsPNG()` renders headlessly, cropped to the drawing |
| 🎨 **Themes** | `DrawingTheme.light`, `.dark`, `.blueprint` — or your own colors and font |
| 🔍 **Infinite canvas** | Pinch-zoom, two-finger pan, mouse-wheel zoom, `zoomToFit()`; input stays accurate at any scale |
| 🧲 **Snapping** | Snap to grid, snap to other shapes, magnetic alignment guides |
| ⌨️ **Keyboard shortcuts** | Undo/redo, copy/cut/paste, duplicate, delete, arrow-key nudge, tool hotkeys |
| ✍️ **Shape recognition** | Hold at the end of a freehand stroke to turn it into a clean shape |
| 🔒 **Editing** | Move, resize, rotate, flip, warp, lock, layer order, magnet sculpting |
| 👀 **Viewer mode** | `readOnly: true` turns the canvas into a pan/zoom preview |
| ↩️ **Undo / redo** | Bounded history; each gesture is exactly one step |
| 💾 **JSON** | Serialize and restore drawings for storage or sync |
| 📦 **Zero dependencies** | Only the Flutter SDK |

<p align="center">
  <img src="screenshots/themes.png" width="820" alt="The same drawing in light, dark and blueprint themes" />
</p>

---

## 🚀 Getting started

```bash
flutter pub add industrial_drawing_flutter
```

```dart
import 'package:flutter/material.dart';
import 'package:industrial_drawing_flutter/industrial_drawing_flutter.dart';

class SketchPage extends StatefulWidget {
  const SketchPage({super.key});
  @override
  State<SketchPage> createState() => _SketchPageState();
}

class _SketchPageState extends State<SketchPage> {
  final canvasKey = GlobalKey();
  final controller = DrawingController(
    theme: DrawingTheme.blueprint,
    config: const DrawingConfig(pixelsPerUnit: 2, unitLabel: 'mm'),
  );

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(children: [
        DrawingCanvas(controller: controller, canvasKey: canvasKey),
        Positioned(left: 0, right: 0, bottom: 0, child: DrawingToolbar(controller: controller)),
        Positioned(right: 16, top: 80, child: PropertyPanel(controller: controller)),
        Positioned(left: 16, top: 80, child: CanvasControls(controller: controller)),
      ]),
    );
  }
}
```

The ready-made `DrawingToolbar`, `PropertyPanel`, `CanvasControls` and
`DrawingHeader` widgets are optional — the engine is headless, so you can build
your own UI around `DrawingController`.

---

## 🔧 Recipes

### Pick a tool from code

```dart
controller.currentTool = Tool.draw;
controller.currentShape = ShapeType.dimension;
controller.strokeColor = Colors.amber;
controller.strokeWidth = 3;
```

### Export

```dart
final String svg = controller.toSvg();                       // vector, cropped to content
final Uint8List? png = await controller.exportContentAsPNG(  // no widget needed
  pixelRatio: 3,
  transparent: true,
);
final Uint8List? screen = await controller.exportAsPNG(canvasKey, pixelRatio: 2); // current view
```

### Save & restore

```dart
final json = controller.toJson();
controller.loadFromJson(json, clearHistory: true);
```

### Add shapes programmatically

```dart
controller.addShape(DrawnShape(
  const Offset(0, 0), const Offset(200, 0), ShapeType.dimension,
  color: Colors.black, strokeWidth: 1.5,
));
controller.zoomToFit();
```

### Real-world units

```dart
DrawingConfig(pixelsPerUnit: 4, unitLabel: 'mm', unitDecimals: 1); // 4 px = 1 mm
controller.measurementValue;     // "25.0 mm"
controller.measurementDistance;  // 25.0
```

### Themes

```dart
controller.theme = DrawingTheme.dark;
controller.theme = DrawingTheme.blueprint.copyWith(
  selectionColor: Colors.orange,
  fontFamily: 'RobotoMono',
);
```

### Viewer mode

```dart
final viewer = DrawingController(readOnly: true)..loadFromJson(json);
```

### Overlays that follow the drawing

Shape coordinates are in drawing space. Use `worldToScreen` to place a widget
above a shape regardless of pan and zoom:

```dart
final p = controller.worldToScreen(shape.center);
Positioned(left: p.dx, top: p.dy, child: const Icon(Icons.push_pin));
```

### Callbacks

```dart
controller.onTextInputRequested = (pos) => showMyTextDialog(pos);
controller.onSelectionChanged = (shape) => debugPrint('selected: $shape');
controller.onShapeAdded = (shape) => autosave();
```

---

## ⌨️ Keyboard shortcuts

Enabled by default on `DrawingCanvas` (`enableKeyboardShortcuts: false` to opt out).
`DrawingCanvas.shortcutsHelp` gives you the list for a help dialog.

| Keys | Action |
| :-- | :-- |
| `Ctrl/⌘ Z`, `Ctrl/⌘ ⇧ Z` / `Ctrl Y` | Undo / redo |
| `Ctrl/⌘ C` · `X` · `V` · `D` | Copy · cut · paste · duplicate |
| `Delete` / `Backspace` | Delete selection |
| Arrow keys (`⇧` for ×10) | Nudge selection |
| `[` / `]` (`⇧` for back/front) | Layer order |
| `+` `-` `0` `1` | Zoom in, out, reset, fit |
| `V` `H` `P` `L` `A` `R` `O` `T` `D` `M` `E` | Select, pan, pen, line, arrow, rect, circle, text, dimension, measure, eraser |
| `G` / `S` | Toggle grid / snap to grid |
| `Esc` | Cancel / deselect |

---

## 📖 API overview

| `DrawingController` | |
| :-- | :-- |
| `shapes` / `drawnShapes` | Read-only / mutable shape list |
| `addShape`, `removeShape`, `clearAll` | Shape CRUD |
| `undo`, `redo`, `canUndo`, `canRedo`, `clearHistory` | History |
| `copySelected`, `cutSelected`, `paste`, `duplicateSelectedShape` | Clipboard |
| `nudgeSelected`, `rotateSelectedShape`, `flipHorizontal`, `flipVertical` | Transform |
| `bringToFront`, `sendToBack`, `layerUp`, `layerDown`, `toggleLockSelected` | Arrange |
| `zoomTo`, `zoomIn`, `zoomOut`, `zoomToFit`, `resetView` | Viewport |
| `screenToWorld`, `worldToScreen`, `shapeAt` | Coordinates & hit-testing |
| `toSvg`, `exportContentAsPNG`, `exportAsPNG`, `toJson`, `loadFromJson` | Import / export |
| `theme`, `readOnly`, `snapToGrid`, `showGrid` | Modes |

`DrawingConfig` tunes limits and behaviour: `maxUndoSteps`, `minScale`,
`maxScale`, `gridSize`, `snapThreshold`, `eraserRadius`, `magnetRadius`,
`pixelsPerUnit`, `unitLabel`, `unitDecimals`, `nudgeDistance`, and more.

---

## 🏗 Architecture

```text
lib/
├── industrial_drawing_flutter.dart   # Public entry point
└── src/
    ├── controllers/   DrawingController — all state & gesture logic (headless, testable)
    ├── models/        DrawnShape, DrawingTheme, enums
    ├── helpers/       ShapeGeometry, snapping, shape recognition
    ├── export/        SvgExporter
    ├── painters/      DrawingPainter — a single CustomPainter
    └── widgets/       DrawingCanvas + optional toolbar, panels and controls
```

Screen and SVG output share one geometry source (`ShapeGeometry`), so what you
export is exactly what you see.

---

## 🤝 Contributing

Issues and pull requests are welcome. Run `flutter analyze` and `flutter test`
before submitting. Screenshots and social images are generated from the real
widgets with `tool/make_media.sh`.

## 📄 License

MIT — see [LICENSE](LICENSE).
