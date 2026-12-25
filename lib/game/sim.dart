// The game rules: the trio, their skills and bodies-as-tools, enemies, bosses
// and the world objects they push on. Everything advances through `dt` only.
//
// Loops over `ents` use indexes on purpose: the rules may add entities (drops,
// crumbs) while a list is being walked, and those must be visited too.
import 'dart:math' as math;

import 'areas.dart';
import 'config.dart';
import 'physics.dart';
import 'save.dart';
import 'state.dart';
import 'world.dart';

part 'gadgets.dart';

int _sign(double v) => v > 0 ? 1 : (v < 0 ? -1 : 0);
int _signOr(double v, int fallback) => _sign(v) == 0 ? fallback : _sign(v);
double _jumpSpeed(double height) => math.sqrt(2 * gravity * height);

// ---------------------------------------------------------------- characters

int _capacity(GameState s) => s.save.abilities['tangki']! ? 3 : 1;

void _setHapusSize(Char c, int size) {
  final bottom = c.y + c.h;
  final mid = c.center;
  c.size = size;
  c.w = charDefs['hapus']!.w * hapusScale[size];
  c.h = charDefs['hapus']!.h * hapusScale[size];
  c.x = mid - c.w / 2;
  c.y = bottom - c.h;
}

void _playOnce(Char c, String anim, [bool lock = false]) => c.oneShot = OneShot(anim, lock);

void _say(Char c, String text, [double t = 2.6]) {
  c.bubble = text;
  c.bubbleT = t;
}

// ---------------------------------------------------------------- world setup

const List<({String who, String text})> introLines = [
  (who: 'kusut', text: 'GRRR... gambarku tidak pernah selesai!'),
  (who: 'kusut', text: 'Kalau aku tidak boleh jadi apa-apa, semua isi meja ikut kusut bersamaku!'),
  (who: 'raut', text: 'Hapus! Pustaka! ...Mereka terlempar jauh.'),
  (who: 'raut', text: 'Buku gambar Naya juga tercerai. Aku harus mencari mereka.'),
];

void enterArea(GameState s, Services svc, String areaId, ({double x, double y})? spawn) {
  final w = s.world = makeWorld(areaId, s.save);
  s.areaId = areaId;
  s.fx = [];
  s.shots = [];
  s.waves = [];
  s.prompt = null;
  s.hintsSeen = {};
  s.cutscene = null;
  double sx, sy;
  if (spawn != null) {
    sx = spawn.x;
    sy = spawn.y;
  } else {
    final st = _firstEnt(w, (e) => e.type == 'start');
    sx = st != null ? st.x + 0.5 : 3;
    sy = st != null ? st.y : w.h - 4.0;
  }
  s.chars = {};
  s.party = order.where((k) => s.save.met[k]!).toList();
  if (!s.party.contains(s.active)) s.active = s.party[0];
  var j = 0;
  for (final k in s.party) {
    final off = k == s.active ? 0.0 : -(++j) * 0.95;
    final c = Char(k, sx + off, sy);
    c.mode = k == s.active ? 'active' : s.followMode;
    s.chars[k] = c;
  }
  if (!s.save.introDone && areaId == 'kampung') s.cutscene = Cutscene();
  s.cam.x = sx;
  s.cam.y = sy - 2;
  s.cam.snap = true;
  s.save.area = areaId;
  s.arrivals++;
  svc.music(w.music);
}

Ent? _firstEnt(World w, bool Function(Ent) test) {
  for (final e in w.ents) {
    if (test(e)) return e;
  }
  return null;
}

// ---------------------------------------------------------------- frame solids

List<Solid> _buildSolids(GameState s) {
  final out = <Solid>[];
  for (final e in s.world!.ents) {
    switch (e.type) {
      case 'crayon':
      case 'wall':
        out.add(Solid(e.x + 0.12, e.y, 0.76, e.h, e.type, ref: e));
      case 'door':
        final top = e.y + e.h * e.t;
        final bottom = e.y + e.h - e.gap;
        if (bottom - top > 0.05) out.add(Solid(e.x + 0.1, top, 0.8, bottom - top, 'door', ref: e, only: _owner(e)));
      case 'lift':
        if (e.t > 0.85) out.add(Solid(e.x, e.y, e.w, 0.25, 'lift', oneWay: true, ref: e));
      case 'fan':
        out.add(Solid(e.x + 0.1, e.y - 0.9, 0.8, 0.9, 'fan', ref: e));
      case 'ruler':
        out.add(Solid(e.x - 2, e.y - 0.35, 5, 0.2, 'ruler', oneWay: true, ref: e));
      case 'enemy':
        if (e.kind == 'ubur') _gadgetSolids(s, e, out);
        if (e.kind == 'kertas_lecek' && e.flat) out.add(Solid(e.cx - 0.8, e.fy - 0.38, 1.6, 0.38, 'flat', ref: e));
      case 'plat':
        _gadgetSolids(s, e, out);
      case 'boss':
        if (!e.dead && e.kind != 'kutu_buku') out.add(Solid(e.cx - e.w / 2, e.fy - e.h, e.w, e.h, 'boss', ref: e));
    }
  }
  for (final k in s.party) {
    final c = s.chars[k]!;
    if (c.pose == 'bridge' && c.bridge != null) {
      final b = c.bridge!;
      out.add(Solid(b.x, b.y, b.w, b.h, 'bridge', oneWay: true, ref: c));
    } else if (c.pose == 'stairs' && c.stairs != null) {
      for (final r in c.stairs!) {
        out.add(Solid(r.x, r.y, r.w, r.h, 'stairs', ref: c));
      }
    } else {
      out.add(Solid(c.x + 0.04, c.y, c.w - 0.08, 0.18, 'char', oneWay: true, ref: c));
    }
  }
  return out;
}

// ---------------------------------------------------------------- update

void updateSim(GameState s, InputFrame inp, double dt, Services svc) {
  final w = s.world;
  if (w == null) return;
  s.time += dt;
  s.save.playTime += dt;
  if (s.toastT > 0) s.toastT -= dt;
  if (s.hintT > 0) s.hintT -= dt;

  if (s.cutscene != null) {
    _updateCutscene(s, inp, dt, svc);
    _updateFx(s, dt);
    _updateCamera(s, dt);
    return;
  }
  if (s.defeatT > 0) {
    s.defeatT -= dt;
    _animate(s.chars[s.active]!, dt);
    if (s.defeatT <= 0) _respawnAtCheckpoint(s, svc);
    _updateFx(s, dt);
    _updateCamera(s, dt);
    return;
  }

  final solids = s.solids = _buildSolids(s);

  // Party commands.
  if (inp.swap) _swapTo(s, svc, s.party[(s.party.indexOf(s.active) + 1) % s.party.length]);
  if (inp.select != null && s.party.contains(inp.select) && inp.select != s.active) _swapTo(s, svc, inp.select!);
  if (inp.follow) _toggleFollow(s, svc);
  if (inp.call) _callFriends(s, svc);
  if (inp.reset) _resetCurrentRoom(s, svc);

  // Characters: the active one first so riders follow its motion.
  final active = s.active;
  for (final k in [active, ...s.party.where((k) => k != active)]) {
    final c = s.chars[k]!;
    final before = c.x;
    if (c.mode == 'active') {
      _controlActive(s, c, inp, dt, svc);
    } else if (c.mode == 'follow') {
      _controlFollow(s, c, dt);
    } else if (c.onGround) {
      c.vx *= math.max(0, 1 - dt * 12);
    }
    _physicsChar(s, c, dt, svc);
    c.dx = c.x - before;
  }
  // Carry riders standing on a moving friend.
  for (var pass = 0; pass < 2; pass++) {
    for (final k in s.party) {
      final c = s.chars[k]!;
      final sup = c.support;
      if (sup != null && sup.kind == 'char' && !identical(sup.ref, c) && c.mode != 'active') {
        final base = sup.ref as Char;
        if (base.dx.abs() > 0 && blockedAt(w, Box(c.x + base.dx, c.y, c.w, c.h), solids, c) == null) c.x += base.dx;
      }
    }
  }
  for (final k in s.party) {
    _animate(s.chars[k]!, dt);
  }

  _updateSwitches(s, svc, dt);
  _updateGadgets(s, dt, svc);
  _updateWind(s, dt);
  _updateEnemies(s, dt, svc);
  _updateBosses(s, dt, svc);
  _updateShots(s, dt, svc);
  _updatePickups(s, dt, svc);
  _updateFx(s, dt);
  _updateCamera(s, dt);
  if (s.invT > 0) s.invT -= dt;
}

// ---------------------------------------------------------------- party

