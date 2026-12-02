import 'dart:math' as math;
import 'dart:ui';

import '../models/drawn_shape.dart';
import '../models/enums.dart';

/// How a [ShapeContour] reacts to the shape's [DrawMode].
enum ContourFill {
  /// Filled when the shape is in [DrawMode.fill], stroked otherwise.
  inherit,

  /// Always stroked (e.g. lines, ticks, freehand strokes).
  never,

  /// Always filled (e.g. arrow heads).
  always,
}

/// A single polyline that makes up part of a shape's outline, in
/// un-rotated canvas coordinates.
class ShapeContour {
  /// The ordered vertices of the polyline.
  final List<Offset> points;

  /// Whether the last point connects back to the first.
  final bool closed;

  /// How this contour is painted.
  final ContourFill fill;

  /// Creates a contour.
  const ShapeContour(this.points, {this.closed = false, this.fill = ContourFill.inherit});
}

/// Renderer-agnostic geometry for every [ShapeType].
///
/// Both the on-screen [DrawingPainter] and the SVG exporter build their output
/// from this class, so what you export is exactly what you see.
class ShapeGeometry {
  ShapeGeometry._();

  /// Returns the circle (center, radius) for [ShapeType.circle] shapes, or
  /// null for other types.
  static (Offset, double)? circle(DrawnShape s) {
    if (s.type != ShapeType.circle) return null;
    final rect = Rect.fromPoints(s.start, s.end);
    return (rect.center, rect.shortestSide / 2);
  }

  /// The outline contours of [s]. Contours with [ContourFill.inherit] are
  /// meant to be combined into a single path with the even-odd fill rule.
  ///
  /// Returns an empty list for [ShapeType.circle] (see [circle]) and
  /// [ShapeType.text].
  static List<ShapeContour> contours(DrawnShape s) {
    final a = s.start;
    final b = s.end;
    switch (s.type) {
      case ShapeType.line:
        return [
          ShapeContour([a, b], fill: ContourFill.never),
        ];
      case ShapeType.rectangle:
        final r = Rect.fromPoints(a, b);
        return [
          ShapeContour([r.topLeft, r.topRight, r.bottomRight, r.bottomLeft], closed: true),
        ];
      case ShapeType.triangle:
        return [
          ShapeContour([Offset(a.dx, b.dy), Offset(b.dx, b.dy), Offset((a.dx + b.dx) / 2, a.dy)], closed: true),
        ];
      case ShapeType.freehand:
        final pts = s.pathPoints;
        if (pts == null || pts.length < 2) return const [];
        return [ShapeContour(List.of(pts), fill: ContourFill.never)];
      case ShapeType.arrow:
        final angle = math.atan2(b.dy - a.dy, b.dx - a.dx);
        const headLength = 16.0;
        const headAngle = 0.5;
        final p1 = Offset(
          b.dx - headLength * math.cos(angle - headAngle),
          b.dy - headLength * math.sin(angle - headAngle),
        );
        final p2 = Offset(
          b.dx - headLength * math.cos(angle + headAngle),
          b.dy - headLength * math.sin(angle + headAngle),
        );
        return [
          ShapeContour([a, b], fill: ContourFill.never),
          ShapeContour([b, p1, p2], closed: true, fill: ContourFill.always),
        ];
      case ShapeType.star:
        return [ShapeContour(_radial(s, 10, (i, r) => i.isEven ? r : r * 0.4), closed: true)];
      case ShapeType.polygon:
        final sides = s.polygonSides.clamp(3, 12);
        return [ShapeContour(_radial(s, sides, (i, r) => r), closed: true)];
      case ShapeType.dimension:
        final angle = math.atan2(b.dy - a.dy, b.dx - a.dx) + math.pi / 2;
        final t = Offset(8.0 * math.cos(angle), 8.0 * math.sin(angle));
        return [
          ShapeContour([a, b], fill: ContourFill.never),
          ShapeContour([a + t, a - t], fill: ContourFill.never),
          ShapeContour([b + t, b - t], fill: ContourFill.never),
        ];
      case ShapeType.lShape:
        final w = b.dx - a.dx, h = b.dy - a.dy;
        return [
          ShapeContour([
            a,
            Offset(b.dx, a.dy),
            Offset(b.dx, a.dy + h * 0.3),
            Offset(a.dx + w * 0.3, a.dy + h * 0.3),
            Offset(a.dx + w * 0.3, b.dy),
            Offset(a.dx, b.dy),
          ], closed: true),
        ];
      case ShapeType.tShape:
        final w = b.dx - a.dx;
        final t = w * 0.3;
        return [
          ShapeContour([
            a,
            Offset(b.dx, a.dy),
            Offset(b.dx, a.dy + t),
            Offset(a.dx + (w + t) / 2, a.dy + t),
            Offset(a.dx + (w + t) / 2, b.dy),
            Offset(a.dx + (w - t) / 2, b.dy),
            Offset(a.dx + (w - t) / 2, a.dy + t),
            Offset(a.dx, a.dy + t),
          ], closed: true),
        ];
      case ShapeType.uShape:
        final u = (b.dx - a.dx) * 0.25;
        return [
          ShapeContour([
            a,
            Offset(a.dx + u, a.dy),
            Offset(a.dx + u, b.dy - u),
            Offset(b.dx - u, b.dy - u),
            Offset(b.dx - u, a.dy),
            Offset(b.dx, a.dy),
            b,
            Offset(a.dx, b.dy),
          ], closed: true),
        ];
      case ShapeType.boxShape:
        final outer = Rect.fromPoints(a, b);
        final inner = outer.deflate((b.dx - a.dx).abs() * 0.2);
        List<Offset> ring(Rect r) => [r.topLeft, r.topRight, r.bottomRight, r.bottomLeft];
        return [ShapeContour(ring(outer), closed: true), ShapeContour(ring(inner), closed: true)];
      case ShapeType.rake:
        final r = Rect.fromPoints(a, b);
        const teeth = 6;
        final step = r.width / (teeth - 1);
        return [
          ShapeContour([r.topLeft, r.topRight], fill: ContourFill.never),
          for (int i = 0; i < teeth; i++)
            ShapeContour([
              Offset(r.left + i * step, r.top),
              Offset(r.left + i * step, r.bottom),
            ], fill: ContourFill.never),
        ];
      case ShapeType.warp:
        final pts = s.pathPoints;
        if (pts == null || (pts.length != 4 && pts.length != 8)) return const [];
        final corners = pts.length == 8 ? [pts[0], pts[2], pts[4], pts[6]] : List.of(pts);
        return [ShapeContour(corners, closed: true)];
      case ShapeType.circle:
      case ShapeType.text:
        return const [];
    }
  }

  static List<Offset> _radial(DrawnShape s, int count, double Function(int i, double r) radius) {
    final rect = Rect.fromPoints(s.start, s.end);
    final r = rect.shortestSide / 2;
    return [
      for (int i = 0; i < count; i++)
        Offset(
          rect.center.dx + radius(i, r) * math.cos((2 * math.pi / count) * i - math.pi / 2),
          rect.center.dy + radius(i, r) * math.sin((2 * math.pi / count) * i - math.pi / 2),
        ),
    ];
  }

  /// Builds a Flutter [Path] from [contours].
  static Path toPath(Iterable<ShapeContour> contours) {
    final path = Path()..fillType = PathFillType.evenOdd;
    for (final c in contours) {
      if (c.points.isEmpty) continue;
      path.moveTo(c.points.first.dx, c.points.first.dy);
      for (final p in c.points.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      if (c.closed) path.close();
    }
    return path;
  }
}
