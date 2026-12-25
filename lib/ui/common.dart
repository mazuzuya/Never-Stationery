// Shared look: colours, text styles, sizing and the small building blocks the
// HUD and the menus use.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/library.dart';

abstract final class Palette {
  static const cream = Color(0xFFFFF6E0);
  static const paper = Color(0xFFF9ECD2);
  static const ink = Color(0xFF3A2418);
  static const mustard = Color(0xFFE9A92F);
  static const teal = Color(0xFF2FA08C);
  static const red = Color(0xFFD8443C);
  static const brown = Color(0xFF8A5A33);
  static const desk = Color(0xFFC79B86);
  static Color shade(double alpha) => Color.fromRGBO(58, 36, 24, alpha);
}

TextStyle _font(String family, double size, int weight, Color color, double? height) => TextStyle(
  fontFamily: family,
  fontSize: size,
  fontWeight: FontWeight.values[weight ~/ 100 - 1],
  fontVariations: [FontVariation('wght', weight.toDouble())],
  color: color,
  height: height,
  letterSpacing: 0, // Material would otherwise add its own
  leadingDistribution: TextLeadingDistribution.even,
  decoration: TextDecoration.none,
);

/// Baloo 2, for titles and buttons.
TextStyle display(double size, {Color color = Palette.ink, double? height = 1.15}) => _font('Baloo2', size, 800, color, height);

/// Nunito, for reading text.
TextStyle body(double size, {int weight = 700, Color color = Palette.ink, double? height}) => _font('Nunito', size, weight, color, height);

/// Sizes relative to the whole game frame, clamped like the original layout.
class FrameSize {
  FrameSize(this.size);
  final Size size;
  double get w => size.width;
  double get h => size.height;
  double get min => math.min(w, h);
  bool get wide => w / h >= 6 / 5;

  /// [pct] percent of the frame's shorter side, kept within [lo]..[hi].
  double fit(double lo, double pct, double hi) => (min * pct / 100).clamp(lo, hi);
}

const ColorFilter grayscale = ColorFilter.matrix([
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0,
  0.2126, 0.7152, 0.0722, 0, 0,
  0, 0, 0, 1, 0,
]);

/// One atlas picture, contained in its box.
class CellIcon extends StatelessWidget {
  const CellIcon(this.cell, {super.key, this.size, this.filter, this.opacity = 1, this.shadow = false});
  final Cell? cell;
  final double? size;
  final ColorFilter? filter;
  final double opacity;
  final bool shadow;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size ?? double.infinity), painter: _CellPainter(cell, filter, opacity, shadow));
}

class _CellPainter extends CustomPainter {
  const _CellPainter(this.cell, this.filter, this.opacity, this.shadow);
  final Cell? cell;
  final ColorFilter? filter;
  final double opacity;
  final bool shadow;

  @override
  void paint(Canvas canvas, Size size) {
    final c = cell;
    if (c == null || size.isEmpty) return;
    final s = math.min(size.width / c.w, size.height / c.h);
    final dst = Rect.fromCenter(center: size.center(Offset.zero), width: c.w * s, height: c.h * s);
    if (shadow) {
      canvas.drawImageRect(
        c.sheet.img,
        c.src,
        dst.translate(0, 2),
        Paint()
          ..filterQuality = FilterQuality.medium
          ..colorFilter = ColorFilter.mode(Palette.shade(0.3), BlendMode.srcIn),
      );
    }
    canvas.drawImageRect(
      c.sheet.img,
      c.src,
      dst,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(0, 0, 0, opacity)
        ..colorFilter = filter,
    );
  }

  @override
  bool shouldRepaint(_CellPainter old) => old.cell != cell || old.filter != filter || old.opacity != opacity || old.shadow != shadow;
}

enum Glyph { pause, back, close, reset, music, sound, vibrate, trash, jump }

/// Line icons on a 24-unit grid.
class GlyphIcon extends StatelessWidget {
  const GlyphIcon(this.glyph, {super.key, required this.size, this.color = Palette.ink, this.stroke = 2.6, this.shadow = false});
  final Glyph glyph;
  final double size, stroke;
  final Color color;
  final bool shadow;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _GlyphPainter(this));
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.icon);
  final GlyphIcon icon;

  static Path _path(Glyph g) {
    final p = Path();
    void line(List<double> v) {
      p.moveTo(v[0], v[1]);
      for (var i = 2; i < v.length; i += 2) {
        p.lineTo(v[i], v[i + 1]);
      }
    }

    void arc(double x, double y, double r, {bool large = false, bool cw = true}) => p.arcToPoint(Offset(x, y), radius: Radius.circular(r), largeArc: large, clockwise: cw);

    switch (g) {
      case Glyph.pause:
        line([8, 5, 8, 19]);
        line([16, 5, 16, 19]);
      case Glyph.back:
        line([15, 5, 8, 12, 15, 19]);
      case Glyph.close:
        line([6, 6, 18, 18]);
        line([18, 6, 6, 18]);
      case Glyph.reset:
        p.moveTo(4, 12);
        arc(6.4, 6.3, 8, large: true, cw: false);
        line([4, 4, 4, 8, 8, 8]);
      case Glyph.music:
        line([9, 18, 9, 6, 19, 4, 19, 16]);
        p.addOval(Rect.fromCircle(center: const Offset(7, 18), radius: 2.2));
        p.addOval(Rect.fromCircle(center: const Offset(17, 16), radius: 2.2));
      case Glyph.sound:
        p.addPolygon(const [Offset(4, 10), Offset(4, 14), Offset(8, 14), Offset(13, 18), Offset(13, 6), Offset(8, 10)], true);
        p.moveTo(16.5, 9);
        arc(16.5, 15, 4);
        p.moveTo(19, 6.5);
        arc(19, 17.5, 7.5);
      case Glyph.vibrate:
        p.addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(8, 4, 8, 16), const Radius.circular(2)));
        line([4, 9, 4, 15]);
        line([20, 9, 20, 15]);
      case Glyph.trash:
        line([5, 7, 19, 7]);
        line([10, 7, 10, 5, 14, 5, 14, 7]);
        line([7, 7, 8, 19, 16, 19, 17, 7]);
      case Glyph.jump:
        line([12, 19, 12, 6]);
        line([6, 11, 12, 5, 18, 11]);
    }
    return p;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = _path(icon.glyph);
    final s = size.width / 24;
    Paint pen(Color c) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = icon.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = c;
    canvas.save();
    canvas.scale(s);
    if (icon.shadow) canvas.drawPath(path.shift(Offset(0, 1.5 / s)), pen(Palette.shade(0.6)));
    canvas.drawPath(path, pen(icon.color));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GlyphPainter old) => old.icon.glyph != icon.glyph || old.icon.color != icon.color || old.icon.size != icon.size;
}

