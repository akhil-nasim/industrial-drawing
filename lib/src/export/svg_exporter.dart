import 'dart:math' as math;
import 'dart:ui';

import '../helpers/shape_geometry.dart';
import '../models/drawn_shape.dart';
import '../models/enums.dart';

/// Converts shapes into a standalone SVG document.
///
/// The output is resolution-independent and opens in browsers, Inkscape,
/// Illustrator and most CAD viewers. Usually called through
/// [DrawingController.toSvg].
class SvgExporter {
  SvgExporter._();

  /// Renders [shapes] to an SVG string.
  ///
  /// - [bounds]: the region to export. Defaults to the content bounds of
  ///   [shapes] inflated by [padding].
  /// - [backgroundColor]: when non-null a full-size background rect is drawn.
  /// - [formatLength]: formats the label of dimension shapes.
  static String export(
    List<DrawnShape> shapes, {
    Rect? bounds,
    double padding = 16,
    Color? backgroundColor,
    String Function(double pixels)? formatLength,
    String? fontFamily,
  }) {
    final font = fontFamily == null ? 'sans-serif' : '${_escape(fontFamily)}, sans-serif';
    final fmt = formatLength ?? (d) => d.toStringAsFixed(1);
    final view = bounds ?? (contentBounds(shapes) ?? Rect.zero).inflate(padding);
    final w = _n(math.max(view.width, 1));
    final h = _n(math.max(view.height, 1));
    final sb = StringBuffer()
      ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
      ..writeln(
        '<svg xmlns="http://www.w3.org/2000/svg" width="$w" height="$h" '
        'viewBox="${_n(view.left)} ${_n(view.top)} $w $h">',
      );
    if (backgroundColor != null) {
      sb.writeln(
        '  <rect x="${_n(view.left)}" y="${_n(view.top)}" width="$w" height="$h" ${_paint('fill', backgroundColor, 1)}/>',
      );
    }

    // Same z-order as the on-screen painter: non-text first, text on top.
    for (final s in shapes.where((s) => s.type != ShapeType.text)) {
      _writeShape(sb, s, fmt, font);
    }
    for (final s in shapes.where((s) => s.type == ShapeType.text)) {
      _writeShape(sb, s, fmt, font);
    }
    sb.writeln('</svg>');
    return sb.toString();
  }

  /// Union of the bounds of all [shapes], or null when there are none.
  static Rect? contentBounds(List<DrawnShape> shapes) {
    Rect? result;
    for (final s in shapes) {
      final b = s.visualBounds;
      result = result == null ? b : result.expandToInclude(b);
    }
    return result;
  }

  static void _writeShape(StringBuffer sb, DrawnShape s, String Function(double) fmt, String font) {
    final center = Rect.fromPoints(s.start, s.end).center;
    final deg = s.rotation * 180 / math.pi;
    final transform = deg.abs() > 1e-6 ? ' transform="rotate(${_n(deg)} ${_n(center.dx)} ${_n(center.dy)})"' : '';
    sb.writeln('  <g$transform>');

    final filled = s.mode == DrawMode.fill;
    final stroke =
        '${_paint('stroke', s.color, s.opacity)} stroke-width="${_n(s.strokeWidth)}" '
        'stroke-linecap="round" stroke-linejoin="round"';
    final strokeOnly = '$stroke fill="none"';
    final fillOnly = _paint('fill', s.color, s.opacity);

    final circle = ShapeGeometry.circle(s);
    if (circle != null) {
      sb.writeln(
        '    <circle cx="${_n(circle.$1.dx)}" cy="${_n(circle.$1.dy)}" r="${_n(circle.$2)}" '
        '${filled ? fillOnly : strokeOnly}/>',
      );
    }

    final contours = ShapeGeometry.contours(s);
    final inherit = contours.where((c) => c.fill == ContourFill.inherit).toList();
    if (inherit.isNotEmpty) {
      sb.writeln('    <path d="${_d(inherit)}" fill-rule="evenodd" ${filled ? fillOnly : strokeOnly}/>');
    }
    for (final c in contours.where((c) => c.fill == ContourFill.never)) {
      sb.writeln('    <path d="${_d([c])}" $strokeOnly/>');
    }
    for (final c in contours.where((c) => c.fill == ContourFill.always)) {
      sb.writeln('    <path d="${_d([c])}" $fillOnly/>');
    }

    if (s.type == ShapeType.dimension) {
      final mid = Offset((s.start.dx + s.end.dx) / 2, (s.start.dy + s.end.dy) / 2 - 16);
      _text(sb, font, mid, fmt((s.end - s.start).distance), s.color, s.opacity, 11, FontStyle.normal, FontWeight.w500);
    }
    s.texts.forEach((key, label) {
      _text(
        sb,
        font,
        s.textPositions[key] ?? s.start,
        label,
        s.color,
        s.opacity,
        s.fontSize,
        s.fontStyle,
        s.fontWeight,
      );
    });
    sb.writeln('  </g>');
  }

  static void _text(
    StringBuffer sb,
    String font,
    Offset pos,
    String text,
    Color color,
    double opacity,
    double fontSize,
    FontStyle style,
    FontWeight weight,
  ) {
    if (text.isEmpty) return;
    sb.writeln(
      '    <text x="${_n(pos.dx)}" y="${_n(pos.dy)}" dominant-baseline="hanging" '
      'font-family="$font" font-size="${_n(fontSize)}" font-weight="${weight.value}"'
      '${style == FontStyle.italic ? ' font-style="italic"' : ''} ${_paint('fill', color, opacity)}>${_escape(text)}</text>',
    );
  }

  static String _d(List<ShapeContour> contours) {
    final sb = StringBuffer();
    for (final c in contours) {
      if (c.points.isEmpty) continue;
      sb.write('M${_n(c.points.first.dx)} ${_n(c.points.first.dy)}');
      for (final p in c.points.skip(1)) {
        sb.write('L${_n(p.dx)} ${_n(p.dy)}');
      }
      if (c.closed) sb.write('Z');
    }
    return sb.toString();
  }

  static String _paint(String attr, Color color, double opacity) {
    final argb = color.toARGB32();
    final hex = (argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0');
    final alpha = ((argb >> 24) & 0xFF) / 255 * opacity;
    return alpha >= 0.999 ? '$attr="#$hex"' : '$attr="#$hex" $attr-opacity="${_n(alpha)}"';
  }

  static String _n(double v) {
    if (v == v.roundToDouble()) return v.toInt().toString();
    return double.parse(v.toStringAsFixed(2)).toString();
  }

  static String _escape(String s) =>
      s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');
}
