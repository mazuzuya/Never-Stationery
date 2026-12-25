// Canvas renderer. One transform (camera + tile size) places everything, so
// art, hit boxes and labels share the same math.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'config.dart';
import 'library.dart';
import 'sim.dart' show platSolid, rhythmLeft, rhythmOn;
import 'state.dart';
import 'world.dart';

const double _bgScroll = 0.22;

/// Each new world has its own desk colour, from the same wood picture.
const Map<String, ColorFilter> _woodTints = {
  'gurun': ColorFilter.mode(Color(0xFFFFE3B0), BlendMode.modulate),
  'danau': ColorFilter.mode(Color(0xFFB59CE8), BlendMode.modulate),
  'kota': ColorFilter.mode(Color(0xFF98A6DC), BlendMode.modulate),
  'laci': ColorFilter.mode(Color(0xFFE89C86), BlendMode.modulate),
  'akhir': ColorFilter.matrix([0.55, 0, 0, 0, 110, 0, 0.62, 0, 0, 104, 0, 0, 0.7, 0, 96, 0, 0, 0, 1, 0]),
};
const Map<String, String> _stepArt = {'fragile': 'gurun', 'sink': 'danau', 'light': 'kota', 'dark': 'kota', 'drawer': 'laci', 'color': 'akhir'};
const int _extra = 12; // solid desk rows drawn below every map so the camera can center low floors
const Color _ink = Color(0xFF3A2418);
const Color _outline = Color(0xFF4A2B1D);

/// Size of one tile in logical pixels for a play area of [size].
double tileSizeFor(Size size) => math.max(size.width / 15, math.min(size.width, size.height) / 8);

class GameRenderer {
  GameRenderer(this.lib);

  final Library lib;
  final math.Random _random = math.Random();
  final Map<(String, String, double, Color), TextPainter> _texts = {};
  final Map<String, List<int>> _woodMasks = {};
  late Canvas _c;
  double _w = 0, _h = 0, _dpr = 1;
  double _t = 40, _ox = 0, _oy = 0, _camX = 0;
  double _alpha = 1;

  double _sx(double x) => _ox + x * _t;
  double _sy(double y) => _oy + y * _t;

  // ------------------------------------------------------------ primitives

  Paint _imagePaint([double alpha = 1]) => Paint()
    ..filterQuality = FilterQuality.medium
    ..color = Color.fromRGBO(0, 0, 0, (_alpha * alpha).clamp(0, 1));

  void _image(Cell cell, Rect dst, [double alpha = 1]) => _c.drawImageRect(cell.sheet.img, cell.src, dst, _imagePaint(alpha));

  void _cell(Cell? cell, double cx, double bottom, double height, {bool flip = false, double fitW = 0, double alpha = 1}) {
    if (cell == null || height <= 0) return;
    final s = fitW > 0 ? math.min(fitW / cell.w, height / cell.h) : height / cell.h;
    final w = cell.w * s;
    final h = cell.h * s;
    if (flip) {
      _c.save();
      _c.translate(cx, 0);
      _c.scale(-1, 1);
      _image(cell, Rect.fromLTWH(-w / 2, bottom - h, w, h), alpha);
      _c.restore();
    } else {
      _image(cell, Rect.fromLTWH(cx - w / 2, bottom - h, w, h), alpha);
    }
  }

  /// Anchored animation frame: the anchor (foot) lands on (x, y).
  void _frame(Anim anim, int idx, double x, double y, double scale, {bool flip = false, double alpha = 1}) {
    final f = anim.frames[idx.clamp(0, anim.frames.length - 1)];
    _c.save();
    _c.translate(x, y);
    if (flip) _c.scale(-1, 1);
    _image(f, Rect.fromLTWH(-(f.ax - f.x) * scale, -(f.ay - f.y) * scale, f.w * scale, f.h * scale), alpha);
    _c.restore();
  }

  TextPainter _text(String text, String font, double size, Color color) {
    if (_texts.length > 300) _texts.clear();
    return _texts.putIfAbsent((text, font, size, color), () {
      final weight = font == 'Nunito' ? 700.0 : 800.0;
      return TextPainter(
        textDirection: TextDirection.ltr,
        text: TextSpan(
          text: text,
          style: TextStyle(fontFamily: font, fontSize: size, color: color, fontWeight: font == 'Nunito' ? FontWeight.w700 : FontWeight.w800, fontVariations: [FontVariation('wght', weight)]),
        ),
      )..layout();
    });
  }

  // ------------------------------------------------------------ camera

  void _setupView(GameState s) {
    final w = s.world!;
    _t = tileSizeFor(Size(_w, _h)) * s.tune.zoom;
    if (w.back) _t *= 0.85;
    final halfW = _w / 2 / _t;
    _camX = w.w * _t <= _w ? w.w / 2 : math.max(halfW, math.min(w.w - halfW, s.cam.x));
    // Landscape frames keep the walking row above the thumb controls.
    final focus = _w > _h * 1.2 ? 0.4 : 0.56;
    final above = (_h * focus) / _t;
    final below = (_h * (1 - focus)) / _t;
    final camY = math.max(above, math.min(w.h + _extra - below, s.cam.y));
    var shx = 0.0, shy = 0.0;
    if (s.shake > 0) {
      shx = (_random.nextDouble() - 0.5) * 8 * s.shake * s.tune.shake;
      shy = (_random.nextDouble() - 0.5) * 8 * s.shake * s.tune.shake;
    }
    _ox = _w / 2 - _camX * _t + shx;
    _oy = _h * focus - camY * _t + shy;
  }

  // ------------------------------------------------------------ layers

