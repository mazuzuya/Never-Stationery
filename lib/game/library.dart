// Loads every picture and its slicing JSON, and turns them into named
// animations and atlas cells. Sheets are decoded only as large as the screen
// can show: at full size they would need over 800 MB of memory.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show WidgetsBinding;

import 'config.dart';
import 'world.dart';

/// A decoded picture plus the factor between its JSON coordinates and pixels.
class Sheet {
  const Sheet(this.img, this.k);
  final ui.Image img;
  final double k;
}

class Cell {
  Cell(this.sheet, this.x, this.y, this.w, this.h) : src = ui.Rect.fromLTWH(x * sheet.k, y * sheet.k, w * sheet.k, h * sheet.k);
  final Sheet sheet;

  /// Crop in the sheet's original coordinates.
  final double x, y, w, h;
  final ui.Rect src;
}

class Frame extends Cell {
  Frame(super.sheet, super.x, super.y, super.w, super.h, this.ax, this.ay);

  /// The foot, in the sheet's original coordinates.
  final double ax, ay;
}

class Anim {
  Anim(this.frames, this.fps, this.loop);
  final List<Frame> frames;
  final double fps;
  final bool loop;

  int frameAt(double t, [bool? looped]) {
    final i = (t * fps).floor();
    return (looped ?? loop) ? i % frames.length : math.min(i, frames.length - 1);
  }
}

const Map<String, String> _animSheets = {
  'raut_anim_1': 'raut', 'raut_anim_2': 'raut', 'raut_anim_3': 'raut', 'raut_anim_4': 'raut', 'raut_anim_5': 'raut',
  'hapus_anim_1': 'hapus', 'hapus_anim_2': 'hapus', 'hapus_anim_3': 'hapus', 'hapus_anim_4': 'hapus',
  'pustaka_anim_1': 'pustaka', 'pustaka_anim_2': 'pustaka', 'pustaka_anim_3': 'pustaka', 'pustaka_anim_4': 'pustaka', 'pustaka_anim_5': 'pustaka',
  'enemy_cakar': 'cakar_ayam', 'enemy_krayon': 'krayon_nakal', 'enemy_lecek': 'kertas_lecek',
  'enemy_jepit': 'jepit', 'enemy_tetes': 'tetes', 'enemy_pelubang': 'pelubang',
  'boss_raja': 'raja', 'boss_cakar': 'cakar_raksasa', 'boss_kutu': 'kutu_buku',
  'kusut': 'kusut', 'warga_a': 'warga', 'warga_b': 'warga', 'fx_a': 'fx', 'fx_b': 'fx',
};
const Map<String, String> _atlases = {'props_atlas': 'props', 'icons_atlas': 'icons', 'stickers_a': 'stickers', 'stickers_b': 'stickers', 'book_ledge': 'ledge'};
const Map<String, String> _images = {
  'bg_kampung.webp': 'BG_KAMPUNG',
  'bg_hutan.webp': 'BG_HUTAN',
  'bg_lembah.webp': 'BG_LEMBAH',
  'bg_tebing.webp': 'BG_TEBING',
  'title_art.webp': 'TITLE_ART',
};

/// The art one second chapter world adds, on top of what is always loaded.
const Map<String, List<String>> _packEnemies = {
  'gurun': ['debu', 'capung'],
  'danau': ['ubur', 'hiu'],
  'kota': ['colokan'],
  'laci': ['stapler'],
  'akhir': [],
};
const Map<String, List<String>> _packSteps = {
  'gurun': ['gurun'],
  'danau': ['danau'],
  'kota': ['kota'],
  'laci': ['laci'],
  'akhir': ['akhir', 'danau'],
};
const Map<String, (String, String)> _towerResidents = {
  'warga_c': ('Kancing', 'Kelereng Biru'),
  'warga_d': ('Baterai', 'Prangko'),
  'warga_e': ('Lonceng', 'Benang'),
};

const Map<String, int> _towerStickers = {'stickers_c': 0, 'stickers_d': 12};

class Library {
  /// Physical pixels per tile, kept to size pictures that load later.
  double tilePx = 60;

  /// The world whose pack is loaded, and the pictures it owns.
  String? pack;
  final List<ui.Image> _packImages = [];
  Future<void>? _packJob;

  /// Loads the art of [area] and drops the previous world's. Returns at once
  /// when nothing changes.
  Future<void> usePack(String area) {
    if (!_packSteps.containsKey(area) || pack == area) return Future.value();
    return _packJob ??= _loadPack(area).whenComplete(() => _packJob = null);
  }

