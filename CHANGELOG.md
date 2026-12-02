## 1.1.0

The "engineering-grade" release: the package is now dependency-free, input is
accurate at any zoom level, and drawings can be exported as SVG.

### New
* **SVG export** — `controller.toSvg()` and `SvgExporter` produce a standalone, resolution-independent SVG that matches the canvas exactly.
* **Headless PNG export** — `exportContentAsPNG()` renders the drawing cropped to its content, without a widget or `GlobalKey`.
* **Themes** — `DrawingTheme` with `light`, `dark` and `blueprint` presets, `copyWith`, and a `fontFamily` for canvas text. Set via `controller.theme`.
* **Real-world units** — `DrawingConfig.pixelsPerUnit`, `unitLabel` and `unitDecimals` drive the measure tool and dimension labels; `measurementDistance` exposes the numeric value.
* **Zoom & pan** — pinch-to-zoom, two-finger pan and mouse-wheel zoom around the focal point; `zoomTo`, `zoomToFit`, `screenToWorld` and `worldToScreen`.
* **Keyboard shortcuts** — undo/redo, copy/cut/paste, duplicate, delete, arrow-key nudge, layer order, zoom and tool hotkeys (`DrawingCanvas.enableKeyboardShortcuts`, `DrawingCanvas.shortcutsHelp`).
* **Snap to grid** — `controller.snapToGrid` for new and moved shapes, plus a toggle in `CanvasControls`.
* **Viewer mode** — `DrawingController(readOnly: true)` / `controller.readOnly`.
* **Editing** — `copySelected`, `cutSelected`, `paste`, `nudgeSelected`, `bringToFront`, `sendToBack`, `toggleLockSelected`, `deselect`, `cancel`, `shapeAt`, `clearHistory`.
* **Hover cursors** for the eraser and magnet on desktop/web, and tool-appropriate mouse cursors.
* `DrawnShape.visualBounds` and `DrawnShape.translate`; `ShapeGeometry` exposes renderer-agnostic outlines.
* `CanvasControls` gains *Zoom to Fit* and *Snap to Grid* buttons.

### Fixed
* Drawing, selecting and erasing were offset after panning or zooming — pointer positions are now mapped into drawing space.
* `exportAsPNG` ignored `pixelRatio` (the image was cropped instead of scaled) and always used a white background.
* The eraser pushed an undo step on every pointer move; it now records one step per stroke and no longer erases locked shapes.
* Tapping a shape pushed empty undo steps, while resizing was not undoable; each edit gesture is now exactly one undo step.
* A single locked shape made every other shape unselectable.
* `DrawingConfig.magnetRadius` / `magnetStrength` and `gridSize` were ignored.
* `DrawingCanvas.backgroundColor` was ignored; the grid now covers the whole view at any pan/zoom and shows major lines.
* Toolbar labels did not inherit the app's font family.
* `loadFromJson` now tolerates missing optional fields and accepts `{"shapes": [...]}` documents.

### Changed
* **Zero dependencies**: removed `icons_plus`, `google_fonts`, `flutter_colorpicker`, `path_provider`, `share_plus` and `cupertino_icons` from the package (the example app still uses some of them).
* `exportAsPNG(pixelRatio:)` is now a `double` (int literals still work).
* The core engine (controller, models, helpers, painter, `DrawingCanvas`) no longer imports the Material library, so it works in Cupertino or custom-design apps and is ready for Flutter 3.47's `material_ui` split. The optional toolbar/panel widgets still use Material.
* `DrawingCanvas` is now a `StatefulWidget` and positions passed to `handlePan*`/`handleTapDown` are drawing coordinates.
* `zoomIn` / `zoomOut` zoom by 20% around the viewport center.
* Added a test suite (controller, viewport, serialization, export and widget tests).

## 1.0.6

* Added screenshots to the package description on pub.dev and GitHub repository.

## 1.0.5

* Added **Magnet Tool** — a sculpting brush that attracts shape vertices toward the cursor with configurable radius and strength.
* Added **Magnetic Alignment Guides** — dashed magenta guide lines that appear when dragging shapes, showing edge/center alignment with other shapes.
* New `LineSegment` model for alignment guide representation.
* New `DrawingConfig` options: `magnetRadius`, `magnetStrength`, `alignmentGuideThreshold`.
* Added Magnet tool button to the toolbar and dedicated property panel with radius/strength sliders.

## 1.0.4

* Upgraded package dependencies (`cupertino_icons`, `google_fonts`, and `share_plus`) to support their latest stable versions.
* Fixed layout lint warnings in drawing header widget.

## 1.0.3

* Fixed all lints across the codebase (replaced deprecated APIs, resolved `withOpacity` vs `withValues` precision warnings).
* Cleaned up redundant imports and trailing directives.
* Formatted pubspec description to satisfy pub.dev best practices.
* Removed warnings inside the example project directory.

## 1.0.2

* Updated repository links and documentation.

## 1.0.0

* Initial release.
* A high-performance, production-ready vector drawing engine for Flutter.
* Supports 14 shape types, select, move, resize, rotate, duplicate, flip, delete shapes.
* Eraser tool, measurement tool, shape recognition.
* Smart snapping, undo/redo.
* JSON serialization/deserialization and PNG export.