void _swapTo(GameState s, Services svc, String key) {
  if (key == s.active) return;
  final prev = s.chars[s.active]!;
  prev.mode = s.followMode;
  if (prev.pose == 'stand') prev.action = null;
  prev.gliding = false;
  // The interrupted grind or rub must not keep sounding.
  svc.stopLoop('grind');
  svc.stopLoop('rub');
  s.active = key;
  final c = s.chars[key]!;
  c.mode = 'active';
  if (c.pose == 'stand') c.action = null;
  _playOnce(c, 'swap_in');
  _addFx(s, 'swap_poof', c.center, c.y + c.h, 1.4);
  s.cam.swapT = 0.35;
  svc.sfx('swap', char: key);
  svc.haptic(const [12]);
  if (s.world!.ents.any((e) => e.type == 'bulb' && c.center > e.x0! && c.center < e.x1! + 1)) _toggleLamps(s, svc);
}

void _toggleFollow(GameState s, Services svc) {
  s.followMode = s.followMode == 'rest' ? 'follow' : 'rest';
  for (final k in s.party) {
    if (k != s.active) s.chars[k]!.mode = s.followMode;
  }
  svc.toast(s.followMode == 'rest' ? 'Teman diam di tempat' : 'Teman ikut di belakang');
  svc.sfx('click');
}

Room? currentRoom(GameState s) {
  final c = s.chars[s.active];
  if (c == null || s.world == null) return null;
  final x = c.center;
  for (final r in s.world!.rooms) {
    if (x >= r.x0 && x < r.x1 + 1) return r;
  }
  return null;
}

void _callFriends(GameState s, Services svc) {
  final a = s.chars[s.active]!;
  if (currentRoom(s) != null) {
    svc.toast('Garis merah: Panggil tidak bisa dipakai di ruang puzzle');
    svc.sfx('nope');
    return;
  }
  var n = 0;
  var far = false;
  for (final k in s.party) {
    if (k == s.active) continue;
    final c = s.chars[k]!;
    if ((c.center - a.center).abs() > callRange || (c.y - a.y).abs() > 10) {
      far = true;
      continue;
    }
    _foldPustaka(c, instant: true);
    n++;
    c.x = a.center - a.face * (0.8 * n) - c.w / 2;
    c.y = a.y + a.h - c.h - 0.02;
    c.vx = 0;
    c.vy = 0;
    if (blockedAt(s.world!, c, s.solids, c) != null) {
      c.x = a.x;
      c.y = a.y - c.h - 0.05;
    }
    _addFx(s, 'swap_poof', c.center, c.y + c.h, 1);
  }
  if (n > 0) {
    svc.sfx('ribbon');
    svc.toast('Pita Pustaka menarik teman!');
  } else if (far) {
    svc.toast('Teman terlalu jauh (lebih dari 8 kotak)');
  }
}

void _resetCurrentRoom(GameState s, Services svc) {
  final room = currentRoom(s);
  if (room == null) return;
  resetRoom(s.world!, room, s.save);
  for (var i = 0; i < s.party.length; i++) {
    final k = s.party[i];
    final c = s.chars[k]!;
    _foldPustaka(c, instant: true);
    if (k == 'hapus') _setHapusSize(c, 0);
    if (k == 'raut') c.shavings = 0;
    c.x = room.sx + 0.5 + i * 0.95 - c.w / 2;
    c.y = room.sy - c.h;
    c.vx = 0;
    c.vy = 0;
    c.action = null;
  }
  s.shots = [];
  s.waves = [];
  svc.sfx('flip');
  svc.toast('Ruang "${room.name}" diulang');
}

// ---------------------------------------------------------------- control

void _controlActive(GameState s, Char c, InputFrame inp, double dt, Services svc) {
  final def = charDefs[c.key]!;
  if (c.pose != 'stand') {
    if (inp.s1 || inp.jump || inp.mx.abs() > 0.6) _foldPustaka(c);
    c.vx = 0;
    return;
  }
  if (c.action != null) {
    _runAction(s, c, inp, dt, svc);
    if (c.action != null) {
      c.vx *= math.max(0, 1 - dt * 18);
      return;
    }
  }
  final mx = inp.mx.abs() > 0.2 ? inp.mx : 0.0;
  final target = mx * (def.speed * s.tune.speed);
  c.vx += (target - c.vx) * math.min(1, dt * (c.onGround ? 16 : 8));
  if (mx != 0) c.face = _sign(mx);

  if (inp.jump && (c.onGround || c.coyote > 0)) {
    c.vy = -_jumpSpeed(def.jump * s.tune.jump);
    c.onGround = false;
    c.coyote = 0;
    _playOnce(c, 'jump');
    svc.sfx('jump', char: c.key);
  }
  // Pustaka glide: hold jump while falling.
  if (c.key == 'pustaka') {
    final maxGlide = s.save.abilities['halaman']! ? glideTimePlus : glideTime;
    final canGlide = !c.onGround && inp.jumpHeld && c.vy > 0 && c.glideT < maxGlide && c.wetT <= 0;
    if (canGlide && !c.gliding) {
      _playOnce(c, 'open');
      svc.sfx('flap');
    }
    if (!canGlide && c.gliding && !c.onGround) _playOnce(c, 'close');
    c.gliding = canGlide;
    if (c.gliding) {
      c.glideT += dt;
      c.vy = math.min(c.vy, glideFall);
    }
    if (inp.jumpHeld && !c.onGround && c.vy > 0 && c.wetT > 0 && !c.wetWarned) {
      _say(c, 'Halamanku basah, tidak bisa melayang!');
      c.wetWarned = true;
    }
  }
  if (inp.s1) _skill1(s, c, svc);
  if (inp.s2) _skill2(s, c, svc);
  // Context interaction (gates, folds, shop): push up or tap the prompt.
  if (s.prompt != null && (inp.interact || inp.my < -0.7)) _interact(s, svc, s.prompt!);
}

void _controlFollow(GameState s, Char c, double dt) {
  final a = s.chars[s.active]!;
  if (c.pose != 'stand') return;
  final idx = s.party.where((k) => k != s.active).toList().indexOf(c.key);
  final target = a.center - a.face * (1.5 + idx * 1.1);
  final dx = target - c.center;
  final speed = charDefs[c.key]!.speed;
  final mx = dx.abs() > 0.35 ? _sign(dx) : 0;
  c.vx += (mx * speed * math.min(1, dx.abs()) - c.vx) * math.min(1, dt * 10);
  if (mx != 0) c.face = mx;
  final wantsUp = a.y + a.h < c.y + c.h - 0.8 && dx.abs() < 2.5;
  if (c.onGround && ((c.blocked && mx != 0) || wantsUp)) {
    c.vy = -_jumpSpeed(charDefs[c.key]!.jump);
    c.onGround = false;
  }
}

// ---------------------------------------------------------------- physics per char

void _physicsChar(GameState s, Char c, double dt, Services svc) {
  final w = s.world!;
  if (c.wetT > 0) {
    c.wetT -= dt;
    if (c.wetT <= 0) c.wetWarned = false;
  }
  if (c.bubbleT > 0) c.bubbleT -= dt;
  if (c.pose == 'bridge' || c.pose == 'stairs') {
    _checkBridgeLoad(s, c, svc);
    return;
  }
  c.vy = math.min(c.vy + gravity * s.tune.gravity * dt, 22);
  if (c.gliding) c.vy = math.min(c.vy, glideFall);
  final vxSave = c.vx;
  c.vx = c.vx + c.windVx + (c.onGround ? 0 : c.launchVx);
  final fallVy = c.vy;
  final res = moveBody(w, c, dt, s.solids, c, grounded: c.onGround);
  c.blocked = res.hitX != null;
  c.vx = c.blocked ? 0 : vxSave;
  final wasGround = c.onGround;
  final landed = res.landed;
  c.onGround = landed != null;
  c.support = landed;
  if (landed != null) {
    c.coyote = 0.1;
    c.glideT = 0;
    c.launchVx = 0;
    if (c.gliding) {
      c.gliding = false;
      _playOnce(c, 'close');
    }
    if (!wasGround && (fallVy > 3 || landed.kind == 'ubur')) _onLand(s, c, landed, fallVy, svc);
    if (landed.kind == 'tile' && !inInk(w, c)) {
      c.safeX = c.center;
      c.safeY = c.y + c.h;
    }
  } else {
    c.coyote -= dt;
  }
  // Hazards: ink and the bottom of the world.
  if (inInk(w, c) || c.y > w.h + 1) {
    if (c.key == 'pustaka') c.wetT = wetTime;
    _addFx(s, 'ink_splash', c.center, math.min(c.y + c.h, w.h.toDouble()), 1.4);
    svc.sfx('splash');
    _hurt(s, c, svc, 0);
    c.x = c.safeX - c.w / 2;
    c.y = c.safeY - c.h - 0.05;
    c.vx = 0;
    c.vy = 0;
  }
}

