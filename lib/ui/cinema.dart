// Motion for the whole UI: things that pop in, confetti, the arrival card of
// each area, celebrations and the cinema bars. Everything here is decoration:
// it never takes a touch and never holds up the game.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../game/config.dart';
import '../game/game.dart';
import '../game/library.dart';
import 'common.dart';

/// Springs its child in once, [order] steps after the screen opened.
class PopIn extends StatefulWidget {
  const PopIn({super.key, required this.child, this.order = 0, this.from = const Offset(0, 24), this.step = 55, this.ms = 460});
  final Widget child;
  final int order, step, ms;
  final Offset from;

  @override
  State<PopIn> createState() => _PopInState();
}

class _PopInState extends State<PopIn> with SingleTickerProviderStateMixin {
  late final int _wait = widget.order * widget.step;
  late final AnimationController _c = AnimationController(vsync: this, duration: Duration(milliseconds: _wait + widget.ms))..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, child) {
      if (_c.isCompleted) return child!;
      final t = ((_c.value * (_wait + widget.ms) - _wait) / widget.ms).clamp(0.0, 1.0);
      final spring = Curves.easeOutBack.transform(t);
      return Opacity(
        opacity: math.min(1, t * 2.5),
        child: Transform.translate(
          offset: widget.from * (1 - spring),
          child: Transform.scale(scale: 0.8 + 0.2 * spring, child: child),
        ),
      );
    },
    child: widget.child,
  );
}

/// A gentle endless movement, 0..1 every [ms], for things that breathe.
class Loop extends StatefulWidget {
  const Loop({super.key, required this.ms, required this.builder, this.child});
  final int ms;
  final Widget Function(BuildContext context, double t, Widget? child) builder;
  final Widget? child;

  @override
  State<Loop> createState() => _LoopState();
}

class _LoopState extends State<Loop> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: Duration(milliseconds: widget.ms))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(animation: _c, builder: (context, child) => widget.builder(context, _c.value, child), child: widget.child);
}

/// Jumps up in size whenever [value] changes.
class Bump extends StatefulWidget {
  const Bump({super.key, required this.value, required this.child, this.scale = 0.35});
  final Object value;
  final double scale;
  final Widget child;

  @override
  State<Bump> createState() => _BumpState();
}

class _BumpState extends State<Bump> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 380), value: 1);

  @override
  void didUpdateWidget(Bump old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, child) => Transform.scale(scale: 1 + widget.scale * math.sin(_c.value * math.pi) * (1 - _c.value * 0.4), child: child),
    child: widget.child,
  );
}

const _confetti = [Palette.mustard, Palette.teal, Color(0xFFF2A0A8), Palette.cream, Color(0xFF8C7AE6), Palette.red];

/// Paper bits. [burst] throws them once from the middle; otherwise they drift
/// like dust in the lamp light.
class PaperBits extends CustomPainter {
  PaperBits(this.t, {this.burst = false, this.count = 26, this.origin = const Alignment(0, 0)}) : super(repaint: t);
  final Animation<double> t;
  final bool burst;
  final int count;
  final Alignment origin;

