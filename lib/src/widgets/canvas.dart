import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../controllers/drawing_controller.dart';
import '../models/enums.dart';
import '../painters/drawing_painter.dart';

/// The core interactive drawing surface.
///
/// Binds pointer, touch, mouse-wheel and keyboard input to the
/// [DrawingController] and renders via [DrawingPainter]. Pointer positions are
/// converted to drawing coordinates, so drawing stays accurate at any zoom
/// level or pan offset.
///
/// Built-in interactions:
/// - **One finger / mouse drag** — use the current tool.
/// - **Two-finger pinch & drag** — zoom and pan (when [enableZoomGestures]).
/// - **Mouse wheel / trackpad scroll** — zoom around the cursor.
/// - **Keyboard shortcuts** (when [enableKeyboardShortcuts]) — see
///   [DrawingCanvas.shortcutsHelp].
class DrawingCanvas extends StatefulWidget {
  /// The controller that manages all drawing state.
  final DrawingController controller;

  /// A [GlobalKey] for the [RepaintBoundary] — used by
  /// [DrawingController.exportAsPNG].
  final GlobalKey canvasKey;

  /// Overrides [DrawingTheme.backgroundColor] of the controller's theme.
  final Color? backgroundColor;

  /// Enables desktop/web keyboard shortcuts (undo, delete, copy/paste, tool
  /// hotkeys, arrow-key nudging…).
  final bool enableKeyboardShortcuts;

  /// Enables pinch-to-zoom, two-finger pan and mouse-wheel zoom.
  final bool enableZoomGestures;

  /// Optional focus node for keyboard shortcuts.
  final FocusNode? focusNode;

  /// Whether the canvas requests keyboard focus when first built.
  final bool autofocus;

  /// Creates a drawing canvas.
  const DrawingCanvas({
    super.key,
    required this.controller,
    required this.canvasKey,
    this.backgroundColor,
    this.enableKeyboardShortcuts = true,
    this.enableZoomGestures = true,
    this.focusNode,
    this.autofocus = false,
  });

  /// Human-readable list of the keyboard shortcuts, handy for a help dialog.
  static const Map<String, String> shortcutsHelp = {
    'Ctrl/⌘ + Z': 'Undo',
    'Ctrl/⌘ + Shift + Z, Ctrl + Y': 'Redo',
    'Ctrl/⌘ + C / X / V': 'Copy / cut / paste',
    'Ctrl/⌘ + D': 'Duplicate',
    'Delete / Backspace': 'Delete selection',
    'Arrow keys (+ Shift)': 'Nudge selection 1 px (10 px)',
    'Esc': 'Cancel / deselect',
    '[ / ]': 'Send backward / bring forward',
    '+ / - / 0 / 1': 'Zoom in / out / reset / fit',
    'V H P L A R O T M E': 'Select, Pan, Pen, Line, Arrow, Rect, Circle, Text, Measure, Eraser',
    'G / S': 'Toggle grid / snap to grid',
  };

  @override
  State<DrawingCanvas> createState() => _DrawingCanvasState();
}

class _DrawingCanvasState extends State<DrawingCanvas> {
  FocusNode? _ownFocusNode;
  FocusNode get _focusNode => widget.focusNode ?? (_ownFocusNode ??= FocusNode(debugLabel: 'DrawingCanvas'));

  bool _multiTouch = false;
  bool _singleActive = false;
  double _lastScale = 1.0;

  DrawingController get _c => widget.controller;

  @override
  void dispose() {
    _ownFocusNode?.dispose();
    super.dispose();
  }

  Offset _world(Offset local) => _c.screenToWorld(local);

  // ── Gestures ──

  void _onScaleStart(ScaleStartDetails d) {
    _lastScale = 1.0;
    if (d.pointerCount >= 2 && widget.enableZoomGestures) {
      _multiTouch = true;
      return;
    }
    _multiTouch = false;
    _singleActive = true;
    _c.handlePanStart(_world(d.localFocalPoint));
  }

  void _onScaleUpdate(ScaleUpdateDetails d) {
    if (d.pointerCount >= 2 && widget.enableZoomGestures) {
      if (_singleActive) {
        _singleActive = false;
        _c.handlePanEnd();
      }
      _multiTouch = true;
      final inc = d.scale / _lastScale;
      _lastScale = d.scale;
      if (inc.isFinite && inc > 0 && (inc - 1).abs() > 1e-4) {
        _c.handleScaleUpdate(inc, d.localFocalPoint);
      }
      _c.canvasOffset += d.focalPointDelta;
      return;
    }
    if (_multiTouch || !_singleActive) return;
    _c.handlePanUpdate(_world(d.localFocalPoint), d.focalPointDelta);
  }

  void _onScaleEnd(ScaleEndDetails d) {
    if (_singleActive) _c.handlePanEnd();
    _singleActive = false;
    _multiTouch = false;
  }

  void _onPointerSignal(PointerSignalEvent e) {
    if (!widget.enableZoomGestures || e is! PointerScrollEvent) return;
    GestureBinding.instance.pointerSignalResolver.register(e, (event) {
      final dy = (event as PointerScrollEvent).scrollDelta.dy;
      if (dy == 0) return;
      _c.handleScaleUpdate(math.exp(-dy / 400), event.localPosition);
    });
  }

  // ── Keyboard ──

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (!widget.enableKeyboardShortcuts || event is KeyUpEvent) return KeyEventResult.ignored;
    final keys = HardwareKeyboard.instance;
    final mod = keys.isControlPressed || keys.isMetaPressed;
    final shift = keys.isShiftPressed;
    final k = event.logicalKey;
    final c = _c;
    final editable = !c.readOnly;