void _onLand(GameState s, Char c, Solid r, double vy, Services svc) {
  final ref = r.ref;
  // Raja Krayon: only Raut's blade can shave a wrapper off its crown.
  if (r.kind == 'boss' && ref is Ent && ref.kind == 'raja' && !ref.dead) {
    if (c.key == 'raut' && ref.state != 'hit') {
      _hitBoss(s, ref, svc);
      _addFx(s, 'shavings_burst', ref.cx, ref.fy - ref.h + 0.3, 2.2);
      svc.sfx('crunch');
    } else if (c.key != 'raut') {
      _say(c, 'Hanya pisau Raut yang bisa menyerut kulitnya!');
    }
    c.vy = -9;
    c.launchVx = -4.5;
    c.onGround = false;
    c.support = null;
    return;
  }
  // Trampoline: landing on Hapus.
  if (r.kind == 'char' && ref is Char && ref.key == 'hapus' && c.key != 'hapus') {
    var height = hapusBounce[ref.size] * s.tune.bounce;
    if (c.key == 'raut') height *= rautBounceFactor;
    c.vy = -_jumpSpeed(height);
    c.onGround = false;
    c.support = null;
    _playOnce(ref, 'bounce_friend');
    _playOnce(c, 'jump');
    _addFx(s, 'bounce_ring', ref.center, ref.y + 0.15, 1.3);
    svc.sfx('boing', rate: 1.25 - ref.size * 0.15);
    svc.haptic(const [18]);
    return;
  }
  // Ink jellies are trampolines too.
  if (r.kind == 'ubur' && ref is Ent) {
    c.vy = -_jumpSpeed(_uburBounce * (c.key == 'raut' ? rautBounceFactor : 1) * s.tune.bounce);
    c.onGround = false;
    c.support = null;
    c.glideT = 0;
    ref.animT = 0;
    ref.state = 'attack';
    _playOnce(c, 'jump');
    _addFx(s, 'bounce_ring', ref.cx, ref.fy - ref.h + 0.1, 1.3);
    svc.sfx('boing', rate: 1.1);
    svc.haptic(const [18]);
    return;
  }
  // Seesaw ruler.
  if (r.kind == 'ruler' && ref is Ent && vy > 5) {
    final side = c.center < ref.x + 0.5 ? -1 : 1;
    ref.tilt = side.toDouble();
    for (final k in s.party) {
      final o = s.chars[k]!;
      if (identical(o, c) || !o.onGround || !identical(o.support?.ref, ref)) continue;
      final oSide = o.center < ref.x + 0.5 ? -1 : 1;
      if (oSide == side || o.weight >= c.weight) continue;
      o.vy = -_jumpSpeed(7.2);
      o.launchVx = -side * 2.6;
      o.onGround = false;
      _playOnce(o, 'jump');
      _addFx(s, 'bounce_ring', o.center, o.y + o.h, 1.2);
      svc.sfx('boing', rate: 0.8);
      svc.toast('Jungkit!');
    }
    svc.sfx('thud');
    return;
  }
  _playOnce(c, 'land');
  if (vy > 9) _addFx(s, 'erase_dust', c.center, c.y + c.h, 0.9);
  svc.sfx('land', char: c.key, vol: math.min(1, vy / 14));
}

void _checkBridgeLoad(GameState s, Char c, Services svc) {
  if (c.pose != 'bridge') return;
  var load = 0;
  for (final k in s.party) {
    final o = s.chars[k]!;
    if (!identical(o, c) && _standsOn(o, c)) load += o.weight;
  }
  c.bridgeLoad = load.toDouble();
  if (load > 0 && !c.stepAnim) {
    _playOnce(c, 'bridge_step');
    c.stepAnim = true;
  }
  if (load == 0) c.stepAnim = false;
  if (load > bridgeMaxWeight * s.tune.bridgeLoad) {
    _foldPustaka(c, instant: true);
    _say(c, 'Terlalu berat! Tuang dulu serutannya!');
    svc.sfx('nope');
  }
}

/// Is [o] resting (directly or stacked) on [base]?
bool _standsOn(Char o, Char base) {
  Char? cur = o;
  for (var i = 0; i < 3 && cur != null; i++) {
    final sup = cur.support;
    if (sup == null) return false;
    if (identical(sup.ref, base)) return true;
    cur = sup.kind == 'char' ? sup.ref as Char : null;
  }
  return false;
}

void _foldPustaka(Char c, {bool instant = false}) {
  if (c.key != 'pustaka' || c.pose == 'stand') return;
  if (c.pose == 'bridge' && c.bridge != null) {
    c.x = c.bridge!.home - c.w / 2;
    c.y = c.bridge!.y - c.h - 0.02;
  }
  c.pose = 'stand';
  c.bridge = null;
  c.stairs = null;
  c.action = null;
  if (!instant) _playOnce(c, 'close');
}

// ---------------------------------------------------------------- skills

Box _probeFront(Char c, [double reach = 0.45]) =>
    c.face > 0 ? Box(c.x + c.w - 0.05, c.y + 0.1, reach, c.h - 0.2) : Box(c.x - reach + 0.05, c.y + 0.1, reach, c.h - 0.2);

Box _entRect(Ent e) {
  if (e.type == 'enemy') return Box(e.cx - e.w / 2, e.fy - e.h, e.w, e.h);
  if (e.type == 'boss') return Box(e.cx - e.w / 2, (e.kind == 'kutu_buku' ? e.cy : e.fy) - e.h, e.w, e.h);
  return Box(e.x, e.y, 1, e.h == 0 ? 1 : e.h);
}

void _skill1(GameState s, Char c, Services svc) {
  final w = s.world!;
  if (c.key == 'raut') {
    final probe = _probeFront(c);
    final wide = _probeFront(c, 0.7);
    final enemy = _firstEnt(w, (e) => e.type == 'enemy' && e.alive && e.kind == 'krayon_nakal' && overlaps(wide, _entRect(e)));
    if (enemy != null) {
      c.action = CharAction('grind', 0.9, target: enemy);
      svc.sfx('grind');
      return;
    }
    final crayon = _firstEnt(w, (e) => e.type == 'crayon' && overlaps(probe, Box(e.x + 0.1, e.y, 0.8, e.h)));
    if (crayon == null) {
      _say(c, 'Tidak ada batang di depan.', 1.4);
      return;
    }
    if (c.shavings >= _capacity(s)) {
      _say(c, 'Perut penuh! Tuang dulu (Skill 2).');
      svc.sfx('nope');
      return;
    }
    c.action = CharAction('grind', crayon.need, target: crayon, t: crayon.progress);
    svc.sfx('grind');
  } else if (c.key == 'hapus') {
    if (c.size >= 2) {
      _say(c, 'Aku terlalu kecil! Pungut remah dulu.');
      svc.sfx('nope');
      return;
    }
    final reach = _probeFront(c, 0.6);
    final target = _firstEnt(w, (e) {
      if (e.type == 'wall') return overlaps(reach, Box(e.x + 0.1, e.y, 0.8, e.h));
      if (e.type == 'enemy' && e.alive) {
        return (e.kind == 'cakar_ayam' || (e.kind == 'tetes' && s.save.abilities['sisiBiru']!)) && overlaps(reach, _entRect(e));
      }
      if (e.type == 'boss' && !e.dead && e.kind == 'cakar_raksasa') return overlaps(_probeFront(c, 0.9), _entRect(e));
      return false;
    });
    if (target == null) {
      _say(c, 'Tidak ada coretan di depan.', 1.4);
      return;
    }
    if (target.type == 'wall' && target.pen && !s.save.abilities['sisiBiru']!) {
      _say(c, 'Ini tinta pulpen. Butuh Sisi Biru!');
      svc.sfx('nope');
      return;
    }
    c.action = CharAction('rub', 0.8, target: target);
    svc.sfx('rub');
  } else if (c.key == 'pustaka') {
    if (c.onGround) _deployPustaka(s, c, svc);
  }
}

void _skill2(GameState s, Char c, Services svc) {
  if (c.key == 'raut') {
    if (c.shavings <= 0) {
      _say(c, 'Perutku kosong.', 1.4);
      return;
    }
    c.action = CharAction('pour', 0.75);
    _playOnce(c, 'pour', true);
    svc.sfx('pour');
  } else if (c.key == 'hapus') {
    final crumbs = _firstEnt(s.world!, (e) => e.type == 'crumbs' && (e.x + 0.5 - c.center).abs() < 1.1 && (e.y - (c.y + c.h)).abs() < 1.2);
    if (crumbs == null) {
      _say(c, c.size > 0 ? 'Remahku ada di tempat aku menghapus.' : 'Badanku sudah utuh!', 1.8);
      return;
    }
    if (c.size == 0) {
      _say(c, 'Badanku sudah utuh!', 1.4);
      return;
    }
    c.action = CharAction('pickup', 0.7, target: crumbs);
    _playOnce(c, 'pickup', true);
    svc.sfx('crumbs');
  } else if (c.key == 'pustaka') {
    c.action = CharAction('snap', 0.55);
    _playOnce(c, 'snap', true);
    svc.sfx('snapwind');
  }
}