  Future<void> _loadPack(String area) async {
    final old = [..._packImages];
    _packImages.clear();
    Future<(Sheet, Map<String, dynamic>)> sheet(String name, double pxPerTile) async {
      final scale = (tilePx / pxPerTile).clamp(0.3, 1.0);
      final img = await _decode('$name.webp', scale, folder: 'tower');
      _packImages.add(img);
      return (Sheet(img, scale >= 1 ? 1 : scale), await _json(name, folder: 'tower'));
    }

    await Future.wait([
      () async {
        final img = await _decode('bg_menara_$area.webp', 1, folder: 'tower');
        _packImages.add(img);
        images['NEXT_BG'] = img;
      }(),
      for (final slug in _packSteps[area]!)
        () async {
          final (s, data) = await sheet('pijakan_$slug', 440);
          cells['steps_$slug'] = _numbered(s, data);
        }(),
      for (final name in ['props_b', 'props_c', 'props_d'])
        () async {
          final (s, data) = await sheet(name, 200);
          cells[name] = _numbered(s, data);
        }(),
      for (final kind in _packEnemies[area]!)
        () async {
          final (s, data) = await sheet('enemy_$kind', 160);
          anims[kind] = _animations(s, data);
          _refH.remove(kind);
        }(),
    ]);
    pack = area;
    // The canvas may still show the old pictures this frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final img in old) {
        img.dispose();
      }
    });
  }

  final Map<String, Map<String, Anim>> anims = {};
  final Map<String, Map<String, Cell>> cells = {};
  final Map<String, ui.Image> images = {};
  late final ui.Image wood;

  /// Wood atlas frames by neighbour mask, in decoded pixels.
  final Map<int, ui.Rect> woodFrames = {};

  final Map<String, double> _refH = {};

  /// Height of a group's reference frame: art sizes are relative to it.
  double refH(String group) => _refH[group] ??= () {
    final g = anims[group];
    final a = g?['idle'] ?? g?['move'] ?? g?.values.first;
    return a?.frames.first.h ?? 300;
  }();
}

/// How many decoded pixels per sheet pixel each group needs when one tile is
/// [tilePx] physical pixels.
double _neededScale(String group, double tilePx) {
  final double need;
  if (charDefs.containsKey(group)) {
    need = charDefs[group]!.art / 270;
  } else if (enemySizes.containsKey(group)) {
    need = enemySizes[group]!.art / 250;
  } else if (bossSizes.containsKey(group)) {
    need = bossSizes[group]!.art / 300;
  } else {
    need = switch (group) {
      'kusut' => 3.2 / 300,
      'warga' => 0.9 / 300,
      'fx' => 1.4 / 260,
      'props' => 2.2 / 300,
      _ => 1.4 / 300,
    };
  }
  // Boss and effect sheets are soft art: 0.8 of full size is enough.
  final cap = bossSizes.containsKey(group) || group == 'kusut' ? 0.8 : 1.0;
  return (need * tilePx).clamp(0.35, cap);
}

Future<ui.Image> _decode(String file, double scale, {String folder = 'images'}) async {
  final buffer = await rootBundle.loadBuffer('assets/$folder/$file');
  final codec = await ui.instantiateImageCodecWithSize(
    buffer,
    getTargetSize: (w, h) => scale >= 1 ? const ui.TargetImageSize() : ui.TargetImageSize(width: (w * scale).round(), height: (h * scale).round()),
  );
  final frame = await codec.getNextFrame();
  codec.dispose();
  return frame.image;
}

Future<Map<String, dynamic>> _json(String name, {String folder = 'json'}) async => jsonDecode(await rootBundle.loadString('assets/$folder/$name.json')) as Map<String, dynamic>;

/// Cells named by their place in the sheet: '0', '1', ...
Map<String, Cell> _numbered(Sheet s, Map<String, dynamic> data) => {
  for (final (i, f) in (data['frames'] as List).indexed) '$i': _cellOf(s, f['content'] as Map),
};

Cell _cellOf(Sheet s, Map c) => Cell(s, _n(c['x']), _n(c['y']), _n(c['w']), _n(c['h']));