  @override
  void paint(Canvas canvas, Size size) {
    final time = t.value;
    if (burst && (time <= 0 || time >= 1)) return;
    final paint = Paint();
    final from = origin.alongSize(size);
    final unit = math.min(size.width, size.height);
    for (var i = 0; i < count; i++) {
      // Fixed pseudo-random numbers per bit, so nothing is stored.
      double r(int k) => ((math.sin((i + 1) * 12.9898 + k * 78.233) * 43758.5453) % 1).abs();
      final double x, y, alpha, turn;
      if (burst) {
        final angle = r(0) * math.pi * 2;
        final speed = (0.25 + r(1) * 0.55) * unit;
        final out = 1 - math.pow(1 - time, 2.4);
        x = from.dx + math.cos(angle) * speed * out;
        y = from.dy + math.sin(angle) * speed * out * 0.8 - unit * 0.16 * time + unit * 0.5 * time * time;
        alpha = 1 - math.pow(time, 3).toDouble();
        turn = time * (6 + r(2) * 8);
      } else {
        final p = (time * (1 + (i % 3)) + r(0)) % 1;
        x = (r(1) + math.sin(p * math.pi * 2 + i) * 0.03) * size.width;
        y = (1.05 - p * 1.1) * size.height;
        alpha = 0.5 * math.sin(p * math.pi);
        turn = p * 6 + i;
      }
      final s = (burst ? 5 + r(3) * 7 : 3 + r(3) * 5);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(turn);
      paint.color = _confetti[i % _confetti.length].withValues(alpha: alpha.clamp(0, 1));
      canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: s, height: s * (0.35 + 0.65 * math.cos(turn * 1.7).abs())), paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(PaperBits old) => old.t != t || old.burst != burst || old.count != count;
}

/// Red light pulsing along the edges of the screen, painted as thin strips so
/// nothing covers the whole screen.
class DangerEdges extends StatefulWidget {
  const DangerEdges({super.key, this.ms = 1100});
  final int ms;

  @override
  State<DangerEdges> createState() => _DangerEdgesState();
}

class _DangerEdgesState extends State<DangerEdges> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: Duration(milliseconds: widget.ms))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(child: RepaintBoundary(child: CustomPaint(size: Size.infinite, painter: _EdgePainter(_c))));
}

class _EdgePainter extends CustomPainter {
  _EdgePainter(this.t) : super(repaint: t);
  final Animation<double> t;

  @override
  void paint(Canvas canvas, Size size) {
    final glow = 0.18 + 0.3 * math.pow(math.sin(t.value * math.pi), 2);
    final d = size.shortestSide * 0.16;
    void strip(Rect r, Alignment from, Alignment to) => canvas.drawRect(
      r,
      Paint()
        ..isAntiAlias = false
        ..shader = LinearGradient(begin: from, end: to, colors: [Palette.red.withValues(alpha: glow), Palette.red.withValues(alpha: 0)]).createShader(r),
    );
    strip(Rect.fromLTWH(0, 0, size.width, d), Alignment.topCenter, Alignment.bottomCenter);
    strip(Rect.fromLTWH(0, size.height - d, size.width, d), Alignment.bottomCenter, Alignment.topCenter);
    strip(Rect.fromLTWH(0, 0, d, size.height), Alignment.centerLeft, Alignment.centerRight);
    strip(Rect.fromLTWH(size.width - d, 0, d, size.height), Alignment.centerRight, Alignment.centerLeft);
  }

  @override
  bool shouldRepaint(_EdgePainter old) => false;
}

/// Slow light rays behind a prize.
class Rays extends StatelessWidget {
  const Rays({super.key, required this.size, this.color = Palette.mustard});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Loop(
    ms: 14000,
    builder: (context, t, _) => Transform.rotate(
      angle: t * math.pi * 2,
      child: CustomPaint(size: Size.square(size), painter: _RayPainter(color)),
    ),
  );
}

class _RayPainter extends CustomPainter {
  const _RayPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final paint = Paint()..shader = ui.Gradient.radial(c, r, [color.withValues(alpha: 0.55), color.withValues(alpha: 0)]);
    final path = Path();
    for (var i = 0; i < 12; i++) {
      final a = i * math.pi / 6;
      path
        ..moveTo(c.dx, c.dy)
        ..lineTo(c.dx + math.cos(a - 0.12) * r, c.dy + math.sin(a - 0.12) * r)
        ..lineTo(c.dx + math.cos(a + 0.12) * r, c.dy + math.sin(a + 0.12) * r)
        ..close();
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_RayPainter old) => old.color != color;
}

/// Big outlined toy letters. They land one after another, then keep hopping:
/// nobody in this game can stand still.
class HoppingTitle extends StatefulWidget {
  const HoppingTitle(this.text, {super.key, required this.size, required this.color, this.delay = 0});
  final String text;
  final double size;
  final Color color;
  final int delay;