void _removeEnt(World w, Ent e) => w.ents = w.ents.where((o) => !identical(o, e)).toList();

void _runAction(GameState s, Char c, InputFrame inp, double dt, Services svc) {
  final a = c.action!;
  a.t += dt;
  final w = s.world!;
  switch (a.type) {
    case 'grind':
      final tgt = a.target!;
      final still = tgt.type == 'enemy' ? tgt.alive : w.ents.contains(tgt);
      if (!still || inp.mx.abs() > 0.6 || inp.jump) {
        c.action = null;
        svc.stopLoop('grind');
        return;
      }
      if (tgt.type == 'crayon') tgt.progress = a.t;
      if (rng() < dt * 14) _addFx(s, 'shavings_burst', c.center + c.face * 0.6, c.y + c.h * 0.5, 0.7);
      if (a.t >= a.need) {
        svc.stopLoop('grind');
        if (tgt.type == 'enemy') {
          _killEnemy(s, tgt, svc);
        } else {
          _removeEnt(w, tgt);
          s.removedHere.add(tgt.id);
          c.shavings = math.min(_capacity(s), c.shavings + 1);
          _addFx(s, 'shavings_burst', tgt.x + 0.5, tgt.y + tgt.h, 1.6);
          svc.sfx('crunch');
          svc.haptic(const [25]);
          _say(c, c.shavings >= _capacity(s) ? 'Perut penuh! Berat ${c.weight}.' : 'Berat ${c.weight}.', 1.8);
        }
        c.action = null;
        _playOnce(c, 'happy');
      }
    case 'rub':
      final tgt = a.target!;
      final still = tgt.type == 'enemy' ? tgt.alive : (tgt.type == 'boss' ? !tgt.dead : w.ents.contains(tgt));
      if (!still || inp.mx.abs() > 0.6 || inp.jump) {
        c.action = null;
        svc.stopLoop('rub');
        return;
      }
      if (rng() < dt * 10) _addFx(s, 'erase_dust', c.center + c.face * 0.5, c.y + c.h * 0.6, 0.6);
      if (a.t >= a.need) {
        svc.stopLoop('rub');
        final isWall = tgt.type == 'wall';
        final dropX = isWall ? tgt.x : c.center.floorToDouble();
        final dropY = isWall ? tgt.y + tgt.h : c.footRow.toDouble();
        if (isWall) {
          _removeEnt(w, tgt);
          if (!tgt.spawnedWall) s.removedHere.add(tgt.id);
          _addFx(s, 'scribble_vanish', tgt.x + 0.5, tgt.y + tgt.h, tgt.h * 1.05);
        } else if (tgt.type == 'enemy') {
          _killEnemy(s, tgt, svc);
        } else if (tgt.type == 'boss') {
          _hitBoss(s, tgt, svc);
        }
        w.ents.add(initEnt(Ent('crumbs:${w.uid++}', 'crumbs', dropX, dropY)));
        svc.sfx('erase');
        svc.haptic(const [20]);
        c.action = null;
        _setHapusSize(c, math.min(2, c.size + 1));
        _playOnce(c, 'shrink');
        _say(c, c.size == 2 ? 'Aku kecil sekali... Pungut remahnya!' : 'Ups, aku menyusut.', 1.8);
      }
    case 'pour':
      if (!a.done && a.t > 0.45) {
        a.done = true;
        _pourMound(s, c, svc);
      }
      if (a.t >= a.need) c.action = null;
    case 'pickup':
      if (!a.done && a.t > 0.4) {
        a.done = true;
        _removeEnt(w, a.target!);
        _setHapusSize(c, math.max(0, c.size - 1));
        _addFx(s, 'crumb_sparkle', c.center, c.y + c.h, 0.8);
        svc.sfx('grow');
      }
      if (a.t >= a.need) c.action = null;
    case 'snap':
      if (!a.done && a.t > 0.2) {
        a.done = true;
        _snapHit(s, c, svc);
      }
      if (a.t >= a.need) c.action = null;
    case 'deploy':
      if (a.t >= a.need) {
        c.action = null;
        c.pose = a.pose;
      }
  }
}

const _blocksMound = {'crayon', 'wall', 'door', 'fan', 'switch', 'gate', 'checkpoint'};

(int, int)? _findMoundCell(GameState s, Char c, int dir) {
  final w = s.world!;
  final fy = c.footRow;
  final fx = dir > 0 ? (c.x + c.w + 0.15).floor() : (c.x - 0.15).floor();
  (int, int)? placed;
  if (tileAt(w, fx, fy) == tInk) {
    placed = (fx, fy);
  } else if (tileAt(w, fx, fy - 1) == tEmpty && isBlock(tileAt(w, fx, fy))) {
    placed = (fx, fy - 1);
  } else if (tileAt(w, fx, fy - 1) == tEmpty && tileAt(w, fx, fy) == tEmpty) {
    // Over a drop: the shavings fall to the first floor below (max 6 rows).
    for (var y = fy; y < math.min(w.h, fy + 6); y++) {
      final t = tileAt(w, fx, y + 1);
      if (t == tInk) {
        placed = (fx, y + 1);
        break;
      }
      if (isBlock(t)) {
        placed = (fx, y);
        break;
      }
    }
  }
  if (placed == null) return null;
  final cell = Box(placed.$1.toDouble(), placed.$2.toDouble(), 1, 1);
  if (s.party.any((k) => k != c.key && overlaps(s.chars[k]!, cell))) return null;
  if (w.ents.any((e) => _blocksMound.contains(e.type) && overlaps(_entRect(e), cell))) return null;
  return placed;
}

void _pourMound(GameState s, Char c, Services svc) {
  final w = s.world!;
  final placed = _findMoundCell(s, c, c.face) ?? _findMoundCell(s, c, -c.face);
  if (placed == null) {
    _say(c, 'Tidak ada tempat untuk menuang.', 1.6);
    return;
  }
  final (px, py) = placed;
  setTile(w, px, py, tMound);
  s.moundsHere.add(placed);
  c.shavings = 0;
  _addFx(s, 'shavings_burst', px + 0.5, py + 1, 1.4);
  svc.sfx('crunch');
  // Shavings soak up any ink drop caught in the mound.
  final soak = Box(px - 0.3, py - 0.3, 1.6, 1.6);
  final ents = w.ents;
  for (var i = 0; i < ents.length; i++) {
    final e = ents[i];
    if (e.type == 'enemy' && e.alive && e.kind == 'tetes' && overlaps(_entRect(e), soak)) _killEnemy(s, e, svc);
  }
}

void _deployPustaka(GameState s, Char c, Services svc) {
  final w = s.world!;
  final fy = c.footRow;
  final cx = c.center;
  final cell = cx.floor();
  final front = cell + c.face;
  final ahead = Box(front + 0.2, fy - 0.9, 0.6, 0.8);
  final wallAhead = isBlock(tileAt(w, front, fy - 1)) || s.solids.any((r) => !r.oneWay && r.kind != 'char' && overlaps(r, ahead));
  if (wallAhead) {
    // Gap stairs: two half-tile steps against the wall, in Pustaka's own cell.
    final lowX = c.face > 0 ? cell.toDouble() : cell + 0.5;
    final highX = c.face > 0 ? cell + 0.5 : cell.toDouble();
    c.stairs = [Box(lowX, fy - 0.5, 0.5, 0.5), Box(highX, fy - 1, 0.5, 1)];
    c.action = CharAction('deploy', 0.6, pose: 'stairs');
    _playOnce(c, 'stairs', true);
    svc.sfx('flip');
    _say(c, 'Tangga celah!', 1.2);
    return;
  }
  final maxLen = s.save.abilities['halaman']! ? bridgeLenPlus : bridgeLen;
  var len = 0;
  for (var i = 1; i <= maxLen; i++) {
    if (isBlock(tileAt(w, cell + c.face * i, fy - 1))) break;
    len = i;
  }
  if (len == 0) {
    _say(c, 'Tidak ada ruang untuk membentang.', 1.4);
    return;
  }
  final x0 = c.face > 0 ? cell + 1 : cell - len;
  c.bridge = Bridge(x0 - 0.05, fy.toDouble(), len + 0.1, 0.25, home: cx, face: c.face);
  c.action = CharAction('deploy', 0.7, pose: 'bridge');
  _playOnce(c, 'bridge', true);
  svc.sfx('flip');
  svc.haptic(const [15]);
}

