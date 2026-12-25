// The pictures of the towers and the painter that draws a climb.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/config.dart' show charDefs, order;
import '../game/library.dart';
import '../game/tower.dart';
import 'common.dart';

const towerColors = [Color(0xFFF4C27E), Color(0xFF8C7AE6), Color(0xFF6C8AE0), Color(0xFFD08E58), Color(0xFFF2A0A8)];
const _sky = [Color(0xFFDBAB69), Color(0xFF352B60), Color(0xFF263753), Color(0xFF754738), Color(0xFFF5E9D4)];
const _enemies = [
  ['debu', 'capung'],
  ['ubur', 'hiu'],
  ['ngengat', 'colokan'],
  ['stapler', 'kelereng'],
  ['kembar', 'hampa'],
];
const _bosses = ['kipas', 'gurita', 'lampu', 'laci', 'kusut'];

Color heroColor(int hero) => charDefs[order[hero]]!.color;

/// Decoded tower pictures. Loading a new set keeps the old one on screen until
/// the new one is ready.
class TowerArt {
  final _images = <String, ui.Image>{};
  final _cells = <String, List<List<Cell>>>{};
  final _widths = <String, int>{};
  Set<String>? _bundled;
  int _token = 0;
  bool _closed = false;

  ui.Image? operator [](String key) => _images[key];

  /// The [index]th picture of a sheet, counted row by row.
  Cell? cell(String key, int index) {
    for (final row in _cells[key] ?? const <List<Cell>>[]) {
      if (index < row.length) return row[index];
      index -= row.length;
    }
    return null;
  }

  Cell? frame(String key, int row, int frame) {
    final rows = _cells[key];
    if (rows == null || row >= rows.length || rows[row].isEmpty) return null;
    return rows[row][frame % rows[row].length];
  }

  int frames(String key, int row) => _cells[key]?.elementAtOrNull(row)?.length ?? 0;

  /// The tallest frame of a sheet, so frames keep their size among each other.
  final _heights = <String, double>{};
  double height(String key) => _heights[key] ??= _cells[key]!.expand((r) => r).fold(1, (h, c) => math.max(h, c.h));

  static const _menu = {'title_menara': 720, 'icons_b': 768, 'props_b': 768, 'props_c': 768};

  static Map<String, int> menuSet() => {..._menu, for (final s in towerSlugs) 'bg_menara_$s': 360};

  static Map<String, int> bookSet(int unlocked) => {
    ..._menu,
    for (var i = 0; i < unlocked; i++) (i == 4 ? 'tamat_art' : 'halaman_${towerSlugs[i]}'): 720,
    for (final k in ['warga_c', 'warga_d', 'warga_e', 'stickers_c', 'stickers_d']) k: 768,
  };

  static Map<String, int> climbSet(Iterable<int> themes, {required bool boss, Iterable<String?> stickers = const []}) => {
    for (final k in ['raut', 'hapus', 'pustaka']) ...{'${k}_anim_menara_1': 768, '${k}_anim_menara_2': 768},
    for (final k in ['kusut_ombak', 'kusut_wajah', 'fx_c', 'fx_d', 'props_b', 'icons_b']) k: 768,
    'props_c': 768, // also holds a settings icon
    if (themes.any((t) => t > 2)) 'props_d': 768,
    for (final s in stickers)
      if (int.tryParse('${s?.replaceFirst('menara_', '')}') case final n?) n < 12 ? 'stickers_c' : 'stickers_d': 768,
    for (final t in themes) ...{
      'bg_menara_${towerSlugs[t]}': 768,
      'mid_menara_${towerSlugs[t]}': 768,
      'pijakan_${towerSlugs[t]}': 1024,
      // The plain ledges of the lamp city are the wooden ones.
      if (t == 2) 'pijakan_laci': 1024,
      for (final e in _enemies[t]) 'enemy_$e': 768,
      if (boss) ...{'boss_${_bosses[t]}_1': 1024, 'boss_${_bosses[t]}_2': 1024, t == 4 ? 'tamat_art' : 'halaman_${towerSlugs[t]}': 720},
    },
  };

