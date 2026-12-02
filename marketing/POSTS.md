# Launch posts — industrial_drawing_flutter 1.1.0

Images in this folder (all rendered from the real package widgets by
`tool/make_media.sh`):

| File | Size | Best for |
| :-- | :-- | :-- |
| `social_hero_1200x628.png` | 1200×628 | LinkedIn / X link card, Reddit thumbnail |
| `social_square_1080.png` | 1080×1080 | LinkedIn / Instagram / Reddit feed |
| `features_1080x1350.png` | 1080×1350 | LinkedIn portrait (most feed space) |
| `themes_1600x900.png` | 1600×900 | X (16:9), second image anywhere |
| `code_1200x675.png` | 1200×675 | X / Reddit — "how easy is it" |
| `demo_1280x720.mp4` | 10 s, 720p | X and LinkedIn native video (autoplays) |
| `../screenshots/demo.gif` | 800 px | Reddit, GitHub, Discord |

Links: https://pub.dev/packages/industrial_drawing_flutter ·
https://github.com/akhilnasim1123/industrial-drawing

---

## Reddit — r/FlutterDev

**Title:** I built a zero-dependency, CAD-style drawing engine for Flutter — v1.1 adds SVG export, blueprint themes and real-world units

**Attach:** `demo.gif` (or the MP4), then `themes_1600x900.png`

**Body:**

Hey r/FlutterDev 👋

I maintain `industrial_drawing_flutter`, a vector drawing engine aimed at
engineering / field-service / annotation apps rather than doodling. 1.1 just
shipped and I'd love feedback.

What it does:

- 16 shape types including dimension lines, L/T/U profiles and a warp tool
- **Real-world units**: set `pixelsPerUnit: 2, unitLabel: 'mm'` and the measure
  tool + dimension labels read in mm
- **SVG export** (`controller.toSvg()`) that matches the canvas exactly — screen
  and SVG share one geometry source
- Headless PNG export cropped to the drawing (no `GlobalKey` dance)
- Light / dark / **blueprint** themes
- Pinch zoom, wheel zoom, zoom-to-fit, snap-to-grid, alignment guides
- Keyboard shortcuts on desktop/web (⌘Z, ⌘C/⌘V, arrows to nudge, tool hotkeys)
- Read-only viewer mode
- **Zero dependencies** — just the Flutter SDK, one `CustomPainter`

The engine is headless (`DrawingController` is a `ChangeNotifier` you can unit
test); the toolbar/panels are optional widgets.

pub.dev: https://pub.dev/packages/industrial_drawing_flutter
GitHub: https://github.com/akhilnasim1123/industrial-drawing

Things I'm unsure about and would value opinions on: multi-select UX on touch,
and whether DXF export would be useful to anyone here.

---

## LinkedIn

**Attach:** `demo_1280x720.mp4` (video gets the most reach) — or a carousel of
`features_1080x1350.png`, `themes_1600x900.png`, `code_1200x675.png`

**Post:**

Shipped v1.1 of industrial_drawing_flutter 🚀 — an open-source, CAD-style
drawing engine for Flutter apps.

Field-service, inspection and manufacturing apps often need "draw a quick
sketch with real measurements" — and most canvas packages stop at freehand
doodles. This one is built for that gap:

📐 Real-world units — dimensions read in mm, inches, whatever you set
🖨 SVG + PNG export that matches the screen exactly
🎨 Light, dark and blueprint themes
🔍 Pinch / wheel zoom, zoom-to-fit, grid & shape snapping
⌨️ Desktop keyboard shortcuts
👀 Read-only viewer mode
📦 Zero dependencies — pure Flutter, one CustomPainter

Runs on Android, iOS, web and desktop.

👉 pub.dev/packages/industrial_drawing_flutter

Feedback and contributions very welcome!

#Flutter #Dart #OpenSource #MobileDevelopment #CAD #Engineering

---

## X (Twitter) — thread

**1/** (attach `demo_1280x720.mp4`)
Just shipped industrial_drawing_flutter 1.1 🎉

A zero-dependency, CAD-style drawing engine for #Flutter — dimensions in real
units, SVG export, blueprint themes, pinch-zoom.

pub.dev/packages/industrial_drawing_flutter

**2/** (attach `code_1200x675.png`)
A blueprint canvas with mm measurements is a few lines:

`DrawingController(theme: DrawingTheme.blueprint, config: DrawingConfig(pixelsPerUnit: 2, unitLabel: 'mm'))`

Export: `controller.toSvg()` 🖨

**3/** (attach `themes_1600x900.png`)
One drawing, three themes — or roll your own `DrawingTheme`.

**4/**
Also new: snap-to-grid, zoom-to-fit, keyboard shortcuts, read-only viewer mode,
headless PNG export — and the package now has zero dependencies.

Star it / break it / tell me what's missing 👇
github.com/akhilnasim1123/industrial-drawing

#FlutterDev #Dart #OpenSource

---

## Posting tips

- Reddit r/FlutterDev: post Tue–Thu morning US time; reply to every comment in
  the first hour. Avoid link-only posts — the body above is intentional.
- X: native video autoplays — post the MP4 rather than a link to it. Put the
  link in tweet 1 so it's visible without expanding the thread.
- LinkedIn: native video or a document/carousel outperforms a link post; put
  the link in the post body (or first comment if you prefer).
- Publish the package and push to GitHub **before** posting so README images
  resolve on pub.dev.