void _snapHit(GameState s, Char c, Services svc) {
  final reach = _probeFront(c, 1.3);
  reach.y -= 0.3;
  reach.h += 0.6;
  var hit = false;
  final ents = s.world!.ents;
  for (var i = 0; i < ents.length; i++) {
    final e = ents[i];
    if (e.type == 'enemy' && e.alive && overlaps(reach, _entRect(e))) {
      if (e.kind == 'kertas_lecek') {
        e.flat = true;
        e.alive = false;
        e.state = 'flat';
        e.animT = 0;
        hit = true;
        svc.sfx('slap');
        _say(c, 'Rata! Sekarang jadi pijakan.', 1.6);
      } else if (e.kind == 'debu' || e.kind == 'capung' || e.kind == 'ngengat') {
        _killEnemy(s, e, svc);
        hit = true;
      } else if (e.kind != 'jepit') {
        e.stunT = 1.2;
        hit = true;
      }
    }
    if (e.type == 'boss' && e.kind == 'kutu_buku' && !e.dead && (e.state == 'dive' || e.state == 'stunned')) {
      if (overlaps(Box(reach.x - 0.4, reach.y - 0.6, reach.w + 0.8, reach.h + 1.2), _entRect(e))) {
        _hitBoss(s, e, svc);
        hit = true;
      }
    }
  }
  _addFx(s, 'hit_star', c.center + c.face * 0.9, c.y + c.h * 0.7, hit ? 1.2 : 0.7);
  if (hit) svc.haptic(const [30]);
}

// ---------------------------------------------------------------- switches, doors, wind

double _approach(double t, double want, double step) => t + (want - t).sign * math.min((want - t).abs(), step);

void _updateSwitches(GameState s, Services svc, double dt) {
  final w = s.world!;
  final pressed = <String, bool>{};
  for (final k in s.party) {
    s.chars[k]!.onSwitch = false;
  }
  for (final e in w.ents) {
    if (e.type != 'switch') continue;
    var load = 0;
    for (final k in s.party) {
      final c = s.chars[k]!;
      if (c.pose == 'bridge') continue;
      var base = c;
      for (var i = 0; i < 3 && base.support?.kind == 'char'; i++) {
        base = base.support!.ref as Char;
      }
      if (!base.onGround) continue;
      final fx = base.center;
      if (fx > e.x - 0.1 && fx < e.x + e.w + 0.1 && (base.y + base.h - e.y).abs() < 0.15) {
        load += c.weight;
        c.onSwitch = true;
      }
    }
    if (load >= e.need && !e.pressed) {
      svc.sfx('click');
      svc.haptic(const [15]);
    }
    if (load < e.need && e.pressed) svc.sfx('click', rate: 0.8);
    e.pressed = load >= e.need;
    e.load = load;
    pressed[e.link] = (pressed[e.link] ?? false) || e.pressed;
  }
  for (final e in w.ents) {
    if (e.type == 'door') {
      final open = e.kind == 'sketch' ? !w.ents.any((o) => o.type == 'key' && o.link == e.link) : pressed[e.link] == true;
      final want = open ? 1.0 : 0.0;
      if (want == 0 && e.t > 0) {
        final full = Box(e.x + 0.05, e.y, 0.9, e.h);
        final jam = s.party.any((k) {
          final c = s.chars[k]!;
          return overlaps(c.pose == 'bridge' && c.bridge != null ? c.bridge! : c, full);
        });
        if (jam) {
          if (!e.jammed) {
            e.jammed = true;
            svc.toast('Pintu terganjal!');
          }
          continue;
        }
      }
      e.jammed = false;
      final before = e.t;
      e.t = _approach(e.t, want, dt * 2.5);
      if ((before == 0 && e.t > 0) || (before == 1 && e.t < 1)) svc.sfx('door');
    } else if (e.type == 'fan' && w.fresh) {
      final was = e.active;
      e.active = rhythmOn(s, e) && (e.link.isEmpty || (pressed[e.link] == true) == (e.kind == 'go'));
      if (e.active && !was && (e.x - s.chars[s.active]!.center).abs() < 18) svc.sfx('snapwind', vol: 0.5);
    } else if (e.type == 'lift') {
      e.t = _approach(e.t, pressed[e.link] == true ? 1 : 0, dt * 2);
    } else if (e.type == 'ruler') {
      e.tilt *= math.max(0, 1 - dt * 2);
    }
  }
}

void _updateWind(GameState s, double dt) {
  for (final k in s.party) {
    s.chars[k]!
      ..windVx = 0
      ..braced = false;
  }
  for (final e in s.world!.ents) {
    if (e.type != 'fan' || !e.active) continue;
    e.animT += dt;
    if (e.fanDir == 'up') {
      final zone = Box(e.x - 0.3, e.y - e.range, 1.6, e.range - 0.9);
      for (final k in s.party) {
        final c = s.chars[k]!;
        if (c.pose != 'stand' || !overlaps(c, zone)) continue;
        if (s.world!.fresh && c.key == 'pustaka') c.glideT = 0; // the draught keeps the pages open
        if (c.key == 'pustaka' && c.gliding) {
          if (s.world!.fresh) c.vy = -5.5;
          c.vy = math.max(c.vy - 75 * dt, -7);
        } else if (c.key != 'raut') {
          c.vy -= 16 * dt;
        }
      }
      continue;
    }
    final dir = e.fanDir == 'left' ? -1 : 1;
    final zone = dir < 0 ? Box(e.x - e.range, e.y - 3, e.range, 3) : Box(e.x + 1, e.y - 3, e.range, 3);
    final raut = s.chars['raut'];
    for (final k in s.party) {
      final c = s.chars[k]!;
      if (c.pose != 'stand' || !overlaps(c, zone)) continue;
      if (s.world!.fresh && c.mode == 'rest') continue; // waiting friends hold on tight
      // Raut's square body is a windbreak for whoever stands downwind of him.
      if (k != 'raut' && raut != null && raut.pose == 'stand' && overlaps(raut, zone)) {
        final between = dir < 0 ? raut.center > c.center : raut.center < c.center;
        if (between && (raut.y - c.y).abs() < 1.2) continue;
      }
      final wt = c.weight;
      if (wt >= 4) {
        c.braced = c.mode == 'active' && c.vx.abs() > 0.3;
        continue;
      }
      c.windVx = dir * (wt >= 3 ? 2.4 : 6.2);
      if (c.key == 'pustaka' && !c.onGround) c.vy -= 10 * dt;
    }
  }
}

// ---------------------------------------------------------------- enemies

const Map<String, double> _walkSpeed = {'kertas_lecek': 2.1, 'cakar_ayam': 1.2, 'krayon_nakal': 1.3, 'tetes': 1.6, 'debu': 1.5, 'kelereng': 3.2};