Map<String, Anim> _animations(Sheet s, Map<String, dynamic> data) {
  final out = <String, Anim>{};
  for (final a in data['animations'] as List) {
    final frames = <Frame>[];
    for (final f in a['frames'] as List) {
      if (f['content'] == null && f['empty'] == true) continue;
      final c = (f['content'] ?? f['source']) as Map;
      final x = _n(c['x']), y = _n(c['y']), w = _n(c['w']), h = _n(c['h']);
      final anchor = f['anchor'] as Map?;
      frames.add(Frame(s, x, y, w, h, anchor == null ? x + w / 2 : _n(anchor['x']), anchor == null ? y + h : _n(anchor['y'])));
    }
    if (frames.isNotEmpty) out[a['name'] as String] = Anim(frames, _n(a['fps'] ?? 10), a['loop'] != false);
  }
  return out;
}

double _n(Object? v) => (v! as num).toDouble();

Future<Library> loadLibrary({required double tilePx, required void Function(double) onProgress}) async {
  final lib = Library()..tilePx = tilePx;
  final total = _animSheets.length + _atlases.length + _images.length + _towerResidents.length + _towerStickers.length + 1;
  var done = 0;
  void tick() => onProgress(++done / total);

  Future<(Sheet, Map<String, dynamic>)> sheet(String name, String group) async {
    // The bridge pose stretches over several tiles, so its sheet stays sharp.
    final scale = name == 'pustaka_anim_4' ? 1.0 : _neededScale(group, tilePx);
    final data = await _json(name);
    return (Sheet(await _decode('$name.webp', scale), scale >= 1 ? 1 : scale), data);
  }

  Future<void> anim(String name, String group) async {
    final (s, data) = await sheet(name, group);
    lib.anims.putIfAbsent(group, () => {}).addAll(_animations(s, data));
    tick();
  }

  Future<void> atlas(String name, String group) async {
    final (s, data) = await sheet(name, group);
    final g = lib.cells.putIfAbsent(group, () => {});
    for (final f in data['frames'] as List) {
      final c = (f['content'] ?? f['source']) as Map;
      g[f['name'] as String] = Cell(s, _n(c['x']), _n(c['y']), _n(c['w']), _n(c['h']));
    }
    tick();
  }

  // Residents and stickers earned in the towers also live in the main game.
  Future<void> residents(String name, (String, String) who) async {
    final scale = (0.9 / 200 * tilePx).clamp(0.3, 1.0);
    final sheet = Sheet(await _decode('$name.webp', scale, folder: 'tower'), scale);
    final a = _animations(sheet, await _json(name, folder: 'tower'));
    final g = lib.anims.putIfAbsent('warga', () => {});
    for (final (letter, id) in [('A', who.$1), ('B', who.$2)]) {
      g['${id}_idle'] = a['${letter}_idle']!;
      g['${id}_happy'] = a['${letter}_happy']!;
    }
    tick();
  }

  Future<void> towerStickers(String name, int first) async {
    final scale = (0.6 / 300 * tilePx).clamp(0.35, 1.0);
    final sheet = Sheet(await _decode('$name.webp', scale, folder: 'tower'), scale);
    final g = lib.cells.putIfAbsent('stickers', () => {});
    _numbered(sheet, await _json(name, folder: 'tower')).forEach((i, cell) => g['menara_${first + int.parse(i)}'] = cell);
    tick();
  }

  Future<void> image(String file, String key) async {
    lib.images[key] = await _decode(file, 1);
    tick();
  }

  Future<void> wood() async {
    final data = await _json('wood_kit');
    lib.wood = await _decode('wood_atlas.png', 1);
    for (final e in (data['frames'] as Map).entries) {
      final f = e.value as Map;
      lib.woodFrames[int.parse(e.key as String)] = ui.Rect.fromLTWH(_n(f['x']), _n(f['y']), _n(f['w']), _n(f['h']));
    }
    tick();
  }

  // A few at a time: decoding everything at once spikes memory on phones.
  final jobs = <Future<void> Function()>[
    for (final e in _images.entries) () => image(e.key, e.value),
    wood,
    for (final e in _atlases.entries) () => atlas(e.key, e.value),
    for (final e in _animSheets.entries) () => anim(e.key, e.value),
    for (final e in _towerResidents.entries) () => residents(e.key, e.value),
    for (final e in _towerStickers.entries) () => towerStickers(e.key, e.value),
  ];
  var next = 0;
  Future<void> worker() async {
    while (next < jobs.length) {
      await jobs[next++]();
    }
  }

  await Future.wait([worker(), worker(), worker()]);
  return lib;
}