  /// Returns false when a newer request replaced this one.
  Future<bool> load(Map<String, int> want) async {
    final token = ++_token;
    _bundled ??= (await AssetManifest.loadFromAssetBundle(rootBundle)).listAssets().toSet();
    await Future.wait([
      for (final MapEntry(:key, value: width) in want.entries)
        if ((_widths[key] ?? 0) < width) _one(key, width, token),
    ]);
    if (_closed || token != _token) return false;
    final old = <ui.Image>[];
    for (final key in _images.keys.where((k) => !want.containsKey(k)).toList()) {
      old.add(_images.remove(key)!);
      _forget(key);
    }
    _disposeLater(old);
    return true;
  }

  void _forget(String key) {
    _cells.remove(key);
    _widths.remove(key);
    _heights.remove(key);
  }

  // The frame on screen may still use them.
  void _disposeLater(List<ui.Image> images) => WidgetsBinding.instance.addPostFrameCallback((_) {
    for (final image in images) {
      image.dispose();
    }
  });

  Future<void> _one(String key, int width, int token) async {
    final path = 'assets/tower/$key.webp';
    if (!_bundled!.contains(path)) return;
    try {
      final bytes = await rootBundle.load(path);
      final codec = await ui.instantiateImageCodec(bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes), targetWidth: width);
      var image = (await codec.getNextFrame()).image;
      codec.dispose();
      if (width > 400 && (key.startsWith('bg_') || key.startsWith('mid_'))) {
        final tile = await _tileable(image);
        image.dispose();
        image = tile;
      }
      List<List<Cell>>? cells;
      final json = 'assets/tower/$key.json';
      if (_bundled!.contains(json)) {
        final raw = jsonDecode(await rootBundle.loadString(json)) as Map;
        final sheet = Sheet(image, image.width / 1536);
        final groups = raw['animations'] == null ? [raw['frames'] as List] : [for (final a in raw['animations'] as List) (a as Map)['frames'] as List];
        double n(Object? v) => (v as num).toDouble();
        cells = [
          for (final group in groups)
            [
              for (final f in group)
                if ((f as Map)['content'] case final Map c) Cell(sheet, n(c['x']), n(c['y']), n(c['w']), n(c['h'])),
            ],
        ];
      }
      if (_closed || token != _token) {
        image.dispose();
        return;
      }
      if (_images[key] case final old?) _disposeLater([old]);
      _heights.remove(key);
      _images[key] = image;
      _widths[key] = width;
      if (cells != null) _cells[key] = cells;
    } catch (e) {
      debugPrint('Aset menara $key: $e');
    }
  }

  /// Fades the end of a tall picture into its start, so it repeats without a
  /// visible seam.
  static Future<ui.Image> _tileable(ui.Image image) async {
    final w = image.width.toDouble(), h = image.height.toDouble();
    final o = (h * 0.12).floorToDouble();
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    void part(double dy, List<Color> mask, BlendMode mode) {
      final all = Rect.fromLTWH(0, 0, w, h - o);
      c.saveLayer(all, Paint()..blendMode = mode);
      c.drawImage(image, Offset(0, dy), Paint());
      c.drawRect(
        all,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = ui.Gradient.linear(Offset.zero, Offset(0, o), mask),
      );
      c.restore();
    }

    const clear = Color(0x00000000), full = Color(0xFF000000);
    part(0, const [clear, full], BlendMode.srcOver);
    part(o - h, const [full, clear], BlendMode.plus);
    final picture = rec.endRecording();
    final out = await picture.toImage(image.width, (h - o).toInt());
    picture.dispose();
    return out;
  }

  void dispose() {
    _closed = true;
    for (final image in _images.values) {
      image.dispose();
    }
    _images.clear();
    _cells.clear();
  }
}

/// A short animation left behind in the world.
class TowerFx {
  TowerFx(this.key, this.row, this.x, this.y, this.at, {this.size = 1.4, this.text});
  final String key;
  final int row;
  final double x, y, at, size;
  final String? text;
}

/// What the camera and the little touches need beyond the rules.
class TowerView {
  double y = 0; // the height the camera looks at
  double shake = 0;
  double landedAt = -10;
  final fx = <TowerFx>[];
  final labels = <String, TextPainter>{};
}