void _updateEnemies(GameState s, double dt, Services svc) {
  final w = s.world!;
  final a = s.chars[s.active]!;
  final ents = w.ents;
  for (var i = 0; i < ents.length; i++) {
    final e = ents[i];
    if (e.type != 'enemy') continue;
    e.animT += dt;
    if (!e.alive) {
      if (e.state == 'dead') {
        e.deadT += dt;
        if (e.deadT > 1.1) e.gone = true;
      }
      continue;
    }
    if (e.stunT > 0) {
      e.stunT -= dt;
      continue;
    }
    e.cool -= dt;
    if (_walkSpeed.containsKey(e.kind)) {
      var speed = _walkSpeed[e.kind]!;
      if (e.kind == 'krayon_nakal') {
        if (e.state == 'charge') {
          speed = 5.2;
          e.st -= dt;
          if (e.st <= 0) {
            e.state = 'move';
            e.cool = 1.8;
          }
        } else if (e.cool <= 0 && (a.y + a.h - e.fy).abs() < 0.6 && (a.center - e.cx).abs() < 5 && _sign(a.center - e.cx) == e.dir) {
          e.state = 'charge';
          e.st = 1.0;
          e.animT = 0;
          svc.sfx('charge');
        }
      }
      if (e.kind == 'tetes') {
        e.hop += dt;
        if (e.hop > 1.3) e.hop = 0;
        speed = e.hop < 0.6 ? 2.2 : 0;
      }
      var nx = e.cx + e.dir * speed * dt;
      final lo = e.x0 ?? e.x - 3;
      final hi = (e.x1 ?? e.x + 3) + 1;
      final ahead = (nx + e.dir * e.w * 0.5).floor();
      final wallBlock =
          isBlock(tileAt(w, ahead, (e.fy - 0.5).floor())) ||
          ents.any((o) => (o.type == 'crayon' || o.type == 'wall' || (o.type == 'door' && o.t < 0.5)) && o.x == ahead && e.fy > o.y && e.fy <= o.y + o.h + 0.01);
      final floor = tileAt(w, ahead, e.fy.round());
      final noFloor = !isBlock(floor) && floor != tLedge;
      if (nx < lo + e.w / 2 || nx > hi - e.w / 2 || wallBlock || noFloor) {
        e.dir *= -1;
        if (e.state == 'charge') {
          e.state = 'move';
          e.cool = 1.8;
        }
        nx = e.cx;
      }
      e.cx = nx;
      if (e.kind == 'kertas_lecek' && e.cool <= 0) {
        e.state = 'hop';
        e.animT = 0;
        e.cool = 2.4;
      }
      if (e.state == 'hop' && e.animT > 0.75) e.state = 'move';
    } else if (e.kind == 'pelubang') {
      e.dir = _signOr(a.center - e.cx, e.dir);
      if (e.cool <= 0 && (a.center - e.cx).abs() < 10 && (a.y + a.h - e.fy).abs() < 2.5) {
        e.state = 'attack';
        e.animT = 0;
        e.cool = 2.8;
        e.fired = false;
      }
      if (e.state == 'attack' && !e.fired && e.animT > 0.35) {
        e.fired = true;
        s.shots.add(Shot(e.cx + e.dir * 0.5, e.fy - 0.45, e.dir * 5));
        svc.sfx('punch');
      }
      if (e.state == 'attack' && e.animT > 0.75) e.state = 'move';
    } else if (e.kind == 'jepit') {
      if (e.state == 'attack' && e.animT > 0.7) e.state = 'move';
    } else {
      if (e.kind == 'ubur' && e.state == 'attack' && e.animT > 0.6) e.state = 'move';
      _updateCreature(s, e, dt);
    }
    // Contact.
    if (!_bites(w, s, e)) continue;
    final r = _entRect(e);
    if (e.kind == 'ubur') {
      // Only the stinging skirt hurts, never the head you bounce on.
      r
        ..y += 0.35
        ..h -= 0.35;
    }
    for (final k in s.party) {
      final c = s.chars[k]!;
      if (c.pose != 'stand' || !overlaps(c, r)) continue;
      if (e.kind == 'jepit' && k == 'raut') {
        e.alive = false;
        e.state = 'dead';
        e.harmless = true;
        e.animT = 0;
        e.deadT = -99;
        _addFx(s, 'hit_star', e.cx, e.fy - 0.3, 1);
        svc.sfx('clank');
        _say(c, 'Jepit terbuka!', 1.2);
        continue;
      }
      if (c.mode == 'rest') continue; // resting friends are safe from regular enemies
      if (e.kind == 'jepit') {
        e.state = 'attack';
        e.animT = 0;
      }
      _hurt(s, c, svc, _signOr(c.center - e.cx, -c.face));
      if (e.kind == 'tetes' && k == 'pustaka') {
        c.wetT = wetTime;
        _addFx(s, 'ink_splash', c.center, c.y + c.h, 1);
        _say(c, 'Aduh, basah!');
      }
    }
  }
  w.ents = w.ents.where((e) => !e.gone).toList();
}

void _killEnemy(GameState s, Ent e, Services svc) {
  e.alive = false;
  e.state = 'dead';
  e.animT = 0;
  e.deadT = 0;
  svc.sfx('pop');
  svc.haptic(const [20]);
  final w = s.world!;
  w.ents.add(initEnt(Ent('drop:${w.uid++}', 'gem', e.cx.floorToDouble(), e.fy)..drop = true));
}

void _updateShots(GameState s, double dt, Services svc) {
  final w = s.world!;
  for (final b in s.shots) {
    b.x += b.vx * dt;
    b.life -= dt;
    final r = Box(b.x - 0.18, b.y - 0.18, 0.36, 0.36);
    if (isBlock(tileAt(w, b.x.floor(), b.y.floor())) || s.solids.any((o) => !o.oneWay && o.kind != 'char' && o.kind != 'boss' && overlaps(o, r))) {
      b.life = 0;
      continue;
    }
    for (final k in s.party) {
      final c = s.chars[k]!;
      if (c.pose != 'stand' || !overlaps(c, r)) continue;
      if (k == 'hapus') {
        if (!b.friendly) {
          b.vx = -b.vx * 1.15;
          b.friendly = true;
          b.x += b.vx * 0.05;
          _playOnce(c, 'bounce_friend');
          svc.sfx('boing', rate: 1.6);
        }
      } else if (!b.friendly) {
        _hurt(s, c, svc, _sign(b.vx));
        b.life = 0;
      }
    }
    if (b.friendly) {
      final ents = w.ents;
      for (var i = 0; i < ents.length; i++) {
        final e = ents[i];
        if (e.type == 'enemy' && e.alive && overlaps(r, _entRect(e))) {
          _killEnemy(s, e, svc);
          b.life = 0;
        }
      }
    }
  }
  s.shots = s.shots.where((b) => b.life > 0).toList();
}

// ---------------------------------------------------------------- bosses

const Map<String, String> _bossNames = {'raja': 'Raja Krayon Patah', 'cakar_raksasa': 'Cakar Ayam Raksasa', 'kutu_buku': 'Kutu Buku'};

const Map<String, String> _bossTips = {'raja': 'Penguasa Hutan Krayon', 'cakar_raksasa': 'Penggambar tembok tanpa henti', 'kutu_buku': 'Pemakan rak dan halaman'};

void _updateBosses(GameState s, double dt, Services svc) {
  final w = s.world!;
  final ents = w.ents;
  for (var i = 0; i < ents.length; i++) {
    final e = ents[i];
    if (e.type != 'boss') continue;
    e.animT += dt;
    e.st += dt;
    if (e.dead) {
      if (!e.rewarded && e.st > 1.4) _bossRewarded(s, e, svc);
      continue;
    }
    final room = w.rooms.firstWhere((r) => e.x >= r.x0 && e.x <= r.x1);
    if (e.state == 'intro') {
      e.anim = 'idle';
      if (s.chars[s.active]!.center >= room.x0) {
        e.state = 'idle';
        e.st = 0;
        svc.music(4);
        svc.toast(_bossNames[e.kind]!);
        _celebrate(s, _bossNames[e.kind]!, _bossTips[e.kind]!, 'boss');
      }
      continue;
    }
    if (e.state == 'hit') {
      if (e.st > 0.75) {
        e.state = 'idle';
        e.st = 0;
        e.anim = 'idle';
      }
      continue;
    }
    switch (e.kind) {
      case 'raja':
        _bossRaja(s, e, svc);
      case 'cakar_raksasa':
        _bossCakar(s, e, dt, svc, room);
      case 'kutu_buku':
        _bossKutu(s, e, dt, svc, room);
    }
  }
  // Shockwaves.
  for (final wv in s.waves) {
    wv.x += wv.vx * dt;
    wv.life -= dt;
    final r = Box(wv.x - 0.4, wv.y - 0.6, 0.8, 0.6);
    if (isBlock(tileAt(w, wv.x.floor(), (wv.y - 0.3).floor()))) wv.life = 0;
    for (final k in s.party) {
      final c = s.chars[k]!;
      if (c.mode == 'rest' || wv.hit.contains(k)) continue;
      if (c.pose == 'stand' && c.onGround && overlaps(c, r)) {
        wv.hit.add(k);
        _hurt(s, c, svc, _sign(wv.vx));
      }
    }
    if (rng() < dt * 20) _addFx(s, 'shavings_burst', wv.x, wv.y, 0.6);
  }
  s.waves = s.waves.where((wv) => wv.life > 0).toList();
}

void _startAttack(Ent e, String state) {
  e.state = state;
  e.st = 0;
  e.animT = 0;
  e.anim = 'attack';
  e.fired = false;
}

void _bossRaja(GameState s, Ent e, Services svc) {
  if (e.state == 'idle') {
    e.anim = 'idle';
    if (e.st > 3.0) {
      _startAttack(e, 'attack');
      svc.sfx('rumble');
    }
  } else if (e.state == 'attack') {
    if (!e.fired && e.st > 0.38) {
      e.fired = true;
      s.waves.add(Wave(e.cx - e.w / 2 - 0.3, e.fy, -6.5));
      svc.sfx('thud');
      svc.haptic(const [30]);
      s.shake = 0.3;
    }
    if (e.st > 0.8) {
      e.state = 'idle';
      e.st = 0;
    }
  }
}