  @override
  State<HoppingTitle> createState() => _HoppingTitleState();
}

class _HoppingTitleState extends State<HoppingTitle> with TickerProviderStateMixin {
  late final int _enterMs = widget.delay + widget.text.length * 60 + 520;
  late final AnimationController _enter = AnimationController(vsync: this, duration: Duration(milliseconds: _enterMs))..forward();
  late final AnimationController _hop = AnimationController(vsync: this, duration: const Duration(milliseconds: 4200))..repeat();

  @override
  void dispose() {
    _enter.dispose();
    _hop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.text,
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, letter) in widget.text.characters.indexed)
          AnimatedBuilder(
            animation: Listenable.merge([_enter, _hop]),
            builder: (context, child) {
              final p = ((_enter.value * _enterMs - widget.delay - i * 60) / 520).clamp(0.0, 1.0);
              final land = Curves.bounceOut.transform(p);
              // One hop runs through the word, then a rest.
              final h = ((_hop.value * 4200 - i * 70 - widget.delay * 0.4) / 420).clamp(0.0, 1.0);
              final up = math.sin(h * math.pi);
              return Opacity(
                opacity: math.min(1, p * 4),
                child: Transform.translate(
                  offset: Offset(0, -widget.size * (1.6 * (1 - land) + 0.2 * up)),
                  child: Transform.rotate(angle: (i.isEven ? 1 : -1) * 0.07 * up, child: child),
                ),
              );
            },
            child: RepaintBoundary(child: ToyLetters(letter, size: widget.size, color: widget.color)),
          ),
      ],
    ),
  );
}

class ToyLetters extends StatelessWidget {
  const ToyLetters(this.text, {super.key, required this.size, required this.color});
  final String text;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final base = display(size, height: 1.1);
    final outline = TextStyle(
      fontFamily: base.fontFamily,
      fontSize: size,
      height: 1.1,
      letterSpacing: 0,
      leadingDistribution: base.leadingDistribution,
      fontWeight: base.fontWeight,
      fontVariations: base.fontVariations,
      decoration: TextDecoration.none,
      foreground: Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size * 0.13
        ..strokeJoin = StrokeJoin.round
        ..color = Palette.ink,
    );
    final drop = Offset(0, size * 0.07);
    return Stack(
      children: [
        Transform.translate(offset: drop, child: Text(text, style: outline)),
        Text(text, style: outline),
        Text(text, style: display(size, color: color, height: 1.1)),
      ],
    );
  }
}

// ---------------------------------------------------------------- over the game

/// The arrival card, celebrations and cinema bars, above the HUD.
class CinemaLayer extends StatefulWidget {
  const CinemaLayer({super.key, required this.game, required this.frame});
  final Game game;
  final FrameSize frame;

  @override
  State<CinemaLayer> createState() => _CinemaLayerState();
}