class TowerPainter extends CustomPainter {
  TowerPainter(this.run, this.art, this.view, Listenable ticks, {required this.dim, required this.equip}) : super(repaint: ticks);
  final TowerRun run;
  final TowerArt art;
  final TowerView view;
  final bool dim;
  final Map<String, String?> equip;

  static final _paint = Paint()..filterQuality = FilterQuality.medium;
  static final _backdrop = Paint()
    ..filterQuality = FilterQuality.low
    ..isAntiAlias = false;
  static final _ink = Paint()..color = Palette.ink;

  late Canvas _c;
  late double _s, _left, _top;
  Offset _at(double x, double y) => Offset(_left + x * _s, (_top - y) * _s);

  /// Draws a picture inside [box], keeping its proportions. With [foot] it
  /// stands on the bottom edge and [ref] is the height that fills the box.
  void _cell(Cell? cell, Rect box, {bool foot = false, double? ref, bool flip = false, double alpha = 1}) {
    if (cell == null || alpha <= 0) return;
    final k = ref != null ? box.height / ref : math.min(box.width / cell.w, box.height / cell.h);
    final w = cell.w * k, h = cell.h * k;
    final to = foot ? Rect.fromLTWH(box.center.dx - w / 2, box.bottom - h, w, h) : Rect.fromCenter(center: box.center, width: w, height: h);
    if (alpha < 1) _paint.color = Color.fromRGBO(0, 0, 0, alpha);
    if (flip) {
      _c.save();
      _c.translate(to.center.dx * 2, 0);
      _c.scale(-1, 1);
    }
    _c.drawImageRect(cell.sheet.img, cell.src, to, _paint);
    if (flip) _c.restore();
    if (alpha < 1) _paint.color = const Color(0xFF000000);
  }

  Rect _box(Offset center, double size) => Rect.fromCenter(center: center, width: size * _s, height: size * _s);