/// The toy-button look: a thick outline over a hard drop shadow that
/// flattens while pressed.
class ToyBox extends StatelessWidget {
  const ToyBox({super.key, required this.child, this.down = false, this.color = Palette.cream, this.radius = 14, this.border = 3, this.depth = 3, this.shade = 0.35, this.sink = 2});
  final Widget child;
  final bool down;
  final Color color;
  final double radius, border, depth, shade, sink;

  @override
  Widget build(BuildContext context) => Transform.translate(
    offset: Offset(0, down ? sink : 0),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Palette.ink, width: border),
        boxShadow: [BoxShadow(color: Palette.shade(shade), offset: Offset(0, down ? depth - sink : depth))],
      ),
      child: child,
    ),
  );
}

/// A menu button: acts when the finger lifts.
class TapButton extends StatefulWidget {
  const TapButton({super.key, required this.onTap, required this.builder, this.label});

  /// Sound for every menu button; the app sets it.
  static VoidCallback? onClick;
  final VoidCallback? onTap;
  final Widget Function(bool down) builder;
  final String? label;

  @override
  State<TapButton> createState() => _TapButtonState();
}

class _TapButtonState extends State<TapButton> {
  bool _down = false;
  void _set(bool v) {
    if (mounted) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: widget.label,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap == null
          ? null
          : () {
              TapButton.onClick?.call();
              widget.onTap!();
            },
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      // Buttons squash under the finger and spring back.
      child: AnimatedScale(
        scale: _down ? 0.94 : 1,
        duration: Duration(milliseconds: _down ? 70 : 260),
        curve: _down ? Curves.easeOut : Curves.easeOutBack,
        child: widget.builder(_down),
      ),
    ),
  );
}

/// The square icon button used in panel heads and the HUD.
class GlyphButton extends StatelessWidget {
  const GlyphButton(this.glyph, {super.key, required this.onTap, required this.label, this.small = false, this.color = Palette.cream, this.ink = Palette.ink});
  final Glyph glyph;
  final VoidCallback onTap;
  final String label;
  final bool small;
  final Color color, ink;

  @override
  Widget build(BuildContext context) {
    final size = small ? 44.0 : 48.0;
    return TapButton(
      onTap: onTap,
      label: label,
      builder: (down) => SizedBox.square(
        dimension: size,
        child: ToyBox(
          down: down,
          color: color,
          radius: small ? 12 : 14,
          border: 2.5,
          child: Center(child: GlyphIcon(glyph, size: (size - 5) * 0.56, color: ink)),
        ),
      ),
    );
  }
}

/// Rounded dashed outline for things not unlocked yet.
class DashedBorder extends CustomPainter {
  const DashedBorder({required this.radius, required this.width});
  final double radius, width;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addRRect(RRect.fromRectAndRadius((Offset.zero & size).deflate(width / 2), Radius.circular(radius - width / 2)));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = Palette.ink;
    for (final m in path.computeMetrics()) {
      final n = (m.length / (width * 3)).round();
      final step = m.length / n;
      for (var i = 0; i < n; i++) {
        canvas.drawPath(m.extractPath(i * step, i * step + step * 0.62), paint);
      }
    }
  }

  @override
  bool shouldRepaint(DashedBorder old) => old.radius != radius || old.width != width;
}

/// The dark pill with the sticker-gem count.
class GemBadge extends StatelessWidget {
  const GemBadge({super.key, required this.lib, required this.count, required this.fontSize, this.minDigits = 0});
  final Library lib;
  final int count;
  final double fontSize, minDigits;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 36),
    padding: const EdgeInsets.fromLTRB(4, 2, 12, 2),
    decoration: BoxDecoration(color: Palette.shade(0.78), borderRadius: BorderRadius.circular(99)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CellIcon(lib.cells['icons']!['gem'], size: 28),
        SizedBox(width: fontSize * 0.4),
        ConstrainedBox(
          constraints: BoxConstraints(minWidth: minDigits * fontSize * 0.58),
          child: Text('$count', textAlign: TextAlign.end, style: display(fontSize, color: Palette.cream, height: 1.2)),
        ),
      ],
    ),
  );
}
