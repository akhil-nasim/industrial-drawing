import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:industrial_drawing_flutter/industrial_drawing_flutter.dart';

DrawingController _controllerWithViewport({DrawingConfig config = const DrawingConfig()}) {
  return DrawingController(config: config)..setViewportSize(const Size(800, 600));
}

void _drag(DrawingController c, Offset from, Offset to, {int steps = 5}) {
  c.handlePanStart(from);
  for (var i = 1; i <= steps; i++) {
    final p = Offset.lerp(from, to, i / steps)!;
    c.handlePanUpdate(p, (to - from) / steps.toDouble());
  }
  c.handlePanEnd();
}

DrawnShape _rect(Offset a, Offset b) => DrawnShape(a, b, ShapeType.rectangle, color: Colors.black, strokeWidth: 2);

void main() {
  group('drawing', () {
    test('drag with the rectangle tool creates a rectangle', () {
      final c = _controllerWithViewport()
        ..currentTool = Tool.draw
        ..currentShape = ShapeType.rectangle;
      _drag(c, const Offset(10, 10), const Offset(110, 60));
      expect(c.shapes, hasLength(1));
      expect(c.shapes.single.type, ShapeType.rectangle);
      expect(c.shapes.single.end, const Offset(110, 60));
      expect(c.canUndo, isTrue);
    });

    test('snapToGrid rounds new shape corners to the grid', () {
      final c = _controllerWithViewport()
        ..currentTool = Tool.draw
        ..currentShape = ShapeType.rectangle
        ..snapToGrid = true
        ..toggleSnapping(); // disable shape snapping so only the grid applies
      _drag(c, const Offset(13, 27), const Offset(98, 61));
      final s = c.shapes.single;
      expect(s.start, const Offset(20, 20));
      expect(s.end, const Offset(100, 60));
    });

    test('freehand stroke records path points', () {
      final c = _controllerWithViewport();
      _drag(c, Offset.zero, const Offset(100, 100), steps: 10);
      expect(c.shapes.single.type, ShapeType.freehand);
      expect(c.shapes.single.pathPoints!.length, greaterThan(5));
    });

    test('readOnly ignores drawing and pans instead', () {
      final c = _controllerWithViewport()
        ..currentTool = Tool.draw
        ..currentShape = ShapeType.rectangle
        ..readOnly = true;
      _drag(c, Offset.zero, const Offset(50, 0));
      expect(c.shapes, isEmpty);
      expect(c.canvasOffset.dx, closeTo(50, 0.001));
    });
  });

  group('selection & undo', () {
    test('tapping to select does not create an undo step', () {
      final c = _controllerWithViewport()..addShape(_rect(const Offset(0, 0), const Offset(100, 100)));
      c.currentTool = Tool.select;
      c.handleTapDown(const Offset(50, 50));
      expect(c.selectedShape, isNotNull);
      expect(c.canUndo, isFalse);
    });

    test('moving a shape is a single undoable step', () {
      final c = _controllerWithViewport()..addShape(_rect(const Offset(0, 0), const Offset(100, 100)));
      c
        ..currentTool = Tool.select
        ..toggleSnapping();
      _drag(c, const Offset(50, 50), const Offset(150, 50));
      expect(c.shapes.single.start.dx, closeTo(100, 0.001));
      expect(c.undoCount, 1);
      c.undo();
      expect(c.shapes.single.start, Offset.zero);
    });

    test('a locked shape does not block selecting other shapes', () {
      final locked = _rect(const Offset(0, 0), const Offset(50, 50))..isLocked = true;
      final other = _rect(const Offset(200, 200), const Offset(300, 300));
      final c = _controllerWithViewport()
        ..addShape(locked)
        ..addShape(other)
        ..currentTool = Tool.select;
      c.handleTapDown(const Offset(250, 250));
      expect(c.selectedShape, same(other));
    });

    test('eraser stroke creates one undo step and skips locked shapes', () {
      final c = _controllerWithViewport()
        ..addShape(_rect(const Offset(0, 0), const Offset(40, 40)))
        ..addShape(_rect(const Offset(100, 0), const Offset(140, 40)))
        ..addShape(_rect(const Offset(200, 0), const Offset(240, 40))..isLocked = true)
        ..currentTool = Tool.eraser;
      _drag(c, const Offset(20, 20), const Offset(220, 20), steps: 20);
      expect(c.shapes, hasLength(1));
      expect(c.shapes.single.isLocked, isTrue);
      expect(c.undoCount, 1);
      c.undo();
      expect(c.shapes, hasLength(3));
    });

    test('undo history is bounded by maxUndoSteps', () {
      final c = _controllerWithViewport(config: const DrawingConfig(maxUndoSteps: 3));
      for (var i = 0; i < 10; i++) {
        c.saveStateForUndo();
      }
      expect(c.undoCount, 3);
    });
  });

  group('clipboard & editing', () {
    test('copy/paste cascades and selects the pasted shape', () {
      final c = _controllerWithViewport()..addShape(_rect(Offset.zero, const Offset(10, 10)));
      c.selectedShape = c.shapes.first;
      c
        ..copySelected()
        ..paste()
        ..paste();
      expect(c.shapes, hasLength(3));
      expect(c.shapes[1].start, const Offset(20, 20));
      expect(c.shapes[2].start, const Offset(40, 40));
      expect(c.selectedShape, same(c.shapes[2]));
    });

    test('cut removes the shape and paste restores it', () {
      final c = _controllerWithViewport()..addShape(_rect(Offset.zero, const Offset(10, 10)));
      c.selectedShape = c.shapes.first;
      c.cutSelected();
      expect(c.shapes, isEmpty);
      c.paste();
      expect(c.shapes, hasLength(1));
    });

    test('nudge, bringToFront, sendToBack and lock', () {
      final a = _rect(Offset.zero, const Offset(10, 10));
      final b = _rect(Offset.zero, const Offset(10, 10));
      final c = _controllerWithViewport()
        ..addShape(a)
        ..addShape(b);
      c.selectedShape = a;
      c.nudgeSelected(const Offset(5, 0));
      expect(a.start, const Offset(5, 0));
      c.bringToFront();
      expect(c.shapes.last, same(a));
      c.sendToBack();
      expect(c.shapes.first, same(a));
      c.toggleLockSelected();
      c.nudgeSelected(const Offset(5, 0));
      expect(a.start, const Offset(5, 0), reason: 'locked shapes cannot move');
    });
  });

  group('viewport', () {
    test('screenToWorld and worldToScreen are inverses', () {
      final c = _controllerWithViewport();
      c.zoomTo(2.5, focalPoint: const Offset(100, 100));
      c.canvasOffset += const Offset(30, -12);
      const p = Offset(321, 123);
      final back = c.worldToScreen(c.screenToWorld(p));
      expect(back.dx, closeTo(p.dx, 1e-9));
      expect(back.dy, closeTo(p.dy, 1e-9));
    });

    test('zoomTo keeps the focal point fixed', () {
      final c = _controllerWithViewport();
      const focal = Offset(200, 150);
      final before = c.screenToWorld(focal);
      c.zoomTo(3, focalPoint: focal);
      final after = c.screenToWorld(focal);
      expect(after.dx, closeTo(before.dx, 1e-9));
      expect(after.dy, closeTo(before.dy, 1e-9));
    });

    test('zoomToFit brings all content on screen', () {
      final c = _controllerWithViewport(config: const DrawingConfig(minScale: 0.05))
        ..addShape(_rect(const Offset(-2000, -2000), const Offset(-1000, -1500)))
        ..addShape(_rect(const Offset(3000, 1000), const Offset(3500, 1200)));
      c.zoomToFit();
      for (final s in c.shapes) {
        final tl = c.worldToScreen(s.visualBounds.topLeft);
        final br = c.worldToScreen(s.visualBounds.bottomRight);
        expect(tl.dx, greaterThanOrEqualTo(0));
        expect(tl.dy, greaterThanOrEqualTo(0));
        expect(br.dx, lessThanOrEqualTo(800));
        expect(br.dy, lessThanOrEqualTo(600));
      }
    });

    test('scale is clamped to config limits', () {
      final c = _controllerWithViewport(config: const DrawingConfig(minScale: 0.5, maxScale: 2));
      c.zoomTo(100);
      expect(c.canvasScale, 2);
      c.zoomTo(0.01);
      expect(c.canvasScale, 0.5);
    });
  });

  group('units', () {
    test('measurement uses pixelsPerUnit and unitLabel', () {
      final c = _controllerWithViewport(config: const DrawingConfig(pixelsPerUnit: 4, unitLabel: 'cm', unitDecimals: 1))
        ..currentTool = Tool.measure;
      c.handlePanStart(Offset.zero);
      c.handlePanUpdate(const Offset(100, 0), const Offset(100, 0));
      expect(c.measurementValue, '25.0 cm');
      expect(c.measurementDistance, 25);
    });
  });

  group('serialization', () {
    test('JSON round-trip preserves every shape type', () {
      final c = _controllerWithViewport();
      for (final t in ShapeType.values) {
        c.addShape(
          DrawnShape(
            const Offset(1, 2),
            const Offset(30, 40),
            t,
            color: const Color(0xFF123456),
            strokeWidth: 3,
            rotation: 0.5,
            opacity: 0.7,
            texts: {'Center': 'hi'},
            textPositions: {'Center': const Offset(5, 5)},
            pathPoints: t == ShapeType.freehand || t == ShapeType.warp
                ? List.generate(8, (i) => Offset(i.toDouble(), i * 2.0))
                : null,
          ),
        );
      }
      final json = c.toJson();
      final d = DrawingController()..loadFromJson(json, clearHistory: true);
      expect(d.shapes, hasLength(ShapeType.values.length));
      expect(d.toJson(), json);
      expect(d.canUndo, isFalse);
    });

    test('loadFromJson accepts a {shapes: [...]} document and is undoable', () {
      final c = DrawingController()..addShape(_rect(Offset.zero, const Offset(1, 1)));
      final doc = jsonEncode({'version': 1, 'shapes': jsonDecode(c.toJson())});
      final d = DrawingController()..loadFromJson(doc);
      expect(d.shapes, hasLength(1));
      d.undo();
      expect(d.shapes, isEmpty);
    });

    test('loadFromJson rejects garbage', () {
      expect(() => DrawingController().loadFromJson('{"foo": 1}'), throwsFormatException);
    });
  });

  group('export', () {
    test('toSvg produces a valid document with every shape', () {
      final c = DrawingController();
      for (final t in ShapeType.values) {
        c.addShape(
          DrawnShape(
            const Offset(10, 10),
            const Offset(60, 50),
            t,
            color: Colors.red,
            strokeWidth: 2,
            texts: t == ShapeType.text ? {'Center': 'A < B & C'} : {},
            textPositions: t == ShapeType.text ? {'Center': const Offset(10, 10)} : {},
            pathPoints: t == ShapeType.freehand || t == ShapeType.warp
                ? List.generate(8, (i) => Offset(10 + i * 5.0, 10 + i * 4.0))
                : null,
          ),
        );
      }
      final svg = c.toSvg();
      expect(svg, startsWith('<?xml'));
      expect(svg.trim(), endsWith('</svg>'));
      expect(svg, contains('<circle'));
      expect(svg, contains('A &lt; B &amp; C'));
      expect('<g'.allMatches(svg).length, ShapeType.values.length);
    });

    test('exportContentAsPNG renders headlessly', () async {
      final c = DrawingController()..addShape(_rect(Offset.zero, const Offset(100, 50)));
      final png = await c.exportContentAsPNG(pixelRatio: 1, padding: 10);
      expect(png, isNotNull);
      // PNG signature
      expect(png!.sublist(0, 4), [0x89, 0x50, 0x4E, 0x47]);
    });

    test('exportContentAsPNG returns null for an empty drawing', () async {
      expect(await DrawingController().exportContentAsPNG(), isNull);
    });
  });

  group('theme', () {
    test('changing theme notifies listeners', () {
      final c = DrawingController();
      var calls = 0;
      c.addListener(() => calls++);
      c.theme = DrawingTheme.blueprint;
      c.theme = DrawingTheme.blueprint; // no-op
      expect(calls, 1);
      expect(DrawingTheme.dark.copyWith(), DrawingTheme.dark);
    });
  });
}