  /// Repeats a tall picture down the screen. [from]..[to] is the used part of
  /// its width.
  void _column(ui.Image image, Rect area, double shift, double tall, {double from = 0, double to = 1}) {
    final w = image.width.toDouble(), h = image.height.toDouble();
    for (var y = shift % tall - tall; y < area.bottom; y += tall) {
      if (y + tall <= area.top) continue;
      // Only the visible rows are handed over.
      final a = math.max(y, area.top), b = math.min(y + tall, area.bottom);
      _c.drawImageRect(
        image,
        Rect.fromLTRB(w * from, (a - y) / tall * h, w * to, (b - y) / tall * h),
        Rect.fromLTRB(area.left + area.width * from, a, area.left + area.width * to, b),
        _backdrop,
      );
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    _c = canvas;
    _s = math.min(size.width / 8, size.height / 9);
    final width = 8 * _s;
    _left = (size.width - width) / 2;
    final rows = size.height / _s;
    // The start stays above the buttons, which sit beside the tower on wide
    // screens.
    final margin = _left > 130 ? 0.7 : 150 / _s;
    _top = math.max(rows - margin, view.y + rows * 0.58);
    if (view.shake > 0) {
      _top += math.sin(run.time * 71) * view.shake * 0.12;
      _left += math.sin(run.time * 57) * view.shake * 0.12 * _s;
    }
    final theme = run.theme;
    final slug = towerSlugs[theme];
    final full = Offset.zero & size;
    final climbed = (_top - rows) * _s;

    // Far, then the piles on both sides.
    if (art['bg_menara_$slug'] case final bg?) {
      _column(bg, full, climbed * 0.16, math.max(size.width, width) * bg.height / bg.width);
    } else {
      canvas.drawRect(full, _backdrop..color = _sky[theme]);
      _backdrop.color = const Color(0xFF000000);
    }
    if (art['mid_menara_$slug'] case final mid?) {
      final area = Rect.fromLTWH(_left, 0, width, size.height);
      final tall = width * mid.height / mid.width;
      _column(mid, area, climbed * 0.38, tall, to: 0.27);
      _column(mid, area, climbed * 0.38, tall, from: 0.68);
    }
    _props(theme, size, width, climbed);
    if (theme == 2 && !run.lit) canvas.drawRect(full, Paint()..color = Color.fromRGBO(32, 28, 84, dim ? 0.28 : 0.5));

    canvas.save();
    if (_left > 1) canvas.clipRect(Rect.fromLTWH(_left, 0, width, size.height), doAntiAlias: false);
    if (theme == 0 && run.wind > 1.85) _wind(size);
    _ground(size, width);
    for (final ledge in run.ledges) {
      if (!ledge.spent && ledge.y > 0) _ledge(ledge, size);
    }
    for (final toy in run.toys) {
      _toy(toy, size);
    }
    for (final step in run.steps) {
      _step(step);
    }
    for (final enemy in run.enemies) {
      _enemy(enemy, size);
    }
    if (!run.endless && run.height > run.length - 9) _boss();
    _flood(size, width);
    _player();
    _effects();
    canvas.restore();
    if (_left > 1) {
      _ink.strokeWidth = 3;
      canvas.drawLine(Offset(_left, 0), Offset(_left, size.height), _ink);
      canvas.drawLine(Offset(_left + width, 0), Offset(_left + width, size.height), _ink);
    }
  }

  void _props(int theme, Size size, double width, double climbed) {
    final step = size.height + _s * 2;
    final turn = climbed * 0.62;
    for (var side = 0; side < 2; side++) {
      final at = turn + side * size.height * 0.45;
      final n = at ~/ step + side;
      final index = switch (theme) {
        0 => n % 3,
        1 => 3 + n % 3,
        2 => n.isEven ? (run.lit ? 6 : 7) : 8,
        3 => n % 6,
        _ => 6 + n % 5,
      };
      _cell(art.cell(theme < 3 ? 'props_c' : 'props_d', index), _box(Offset(_left + width * (side == 0 ? 0.06 : 0.94), at % step - _s), 1.5));
    }
  }

  void _wind(Size size) {
    final gust = run.wind > 2.25;
    final paint = Paint()
      ..strokeWidth = _s * (gust ? 0.06 : 0.035)
      ..strokeCap = StrokeCap.round
      ..color = Color.fromRGBO(255, 250, 235, gust ? 0.75 : 0.4);
    for (var i = 0; i < 11; i++) {
      final x = _left + ((run.time * (gust ? 7 : 2) * (1 + i % 3 * 0.3) + i * 1.91) % 9 - 1) * _s;
      final y = (i * 0.0937 + 0.04) % 1 * size.height;
      _c.drawLine(Offset(x, y), Offset(x + _s * (gust ? 1.3 : 0.5), y), paint);
    }
  }

  /// The desk the tower stands on.
  void _ground(Size size, double width) {
    final y = _at(0, 0).dy;
    if (y > size.height) return;
    _c.drawRect(Rect.fromLTRB(_left, y + _s * 0.2, _left + width, size.height), Paint()..color = const Color(0xFF9C6A48));
    final line = Paint()
      ..color = Palette.shade(0.22)
      ..strokeWidth = 2;
    for (var row = 0; y + (0.75 + row * 0.6) * _s < size.height; row++) {
      final ly = y + (0.75 + row * 0.6) * _s;
      _c.drawLine(Offset(_left, ly), Offset(_left + width, ly), line);
      for (var x = row.isEven ? 1.4 : 3.1; x < 8; x += 3.4) {
        _c.drawLine(Offset(_left + x * _s, ly - 0.6 * _s), Offset(_left + x * _s, ly), line);
      }
    }
    _plank('pijakan_${towerSlugs[run.themeAt(0) == 2 ? 3 : run.themeAt(0)]}', Offset(_left, y), 8);
  }

  /// Left end, as many middles as fit, right end; the top edge lies at [at].
  void _plank(String key, Offset at, double tiles) {
    final a = art.cell(key, 0), b = art.cell(key, 1), z = art.cell(key, 2);
    if (a == null || b == null || z == null) return;
    // The ends carry little lines above the edge; the middle has the true height.
    final k = 0.46 * _s / b.h;
    final ends = (a.w + z.w) * k;
    final n = math.max(0, ((tiles * _s - ends) / (b.w * k)).round());
    final stretch = tiles * _s / (ends + n * b.w * k);
    var x = at.dx;
    final bottom = at.dy + 0.44 * _s;
    for (var i = 0; i < n + 2; i++) {
      final cell = i == 0 ? a : (i == n + 1 ? z : b);
      final w = cell.w * k * stretch;
      _c.drawImageRect(cell.sheet.img, cell.src, Rect.fromLTWH(x - 0.5, bottom - cell.h * k, w + 1, cell.h * k), _paint);
      x += w;
    }
  }

  void _ledge(TowerLedge ledge, Size size) {
    final p = _at(ledge.x, ledge.y);
    if (p.dy < -_s || p.dy > size.height + _s) return;
    final w = ledge.width * _s;
    final mid = p.translate(w / 2, 0);
    if (ledge.kind == LedgeKind.ribbon) {
      _cell(art.cell('props_b', 0), _box(mid.translate(0, -0.25 * _s + math.sin(run.time * 4 + ledge.y) * 0.08 * _s), 0.72));
      return;
    }
    final key = 'pijakan_${towerSlugs[run.themeAt(ledge.y)]}';
    final plain = key == 'pijakan_kota' ? 'pijakan_laci' : key;
    final active = run.solid(ledge);
    if (!active) {
      _ghost(p, w, switch (ledge.kind) {
        LedgeKind.light => const Color(0xFFFFD34E),
        LedgeKind.dark => const Color(0xFFB69CF5),
        LedgeKind.color => heroColor(ledge.color),
        _ => Palette.cream,
      });
      if (ledge.kind == LedgeKind.color) _mark(mid.translate(0, 0.2 * _s), ledge.color, heroColor(ledge.color));
    } else {
      switch (ledge.kind) {
        case LedgeKind.checkpoint:
          _plank(plain, p, ledge.width);
          final reached = run.checkpoint >= ledge.y - 0.01;
          _cell(art.cell('props_b', reached ? 2 : 1), Rect.fromLTWH(p.dx + w * 0.5 - _s * 0.55, p.dy - _s * 1.02, _s * 1.1, _s * 1.08), foot: true);
        case LedgeKind.color:
          final box = RRect.fromRectAndRadius(Rect.fromLTWH(p.dx, p.dy, w, 0.4 * _s), Radius.circular(0.14 * _s));
          _c.drawRRect(box, _ink);
          _c.drawRRect(box.deflate(0.045 * _s), Paint()..color = heroColor(ledge.color));
          _mark(mid.translate(0, 0.2 * _s), ledge.color, Palette.ink);
        case LedgeKind.drawer:
          final shiver = run.beat > .88 ? math.sin(run.time * 50) * _s * .05 : 0.0;
          _cell(art.cell(key, run.beat < .2 ? 7 : 6), Rect.fromLTWH(p.dx + shiver, p.dy - 0.03 * _s, w, 0.9 * _s));
        case LedgeKind.fragile || LedgeKind.absorb || LedgeKind.light || LedgeKind.dark:
          // One picture carries the whole short ledge.
          final cell = art.cell(key, switch (ledge.kind) {
            LedgeKind.light => 1,
            LedgeKind.dark => 4,
            LedgeKind.absorb when ledge.wear > 1 => 4,
            _ => 3,
          });
          if (cell == null) break;
          final h = math.min(w * cell.h / cell.w, 0.62 * _s);
          _c.drawImageRect(cell.sheet.img, cell.src, Rect.fromLTWH(p.dx, p.dy - 0.03 * _s + ledge.wear * _s * .07, w, h), _paint);
        default:
          _plank(plain, p, ledge.width);
      }
    }
    if (ledge.gem) {
      final bob = math.sin(run.time * 3 + ledge.y * 2) * 0.05;
      _cell(art.cell('props_b', 9), _box(mid.translate(0, (-0.42 + bob) * _s), 0.5));
    }
  }

  void _ghost(Offset p, double w, Color color) {
    final box = RRect.fromRectAndRadius(Rect.fromLTWH(p.dx + 2, p.dy + 1, w - 4, 0.36 * _s), Radius.circular(0.12 * _s));
    _c.drawRRect(box, Paint()..color = color.withValues(alpha: 0.12));
    _c.drawRRect(
      box,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.5, 0.035 * _s)
        ..color = color.withValues(alpha: 0.7),
    );
  }

