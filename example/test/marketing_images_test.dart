// Generates README screenshots and social-media images (Reddit, LinkedIn, X)
// from the real package widgets.
//
// Run from the example/ directory:
//   flutter test test/marketing_images_test.dart --dart-define=MARKETING=true
// then ../tool/make_media.sh to assemble the demo GIF/MP4.
//
// Output goes to ../marketing/ and ../screenshots/.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:example/demo_drawing.dart';
import 'package:example/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:industrial_drawing_flutter/industrial_drawing_flutter.dart';

const _enabled = bool.fromEnvironment('MARKETING');
const _out = '../marketing';
const _shots = '../screenshots';

const _bg = Color(0xFF0B1220);
const _blue = Color(0xFF3B82F6);
const _yellow = Color(0xFFFFD54F);
const _muted = Color(0xFF94A3B8);

Future<void> _loadFonts() async {
  final root = Platform.environment['FLUTTER_ROOT']!;
  final dir = '$root/bin/cache/artifacts/material_fonts';
  Future<ByteData> read(String p) async => ByteData.sublistView(await File(p).readAsBytes());

  final roboto = FontLoader('Roboto');
  for (final w in ['Regular', 'Medium', 'Bold', 'Black']) {
    roboto.addFont(read('$dir/Roboto-$w.ttf'));
  }
  await roboto.load();
  await (FontLoader('MaterialIcons')..addFont(read('$dir/MaterialIcons-Regular.otf'))).load();
  const mono = '/System/Library/Fonts/SFNSMono.ttf';
  final monoFallback = '$dir/RobotoCondensed-Regular.ttf';
  await (FontLoader('Mono')..addFont(read(File(mono).existsSync() ? mono : monoFallback))).load();
}

final _boundaryKey = GlobalKey();

Future<void> _pump(WidgetTester tester, Widget child, Size size, {double dpr = 1}) async {
  tester.view.physicalSize = size * dpr;
  tester.view.devicePixelRatio = dpr;
  await tester.pumpWidget(
    RepaintBoundary(
      key: _boundaryKey,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: 'Roboto', useMaterial3: true, colorSchemeSeed: _blue),
        home: Material(color: _bg, child: child),
      ),
    ),
  );
  await tester.pump();
}

Future<void> _save(WidgetTester tester, String path, {double dpr = 1}) async {
  await tester.runAsync(() async {
    final boundary = _boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: dpr);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final f = File(path);
    f.parent.createSync(recursive: true);
    f.writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

DrawingController _demoController(DrawingTheme theme) {
  final dark = theme.backgroundColor.computeLuminance() < 0.5;
  return DrawingController(
      theme: theme.copyWith(fontFamily: 'Roboto'),
      config: const DrawingConfig(pixelsPerUnit: 2, unitLabel: 'mm', unitDecimals: 1),
    )
    ..drawnShapes.addAll(
      buildDemoDrawing(
        ink: dark ? Colors.white : const Color(0xFF1F2937),
        accent: dark ? _yellow : const Color(0xFF2563EB),
      ),
    );
}

/// A canvas that zooms to fit once laid out.
class _FitCanvas extends StatefulWidget {
  const _FitCanvas(this.controller, {this.padding = 28});
  final DrawingController controller;
  final double padding;
  @override
  State<_FitCanvas> createState() => _FitCanvasState();
}

class _FitCanvasState extends State<_FitCanvas> {
  final _key = GlobalKey();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.controller.zoomToFit(padding: widget.padding));
  }

  @override
  Widget build(BuildContext context) =>
      DrawingCanvas(controller: widget.controller, canvasKey: _key, enableKeyboardShortcuts: false);
}

Widget _card(Widget child, {double radius = 20}) {
  return Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: Colors.white.withValues(alpha: 0.12), width: 1.5),
      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.45), blurRadius: 40, offset: const Offset(0, 18))],
    ),
    child: ClipRRect(borderRadius: BorderRadius.circular(radius), child: child),
  );
}

Widget _pill(String text, {Color color = _blue, double size = 15}) {
  return Container(
    padding: EdgeInsets.symmetric(horizontal: size * 0.85, vertical: size * 0.42),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(100),
      border: Border.all(color: color.withValues(alpha: 0.45)),
    ),
    child: Text(
      text,
      style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w700, letterSpacing: 0.3),
    ),
  );
}

