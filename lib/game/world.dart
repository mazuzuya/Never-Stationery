// Entities, rooms and the run's mutable copy of an area, built from its
// definition plus what the save already changed.
import 'dart:math' as math;

import 'areas.dart';
import 'config.dart';
import 'save.dart';

/// Every random number in the rules comes from here so tests can seed it.
double Function() rng = math.Random().nextDouble;

class EnemySize {
  const EnemySize(this.w, this.h, this.art);
  final double w, h, art;
}

const Map<String, EnemySize> enemySizes = {
  'cakar_ayam': EnemySize(0.8, 0.7, 0.9),
  'krayon_nakal': EnemySize(0.55, 1.0, 1.2),
  'kertas_lecek': EnemySize(0.8, 0.8, 0.95),
  'jepit': EnemySize(0.9, 0.45, 0.75),
  'tetes': EnemySize(0.6, 0.6, 0.75),
  'pelubang': EnemySize(0.9, 0.8, 1.0),
  'debu': EnemySize(0.7, 0.7, 0.95),
  'capung': EnemySize(0.7, 0.5, 0.95),
  'ubur': EnemySize(0.9, 0.8, 1.15),
  'hiu': EnemySize(0.6, 0.7, 1.05),
  'ngengat': EnemySize(0.7, 0.6, 0.95),
  'colokan': EnemySize(1.7, 0.7, 0.95),
  'stapler': EnemySize(1.2, 0.8, 1.0),
  'kelereng': EnemySize(0.7, 0.7, 0.85),
};

const Map<String, EnemySize> bossSizes = {
  'raja': EnemySize(1.8, 2.6, 3.3),
  'cakar_raksasa': EnemySize(2.4, 2.6, 3.2),
  'kutu_buku': EnemySize(2.0, 1.4, 2.6),
};

/// Anything placed in an area. One flat class: each type uses its own fields.
class Ent {
  Ent(this.id, this.type, this.x, this.y);
  final String id;
  final String type;
  double x, y;

  // Definition.
  double w = 1;
  double h = 0;
  bool thick = false;
  bool pen = false;
  bool spawnedWall = false;
  bool drop = false;
  double need = 0;
  double gap = 0;
  double range = 0;
  String link = '';
  String kind = '';
  String who = '';
  String to = '';
  String label = '';
  String text = '';
  String fanDir = '';
  double? x0, x1;

  /// Things with a rhythm are on for [onFor] seconds of every [period].
  double period = 0, onFor = 0, phase = 0;

  /// Index into the trio for coloured things, -1 for everyone.
  int tint = -1;

  // Runtime.
  double wear = 0;
  bool active = true;
  double animT = 0;
  double progress = 0;
  double t = 0;
  bool pressed = false;
  int load = 0;
  double tilt = 0;
  bool jammed = false;
  double bob = 0;
  double happyT = 0;
  bool taken = false;
  bool gone = false;
  bool leaving = false;

  // Enemies and bosses.
  double cx = 0, fy = 0, cy = 0;
  int dir = -1;
  int face = -1;
  String state = '';
  String anim = 'idle';
  double st = 0;
  double deadT = 0;
  double hop = 0;
  double cool = 0;
  double stunT = 0;
  double drawT = 0;
  bool alive = false;
  bool dead = false;
  bool flat = false;
  bool harmless = false;
  bool fired = false;
  bool rewarded = false;
  int hp = 0;
  List<EatenLedge> eaten = [];
  ({double x, double y, bool ledge})? target;
}

class EatenLedge {
  EatenLedge(this.cells, this.y, this.t);
  final List<int> cells;
  final int y;
  double t;
}

class Room {
  const Room(this.x0, this.x1, this.sx, this.sy, this.name);
  final int x0, x1;
  final double sx, sy;
  final String name;
}

class World {
  World({required this.id, required this.w, required this.h, required this.tiles, required this.ents, required this.rooms, required this.bg, required this.back, required this.music, required this.bossDone});
  final String id;
  final int w, h;
  final List<int> tiles;
  List<Ent> ents;
  final List<Room> rooms;
  final String bg;
  final bool back;
  final int music;
  bool bossDone;
  int uid = 0;