void _bossCakar(GameState s, Ent e, double dt, Services svc, Room room) {
  final w = s.world!;
  e.cool -= dt;
  e.drawT += dt;
  final left = e.cx - e.w / 2;
  if (e.state == 'idle') {
    e.anim = 'idle';
    final a = s.chars[s.active]!;
    final near = a.pose == 'stand' && left - (a.x + a.w) < 1.3;
    if (near && e.cool <= 0 && a.action?.type != 'rub') {
      _startAttack(e, 'claw');
      svc.sfx('scratch');
    } else if (e.drawT > 7) {
      _startAttack(e, 'draw');
      e.drawT = 0;
      svc.sfx('scratch');
    }
  } else if (e.state == 'claw') {
    if (!e.fired && e.st > 0.55) {
      e.fired = true;
      final reach = Box(left - 1.25, e.fy - 2, 1.3, 2);
      for (final k in s.party) {
        final c = s.chars[k]!;
        if (c.mode != 'rest' && overlaps(c, reach)) _hurt(s, c, svc, -1);
      }
    }
    if (e.st > 0.9) {
      e.state = 'idle';
      e.st = 0;
      e.cool = 3.2;
    }
  } else if (e.state == 'draw') {
    if (!e.fired && e.st > 0.5) {
      e.fired = true;
      for (final x in [e.x - 4, e.x - 7, e.x - 10]) {
        if (x <= room.x0 + 1) continue;
        if (w.ents.any((o) => o.type == 'wall' && o.x == x)) continue;
        if (s.party.any((k) => (s.chars[k]!.center - (x + 0.5)).abs() < 0.9)) continue;
        w.ents.add(
          initEnt(
            Ent('bw:${w.uid++}', 'wall', x, e.fy - 3)
              ..h = 3
              ..spawnedWall = true,
          ),
        );
        _addFx(s, 'erase_dust', x + 0.5, e.fy, 1.6);
        break;
      }
    }
    if (e.st > 0.9) {
      e.state = 'idle';
      e.st = 0;
    }
  }
}

void _bossKutu(GameState s, Ent e, double dt, Services svc, Room room) {
  final w = s.world!;
  final a = s.chars[s.active]!;
  // Ledges it ate grow back.
  e.eaten = e.eaten.where((m) {
    m.t -= dt;
    if (m.t > 0) return true;
    for (final x in m.cells) {
      setTile(w, x, m.y, tLedge);
    }
    return false;
  }).toList();
  e.anim = e.state == 'dive' ? 'attack' : 'idle';
  if (e.state == 'idle') {
    final midX = (room.x0 + room.x1) / 2 + 1;
    e.cx += ((midX + math.sin(s.time * 0.9) * 4) - e.cx) * math.min(1, dt * 1.5);
    e.cy += ((room.sy - 5.5 + math.sin(s.time * 1.7) * 0.6) - e.cy) * math.min(1, dt * 2);
    e.face = _signOr(a.center - e.cx, -1);
    if (e.st > 2.4) {
      e.state = 'aim';
      e.st = 0;
      e.animT = 0;
      final ledges = <(int, int)>[];
      for (var x = room.x0; x <= room.x1; x++) {
        for (var y = 0; y < room.sy; y++) {
          if (tileAt(w, x, y) == tLedge) ledges.add((x, y));
        }
      }
      final chooseLedge = ledges.isNotEmpty && (e.hp % 2 == 0 || rng() < 0.4);
      if (chooseLedge) {
        final (lx, ly) = ledges[(rng() * ledges.length).floor()];
        e.target = (x: lx + 0.5, y: ly.toDouble(), ledge: true);
      } else {
        e.target = (x: a.center, y: a.y + a.h - 0.4, ledge: false);
      }
      svc.sfx('buzz');
    }
  } else if (e.state == 'aim') {
    if (e.target != null) e.face = _signOr(e.target!.x - e.cx, e.face);
    if (e.st > 0.7) {
      e.state = 'dive';
      e.st = 0;
      e.animT = 0;
    }
  } else if (e.state == 'dive') {
    final t = e.target;
    if (t == null) {
      e.state = 'idle';
      e.st = 0;
      return;
    }
    final dx = t.x - e.cx;
    final dy = t.y - e.cy;
    final d = math.sqrt(dx * dx + dy * dy);
    final step = 7.5 * dt;
    if (d <= step + 0.05) {
      e.cx = t.x;
      e.cy = t.y;
      if (t.ledge) {
        final cells = <int>[];
        final ly = t.y.toInt();
        for (var x = t.x.floor() - 1; x <= t.x.floor() + 1; x++) {
          if (tileAt(w, x, ly) == tLedge) {
            setTile(w, x, ly, 0);
            cells.add(x);
          }
        }
        if (cells.isNotEmpty) e.eaten.add(EatenLedge(cells, ly, 6));
        _addFx(s, 'erase_dust', t.x, t.y + 0.5, 1.6);
        svc.sfx('chomp');
      }
      e.state = 'stunned';
      e.st = 0;
      e.animT = 0;
    } else {
      e.cx += (dx / d) * step;
      e.cy += (dy / d) * step;
    }
    final r = _entRect(e);
    for (final k in s.party) {
      final c = s.chars[k]!;
      if (c.mode != 'rest' && c.pose == 'stand' && overlaps(c, r)) _hurt(s, c, svc, _sign(c.center - e.cx));
    }
  } else if (e.state == 'stunned') {
    if (e.st > 1.7) {
      e.state = 'idle';
      e.st = 0;
    }
  }
}

void _hitBoss(GameState s, Ent e, Services svc) {
  e.hp -= 1;
  e.state = 'hit';
  e.st = 0;
  e.animT = 0;
  e.anim = 'hit';
  s.shake = 0.35;
  svc.sfx('bosshit');
  svc.haptic(const [30, 40, 30]);
  if (e.hp <= 0) {
    e.dead = true;
    e.state = 'dead';
    e.anim = 'defeat';
    s.waves = [];
    // Scribble walls the boss drew vanish with it.
    s.world!.ents = s.world!.ents.where((o) => !o.spawnedWall).toList();
    svc.sfx('victory');
    s.slowT = 0.9;
  }
}

void _bossRewarded(GameState s, Ent e, Services svc) {
  e.rewarded = true;
  final w = s.world!;
  if (!s.save.bosses.contains(w.id)) s.save.bosses.add(w.id);
  w.bossDone = true;
  final kutu = e.kind == 'kutu_buku';
  final px = kutu ? e.cx.floorToDouble() : (e.cx - 3).floorToDouble();
  w.ents.add(initEnt(Ent('page:${w.id}', 'page', px, kutu ? 8 : e.fy)));
  svc.music(w.music);
  svc.persist();
}

// ---------------------------------------------------------------- pickups and interactables

const Map<String, String> _areaAbility = {'hutan': 'tangki', 'lembah': 'sisiBiru', 'tebing': 'halaman'};

void _updatePickups(GameState s, double dt, Services svc) {
  final w = s.world!;
  final a = s.chars[s.active]!;
  bool near(Ent e, double dx, double dy) => (a.center - (e.x + 0.5)).abs() < dx && (a.y + a.h - e.y).abs() < dy;
  s.prompt = null;
  final ents = w.ents;
  for (var i = 0; i < ents.length; i++) {
    final e = ents[i];
    switch (e.type) {
      case 'gem':
        e.bob += dt * 3;
        final r = Box(e.x + 0.2, e.y - 0.8, 0.6, 0.7);
        for (final k in s.party) {
          final c = s.chars[k]!;
          if (c.mode == 'rest' || !overlaps(c, r)) continue;
          e.taken = true;
          s.save.gems += 1;
          if (!e.drop) _areaSave(s).removed.add(e.id);
          _addFx(s, 'collect_sparkle', e.x + 0.5, e.y - 0.3, 1);
          svc.sfx('gem');
          break;
        }
      case 'warga':
        e.animT += dt;
        if (e.happyT > 0) {
          e.happyT += dt;
          if (e.happyT > 2.2) e.taken = true;
          continue;
        }
        if (near(e, 0.9, 1.2)) {
          e.happyT = 0.01;
          s.save.warga.add(e.who);
          _say(a, '${wargaNames[e.who]} ditemukan! Ia pulang ke Kampung.');
          svc.sfx('jingle');
          svc.haptic(const [20, 30, 20]);
          svc.persist();
        }
      case 'page':
        e.animT += dt;
        if (near(e, 1, 1.6)) {
          e.taken = true;
          if (!s.save.pages.contains(w.id)) s.save.pages.add(w.id);
          final ab = _areaAbility[w.id];
          if (ab != null) s.save.abilities[ab] = true;
          s.reward = (area: w.id, ability: ab);
          for (final k in s.party) {
            _playOnce(s.chars[k]!, 'happy');
          }
          svc.sfx('jingle');
          svc.persist();
          svc.showScreen('page');
        }
      case 'checkpoint':
        if (e.cool > 0) e.cool -= dt;
        if (near(e, 0.8, 1)) {
          if (w.fresh && !_roomCheckpoint(s, e, svc)) continue;
          final cp = s.save.checkpoint;
          final same = cp != null && cp.area == w.id && cp.x == e.x + 0.5;
          commitArea(s);
          s.save.checkpoint = Checkpoint(w.id, e.x + 0.5, e.y);
          final refill = !same || s.hearts < maxHearts;
          if (refill) {
            s.hearts = maxHearts;
            svc.toast('Tersimpan. Nyawa penuh!');
            svc.sfx('save');
          }
          svc.persist();
        }
      case 'meet':
        if (near(e, 1.2, 1.3)) {
          e.taken = true;
          s.save.met[e.who] = true;
          s.party = order.where((k) => s.save.met[k]!).toList();
          final c = Char(e.who, e.x + 0.5, e.y)
            ..mode = s.followMode
            ..face = -1;
          s.chars[e.who] = c;
          _playOnce(c, 'happy');
          _say(c, e.who == 'hapus' ? 'Raut! Maaf, aku terlempar. Ayo cari yang lain!' : 'Akhirnya! Aku sudah menunggu dari tadi, tahu.', 3.2);
          _addFx(s, 'swap_poof', e.x + 0.5, e.y, 1.4);
          svc.sfx('jingle');
          svc.persist();
        }
      case 'hint':
        if (!s.hintsSeen.contains(e.id) && (a.center - (e.x + 0.5)).abs() < 1.5) {
          s.hintsSeen.add(e.id);
          s.hint = e.text;
          s.hintT = 5;
        }
      case 'tower-keeper':
        e.animT += dt;
        if (a.pose == 'stand' && near(e, 0.85, 0.85)) s.prompt = e;
      case 'gate':
      case 'tower-gate':
      case 'fold':
      case 'shop':
      case 'exit':
        if (e.type == 'exit' && !w.bossDone) continue;
        if (a.pose == 'stand' && near(e, 0.8, 0.8)) s.prompt = e;
    }
  }
  w.ents = w.ents.where((e) => !e.taken).toList();
}