Widget _chip(IconData icon, String text, {double size = 16}) {
  return Container(
    padding: EdgeInsets.symmetric(horizontal: size * 0.8, vertical: size * 0.5),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.06),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: size + 2, color: _yellow),
        SizedBox(width: size * 0.5),
        Text(
          text,
          style: TextStyle(color: Colors.white, fontSize: size, fontWeight: FontWeight.w600),
        ),
      ],
    ),
  );
}

const _features = <(IconData, String)>[
  (Icons.category_rounded, '16 shape types'),
  (Icons.polyline_rounded, 'SVG + PNG export'),
  (Icons.pinch_rounded, 'Pinch zoom & pan'),
  (Icons.straighten_rounded, 'Real-world units'),
  (Icons.palette_rounded, 'Blueprint / dark themes'),
  (Icons.keyboard_rounded, 'Keyboard shortcuts'),
  (Icons.undo_rounded, 'Undo / redo'),
  (Icons.inventory_2_rounded, 'Zero dependencies'),
];

Widget _background({required Widget child}) {
  return Container(
    decoration: const BoxDecoration(
      gradient: RadialGradient(center: Alignment(0.7, -0.6), radius: 1.4, colors: [Color(0xFF16264A), _bg]),
    ),
    child: child,
  );
}

Widget _title(String text, double size) => Text(
  text,
  style: TextStyle(color: Colors.white, fontSize: size, fontWeight: FontWeight.w900, height: 1.05, letterSpacing: -0.5),
);

Widget _subtitle(String text, double size) => Text(
  text,
  style: TextStyle(color: _muted, fontSize: size, height: 1.4, fontWeight: FontWeight.w500),
);

// ── Tiny Dart syntax highlighter for code cards ──
Widget _code(String src, {double size = 17}) {
  const kw = {'final', 'const', 'void', 'return', 'await', 'async', 'import', 'true', 'false', 'new'};
  final spans = <TextSpan>[];
  final re = RegExp(r"(//[^\n]*)|('[^']*')|(\b[A-Za-z_]\w*\b)|(\s+)|(.)");
  for (final m in re.allMatches(src)) {
    final t = m[0]!;
    Color c = const Color(0xFFE2E8F0);
    if (m[1] != null) {
      c = const Color(0xFF64748B);
    } else if (m[2] != null) {
      c = const Color(0xFFA5E075);
    } else if (m[3] != null) {
      if (kw.contains(t)) {
        c = const Color(0xFFC792EA);
      } else if (t[0].toUpperCase() == t[0] && t[0] != '_') {
        c = const Color(0xFFFFCB6B);
      } else if (m.end < src.length && src[m.end] == '(') {
        c = const Color(0xFF82AAFF);
      }
    }
    spans.add(
      TextSpan(
        text: t,
        style: TextStyle(color: c),
      ),
    );
  }
  return Text.rich(
    TextSpan(children: spans),
    style: TextStyle(fontFamily: 'Mono', fontSize: size, height: 1.5),
  );
}

Widget _codeWindow(String src, {double size = 17, String title = 'main.dart'}) {
  return _card(
    Container(
      color: const Color(0xFF0F172A),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: const Color(0xFF1E293B),
            child: Row(
              children: [
                for (final c in const [Color(0xFFFF5F57), Color(0xFFFEBC2E), Color(0xFF28C840)])
                  Container(
                    width: 12,
                    height: 12,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(color: c, shape: BoxShape.circle),
                  ),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(color: _muted, fontSize: 13, fontFamily: 'Mono'),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(22),
            child: _code(src, size: size),
          ),
        ],
      ),
    ),
    radius: 14,
  );
}

const _quickStart = '''final controller = DrawingController(
  theme: DrawingTheme.blueprint,
  config: DrawingConfig(
    pixelsPerUnit: 2, // 2 px = 1 mm
    unitLabel: 'mm',
  ),
);

// Full-screen CAD canvas
DrawingCanvas(
  controller: controller,
  canvasKey: canvasKey,
)

// Vector export
final svg = controller.toSvg();''';