  /// The lamps of Kota Lampu: yellow steps exist in light, purple in the dark.
  bool lit = true;

  /// Second chapter areas start fresh on every visit; only progress is kept.
  bool get fresh => nextAreas.contains(id);
}

Ent initEnt(Ent e) {
  switch (e.type) {
    case 'crayon':
      e.need = e.thick ? 2.5 : 1;
    case 'enemy':
      final s = enemySizes[e.kind]!;
      e
        ..cx = e.x + 0.5
        ..fy = e.y
        ..w = s.w
        ..h = s.h
        ..dir = -1
        ..state = 'move'
        ..animT = rng()
        ..alive = true
        ..cool = 1 + rng();
    case 'boss':
      final s = bossSizes[e.kind]!;
      e
        ..cx = e.x + 0.5
        ..fy = e.y
        ..cy = e.y
        ..w = s.w
        ..h = s.h
        ..hp = 3
        ..state = 'intro'
        ..cool = 2;
    case 'gem':
      e.bob = rng() * 6;
    case 'warga':
      e.animT = rng();
  }
  return e;
}

World makeWorld(String id, SaveData save) {
  final def = buildArea(id);
  final a = save.areas[id] ?? AreaSave();
  final removed = a.removed.toSet();
  for (final m in a.mounds) {
    def.tiles[m.$2 * def.w + m.$1] = tMound;
  }
  final ents = <Ent>[];
  for (final e in def.ents) {
    if (removed.contains(e.id)) continue;
    if (e.type == 'meet' && save.met[e.who] == true) continue;
    if (e.type == 'warga' && save.warga.contains(e.who)) continue;
    if (e.type == 'boss' && save.bosses.contains(id)) continue;
    if (e.type == 'kusut' && save.introDone) continue;
    ents.add(initEnt(e));
  }
  final keeper = towerKeeper(id, save);
  if (keeper != null) ents.add(keeper);
  if (id == 'kampung' && save.bosses.isNotEmpty) {
    ents.add(
      initEnt(
        Ent('kampung:lorong', 'gate', 51, 12)
          ..to = 'lorong'
          ..label = areaNames['lorong']!,
      ),
    );
  }
  return World(id: id, w: def.w, h: def.h, tiles: def.tiles, ents: ents, rooms: def.rooms, bg: def.bg, back: def.back, music: def.music, bossDone: save.bosses.contains(id));
}

Ent? towerKeeper(String id, SaveData save) {
  if (id != 'kampung' || save.tower['unlocked'] != 5) return null;
  return initEnt(Ent('kampung:tower-keeper', 'tower-keeper', 43.0, 12.0)
    ..label = 'Kusut');
}

const _clearedOnReset = {'crayon', 'wall', 'door', 'switch', 'lift', 'enemy', 'crumbs', 'ruler', 'plat', 'lamp', 'key'};
const _rebuiltOnReset = {'crayon', 'wall', 'door', 'switch', 'lift', 'enemy', 'ruler', 'plat', 'lamp', 'key'};

/// Restores one room to its starting layout (the reset button).
void resetRoom(World world, Room room, SaveData save) {
  world.lit = true;
  final def = buildArea(world.id);
  bool inRoom(double x) => x >= room.x0 && x <= room.x1;
  for (var y = 0; y < world.h; y++) {
    for (var x = room.x0; x <= room.x1; x++) {
      world.tiles[y * world.w + x] = def.tiles[y * def.w + x];
    }
  }
  final saved = (save.areas[world.id]?.removed ?? const <String>[]).toSet();
  world.ents = world.ents.where((e) => !(inRoom(e.x) && _clearedOnReset.contains(e.type))).toList();
  for (final e in def.ents) {
    if (!inRoom(e.x) || !_rebuiltOnReset.contains(e.type) || saved.contains(e.id)) continue;
    world.ents.add(initEnt(e));
  }
}