void _interact(GameState s, Services svc, Ent e) {
  if (e.type == 'tower-keeper') {
    svc.showScreen('tower-keeper');
    return;
  }
  if (e.type == 'shop') {
    svc.showScreen('shop');
    return;
  }
  if (e.type == 'tower-gate') {
    commitArea(s);
    svc.persist();
    svc.showScreen('tower-gate');
    return;
  }
  if (!nextAreaOpen(s.save, e.to)) {
    svc.toast('Selesaikan ${areaNames[nextAreas[nextAreas.indexOf(e.to) - 1]]} dulu');
    svc.sfx('nope');
    return;
  }
  commitArea(s);
  final from = s.world!.id;
  final to = e.to;
  svc.sfx('flip');
  ({double x, double y})? spawn;
  final target = makeWorld(to, s.save);
  if (e.type == 'fold') {
    final back = _firstEnt(target, (o) => o.type == 'fold' && o.to == from);
    if (back != null) spawn = (x: back.x + 1.5, y: back.y);
  } else if (nextAreas.contains(to)) {
    spawn = resumeSpot(s.save, to);
  } else if (to == 'kampung' || to == 'lorong') {
    final g = _firstEnt(target, (o) => o.type == 'gate' && o.to == from);
    if (g != null) spawn = (x: g.x + 0.5, y: g.y);
  }
  enterArea(s, svc, to, spawn);
  svc.toast(e.type == 'fold' ? (s.world!.back ? 'Lapis belakang' : 'Lapis tengah') : areaNames[to] ?? to);
  svc.persist();
}

AreaSave _areaSave(GameState s) => s.save.areas.putIfAbsent(s.world!.id, AreaSave.new);

/// Persists what the player changed in this area (opened paths stay open).
void commitArea(GameState s) {
  if (s.world!.fresh) {
    s.removedHere = [];
    s.moundsHere = [];
    return;
  }
  final a = _areaSave(s);
  for (final id in s.removedHere) {
    if (!a.removed.contains(id)) a.removed.add(id);
  }
  for (final m in s.moundsHere) {
    if (!a.mounds.contains(m)) a.mounds.add(m);
  }
  s.removedHere = [];
  s.moundsHere = [];
}

// ---------------------------------------------------------------- damage

void _hurt(GameState s, Char c, Services svc, int dir) {
  if (s.invT > 0 || s.defeatT > 0) return;
  s.hearts -= 1;
  s.invT = 1.3;
  c.vx = 0;
  c.vy = -6;
  c.launchVx = dir * 3;
  c.onGround = false;
  c.action = null;
  svc.stopLoop('grind');
  svc.stopLoop('rub');
  _playOnce(c, 'hit');
  _addFx(s, 'hit_star', c.center, c.y + c.h * 0.5, 1);
  svc.sfx('hurt', char: c.key);
  svc.haptic(const [40]);
  s.shake = 0.25;
  if (s.hearts <= 0) {
    s.hearts = 0;
    s.defeatT = 1.6;
    _playOnce(s.chars[s.active]!, 'defeat', true);
    svc.sfx('lose');
    svc.haptic(const [60, 60, 120]);
  }
}

void _respawnAtCheckpoint(GameState s, Services svc) {
  final cp = s.save.checkpoint;
  s.removedHere = [];
  s.moundsHere = [];
  enterArea(s, svc, cp?.area ?? 'kampung', cp == null ? null : (x: cp.x, y: cp.y));
  s.hearts = maxHearts;
  s.invT = 1.5;
  svc.toast('Trio bangkit lagi di titik simpan');
}

// ---------------------------------------------------------------- cutscene

void _updateCutscene(GameState s, InputFrame inp, double dt, Services svc) {
  final cs = s.cutscene!;
  cs.t += dt;
  final kusut = _firstEnt(s.world!, (e) => e.type == 'kusut');
  if (kusut != null) kusut.animT += dt;
  for (final k in s.party) {
    final c = s.chars[k]!;
    c.vy = math.min(c.vy + gravity * dt, 22);
    c.onGround = moveBody(s.world!, c, dt, const [], c).landed != null;
    _animate(c, dt);
  }
  if ((inp.jump || inp.tap || inp.s1) && cs.t > 0.35) {
    cs.step += 1;
    cs.t = 0;
    svc.sfx('click');
  }
  if (cs.step >= introLines.length) {
    kusut?.leaving = true;
    s.cutscene = null;
    s.save.introDone = true;
    s.hint = 'Geser tuas untuk berjalan, tombol kuning untuk lompat.';
    s.hintT = 5;
    svc.persist();
  }
}

// ---------------------------------------------------------------- animation

void _animate(Char c, double dt) {
  c.animT += dt;
  final shot = c.oneShot;
  if (shot != null) {
    shot.t += dt;
    if (shot.t > 2.5) c.oneShot = null;
  }
  final action = c.action?.type;
  final String base;
  if (c.pose == 'bridge') {
    base = c.bridgeLoad > 0 ? 'bridge_step' : 'bridge';
  } else if (c.pose == 'stairs') {
    base = 'stairs';
  } else if (action == 'grind' || action == 'rub') {
    base = action!;
  } else if (c.gliding) {
    base = 'glide';
  } else if (!c.onGround) {
    base = c.vy < 0 ? 'jump' : 'fall';
  } else if (c.braced) {
    base = 'brace';
  } else if (c.vx.abs() > 0.4 && c.mode != 'rest') {
    base = 'walk';
  } else if (c.mode == 'rest') {
    base = c.key == 'raut' && c.onSwitch ? 'press' : 'rest';
  } else {
    base = 'idle';
  }
  if (c.baseAnim != base) {
    c.baseAnim = base;
    c.animT = 0;
  }
}

// ---------------------------------------------------------------- fx & camera

void _addFx(GameState s, String name, double x, double y, double size) {
  s.fx.add(Fx(name, x, y, size));
  if (s.fx.length > 60) s.fx.removeAt(0);
}

void _updateFx(GameState s, double dt) {
  for (final f in s.fx) {
    f.t += dt;
  }
  s.fx = s.fx.where((f) => f.t < 1).toList();
  if (s.shake > 0) s.shake -= dt;
  final kusut = _firstEnt(s.world!, (e) => e.type == 'kusut');
  if (kusut != null && kusut.leaving) {
    kusut.animT += dt;
    kusut.y -= dt * 4;
    kusut.x += dt * 6;
    if (kusut.y < -4) _removeEnt(s.world!, kusut);
  }
}

void _updateCamera(GameState s, double dt) {
  final c = s.chars[s.active]!;
  var tx = c.center;
  var ty = c.y + c.h - 1.2;
  if (c.pose == 'bridge' && c.bridge != null) {
    tx = c.bridge!.x + c.bridge!.w / 2;
    ty = c.bridge!.y - 1.6;
  }
  final cam = s.cam;
  if (s.cutscene != null) {
    final k = _firstEnt(s.world!, (e) => e.type == 'kusut');
    if (k != null) tx = (tx + k.x) / 2;
  }
  if (cam.snap) {
    cam.x = tx;
    cam.y = ty;
    cam.snap = false;
    return;
  }
  final k = 1 - math.exp(-dt * (cam.swapT > 0 ? 12 : 6));
  if (cam.swapT > 0) cam.swapT -= dt;
  cam.x += (tx - cam.x) * k;
  cam.y += (ty - cam.y) * k * 0.8;
}
