// The second chapter's puzzle pieces: steps that break, sink, slide in rhythm,
// follow the lamps or belong to one friend; and the creatures living there.
part of 'sim.dart';

const Map<String, String> _tintNames = {'raut': 'Raut', 'hapus': 'Hapus', 'pustaka': 'Pustaka'};
const double _uburBounce = 4.2;

/// Is a rhythmic thing in its "on" part right now?
bool rhythmOn(GameState s, Ent e) => e.period <= 0 || (s.time + e.phase) % e.period < e.onFor;

/// Seconds until a rhythmic thing switches off, for the warning shake.
double rhythmLeft(GameState s, Ent e) => e.onFor - (s.time + e.phase) % e.period;

bool platSolid(World w, GameState s, Ent e) => switch (e.kind) {
  'light' => w.lit,
  'dark' => !w.lit,
  'drawer' => rhythmOn(s, e),
  'sink' => e.cool <= 0,
  _ => true,
};

/// Can this creature hurt right now? Sleeping and closed ones cannot.
bool _bites(World w, GameState s, Ent e) => switch (e.kind) {
  'colokan' || 'ngengat' => w.lit,
  'stapler' || 'hiu' => rhythmOn(s, e),
  _ => true,
};

String? _owner(Ent e) => e.tint < 0 ? null : order[e.tint];

void _gadgetSolids(GameState s, Ent e, List<Solid> out) {
  if (e.type == 'plat' && platSolid(s.world!, s, e)) {
    out.add(Solid(e.x, e.y, e.w, 0.2, 'plat', oneWay: true, ref: e, only: _owner(e)));
  } else if (e.type == 'enemy' && e.kind == 'ubur') {
    out.add(Solid(e.cx - 0.55, e.fy - e.h, 1.1, 0.2, 'ubur', oneWay: true, ref: e));
  }
}

/// Everyone's weight on [e], stacked friends included.
int _loadOn(GameState s, Ent e) {
  var load = 0;
  for (final k in s.party) {
    var base = s.chars[k]!;
    for (var i = 0; i < 3 && base.support?.kind == 'char'; i++) {
      base = base.support!.ref as Char;
    }
    if (base.onGround && identical(base.support?.ref, e)) load += s.chars[k]!.weight;
  }
  return load;
}

void _toggleLamps(GameState s, Services svc) {
  final w = s.world!;
  w.lit = !w.lit;
  s.lampT = 0;
  svc.sfx('click', rate: w.lit ? 1 : 0.8);
}

void _updateGadgets(GameState s, double dt, Services svc) {
  final w = s.world!;
  s.lampT += dt;
  if (!w.fresh) return;
  final a = s.chars[s.active]!;
  final ents = w.ents;
  for (var i = 0; i < ents.length; i++) {
    final e = ents[i];
    switch (e.type) {
      case 'plat':
        if (e.kind == 'fragile') {
          e.wear = _loadOn(s, e) >= e.need ? e.wear + dt / 0.3 : 0;
          if (e.wear >= 1) {
            e.gone = true;
            for (var x = 0.5; x < e.w; x++) {
              _addFx(s, 'shavings_burst', e.x + x, e.y + 0.4, 1.3);
            }
            svc.sfx('crunch');
            svc.haptic(const [25]);
            s.shake = 0.2;
          }
        } else if (e.kind == 'sink') {
          if (e.cool > 0) {
            e.cool -= dt;
            if (e.cool <= 0) e.wear = 0;
            continue;
          }
          final load = _loadOn(s, e);
          e.wear = load > 0 ? e.wear + dt * (load >= 3 ? 1 : 0.5) : math.max(0, e.wear - dt * 0.6);
          if (e.wear >= 1) {
            e.cool = 2;
            _addFx(s, 'ink_splash', e.x + e.w / 2, e.y + 0.3, 1.6);
            svc.sfx('splash', vol: 0.6);
          }
        }
      case 'lamp':
        final on = s.party.any((k) {
          final c = s.chars[k]!;
          return c.pose == 'stand' && c.onGround && (c.y + c.h - e.y).abs() < 0.15 && c.center > e.x - 0.05 && c.center < e.x + 1.05;
        });
        if (on && !e.pressed) _toggleLamps(s, svc);
        e.pressed = on;
      case 'key':
        e.bob += dt * 3;
        if (e.cool > 0) e.cool -= dt;
        if (a.pose != 'stand' || !overlaps(a, Box(e.x + 0.15, e.y - 0.9, 0.7, 0.9))) continue;
        if (a.key == _owner(e)) {
          e.gone = true;
          _addFx(s, 'collect_sparkle', e.x + 0.5, e.y - 0.3, 1.6);
          _playOnce(a, 'happy');
          svc.sfx('jingle');
          final left = ents.where((o) => o.type == 'key' && !o.gone && o.link == e.link).length;
          svc.toast(left == 0 ? 'Pintunya berwarna!' : 'Krayon ditemukan, $left lagi');
        } else if (e.cool <= 0) {
          e.cool = 3;
          _say(a, 'Krayon ini milik ${_tintNames[_owner(e)]}.');
        }
      case 'chest':
        e.animT += dt;
        if ((a.center - (e.x + 0.5)).abs() > 0.9 || (a.y + a.h - e.y).abs() > 1) continue;
        if (!_trioNear(s, e.x + 0.5, e.y)) {
          if (e.cool <= 0) svc.toast('Peti ini hanya terbuka untuk trio lengkap');
          e.cool = 1;
          continue;
        }
        e.gone = true;
        _areaSave(s).removed.add(e.id);
        s.save.gems += 10;
        for (var n = 0; n < 5; n++) {
          _addFx(s, 'collect_sparkle', e.x + 0.5 + (n - 2) * 0.5, e.y - 0.4 - (n % 2) * 0.6, 1.3);
        }
        _celebrate(s, 'Peti terbuka!', '+10 berlian stiker', 'gem');
        svc.sfx('jingle');
        svc.persist();
      default:
    }
  }
  w.ents = w.ents.where((e) => !(e.gone && (e.type == 'plat' || e.type == 'key' || e.type == 'chest'))).toList();
}