void main() {
  if (!_enabled) {
    test('marketing images (skipped: pass --dart-define=MARKETING=true)', () {}, skip: true);
    return;
  }

  setUpAll(_loadFonts);

  testWidgets('hero 1200x628 (LinkedIn / X / Reddit link card)', (tester) async {
    final c = _demoController(DrawingTheme.blueprint);
    const size = Size(1200, 628);
    await _pump(
      tester,
      _background(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(56, 52, 44, 48),
          child: Row(
            children: [
              Expanded(
                flex: 10,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _pill('FLUTTER PACKAGE  ·  v1.1.0', size: 13),
                    const SizedBox(height: 26),
                    _title('Industrial\nDrawing for\nFlutter', 56),
                    const SizedBox(height: 20),
                    _subtitle(
                      'A zero-dependency vector drawing engine.\nCAD-style tools, SVG export, blueprint themes.',
                      19,
                    ),
                    const Spacer(),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [for (final f in _features.take(4)) _chip(f.$1, f.$2, size: 14)],
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'pub.dev/packages/industrial_drawing_flutter',
                      style: TextStyle(color: _yellow, fontSize: 15, fontWeight: FontWeight.w700, fontFamily: 'Mono'),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 36),
              Expanded(flex: 11, child: _card(_FitCanvas(c))),
            ],
          ),
        ),
      ),
      size,
    );
    await tester.pump();
    await _save(tester, '$_out/social_hero_1200x628.png');
  });

  testWidgets('square 1080x1080 (LinkedIn / Reddit / Instagram feed)', (tester) async {
    final c = _demoController(DrawingTheme.blueprint);
    await _pump(
      tester,
      _background(
        child: Padding(
          padding: const EdgeInsets.all(60),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _pill('OPEN SOURCE  ·  FLUTTER  ·  v1.1.0', size: 15),
              const SizedBox(height: 24),
              _title('A CAD-style drawing\nengine for Flutter', 60),
              const SizedBox(height: 16),
              _subtitle('Zero dependencies. Pure CustomPainter. Mobile, web & desktop.', 22),
              const SizedBox(height: 34),
              Expanded(child: _card(_FitCanvas(c))),
              const SizedBox(height: 30),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [for (final f in _features.take(6)) _chip(f.$1, f.$2, size: 17)],
              ),
            ],
          ),
        ),
      ),
      const Size(1080, 1080),
    );
    await tester.pump();
    await _save(tester, '$_out/social_square_1080.png');
  });

  testWidgets('themes 1600x900 (X / LinkedIn / README)', (tester) async {
    final themes = {
      'DrawingTheme.light': DrawingTheme.light,
      'DrawingTheme.dark': DrawingTheme.dark,
      'DrawingTheme.blueprint': DrawingTheme.blueprint,
    };
    await _pump(
      tester,
      _background(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(60, 56, 60, 56),
          child: Column(
            children: [
              _title('One drawing. Three themes.', 54),
              const SizedBox(height: 14),
              _subtitle('Switch the whole canvas with a single line — or build your own DrawingTheme.', 22),
              const SizedBox(height: 44),
              Expanded(
                child: Row(
                  children: [
                    for (final e in themes.entries) ...[
                      Expanded(
                        child: Column(
                          children: [
                            Expanded(child: _card(_FitCanvas(_demoController(e.value), padding: 18))),
                            const SizedBox(height: 18),
                            Text(
                              'controller.theme = ${e.key};',
                              style: const TextStyle(color: _yellow, fontFamily: 'Mono', fontSize: 15),
                            ),
                          ],
                        ),
                      ),
                      if (e.key != themes.keys.last) const SizedBox(width: 30),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      const Size(1600, 900),
    );
    await tester.pump();
    await _save(tester, '$_out/themes_1600x900.png');
    await _save(tester, '$_shots/themes.png');
  });

  testWidgets('code 1200x675 (X / Reddit)', (tester) async {
    final c = _demoController(DrawingTheme.blueprint);
    await _pump(
      tester,
      _background(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(52, 44, 52, 48),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _title('A blueprint canvas in a few lines', 40),
                  const Spacer(),
                  _pill('flutter pub add industrial_drawing_flutter', color: _yellow, size: 13),
                ],
              ),
              const SizedBox(height: 30),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _codeWindow(_quickStart, size: 15.5),
                    const SizedBox(width: 30),
                    Expanded(child: _card(_FitCanvas(c))),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      const Size(1200, 675),
    );
    await tester.pump();
    await _save(tester, '$_out/code_1200x675.png');
  });

  testWidgets('features 1080x1350 (LinkedIn portrait)', (tester) async {
    const items = <(IconData, String, String)>[
      (Icons.polyline_rounded, 'SVG & PNG export', 'controller.toSvg()\nexportContentAsPNG()'),
      (Icons.palette_rounded, 'Themes', 'light · dark · blueprint\nor your own DrawingTheme'),
      (Icons.straighten_rounded, 'Real units', 'pixelsPerUnit: 2\nunitLabel: \'mm\''),
      (Icons.pinch_rounded, 'Zoom & pan', 'pinch, wheel, zoomToFit()\naccurate at any scale'),
      (Icons.keyboard_rounded, 'Shortcuts', '⌘Z ⌘C ⌘V ⌘D, arrows,\nV P L R O T E hotkeys'),
      (Icons.grid_4x4_rounded, 'Snapping', 'grid snap, shape snap,\nalignment guides'),
      (Icons.auto_fix_high_rounded, 'Shape recognition', 'hold a freehand stroke\nto turn it into a shape'),
      (Icons.visibility_rounded, 'Viewer mode', 'readOnly: true\nfor drawing previews'),
    ];
    await _pump(
      tester,
      _background(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(64, 64, 64, 56),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _pill("WHAT'S NEW IN 1.1", size: 15),
              const SizedBox(height: 22),
              _title('industrial_drawing\n_flutter', 62),
              const SizedBox(height: 14),
              _subtitle('Vector drawing engine for engineering apps — zero dependencies.', 22),
              const SizedBox(height: 36),
              Expanded(
                child: GridView.count(
                  crossAxisCount: 2,
                  mainAxisSpacing: 20,
                  crossAxisSpacing: 20,
                  childAspectRatio: 2.3,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    for (final i in items)
                      Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(i.$1, color: _yellow, size: 28),
                                const SizedBox(width: 12),
                                Text(
                                  i.$2,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 23,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            Text(
                              i.$3,
                              style: const TextStyle(color: _muted, fontSize: 16.5, fontFamily: 'Mono', height: 1.45),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const Text(
                'pub.dev/packages/industrial_drawing_flutter',
                style: TextStyle(color: _yellow, fontSize: 19, fontWeight: FontWeight.w700, fontFamily: 'Mono'),
              ),
            ],
          ),
        ),
      ),
      const Size(1080, 1350),
    );
    await tester.pump();
    await _save(tester, '$_out/features_1080x1350.png');
  });

  Future<DrawingController> pumpExampleApp(WidgetTester tester, Size size, double dpr) async {
    await _pump(tester, const DrawingScreen(), size, dpr: dpr);
    await tester.pump();
    final c = tester.widget<DrawingCanvas>(find.byType(DrawingCanvas)).controller;
    c.theme = c.theme.copyWith(fontFamily: 'Roboto');
    c.zoomToFit(padding: 90);
    // Select the bore to show the property panel and selection handles.
    c.currentTool = Tool.select;
    c.selectedShape = c.shapes.firstWhere((s) => s.type == ShapeType.circle && s.strokeWidth == 3);
    await tester.pump();
    return c;
  }

  testWidgets('example app — tablet screenshot', (tester) async {
    final c = await pumpExampleApp(tester, const Size(1366, 1024), 1.5);
    c.zoomToFit(padding: 150);
    c.canvasOffset += const Offset(-40, -10); // keep clear of the property panel
    await tester.pump();
    await _save(tester, '$_shots/app_tablet.png', dpr: 1.5);
  });

  testWidgets('example app — phone screenshot', (tester) async {
    final c = await pumpExampleApp(tester, const Size(430, 932), 3);
    c.zoomToFit(padding: 50);
    c.canvasOffset += const Offset(34, 0); // clear the left control rail
    c.showPropertyPanel = false;
    await tester.pump();
    await _save(tester, '$_shots/app_phone.png', dpr: 3);
  });

  testWidgets('demo animation frames (1280x720)', (tester) async {
    final all = buildDemoDrawing();
    final c = DrawingController(
      theme: DrawingTheme.blueprint.copyWith(fontFamily: 'Roboto'),
      config: const DrawingConfig(pixelsPerUnit: 2, unitLabel: 'mm', unitDecimals: 1),
    );
    Offset? cursor;
    String caption = '';
    final framesDir = Directory('$_out/frames')..createSync(recursive: true);
    for (final f in framesDir.listSync()) {
      f.deleteSync();
    }

    await _pump(
      tester,
      StatefulBuilder(
        builder: (context, setState) {
          return ListenableBuilder(
            listenable: c,
            builder: (context, _) => Stack(
              children: [
                Positioned.fill(child: _FitCanvas(c)),
                if (cursor != null)
                  Positioned(
                    left: c.worldToScreen(cursor).dx - 9,
                    top: c.worldToScreen(cursor).dy - 9,
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.35),
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
                Positioned(
                  left: 28,
                  top: 24,
                  child: Row(
                    children: [
                      _pill('industrial_drawing_flutter', color: _yellow, size: 15),
                      const SizedBox(width: 12),
                      if (caption.isNotEmpty) _pill(caption, color: Colors.white, size: 15),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
      const Size(1280, 720),
    );

    var frame = 0;
    Future<void> snap([int repeat = 1]) async {
      await tester.pump();
      await _save(tester, '${framesDir.path}/f_${frame.toString().padLeft(4, '0')}.png');
      for (var i = 1; i < repeat; i++) {
        File(
          '${framesDir.path}/f_${frame.toString().padLeft(4, '0')}.png',
        ).copySync('${framesDir.path}/f_${(frame + i).toString().padLeft(4, '0')}.png');
      }
      frame += repeat;
    }

    // Frame the final drawing from the start so the view doesn't jump.
    c.drawnShapes.addAll(all);
    c.setViewportSize(const Size(1280, 720));
    c.zoomToFit(padding: 60);
    c.drawnShapes.clear();
    c.updateState();
    caption = 'Drawing';
    await snap(8);

    for (final target in all) {
      if (target.type == ShapeType.text) {
        c.addShape(target);
        cursor = target.start;
        await snap(2);
        continue;
      }
      final shape = target.copy();
      c.addShape(shape);
      const steps = 5;
      for (var i = 1; i <= steps; i++) {
        final t = Curves.easeOut.transform(i / steps);
        shape.end = Offset.lerp(target.start, target.end, t)!;
        cursor = shape.end;
        c.updateState();
        await snap();
      }
    }
    cursor = null;
    caption = 'Select & edit';
    c.selectedShape = c.shapes.firstWhere((s) => s.type == ShapeType.circle && s.strokeWidth == 3);
    c.currentTool = Tool.select;
    await snap(24);
    c.selectedShape = null;

    for (final (name, theme) in [
      ('DrawingTheme.dark', DrawingTheme.dark),
      ('DrawingTheme.light', DrawingTheme.light),
      ('DrawingTheme.blueprint', DrawingTheme.blueprint),
    ]) {
      caption = name;
      c.theme = theme.copyWith(fontFamily: 'Roboto');
      final dark = theme.backgroundColor.computeLuminance() < 0.5;
      final recolored = buildDemoDrawing(
        ink: dark ? Colors.white : const Color(0xFF1F2937),
        accent: dark ? _yellow : const Color(0xFF2563EB),
      );
      c.drawnShapes
        ..clear()
        ..addAll(recolored);
      c.updateState();
      await snap(22);
    }

    caption = 'Pinch to zoom';
    final base = c.canvasScale;
    for (var i = 1; i <= 20; i++) {
      c.zoomTo(
        base * (1 + 1.2 * Curves.easeInOut.transform(i / 20)),
        focalPoint: c.worldToScreen(const Offset(300, 240)),
      );
      await snap();
    }
    await snap(16);
    caption = 'Zoom to fit';
    for (var i = 1; i <= 12; i++) {
      c.zoomTo(c.canvasScale + (base - c.canvasScale) * (i / 12), focalPoint: c.worldToScreen(const Offset(300, 240)));
      await snap();
    }
    c.zoomToFit(padding: 60);
    caption = 'toSvg()  ·  exportContentAsPNG()';
    await snap(36);
  }, timeout: Timeout.none);
}
