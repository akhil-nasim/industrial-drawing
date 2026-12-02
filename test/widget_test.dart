import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:industrial_drawing_flutter/industrial_drawing_flutter.dart';

Future<DrawingController> _pumpCanvas(WidgetTester tester) async {
  final controller = DrawingController();
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: DrawingCanvas(controller: controller, canvasKey: GlobalKey()),
      ),
    ),
  );
  return controller;
}

void main() {
  test('DrawingController initializes cleanly', () {
    final controller = DrawingController();
    expect(controller.drawnShapes, isEmpty);
    expect(controller.currentTool, Tool.draw);
  });

  testWidgets('canvas reports its viewport size', (tester) async {
    final c = await _pumpCanvas(tester);
    expect(c.viewportSize, tester.getSize(find.byType(DrawingCanvas)));
  });

  testWidgets('dragging on the canvas draws a shape', (tester) async {
    final c = await _pumpCanvas(tester);
    c
      ..currentTool = Tool.draw
      ..currentShape = ShapeType.rectangle;
    await tester.dragFrom(const Offset(100, 100), const Offset(150, 80));
    await tester.pump();
    expect(c.shapes, hasLength(1));
    expect(c.shapes.single.type, ShapeType.rectangle);
  });

  testWidgets('drawing stays under the finger after zooming', (tester) async {
    final c = await _pumpCanvas(tester);
    c
      ..currentTool = Tool.draw
      ..currentShape = ShapeType.line
      ..toggleSnapping()
      ..zoomTo(2, focalPoint: const Offset(50, 50));
    await tester.pump();
    final gesture = await tester.startGesture(const Offset(300, 300));
    await gesture.moveTo(const Offset(340, 300));
    await gesture.moveTo(const Offset(400, 300));
    await gesture.up();
    await tester.pump();
    final line = c.shapes.single;
    final end = c.worldToScreen(line.end);
    expect(end.dx, closeTo(400, 0.5));
    expect(end.dy, closeTo(300, 0.5));
  });

  testWidgets('keyboard shortcuts undo and switch tools', (tester) async {
    final c = await _pumpCanvas(tester);
    c.currentShape = ShapeType.rectangle;
    await tester.dragFrom(const Offset(100, 100), const Offset(60, 60));
    await tester.pump();
    expect(c.shapes, hasLength(1));

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
    expect(c.shapes, isEmpty);

    await tester.sendKeyEvent(LogicalKeyboardKey.keyV);
    expect(c.currentTool, Tool.select);
  });
}