  /// Shapes tell the owners apart without relying on colour.
  void _mark(Offset c, int hero, Color color) {
    final r = 0.11 * _s;
    final paint = Paint()..color = color;
    switch (hero) {
      case 0:
        _c.drawPath(
          Path()
            ..moveTo(c.dx, c.dy - r)
            ..lineTo(c.dx + r * 1.1, c.dy + r * 0.8)
            ..lineTo(c.dx - r * 1.1, c.dy + r * 0.8)
            ..close(),
          paint,
        );
      case 1:
        _c.drawCircle(c, r, paint);
      default:
        _c.drawRect(Rect.fromCircle(center: c, radius: r * 0.9), paint);
    }
  }

  void _toy(TowerToy toy, Size size) {
    final p = _at(toy.x, toy.y);
    if (p.dy < -_s * 1.5 || p.dy > size.height + _s * 1.5) return;
    final age = run.time - toy.usedAt;
    if (toy.kind == TowerToyKind.chest) {
      final open = toy.usedAt >= 0;
      _cell(art.cell('props_b', open ? 5 : 4), Rect.fromLTWH(p.dx - 0.5 * _s, p.dy - 0.98 * _s, _s, _s), foot: true, alpha: open ? 0.85 : 1);
      return;
    }
    if (!toy.ready(run.time)) {
      _ghost(p.translate(-0.25 * _s, 0), 0.5 * _s, const Color(0xFFFFB0A8));
      return;
    }
    // It swells back in after its pause.
    final grow = toy.usedAt < 0 ? 1.0 : ((age - 3.5) * 4).clamp(0.0, 1.0);
    _cell(art.cell('props_b', 6), _box(p.translate(0, math.sin(run.time * 2.2 + toy.y) * 0.1 * _s), 1.05 * grow));
  }