class _CinemaLayerState extends State<CinemaLayer> with TickerProviderStateMixin {
  late final AnimationController _arrive = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600), value: 1);
  late final AnimationController _banner = AnimationController(vsync: this, duration: const Duration(milliseconds: 2500), value: 1);
  late final AnimationController _bars = AnimationController(vsync: this, duration: const Duration(milliseconds: 380));
  int _arrivals = 0, _banners = 0;
  String _area = '';
  bool _waiting = false;

  Game get game => widget.game;

  @override
  void initState() {
    super.initState();
    _arrivals = game.state.arrivals;
    _banners = game.state.bannerSeq;
    game.tick.addListener(_watch);
    game.ui.addListener(_watch);
    _banner.addStatusListener((_) => _watch());
    _arrive.addStatusListener((status) => game.state.arriving = status != AnimationStatus.completed);
  }

  @override
  void dispose() {
    game.tick.removeListener(_watch);
    game.ui.removeListener(_watch);
    _arrive.dispose();
    _banner.dispose();
    _bars.dispose();
    super.dispose();
  }

  void _watch() {
    if (!mounted) return;
    final s = game.state;
    if (s.arrivals != _arrivals && s.world != null) {
      _arrivals = s.arrivals;
      final area = s.world!.id.replaceAll('_back', '');
      setState(() => _area = s.world!.back ? '' : area);
      _waiting = true;
      s.arriving = true;
      _arrive.value = 0;
    }
    if (_waiting && game.artReady) {
      _waiting = false;
      _arrive.forward(from: 0);
    }
    if (s.bannerSeq != _banners) {
      _banners = s.bannerSeq;
      setState(() {});
      _banner.forward(from: 0);
    }
    final bars = s.screen == null && s.world != null && (s.cutscene != null || (_banner.isAnimating && s.banner.icon == 'boss'));
    if (bars && _bars.status != AnimationStatus.forward && !_bars.isCompleted) _bars.forward();
    if (!bars && _bars.status != AnimationStatus.reverse && !_bars.isDismissed) _bars.reverse();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Stack(
      fit: StackFit.expand,
      children: [
        AnimatedBuilder(animation: _bars, builder: (context, _) => _bars.isDismissed ? const SizedBox.shrink() : CustomPaint(painter: CinemaBars(Curves.easeOutCubic.transform(_bars.value)))),
        AnimatedBuilder(animation: _arrive, builder: (context, _) => _arrive.isCompleted ? const SizedBox.shrink() : _arrival()),
        AnimatedBuilder(animation: _banner, builder: (context, _) => _banner.isCompleted || game.state.screen != null ? const SizedBox.shrink() : _celebration()),
      ],
    ),
  );

  /// Black, then a circle opens on the trio while the place names itself.
  Widget _arrival() {
    final f = widget.frame;
    final t = _arrive.value;
    final open = Curves.easeInOutCubic.transform((t / 0.42).clamp(0.0, 1.0));
    double part(double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);
    final show = Curves.easeOutBack.transform(part(0.06, 0.26));
    final leave = Curves.easeInCubic.transform(part(0.8, 1));
    final size = f.fit(26, 9, 46);
    return Stack(
      fit: StackFit.expand,
      children: [
        if (open < 1) CustomPaint(painter: Iris(open, f.wide ? 0.4 : 0.56)),
        if (_area.isNotEmpty && !_banner.isAnimating)
          Align(
            alignment: Alignment(0, f.wide ? -0.28 : -0.42),
            child: Opacity(
              opacity: (part(0.04, 0.12) * (1 - leave)).clamp(0, 1),
              child: Transform.translate(
                offset: Offset(0, 30 * (1 - show) - 26 * leave),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ToyLetters(areaNames[_area] ?? '', size: size, color: Palette.mustard),
                    const SizedBox(height: 6),
                    SizedBox(
                      width: f.fit(200, 62, 380) * Curves.easeOutCubic.transform(part(0.12, 0.34)),
                      child: Container(
                        height: size * 0.86,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: Palette.shade(0.88), borderRadius: BorderRadius.circular(99)),
                        child: Opacity(
                          opacity: part(0.24, 0.36),
                          child: Text(
                            areaMottos[_area] ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.fade,
                            softWrap: false,
                            style: body(f.fit(12, 3.5, 16), color: Palette.cream, height: 1.1),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _celebration() {
    final b = game.state.banner;
    return RibbonShow(
      _banner,
      frame: widget.frame,
      title: b.title,
      sub: b.sub,
      boss: b.icon == 'boss',
      icon: game.lib?.cells['icons']?[b.icon] ?? game.lib?.cells['stickers']?[b.icon],
    );
  }
}

/// One moment of the ribbon announcement: [t] runs 0..1 over its whole life.
class RibbonShow extends StatelessWidget {
  const RibbonShow(this.anim, {super.key, required this.frame, required this.title, required this.sub, this.icon, this.boss = false});
  final Animation<double> anim;
  final FrameSize frame;
  final String title, sub;
  final Cell? icon;
  final bool boss;

  @override
  Widget build(BuildContext context) {
    final f = frame;
    final t = anim.value;
    double part(double a, double z) => ((t - a) / (z - a)).clamp(0.0, 1.0);
    final sweep = Curves.easeOutCubic.transform(part(0, 0.14));
    final pop = Curves.elasticOut.transform(part(0.05, 0.4));
    final leave = Curves.easeInCubic.transform(part(0.84, 1));
    final height = f.fit(74, 22, 116);
    return Stack(
      fit: StackFit.expand,
      children: [
        Align(
          alignment: Alignment(0, f.wide ? -0.3 : -0.32),
          child: Opacity(
            opacity: 1 - leave,
            child: Transform.translate(
              offset: Offset(f.w * 0.3 * leave, 0),
              child: SizedBox(
                height: height,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: CustomPaint(painter: _RibbonPainter(sweep, boss ? Palette.red : Palette.teal)),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: Transform.scale(
                        scale: boss ? 1 + 0.9 * (1 - Curves.easeOutExpo.transform(part(0.05, 0.22))) : 0.4 + 0.6 * pop,
                        child: Opacity(
                          opacity: part(0.04, 0.1),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (icon != null) ...[CellIcon(icon, size: height * 0.62), const SizedBox(width: 12)],
                              Flexible(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: icon == null ? CrossAxisAlignment.center : CrossAxisAlignment.start,
                                  children: [
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: ToyLetters(title, size: height * (boss ? 0.42 : 0.34), color: boss ? Palette.cream : Palette.mustard),
                                    ),
                                    Text(sub, maxLines: 2, textAlign: icon == null ? TextAlign.center : TextAlign.start, style: body(f.fit(12, 3.4, 16), weight: 800, color: Palette.cream, height: 1.15)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (!boss) CustomPaint(painter: PaperBits(anim, burst: true, count: 40, origin: Alignment(0, f.wide ? -0.3 : -0.32))),
      ],
    );
  }
}

class CinemaBars extends CustomPainter {
  const CinemaBars(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height * 0.085 * t;
    final paint = Paint()..color = const Color(0xFF1C1014);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, h), paint);
    canvas.drawRect(Rect.fromLTWH(0, size.height - h, size.width, h), paint);
  }

  @override
  bool shouldRepaint(CinemaBars old) => old.t != t;
}

class Iris extends CustomPainter {
  const Iris(this.t, this.focus);
  final double t, focus;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * focus);
    final reach = math.sqrt(size.width * size.width / 4 + size.height * size.height);
    // A thick ring instead of a path with a hole: cheap on every GPU.
    final r = reach * t;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.drawCircle(
      center,
      r + reach,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = reach * 2
        ..color = const Color(0xFF1C1014),
    );
    if (t > 0) {
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..color = Palette.mustard,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(Iris old) => old.t != t;
}

/// A slanted paper ribbon that sweeps in from the left.
class _RibbonPainter extends CustomPainter {
  const _RibbonPainter(this.t, this.color);
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width * t;
    Path strip(double inset, double lean) => Path()
      ..moveTo(-10, inset + lean)
      ..lineTo(w + 10, inset)
      ..lineTo(w - 8, size.height - inset - lean)
      ..lineTo(-10, size.height - inset)
      ..close();
    canvas.drawPath(strip(0, 8).shift(const Offset(0, 5)), Paint()..color = Palette.shade(0.35));
    canvas.drawPath(strip(0, 8), Paint()..color = Palette.ink);
    canvas.drawPath(strip(4, 8), Paint()..color = color);
    final edge = Paint()
      ..color = Palette.cream.withValues(alpha: 0.45)
      ..strokeWidth = 2;
    for (var x = 0.0; x < w - 12; x += 16) {
      canvas.drawLine(Offset(x, 13), Offset(math.min(x + 8, w), 13), edge);
      canvas.drawLine(Offset(x, size.height - 13), Offset(math.min(x + 8, w), size.height - 13), edge);
    }
  }

  @override
  bool shouldRepaint(_RibbonPainter old) => old.t != t || old.color != color;
}