  void _drawBackground(GameState s) {
    final img = lib.images[s.world!.bg]!;
    final src = Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble());
    if (img.height > img.width) {
      _drawTallBackground(img);
      return;
    }
    final w = img.width / img.height * _h;
    final paint = _imagePaint()..isAntiAlias = false;
    var x = -(_camX * _t * _bgScroll).remainder(w * 2);
    while (x > -w * 2) {
      x -= w * 2;
    }
    // Mirror tiling: every seam matches by construction.
    for (var i = 0; x + i * w < _w; i++) {
      final px = x + i * w;
      if (px + w < 0) continue;
      if (i.isOdd) {
        _c.save();
        _c.translate(px + w, 0);
        _c.scale(-1, 1);
        _c.drawImageRect(img, src, Rect.fromLTWH(0, 0, w, _h), paint);
        _c.restore();
      } else {
        _c.drawImageRect(img, src, Rect.fromLTWH(px, 0, w, _h), paint);
      }
    }
    // A lilac wash keeps the backdrop behind the play layer.
    _c.drawRect(Rect.fromLTWH(0, 0, _w, _h), Paint()..color = s.world!.back ? const Color.fromRGBO(60, 40, 80, 0.32) : const Color.fromRGBO(96, 74, 118, 0.2));
  }

  /// Tower art is drawn upright. Wide screens show a band of it, large enough
  /// that the mirrored copies are far apart.
  void _drawTallBackground(ui.Image img) {
    final w = math.max(img.width / img.height * _h, _w * 0.62);
    final band = img.width / w * _h; // source rows that fill the screen
    final src = Rect.fromLTWH(0, (img.height - band) * 0.42, img.width.toDouble(), band);
    final paint = _imagePaint()..isAntiAlias = false;
    final start = -(_camX * _t * _bgScroll).remainder(w * 2);
    for (var i = 0; start + i * w < _w; i++) {
      final x = start + i * w;
      if (x + w < 0) continue;
      _c.save();
      _c.translate(i.isOdd ? x + w : x, 0);
      if (i.isOdd) _c.scale(-1, 1);
      _c.drawImageRect(img, src, Rect.fromLTWH(0, 0, w, _h), paint);
      _c.restore();
    }
  }

  /// For each cell, which wood piece fits its neighbours (-1 for no wood).
  List<int> _masksFor(World w) => _woodMasks.putIfAbsent(w.id, () {
    final rows = w.h + _extra;
    bool wood(int x, int y) => x >= 0 && x < w.w && y >= 0 && y < rows && (y >= w.h || w.tiles[y * w.w + x] == tWood);
    final out = List.filled(w.w * rows, -1);
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < w.w; x++) {
        if (!wood(x, y)) continue;
        final n = wood(x, y - 1), e = wood(x + 1, y), so = wood(x, y + 1), we = wood(x - 1, y);
        var m = (n ? 1 : 0) | (e ? 4 : 0) | (so ? 16 : 0) | (we ? 64 : 0);
        // A corner only counts between two joined sides.
        if (n && e && wood(x + 1, y - 1)) m |= 2;
        if (e && so && wood(x + 1, y + 1)) m |= 8;
        if (so && we && wood(x - 1, y + 1)) m |= 32;
        if (we && n && wood(x - 1, y - 1)) m |= 128;
        out[y * w.w + x] = m;
      }
    }
    return out;
  });

  void _drawWood(GameState s) {
    final w = s.world!;
    final masks = _masksFor(w);
    // Cell edges land on whole device pixels so no seam shows between cells.
    double snap(double v) => (v * _dpr).roundToDouble() / _dpr;
    final x0 = math.max(0, (-_ox / _t).floor());
    final x1 = math.min(w.w - 1, ((_w - _ox) / _t).floor());
    final y0 = math.max(0, (-_oy / _t).floor());
    final y1 = math.min(w.h + _extra - 1, ((_h - _oy) / _t).floor());
    final paint = _imagePaint()
      ..isAntiAlias = false
      ..colorFilter = _woodTints[w.id];
    for (var y = y0; y <= y1; y++) {
      final top = snap(_sy(y.toDouble()));
      final bottom = snap(_sy(y + 1.0));
      for (var x = x0; x <= x1; x++) {
        final m = masks[y * w.w + x];
        if (m < 0) continue;
        _c.drawImageRect(lib.wood, lib.woodFrames[m]!, Rect.fromLTRB(snap(_sx(x.toDouble())), top, snap(_sx(x + 1.0)), bottom), paint);
      }
    }
  }

  /// The desk front falls into shadow below the walking surface.
  void _drawDepth(GameState s) {
    final top = math.max(_sy(s.chars[s.active]!.safeY) + _t * 1.1, _h * 0.45);
    if (top >= _h) return;
    _c.drawRect(
      Rect.fromLTRB(0, top, _w, _h),
      Paint()..shader = ui.Gradient.linear(Offset(0, top), Offset(0, _h), const [Color.fromRGBO(70, 36, 44, 0), Color.fromRGBO(70, 36, 52, 0.5)]),
    );
  }

  void _drawTiles(GameState s) {
    final w = s.world!;
    final x0 = math.max(0, (-_ox / _t).floor() - 1);
    final x1 = math.min(w.w - 1, ((_w - _ox) / _t).ceil() + 1);
    final props = lib.cells['props']!;
    for (var y = 0; y < w.h; y++) {
      int at(int x) => w.tiles[y * w.w + x];
      var x = x0;
      while (x <= x1) {
        final t = at(x);
        if (t == tLedge || t == tBeam) {
          var e = x;
          while (e + 1 < w.w && at(e + 1) == t) {
            e++;
          }
          var s0 = x;
          while (s0 - 1 >= 0 && at(s0 - 1) == t) {
            s0--;
          }
          final width = (e - s0 + 1) * _t;
          final left = _sx(s0.toDouble());
          final top = _sy(y.toDouble());
          if (t == tLedge) {
            _ledgeRun(left, top, width, _t * 0.62);
          } else {
            _repeat(props['ruler']!, left, top - _t * 0.02, width, _t * 0.34);
          }
          x = e + 1;
          continue;
        }
        if (t == tInk) {
          var e = x;
          while (e + 1 <= x1 && at(e + 1) == tInk && _inkTop(w, e + 1, y) == _inkTop(w, x, y)) {
            e++;
          }
          _inkRun(w, x, e, y, s.time);
          x = e + 1;
          continue;
        } else if (t == tMound) {
          _cell(props['shaving_mound'], _sx(x + 0.5), _sy(y + 1.0) + _t * 0.06, _t, fitW: _t * 1.25);
        }
        x++;
      }
    }
  }

  void _ledgeRun(double x, double y, double width, double height) {
    final set = lib.cells['ledge']!;
    final left = set['left']!, center = set['center']!, right = set['right']!;
    final s = height / left.h;
    final lw = left.w * s;
    final rw = right.w * s;
    final cw = center.w * s;
    final top = y - height * 0.06;
    _c.save();
    _c.clipRect(Rect.fromLTWH(x - 2, y - height, width + 4, height * 2));
    var cx = x + lw * 0.8;
    final end = x + width - rw * 0.8;
    while (cx < end) {
      final segW = math.min(cw, end - cx + 2);
      final src = Rect.fromLTWH(center.src.left, center.src.top, segW / cw * center.src.width, center.src.height);
      _c.drawImageRect(center.sheet.img, src, Rect.fromLTWH(cx, top, segW, height), _imagePaint());
      cx += cw - 1;
    }
    _image(left, Rect.fromLTWH(x, top, lw, height));
    _image(right, Rect.fromLTWH(x + width - rw, top, rw, height));
    _c.restore();
  }

  void _repeat(Cell cell, double x, double y, double width, double height) {
    final pw = cell.w * height / cell.h;
    _c.save();
    _c.clipRect(Rect.fromLTWH(x, y - 2, width, height + 4));
    for (var px = x; px < x + width; px += pw * 0.94) {
      _image(cell, Rect.fromLTWH(px, y, pw, height));
    }
    _c.restore();
  }

  bool _inkTop(World w, int x, int y) => y == 0 || w.tiles[(y - 1) * w.w + x] != tInk;

  /// Neighbouring ink cells share one shaded box and one wave.
  void _inkRun(World w, int x, int end, int y, double time) {
    final top = _inkTop(w, x, y);
    final n = end - x + 1;
    final px = _sx(x.toDouble());
    final py = _sy(y.toDouble());
    final inset = top ? _t * 0.22 : 0.0;
    _c.drawRect(
      Rect.fromLTWH(px - 0.5, py + inset, _t * n + 1, _t - inset + 0.5),
      Paint()..shader = ui.Gradient.linear(Offset(0, py), Offset(0, py + _t), const [Color(0xFF2B2D5C), Color(0xFF151632)]),
    );
    if (!top) return;
    final wave = Path()..moveTo(px - 0.5, py + _t * 0.3);
    for (var i = 0; i <= 6 * n; i++) {
      wave.lineTo(px + i / 6 * _t, py + _t * 0.22 + math.sin(time * 2.2 + (x + i / 6) * 2.4) * _t * 0.035);
    }
    wave
      ..lineTo(px + _t * n + 0.5, py + _t * 0.34)
      ..close();
    _c.drawPath(wave, Paint()..color = const Color(0xFF3C3F7E));
    final glints = Path();
    for (var i = 0; i < n; i++) {
      glints
        ..moveTo(px + _t * (i + 0.15), py + _t * 0.28)
        ..quadraticBezierTo(px + _t * (i + 0.35), py + _t * 0.24, px + _t * (i + 0.55), py + _t * 0.29);
    }
    _c.drawPath(
      glints,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, _t * 0.03)
        ..color = const Color.fromRGBO(190, 200, 255, 0.55),
    );
  }

  // ------------------------------------------------------------ entities

  void _drawEntities(GameState s, int layer) {
    final t = _t;
    final props = lib.cells['props']!;
    final stickers = lib.cells['stickers']!;
    final warga = lib.anims['warga']!;
    const front = {'gem', 'warga', 'home', 'meet', 'kusut', 'tower-keeper', 'page', 'enemy', 'boss', 'key', 'chest'};
    for (final e in s.world!.ents) {
      if (front.contains(e.type) != (layer == 1)) continue;
      final ex = _sx(e.x);
      if (ex < -t * 4 || ex > _w + t * 4) continue;
      final mid = _sx(e.x + 0.5);
      final foot = _sy(e.y);
      switch (e.type) {
        case 'crayon':
          final p = e.need > 0 ? e.progress / e.need : 0.0;
          final shrink = math.min(0.85, p);
          final grinding = shrink > 0 && identical(s.chars['raut']?.action?.target, e);
          final shake = grinding ? math.sin(s.time * 60) * t * 0.03 : 0;
          _c.save();
          _c.clipRect(Rect.fromLTWH(ex - t, foot + e.h * t * shrink - t * 0.2, t * 3, e.h * t * (1 - shrink) + t * 0.3));
          _cell(props[e.thick ? 'crayon_thick' : 'crayon_thin'], mid + shake, _sy(e.y + e.h) + t * 0.02, e.h * t * 1.06);
          _c.restore();
          if (shrink > 0) _progressBar(mid, foot - t * 0.3, p, const Color(0xFFE9A92F));
        case 'wall':
          final cell = props[e.pen ? 'pen_wall' : 'scribble_wall']!;
          final pieceW = t * 1.05;
          final pieceH = cell.h * pieceW / cell.w;
          _c.save();
          _c.clipRect(Rect.fromLTWH(ex - t * 0.2, foot - t * 0.05, t * 1.4, e.h * t + t * 0.1));
          for (var py = _sy(e.y + e.h); py > foot - pieceH; py -= pieceH * 0.92) {
            _image(cell, Rect.fromLTWH(mid - pieceW / 2, py - pieceH, pieceW, pieceH));
          }
          _c.restore();
        case 'door':
          final hh = (e.h - e.gap) * t;
          _c.save();
          _c.clipRect(Rect.fromLTWH(ex - t, foot - t * 0.1, t * 3, hh + t * 0.1));
          if (e.kind == 'sketch') {
            _cell(lib.cells['props_d']![e.t > 0.05 ? '10' : '9'], mid, foot + hh + e.t * e.h * t, hh, fitW: t * 1.9);
          } else {
            _cell(props['clip_door'], mid, foot + hh + e.t * e.h * t, hh);
          }
          _c.restore();
          if (e.tint >= 0 && e.t < 0.9) _ownerMark(mid, foot + hh * 0.5, e.tint, t * 0.3);
          if (e.jammed) _badge(mid, foot - t * 0.3, 'Terganjal', const Color(0xFF4F7FC4));
        case 'switch':
          final cx = _sx(e.x + e.w / 2);
          _cell(props[e.pressed ? 'switch_down' : 'switch_up'], cx, foot + t * 0.12, t * 0.5, fitW: e.w * t * 0.95);
          _badge(cx, foot - t * 0.75, '${e.load}/${e.need.toInt()}', e.pressed ? const Color(0xFF2FA08C) : const Color(0xFF8A5A33));
        case 'lift':
          if (e.t <= 0.02) continue;
          _alpha = math.min(1, e.t * 1.2);
          _repeat(props['ruler']!, ex, foot - t * 0.04 - (1 - e.t) * t * 2, e.w * t, t * 0.4);
          _alpha = 1;
        case 'fan':
          if (e.fanDir == 'up') {
            _c.save();
            _c.translate(mid, foot - t * 0.55);
            _c.rotate(-math.pi / 2);
            _cell(props['desk_fan'], 0, t * 0.55, t * 1.3);
            _c.restore();
          } else {
            _cell(props['desk_fan'], mid, foot + t * 0.05, t * 1.3, flip: e.fanDir == 'left');
          }
          if (e.active) _drawWind(s, e);
        case 'plat':
          _drawStep(s, e);
        case 'lamp':
          _cell(lib.cells['steps_kota']![s.world!.lit ? '7' : '8'], mid, foot + t * (e.pressed ? 0.42 : 0.3), t * 0.86);
        case 'bulb':
          _cell(lib.cells['props_c']!['11'], mid, foot + t * 0.5, t * 1.5 * (1 + 0.12 * math.max(0, 1 - s.lampT * 4)));
        case 'key':
          _cell(lib.cells['props_d']![const ['6', '7', '8'][e.tint]], mid, foot - t * 0.08 + math.sin(e.bob) * t * 0.06, t * 0.95);
        case 'chest':
          _cell(lib.cells['props_b']!['4'], mid, foot + t * 0.04 + math.sin(s.time * 3).abs() * -t * 0.05, t * 1.3);
        case 'tower-gate':
          _cell(lib.cells['props_b']!['3'], mid, foot + t * 0.05, t * 2.6);
          _label(mid, foot - t * 2.95, e.label);
        case 'ruler':
          _cell(props['ruler_pivot'], mid, foot + t * 0.04, t * 0.42);
          final r = props['ruler']!;
          final rw = 5 * t;
          final rh = r.h / r.w * rw;
          _c.save();
          _c.translate(mid, _sy(e.y - 0.3));
          _c.rotate(e.tilt * 0.12);
          _image(r, Rect.fromLTWH(-rw / 2, -rh * 0.55, rw, rh));
          _c.restore();
        case 'gem':
          _cell(props['gem'], mid, foot - t * 0.12 + math.sin(e.bob) * t * 0.06, t * 0.62);
        case 'checkpoint':
          _cell(props['checkpoint'], mid, foot + t * 0.04, t * 1.35);
        case 'shop':
          _cell(stickers['crown'], mid, foot - t * 0.6 + math.sin(s.time * 2) * t * 0.05, t * 0.9);
          _cell(stickers['star'], _sx(e.x - 0.3), foot - t * 0.15, t * 0.55);
          _cell(stickers['heart'], _sx(e.x + 1.3), foot - t * 0.15, t * 0.55);
          _label(mid, foot - t * 1.85, 'Toko Stiker');
        case 'gate':
        case 'exit':
          if (e.type == 'exit' && !s.world!.bossDone) continue;
          _cell(props[identical(s.prompt, e) ? 'gate_open' : 'gate_locked'], mid, foot + t * 0.04, t * 2.2);
          _label(mid, foot - t * 2.55, e.label);
          if (s.world!.id == 'lorong' && nextAreas.contains(e.to)) {
            final n = s.save.quest[e.to] ?? 0;
            for (var i = 0; i < roomsPerArea; i++) {
              _cell(lib.cells['icons']!['page'], mid + (i - (roomsPerArea - 1) / 2) * t * 0.42, foot - t * 3.0, t * 0.42, alpha: i < n ? 1 : 0.28);
            }
          }
        case 'fold':
          _cell(props['fold_arrow'], mid, foot + t * 0.02 + math.sin(s.time * 3) * t * 0.04, t * 1.1);
        case 'warga':
          final happy = e.happyT > 0;
          final a = warga['${e.who}_${happy ? 'happy' : 'idle'}']!;
          _frame(a, a.frameAt(e.animT), mid, foot + t * 0.04, t * 0.9 / 300, alpha: e.happyT > 1.6 ? math.max(0, 1 - (e.happyT - 1.6) / 0.6) : 1);
          if (!happy) _badge(mid, foot - t * 1.15, '!', const Color(0xFFD8443C));
        case 'home':
          for (final (i, who) in s.save.warga.indexed) {
            final a = warga['${who}_${i.isOdd ? 'idle' : 'happy'}'];
            if (a == null) continue;
            _frame(a, a.frameAt(s.time + i * 0.37), _sx(e.x + 0.5 + (i % 3) * 1.3 + (i ~/ 3) * 0.6), foot + t * 0.04, t * 0.78 / (wargaNames.containsKey(who) ? 300 : 225), flip: i.isOdd);
          }
        case 'meet':
          final a = lib.anims[e.who]!['idle']!;
          final def = charDefs[e.who]!;
          _frame(a, a.frameAt(s.time), mid, foot + t * 0.04, t * def.art / lib.refH(e.who), flip: true);
          _badge(mid, foot - t * 1.4, 'Tolong!', def.color);
        case 'tower-keeper':
          final a = lib.anims['kusut']!['idle']!;
          _frame(a, a.frameAt(e.animT), mid, foot + t * 0.08, t * 1.25 / lib.refH('kusut'));
        case 'kusut':
          final a = lib.anims['kusut']![s.cutscene != null ? 'rage' : 'idle']!;
          _frame(a, a.frameAt(e.animT), mid, foot + t * 1.2, t * 3.2 / 300);
        case 'crumbs':
          final a = lib.anims['fx']!['crumb_sparkle']!;
          _frame(a, a.frameAt(s.time), mid, foot + t * 0.05, t * 0.75 / 200);
        case 'page':
          _cell(props['naya_page'], mid, foot - t * 0.3 + math.sin(s.time * 2.5) * t * 0.1, t * 1.2);
        case 'enemy':
          _drawEnemy(e);
        case 'boss':
          _drawBoss(s, e);
      }
    }
  }

  /// Whose colour this is: Raut's triangle, Hapus's circle, Pustaka's square.
  void _ownerMark(double x, double y, int tint, double r) {
    final path = switch (tint) {
      0 => Path()..addPolygon([Offset(x, y - r), Offset(x + r, y + r * 0.8), Offset(x - r, y + r * 0.8)], true),
      1 => Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r * 0.9)),
      _ => Path()..addRect(Rect.fromCircle(center: Offset(x, y), radius: r * 0.8)),
    };
    _c.drawPath(path, Paint()..color = charDefs[order[tint]]!.color);
    _c.drawPath(path, _stroke(_ink, math.max(1.5, _t * 0.045)));
  }

  /// A step: left, middle and right pieces, or a dashed ghost while it is away.
  void _drawStep(GameState s, Ent e) {
    final t = _t;
    final cells = lib.cells['steps_${_stepArt[e.kind]}'];
    if (cells == null) return;
    final solid = platSolid(s.world!, s, e);
    var y = _sy(e.y);
    var x = _sx(e.x);
    var first = 0; // which cell starts this step's row
    var alpha = 1.0;
    switch (e.kind) {
      case 'fragile':
        first = 3;
        if (e.wear > 0) x += math.sin(s.time * 70) * t * 0.05;
      case 'sink':
        y += (e.cool > 0 ? 1 : e.wear) * t * 0.5;
        alpha = e.cool > 0 ? math.max(0, 1 - (2 - e.cool) * 3) : 1;
      case 'light':
      case 'dark':
        first = e.kind == 'light' ? 0 : 3;
        // The step that just appeared pops in.
        if (solid) y -= math.max(0, 0.18 - s.lampT) * t;
      case 'drawer':
        final left = rhythmLeft(s, e);
        if (rhythmOn(s, e) && left < 0.55) x += math.sin(s.time * 55) * t * 0.05;
      case 'color':
        alpha = s.active == order[e.tint] ? 1 : 0.62;
    }
    final w = e.w * t;
    final h = t * 0.5;
    if (!solid && e.kind != 'sink') {
      final ghost = RRect.fromRectAndRadius(Rect.fromLTWH(x + 2, y + 1, w - 4, h * 0.8), Radius.circular(t * 0.14));
      _c.drawRRect(ghost, Paint()..color = const Color.fromRGBO(255, 246, 224, 0.14));
      _c.drawRRect(ghost, _stroke(const Color.fromRGBO(255, 246, 224, 0.6), math.max(1.5, t * 0.035)));
      return;
    }
    if (alpha <= 0) return;
    if (e.kind == 'color') {
      final box = RRect.fromRectAndRadius(Rect.fromLTWH(x + 1, y, w - 2, h * 0.86), Radius.circular(t * 0.16));
      _c.drawRRect(box, Paint()..color = charDefs[order[e.tint]]!.color.withValues(alpha: alpha));
      _c.drawRRect(box, _stroke(_ink.withValues(alpha: alpha), math.max(2, t * 0.05)));
      _ownerMark(x + w / 2, y + h * 0.42, e.tint, t * 0.15);
      return;
    }
    final n = e.w.round();
    for (var i = 0; i < n; i++) {
      final piece = cells['${first + (n == 1 || (i > 0 && i < n - 1) ? 1 : (i == 0 ? 0 : (e.kind == 'fragile' ? 0 : 2)))}']!;
      _image(piece, Rect.fromLTWH(x + i * t - 0.5, y - t * 0.02, t + 1, h), alpha);
    }
  }

  void _drawWind(GameState s, Ent e) {
    final a = lib.anims['fx']!['wind_gust']!;
    final t = _t;
    _alpha = 0.55;
    if (e.fanDir == 'up') {
      for (var i = 0; i < 3; i++) {
        _c.save();
        _c.translate(_sx(e.x + 0.5), _sy(e.y - 1.5 - i * 2.4));
        _c.rotate(-math.pi / 2);
        _frame(a, a.frameAt(s.time + i * 0.3), 0, t * 0.4, t * 1.4 / 240);
        _c.restore();
      }
    } else {
      final dir = e.fanDir == 'left' ? -1 : 1;
      for (var i = 0; i < (e.range / 3).floor(); i++) {
        _frame(a, a.frameAt(s.time + i * 0.21), _sx(e.x + 0.5 + dir * (1.6 + i * 3)), _sy(e.y - 0.6 - (i % 2) * 0.9), t * 1.3 / 240, flip: dir < 0);
      }
    }
    _alpha = 1;
  }

  void _drawEnemy(Ent e) {
    final t = _t;
    final group = lib.anims[e.kind]!;
    final size = enemySizes[e.kind]!;
    if (e.kind == 'hiu' && e.fy > e.y - 0.1) return; // under the ink
    var name = 'move';
    var time = e.animT;
    if (!e.alive) {
      name = 'defeat';
      if (e.harmless || e.flat) time = 99;
    } else if (e.state == 'charge' || e.state == 'attack' || e.state == 'hop') {
      name = 'attack';
    }
    final a = group[name]!;
    var y = _sy(e.fy) + t * 0.04;
    if (e.kind == 'tetes' && e.alive) y -= math.max(0, math.sin(math.min(1, e.hop / 0.6) * math.pi)) * t * 0.9;
    var scale = t * size.art / lib.refH(e.kind);
    if (e.flat) {
      // The flattened sheet is a step: size it to its 0.38-tile collision top.
      final last = a.frames.last;
      scale = math.min(t * 0.5 / last.h, t * 1.75 / last.w);
    }
    final alpha = !e.alive && !e.harmless && !e.flat ? math.max(0.0, 1 - e.deadT / 1.1) : 1.0;
    _frame(a, a.frameAt(time, name == 'move'), _sx(e.cx), y, scale, flip: e.dir < 0, alpha: alpha);
    if ((e.kind == 'colokan' && e.state == 'move') || (e.kind == 'stapler' && e.state == 'move')) _label(_sx(e.cx), _sy(e.fy - size.h) - t * 0.22, 'z', faint: true);
    if (e.stunT > 0) _badge(_sx(e.cx), _sy(e.fy - size.h) - t * 0.3, '@', const Color(0xFF4F7FC4));
  }

  void _drawBoss(GameState s, Ent e) {
    final t = _t;
    final a = lib.anims[e.kind]![e.anim]!;
    final size = bossSizes[e.kind]!;
    final foot = e.kind == 'kutu_buku' ? e.cy : e.fy;
    final flash = e.state == 'aim' ? 0.6 + math.sin(s.time * 30) * 0.4 : 1.0;
    final x = _sx(e.cx);
    _frame(a, a.frameAt(e.animT, e.anim == 'idle'), x, _sy(foot) + t * 0.06, t * size.art / lib.refH(e.kind), flip: e.kind == 'kutu_buku' && e.face > 0, alpha: flash);
    final head = _sy(foot - size.h);
    if (!e.dead && e.state != 'intro') {
      for (var i = 0; i < 3; i++) {
        _cell(lib.cells['icons']![i < e.hp ? 'heart' : 'heart_empty'], x + (i - 1) * t * 0.42, head - t * 0.55, t * 0.36);
      }
    }
    if (e.kind == 'raja' && !e.dead && (e.state == 'idle' || e.state == 'attack')) {
      _badge(x, head - t * 1.1, 'Injak mahkota dengan Raut', const Color(0xFFE9A92F), small: true);
    }
  }

  // ------------------------------------------------------------ characters

  ({Anim anim, double t, bool loop}) _charAnim(Char c) {
    final group = lib.anims[c.key]!;
    final shot = c.oneShot;
    if (shot != null) {
      final a = group[shot.anim];
      if (a != null && shot.t < a.frames.length / a.fps) return (anim: a, t: shot.t, loop: false);
      if (a != null && shot.lock) return (anim: a, t: 99, loop: false);
    }
    final a = group[c.baseAnim ?? 'idle'];
    return (anim: a ?? group['idle']!, t: c.animT, loop: a?.loop ?? true);
  }

  void _drawChar(GameState s, Char c) {
    final t = _t;
    final group = lib.anims[c.key]!;
    final def = charDefs[c.key]!;
    final view = _charAnim(c);
    var anim = view.anim;
    final sizeScale = c.key == 'hapus' ? hapusScale[c.size] : 1.0;
    var scale = t * def.art * sizeScale / lib.refH(c.key);
    var footX = _sx(c.center);
    var footY = _sy(c.y + c.h) + t * 0.03;
    final blink = s.invT > 0 && c.mode != 'rest' && (s.time * 14).floor().isEven ? 0.35 : 1.0;
    final b = c.pose == 'bridge' ? c.bridge : null;
    if (b != null) {
      final fr = anim.frames.last;
      final bridgeScale = b.w * t / fr.w;
      final k = c.oneShot?.anim == 'bridge' ? math.min(1.0, c.oneShot!.t / 0.7) : 1.0;
      scale += (bridgeScale - scale) * k;
      footX += (_sx(b.x + b.w / 2) - footX) * k;
      footY = _sy(b.y) + fr.h * scale * 0.5;
      anim = group[c.bridgeLoad > 0 ? 'bridge_step' : 'bridge']!;
    }
    // Soft contact shadow.
    if (c.pose == 'stand') {
      _c.drawOval(Rect.fromCenter(center: Offset(footX, _sy(c.y + c.h) + t * 0.02), width: c.w * t * 1.1, height: t * 0.18), Paint()..color = const Color.fromRGBO(40, 24, 20, 0.22));
    }
    final flip = (b?.face ?? c.face) < 0;
    _frame(anim, anim.frameAt(view.t, view.loop), footX, footY, scale, flip: flip, alpha: blink);
    // Sticker worn on the body.
    final sticker = s.save.equip[c.key];
    if (sticker != null && c.pose == 'stand') {
      _cell(lib.cells['stickers']![sticker], footX + (flip ? 1 : -1) * c.w * t * 0.22, _sy(c.y + c.h * 0.45), t * 0.3 * sizeScale);
    }
    if (c.mode == 'active' && s.cutscene == null) {
      final top = (b != null ? _sy(b.y) - t * 0.9 : _sy(c.y)) - t * 0.35 + math.sin(s.time * 5) * t * 0.05;
      final arrow = Path()
        ..moveTo(footX - t * 0.13, top - t * 0.14)
        ..lineTo(footX + t * 0.13, top - t * 0.14)
        ..lineTo(footX, top)
        ..close();
      _c.drawPath(arrow, Paint()..color = def.color);
      _c.drawPath(arrow, _stroke(_outline, 2));
    } else if (c.mode == 'rest' && c.pose == 'stand' && c.onGround) {
      _label(footX, _sy(c.y) - t * 0.25, 'z', faint: true);
    }
    final action = c.action;
    if (action != null && action.type == 'rub') _progressBar(footX, _sy(c.y) - t * 0.35, action.t / action.need, const Color(0xFFF2A0A8));
    if (action != null && action.type == 'grind' && action.target!.type == 'enemy') _progressBar(footX, _sy(c.y) - t * 0.35, action.t / action.need, const Color(0xFFE9A92F));
  }

  // ------------------------------------------------------------ fx and UI on canvas

  Paint _stroke(Color color, double width) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..color = color;

  void _drawFx(GameState s) {
    final fx = lib.anims['fx']!;
    for (final f in s.fx) {
      final a = fx[f.name]!;
      _frame(a, (f.t * a.frames.length).floor(), _sx(f.x), _sy(f.y), _t * f.size / 260);
    }
    final props = lib.cells['props']!;
    for (final b in s.shots) {
      _cell(props['paper_dot'], _sx(b.x), _sy(b.y) + _t * 0.18, _t * 0.38);
    }
    for (final wv in s.waves) {
      _cell(props['shaving_mound'], _sx(wv.x), _sy(wv.y) + _t * 0.04, _t * 0.55);
    }
  }

  /// Puzzle rooms are bounded by a notebook's red margin line.
  void _drawMargins(GameState s) {
    for (final r in s.world!.rooms) {
      for (final xx in [r.x0, r.x1 + 1]) {
        final px = _sx(xx.toDouble());
        if (px < -_t || px > _w + _t) continue;
        final top = _sy(math.max(0, r.sy - 9));
        final bottom = _sy(r.sy);
        final paint = _stroke(const Color(0xFFD8443C), math.max(2, _t * 0.06))
          ..strokeCap = StrokeCap.round
          ..shader = ui.Gradient.linear(Offset(0, top), Offset(0, bottom), const [Color.fromRGBO(216, 68, 60, 0), Color.fromRGBO(216, 68, 60, 0.75), Color.fromRGBO(216, 68, 60, 0.9)], const [0, 0.25, 1]);
        for (final off in [-_t * 0.07, _t * 0.07]) {
          final line = Path()..moveTo(px + off, top);
          for (var y = top; y <= bottom; y += _t * 0.5) {
            line.lineTo(px + off + math.sin(y * 0.11 + off) * _t * 0.012, y);
          }
          line.lineTo(px + off, bottom);
          _c.drawPath(line, paint);
        }
      }
    }
  }

  void _bubble(double x, double y, String text) {
    final fs = math.max(11.0, math.min(15.0, _t * 0.3));
    TextPainter measure(String t) => _text(t, 'Nunito', fs, _ink);
    final maxW = math.min(_w * 0.7, 240);
    final lines = <String>[];
    var cur = '';
    for (final word in text.split(' ')) {
      final test = cur.isEmpty ? word : '$cur $word';
      if (cur.isNotEmpty && measure(test).width > maxW) {
        lines.add(cur);
        cur = word;
      } else {
        cur = test;
      }
    }
    if (cur.isNotEmpty) lines.add(cur);
    final lh = fs * 1.25;
    final bw = lines.map((l) => measure(l).width).reduce(math.max) + fs * 1.2;
    final bh = lines.length * lh + fs * 0.7;
    final bx = math.max(6.0, math.min(_w - bw - 6, x - bw / 2));
    final by = math.max(6.0, y - bh - 10);
    final box = RRect.fromRectAndRadius(Rect.fromLTWH(bx, by, bw, bh), const Radius.circular(10));
    final fill = Paint()..color = const Color(0xFFFFF6E0);
    _c.drawRRect(box, fill);
    _c.drawRRect(box, _stroke(_outline, 2));
    _c.drawPath(
      Path()
        ..moveTo(math.max(bx + 10, math.min(bx + bw - 10, x - 6)), by + bh - 1)
        ..lineTo(math.max(bx + 14, math.min(bx + bw - 4, x + 2)), by + bh + 8)
        ..lineTo(math.max(bx + 18, math.min(bx + bw - 2, x + 8)), by + bh - 1),
      fill,
    );
    for (final (i, l) in lines.indexed) {
      final tp = measure(l);
      tp.paint(_c, Offset(bx + fs * 0.6, by + fs * 0.35 + i * lh + (lh - tp.height) / 2));
    }
  }

  void _centered(TextPainter tp, double x, double y) => tp.paint(_c, Offset(x - tp.width / 2, y - tp.height / 2));

  void _badge(double x, double y, String text, Color color, {bool small = false}) {
    final fs = math.max(10.0, math.min(small ? 12.0 : 14.0, _t * (small ? 0.24 : 0.3)));
    final tp = _text(text, 'Baloo2', fs, const Color(0xFFFFFAF0));
    final h = fs * 1.4;
    final box = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, y), width: tp.width + fs * 0.9, height: h), Radius.circular(h / 2));
    _c.drawRRect(box, Paint()..color = color);
    _c.drawRRect(box, _stroke(_ink, 1.5));
    _centered(tp, x, y + 1);
  }

  void _label(double x, double y, String text, {bool faint = false}) {
    final a = faint ? 0.75 : 1.0;
    final fs = math.max(10.0, math.min(14.0, _t * 0.28));
    final tp = _text(text, 'Baloo2', fs, _ink.withValues(alpha: a));
    final box = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, y), width: tp.width + fs, height: fs * 1.5), Radius.circular(fs * 0.5));
    _c.drawRRect(box, Paint()..color = Color.fromRGBO(255, 246, 224, 0.92 * a));
    _c.drawRRect(box, _stroke(Color.fromRGBO(58, 36, 24, 0.8 * a), 1.5));
    _centered(tp, x, y + 1);
  }

  void _progressBar(double x, double y, double p, Color color) {
    final w = _t * 0.9;
    final h = math.max(5.0, _t * 0.12);
    RRect bar(double l, double t, double bw, double bh) => RRect.fromRectAndRadius(Rect.fromLTWH(l, t, bw, bh), Radius.circular(bh / 2));
    _c.drawRRect(bar(x - w / 2 - 2, y - 2, w + 4, h + 4), Paint()..color = const Color.fromRGBO(58, 36, 24, 0.85));
    _c.drawRRect(bar(x - w / 2, y, math.max(h, w * math.min(1, p)), h), Paint()..color = color);
  }

  void _drawHitboxes(GameState s) {
    void box(double x, double y, double w, double h, Color color) => _c.drawRect(Rect.fromLTWH(_sx(x), _sy(y), w * _t, h * _t), _stroke(color, 1));
    for (final r in s.solids) {
      box(r.x, r.y, r.w, r.h, const Color.fromRGBO(255, 0, 80, 0.8));
    }
    for (final c in s.chars.values) {
      box(c.x, c.y, c.w, c.h, const Color.fromRGBO(0, 200, 255, 0.9));
    }
  }

  /// Kota Lampu with the lamps out, and the flash of every change.
  void _drawDarkness(GameState s) {
    final w = s.world!;
    if (w.id != 'kota') return;
    final fade = math.min(1.0, s.lampT * 5);
    final dark = w.lit ? 1 - fade : fade;
    if (dark > 0) _c.drawRect(Rect.fromLTWH(0, 0, _w, _h), Paint()..color = Color.fromRGBO(20, 16, 58, 0.42 * dark));
    if (w.lit && s.lampT < 0.35) _c.drawRect(Rect.fromLTWH(0, 0, _w, _h), Paint()..color = Color.fromRGBO(255, 226, 130, 0.3 * (1 - s.lampT / 0.35)));
  }

  // ------------------------------------------------------------ frame

  void draw(Canvas canvas, Size size, double dpr, GameState s) {
    if (s.world == null || size.isEmpty) return;
    if (s.world!.fresh && lib.pack != s.world!.id) {
      canvas.drawRect(Offset.zero & size, Paint()..color = _ink);
      return;
    }
    _c = canvas;
    _w = size.width;
    _h = size.height;
    _dpr = dpr;
    _alpha = 1;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    _setupView(s);
    _drawBackground(s);
    _drawMargins(s);
    _drawEntities(s, 0);
    _drawWood(s);
    _drawTiles(s);
    _drawDarkness(s);
    _drawEntities(s, 1);
    for (final k in s.party) {
      if (k != s.active) _drawChar(s, s.chars[k]!);
    }
    _drawChar(s, s.chars[s.active]!);
    _drawFx(s);
    _drawDepth(s);
    if (s.showHitboxes) _drawHitboxes(s);
    for (final k in s.party) {
      final c = s.chars[k]!;
      if (c.bubbleT > 0 && c.bubble != null) {
        _bubble(_sx(c.center), _sy(c.pose == 'bridge' && c.bridge != null ? c.bridge!.y - 1 : c.y) - _t * 0.2, c.bubble!);
      }
    }
    if (s.cutscene != null) canvas.drawRect(Offset.zero & size, Paint()..color = const Color.fromRGBO(30, 18, 40, 0.18));
    canvas.restore();
  }
}