    bool handled = true;
    if (mod && k == LogicalKeyboardKey.keyZ && editable) {
      shift ? c.redo() : c.undo();
    } else if (mod && k == LogicalKeyboardKey.keyY && editable) {
      c.redo();
    } else if (mod && k == LogicalKeyboardKey.keyC) {
      c.copySelected();
    } else if (mod && k == LogicalKeyboardKey.keyX && editable) {
      c.cutSelected();
    } else if (mod && k == LogicalKeyboardKey.keyV && editable) {
      c.paste();
    } else if (mod && k == LogicalKeyboardKey.keyD && editable) {
      c.duplicateSelectedShape();
    } else if (mod) {
      handled = false;
    } else if ((k == LogicalKeyboardKey.delete || k == LogicalKeyboardKey.backspace) && editable) {
      c.deleteSelectedShape();
    } else if (k == LogicalKeyboardKey.escape) {
      c.cancel();
    } else if (_arrow(k) != null && c.selectedShape != null && editable) {
      c.nudgeSelected(_arrow(k)! * c.config.nudgeDistance * (shift ? 10 : 1));
    } else if (k == LogicalKeyboardKey.bracketRight && editable) {
      shift ? c.bringToFront() : c.layerUp();
    } else if (k == LogicalKeyboardKey.bracketLeft && editable) {
      shift ? c.sendToBack() : c.layerDown();
    } else if (k == LogicalKeyboardKey.equal || k == LogicalKeyboardKey.add || k == LogicalKeyboardKey.numpadAdd) {
      c.zoomIn();
    } else if (k == LogicalKeyboardKey.minus || k == LogicalKeyboardKey.numpadSubtract) {
      c.zoomOut();
    } else if (k == LogicalKeyboardKey.digit0) {
      c.resetView();
    } else if (k == LogicalKeyboardKey.digit1) {
      c.zoomToFit();
    } else if (k == LogicalKeyboardKey.keyG) {
      c.showGrid = !c.showGrid;
    } else if (k == LogicalKeyboardKey.keyS) {
      c.snapToGrid = !c.snapToGrid;
    } else if (editable && _toolHotkey(k)) {
      // handled
    } else {
      handled = false;
    }
    return handled ? KeyEventResult.handled : KeyEventResult.ignored;
  }

  Offset? _arrow(LogicalKeyboardKey k) {
    if (k == LogicalKeyboardKey.arrowLeft) return const Offset(-1, 0);
    if (k == LogicalKeyboardKey.arrowRight) return const Offset(1, 0);
    if (k == LogicalKeyboardKey.arrowUp) return const Offset(0, -1);
    if (k == LogicalKeyboardKey.arrowDown) return const Offset(0, 1);
    return null;
  }

  bool _toolHotkey(LogicalKeyboardKey k) {
    const tools = {'V': Tool.select, 'H': Tool.pan, 'M': Tool.measure, 'E': Tool.eraser};
    const shapes = {
      'P': ShapeType.freehand,
      'L': ShapeType.line,
      'A': ShapeType.arrow,
      'R': ShapeType.rectangle,
      'O': ShapeType.circle,
      'T': ShapeType.text,
      'D': ShapeType.dimension,
    };
    final label = k.keyLabel.toUpperCase();
    if (tools.containsKey(label)) {
      _c.currentTool = tools[label]!;
      return true;
    }
    if (shapes.containsKey(label)) {
      _c.currentTool = Tool.draw;
      _c.currentShape = shapes[label]!;
      return true;
    }
    return false;
  }

  MouseCursor _cursor() {
    if (_c.readOnly || _c.currentTool == Tool.pan) return SystemMouseCursors.grab;
    switch (_c.currentTool) {
      case Tool.draw:
      case Tool.measure:
        return SystemMouseCursors.precise;
      case Tool.eraser:
      case Tool.magnet:
        return SystemMouseCursors.none;
      default:
        return SystemMouseCursors.basic;
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return ListenableBuilder(
          listenable: _c,
          builder: (context, _) {
            final theme = widget.backgroundColor == null
                ? null
                : _c.theme.copyWith(backgroundColor: widget.backgroundColor);
            return RepaintBoundary(
              key: widget.canvasKey,
              child: Focus(
                focusNode: _focusNode,
                autofocus: widget.autofocus,
                onKeyEvent: _onKey,
                child: Listener(
                  onPointerDown: (_) {
                    if (widget.enableKeyboardShortcuts && !_focusNode.hasFocus) _focusNode.requestFocus();
                  },
                  onPointerSignal: _onPointerSignal,
                  child: MouseRegion(
                    cursor: _cursor(),
                    onHover: (e) => _c.handleHover(_world(e.localPosition)),
                    onExit: (_) => _c.handleHover(null),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onScaleStart: _onScaleStart,
                      onScaleUpdate: _onScaleUpdate,
                      onScaleEnd: _onScaleEnd,
                      onTapDown: (d) => _c.handleTapDown(_world(d.localPosition)),
                      onLongPressStart: (d) => _c.handleLongPressStart(_world(d.localPosition)),
                      child: CustomPaint(
                        painter: DrawingPainter.fromController(_c, theme: theme),
                        size: Size.infinite,
                        child: _ViewportReporter(controller: _c),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// Reports the laid-out canvas size to the controller so that
/// [DrawingController.screenToWorld] and zoom helpers work.
class _ViewportReporter extends SingleChildRenderObjectWidget {
  final DrawingController controller;
  const _ViewportReporter({required this.controller});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderViewportReporter(controller);

  @override
  void updateRenderObject(BuildContext context, _RenderViewportReporter renderObject) {
    renderObject.controller = controller;
  }
}

class _RenderViewportReporter extends RenderBox {
  _RenderViewportReporter(this.controller);
  DrawingController controller;

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void performResize() {
    super.performResize();
    controller.setViewportSize(size);
  }
}