  void _step(RelayStep step) {
    final center = _at(step.x, step.y);
    final row = step.age > (step.hero == 2 ? 1.1 : .55) ? 2 : (step.age > .23 ? 1 : 0);
    final cell = art.frame('${order[step.hero]}_anim_menara_2', row, (step.age * 12).floor());
    final w = (step.hero == 2 ? 3.0 : 1.15) * _s;
    if (cell == null) return;
    final h = math.min(w * cell.h / cell.w, _s * 1.1);
    _c.drawImageRect(cell.sheet.img, cell.src, Rect.fromLTWH(center.dx - w / 2, center.dy - h * 0.25, w, h), _paint);
  }

  void _enemy(TowerEnemy enemy, Size size) {
    final gone = enemy.defeatedAt == null ? null : run.time - enemy.defeatedAt!;
    if (gone != null && gone > .55) return;
    final p = _at(run.enemyX(enemy), run.enemyY(enemy));
    if (p.dy < -_s || p.dy > size.height + _s) return;
    final key = 'enemy_${_enemies[enemy.theme][enemy.variant]}';
    final row = gone != null ? 2 : (run.beat > 1.1 ? 1 : 0);
    _cell(art.frame(key, row, ((gone ?? run.time) * 10).floor()), Rect.fromLTWH(p.dx - 0.5 * _s, p.dy - 0.72 * _s, _s, 0.95 * _s), foot: true, alpha: gone != null ? 1 - gone : (enemy.theme == 2 && !run.lit ? 0.5 : 1));
  }

  void _boss() {
    final beaten = run.bossHits >= 3;
    final hurt = run.time - run.bossHitAt < .55;
    final center = _at(4, run.length - .68);
    final form = beaten || run.bossStunned || hurt ? 2 : 1;
    final key = 'boss_${_bosses[run.tower]}_$form';
    final row = beaten || form == 1 && run.beat >= .8 ? 1 : 0;
    // Breathing, and a flinch when hit.
    final swell = hurt ? 1.14 : 1 + math.sin(run.time * 3) * 0.03;
    _cell(art.frame(key, row, beaten ? 3 : (run.time * 8).floor()), Rect.fromCenter(center: center, width: 3.4 * _s * swell, height: 2.8 * _s * swell));
  }

