// Replays fixed input scripts through the rules and compares every step with
// a recording of the original JavaScript game (test/fixtures/parity.json).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mejaraya/game/save.dart';
import 'package:mejaraya/game/sim.dart';
import 'package:mejaraya/game/state.dart';
import 'package:mejaraya/game/world.dart' as world;

class Lcg {
  Lcg(this.s);
  int s;
  double call() => (s = (s * 9301 + 49297) % 233280) / 233280;
}

class Recorder implements Services {
  final Map<String, int> events = {};
  void _hit(String k) => events[k] = (events[k] ?? 0) + 1;
  @override
  void sfx(String name, {String? char, double rate = 1, double vol = 1}) => _hit('sfx:$name');
  @override
  void stopLoop(String name) {}
  @override
  void music(int index) => _hit('music:$index');
  @override
  void haptic(List<int> pattern) {}
  @override
  void toast(String text) => _hit('toast:$text');
  @override
  void persist() => _hit('persist');
  @override
  void showScreen(String? id) => _hit('screen:$id');
}

({List<List<Object?>> rows, Map<String, int> events, SaveData save}) run(String area, int seed) {
  final rnd = Lcg(seed * 101 + 7);
  world.rng = rnd.call;
  final r = Lcg(seed * 977 + 13);
  final s = GameState()..screen = null;
  final save = s.save;
  final intro = area == 'kampung' && seed == 1;
  save.introDone = !intro;
  save.met = {'raut': true, 'hapus': !intro, 'pustaka': !intro};
  if (seed.isEven) save.abilities = {'tangki': true, 'sisiBiru': true, 'halaman': true};
  final svc = Recorder();
  enterArea(s, svc, area, null);
  final rows = <List<Object?>>[];
  var mx = 0.0;
  var held = false;
  final calm = seed > 4; // slower hands, dropped next to things to use
  for (var n = 0; n < 3600; n++) {
    if (n % (calm ? 75 : 12) == 0) {
      mx = (calm ? const [0.0, 0.0, 0.5, -0.5, 1.0] : const [-1.0, 0.0, 1.0, 1.0, 0.5])[(r() * 5).floor()];
      held = r() < 0.5;
    }
    final inp = InputFrame()
      ..mx = mx
      ..jumpHeld = held
      ..jump = r() < (calm ? 0.008 : 0.06)
      ..s1 = r() < 0.05
      ..s2 = r() < 0.03
      ..swap = r() < 0.015
      ..follow = r() < 0.004
      ..call = r() < 0.004
      ..reset = r() < 0.001
      ..interact = r() < 0.02
      ..tap = r() < 0.1;
    if (n % 200 == 199) {
      if (seed != 3) s.hearts = 5;
      final boss = s.world!.ents.where((e) => e.type == 'boss' && !e.dead).firstOrNull;
      final near = r() < 0.4;
      final at = r();
      final x = near && boss != null ? boss.cx - at * 2 : at * (s.world!.w - 4) + 2;
      const usable = {'crayon', 'wall', 'switch', 'ruler', 'crumbs', 'warga', 'enemy', 'fan', 'lift'};
      final things = s.world!.ents.where((e) => usable.contains(e.type)).toList();
      final th = calm && things.isNotEmpty ? things[(at * things.length).floor()] : null;
      for (final (i, k) in s.party.indexed) {
        final c = s.chars[k]!;
        if (c.pose != 'stand') continue;
        if (th != null) {
          c
            ..x = k == s.active ? th.x - 0.95 : th.x - 1.2 - i * 0.6
            ..y = th.y + (th.type == 'crayon' || th.type == 'wall' ? th.h : 0) - 1.6
            ..vx = 0
            ..vy = 0
            ..face = 1;
          continue;
        }
        c
          ..x = x - i * 0.9
          ..y = 2
          ..vx = 0
          ..vy = 0;
      }
    }
    updateSim(s, inp, n % 5 == 0 ? 1 / 45 : 1 / 60, svc);
    if (n % 60 == 59) {
      rows.add([
        s.world!.id, s.active, s.hearts, save.gems, s.world!.ents.length, s.fx.length, rnd.s, s.cam.x, s.cam.y,
        for (final k in s.party) ...() {
          final c = s.chars[k]!;
          return [c.x, c.y, c.vx, c.vy, c.pose, c.mode, c.shavings, c.size, c.baseAnim];
        }(),
        s.world!.ents.where((e) => e.type == 'enemy' || e.type == 'boss').map((e) => (e.cx, e.state)).toList(),
      ]);
    }
  }
  return (rows: rows, events: svc.events, save: save);
}

void expectSame(Object? got, Object? want, String where) {
  if (got is List<(double, String)>) {
    final parts = (want! as String).isEmpty ? <String>[] : (want as String).split(',');
    expect(got.length, parts.length, reason: where);
    for (final (i, (cx, state)) in got.indexed) {
      final m = RegExp(r'^(-?[\d.]+(?:e-?\d+)?)(.*)$').firstMatch(parts[i])!;
      expect(cx, closeTo(double.parse(m[1]!), 1e-4), reason: '$where foe $i');
      expect(state, m[2], reason: '$where foe $i');
    }
  } else if (got is num) {
    expect(got, closeTo(want! as num, 1e-4), reason: where);
  } else if (got is Map) {
    want as Map;
    expect(got.keys.toSet(), want.keys.toSet(), reason: where);
    for (final k in got.keys) {
      expectSame(got[k], want[k], '$where.$k');
    }
  } else if (got is List) {
    want as List;
    expect(got.length, want.length, reason: where);
    for (var i = 0; i < got.length; i++) {
      expectSame(got[i], want[i], '$where[$i]');
    }
  } else {
    expect(got, want, reason: where);
  }
}

void main() {
  final recordings = jsonDecode(File('test/fixtures/parity.json').readAsStringSync()) as List;
  for (final rec in recordings) {
    final area = rec['area'] as String;
    final seed = rec['seed'] as int;
    test('$area seed $seed plays like the original', () {
      final got = run(area, seed);
      for (var i = 0; i < got.rows.length; i++) {
        expectSame(got.rows[i], rec['rows'][i], 'second $i');
      }
      expectSame(got.events, rec['events'], 'events');
      expectSame(got.save.toJson(), rec['save'], 'save');
      expect(SaveData.fromJson(jsonDecode(jsonEncode(got.save.toJson())))!.toJson(), got.save.toJson());
    });
  }
}