bool _trioNear(GameState s, double x, double y) => s.party.every((k) {
  final c = s.chars[k]!;
  return (c.center - x).abs() < 4.5 && (c.y + c.h - y).abs() < 2.5;
});

void _celebrate(GameState s, String title, String sub, String icon) {
  s.banner = (title: title, sub: sub, icon: icon);
  s.bannerSeq++;
}

/// The end of a puzzle room: it only counts once all three made it.
bool _roomCheckpoint(GameState s, Ent e, Services svc) {
  if (!_trioNear(s, e.x + 0.5, e.y)) {
    if (e.cool <= 0) svc.toast('Panggil teman dulu, trio harus lengkap');
    e.cool = 1;
    return false;
  }
  final n = int.parse(e.kind);
  final id = s.world!.id;
  final had = s.save.quest[id] ?? 0;
  if (n > had) {
    s.save.quest[id] = n;
    final name = s.world!.rooms[n - 1].name;
    if (n < roomsPerArea) {
      _celebrate(s, name, 'Teka-teki $n dari $roomsPerArea selesai', 'page');
    } else {
      s.save.gems += 5;
      final next = nextAreas.indexOf(id) + 1;
      _celebrate(s, '${areaNames[id]} selesai!', next < nextAreas.length ? 'Pintu ${areaNames[nextAreas[next]]} terbuka · +5 berlian' : 'Semua teka-teki selesai · +5 berlian', 'crown');
    }
    for (final k in s.party) {
      _playOnce(s.chars[k]!, 'happy');
    }
    svc.sfx('jingle');
    svc.haptic(const [20, 30, 20]);
  }
  return true;
}

/// Flying, floating and rooted creatures move on their own paths.
void _updateCreature(GameState s, Ent e, double dt) {
  switch (e.kind) {
    case 'capung':
    case 'ngengat':
      if (e.kind == 'ngengat' && !s.world!.lit) return;
      e.cx += e.dir * 1.4 * dt;
      if (e.cx < (e.x0 ?? e.x - 2) + 0.4 || e.cx > (e.x1 ?? e.x + 2) + 0.6) {
        e.dir *= -1;
        e.cx = e.cx.clamp((e.x0 ?? e.x - 2) + 0.4, (e.x1 ?? e.x + 2) + 0.6);
      }
      e.fy = e.y + math.sin(e.animT * 3) * 0.25;
    case 'ubur':
      e.fy = e.y - 0.25 + math.sin(s.time * 1.8 + e.x) * e.range;
    case 'hiu':
      final t = (s.time + e.phase) % e.period;
      e.fy = t < e.onFor ? e.y - math.sin(t / e.onFor * math.pi) * 2.6 : e.y + 0.6;
    case 'stapler':
    case 'colokan':
      e.state = _bites(s.world!, s, e) ? 'attack' : 'move';
  }
}

bool nextAreaOpen(SaveData save, String id) {
  final i = nextAreas.indexOf(id);
  if (i < 0) return true;
  return i == 0 || (save.quest[nextAreas[i - 1]] ?? 0) >= roomsPerArea;
}

/// Where the trio stands on arrival: at the last room solved, so nobody has to
/// redo a puzzle to go on.
({double x, double y})? resumeSpot(SaveData save, String id) {
  final solved = save.quest[id] ?? 0;
  if (solved == 0 || solved >= roomsPerArea) return null;
  final cp = buildArea(id).ents.firstWhere((e) => e.type == 'checkpoint' && e.kind == '$solved');
  return (x: cp.x + 0.5, y: cp.y);
}