  void _flood(Size size, double width) {
    if (!run.chasing) return;
    final y = _at(0, run.flood).dy;
    if (y - _s * 1.2 > size.height) return;
    _c.drawRect(Rect.fromLTRB(_left, y + _s * 0.45, _left + width, math.max(size.height, y + _s)), Paint()..color = const Color(0xFFD9B7A6));
    final row = run.danger ? 1 : 0;
    // Four waves side by side, each at its own moment.
    for (var i = 0; i < 4; i++) {
      final cell = art.frame('kusut_ombak', row, (run.time * 6).floor() + i);
      if (cell == null) return;
      final w = width / 4;
      _c.drawImageRect(cell.sheet.img, cell.src, Rect.fromLTWH(_left + i * w - 0.5, y - w * 0.8, w + 1, w * cell.h / cell.w), _paint);
    }
    _cell(art.frame('kusut_wajah', row, (run.time * 5).floor()), _box(Offset(_left + width / 2, y + _s * 0.4), 1.9));
  }

  void _player() {
    if (run.invincible > 0 && (run.time * 15).floor().isOdd) return;
    final hero = run.hero;
    final foot = _at(run.x, run.y);
    final key = '${order[hero]}_anim_menara_1';
    final special = hero == 0 && run.slammed || hero == 2 && !run.grounded && run.jumpHeld || hero == 1 && run.wallHold > 0;
    final row = special ? 1 : (run.time - run.turnAt < .24 ? 2 : 0);
    final cell = art.frame(key, row, (run.time * 12).floor());
    if (cell == null) return;
    // Long while flying, flat just after landing, big just after a relay.
    final landed = run.time - view.landedAt;
    var tall = run.grounded ? (landed < 0.16 ? 1 - 0.22 * math.sin(landed / 0.16 * math.pi) : 1.0) : 1 + (run.vy.abs() / 16).clamp(0.0, 1.0) * 0.12;
    final swap = run.time - run.relayAt;
    final big = swap < 0.22 ? 1 + 0.3 * math.sin(swap / 0.22 * math.pi) : 1.0;
    tall *= big;
    _c.save();
    _c.translate(foot.dx, foot.dy);
    _c.scale((run.direction < 0 ? -1 : 1) * big * big / tall, tall);
    if (run.grounded) _c.drawOval(Rect.fromCenter(center: Offset(0, 0.02 * _s), width: 0.7 * _s, height: 0.14 * _s), Paint()..color = Palette.shade(0.28));
    final box = Rect.fromLTWH(-0.55 * _s, -1.02 * _s, 1.1 * _s, 1.05 * _s);
    _cell(cell, box, foot: true, ref: art.height(key));
    final sticker = int.tryParse((equip[order[hero]] ?? '').replaceFirst('menara_', ''));
    if (sticker != null && sticker < 24) _cell(art.cell(sticker < 12 ? 'stickers_c' : 'stickers_d', sticker % 12), _box(Offset(0.13 * _s, -0.4 * _s), 0.28));
    _c.restore();
  }

  void _effects() {
    for (final fx in view.fx) {
      final age = run.time - fx.at;
      if (age < 0) continue;
      final p = _at(fx.x, fx.y);
      final text = fx.text;
      if (text != null) {
        final label = view.labels[text] ??= TextPainter(
          text: TextSpan(
            text: text,
            style: display(20, color: Palette.mustard).copyWith(
              shadows: const [Shadow(color: Palette.ink, offset: Offset(0, 2)), Shadow(color: Palette.ink, offset: Offset(1.5, 0)), Shadow(color: Palette.ink, offset: Offset(-1.5, 0)), Shadow(color: Palette.ink, offset: Offset(0, -1.5))],
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        label.paint(_c, p.translate(-label.width / 2, -_s * (0.9 + age * 1.6)));
      } else {
        final frame = (age * 16).floor();
        if (frame < art.frames(fx.key, fx.row)) _cell(art.frame(fx.key, fx.row, frame), _box(p, fx.size));
      }
    }
  }

  @override
  bool shouldRepaint(TowerPainter old) => old.run != run || old.dim != dim || old.equip != equip;
}
