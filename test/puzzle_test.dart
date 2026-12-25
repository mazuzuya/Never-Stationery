// Plays every second chapter room with ordinary button presses: a room that a
// script cannot finish from its start to its checkpoint is a broken puzzle.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:mejaraya/game/config.dart';
import 'package:mejaraya/game/save.dart';
import 'package:mejaraya/game/sim.dart';
import 'package:mejaraya/game/state.dart';
import 'package:mejaraya/game/world.dart';

class _Quiet implements Services {
  final said = <String>[];
  @override
  void toast(String text) => said.add(text);
  @override
  void sfx(String name, {String? char, double rate = 1, double vol = 1}) {}
  @override
  void stopLoop(String name) {}
  @override
  void music(int index) {}
  @override
  void haptic(List<int> pattern) {}
  @override
  void persist() {}
  @override
  void showScreen(String? id) {}
}

class Bot {
  Bot(String area, this.n, {bool upgraded = false}) {
    rng = math.Random(7).nextDouble;
    s = GameState()..screen = null;
    s.save.introDone = true;
    s.save.met = {'raut': true, 'hapus': true, 'pustaka': true};
    if (upgraded) s.save.abilities = {'tangki': true, 'sisiBiru': true, 'halaman': true};
    enterArea(s, svc, area, null);
    room = s.world!.rooms[n];
    enterArea(s, svc, area, (x: room.x0 + 3.4, y: 12));
    for (final (i, k) in s.party.indexed) {
      s.chars[k]!.x = room.x0 + 1.5 + i * 0.95 - s.chars[k]!.w / 2;
    }
    wait(0.3);
  }
  final int n;
  final svc = _Quiet();
  late final GameState s;
  late final Room room;

  Char get c => s.chars[s.active]!;
  Char ch(String k) => s.chars[k]!;
  double get at => c.center - room.x0;
  bool get solved => (s.save.quest[s.world!.id] ?? 0) > n;

  void step([void Function(InputFrame i)? press]) {
    final i = InputFrame();
    press?.call(i);
    updateSim(s, i, 1 / 60, svc);
    if (s.hearts <= 0) throw TestFailure('$_where: trio kalah');
  }

  String get _where =>
      '${room.name} t=${s.time.toStringAsFixed(1)} aktif=${s.active} hati=${s.hearts} terang=${s.world!.lit} '
      '${[for (final k in s.party) '$k(${(ch(k).center - room.x0).toStringAsFixed(2)},${(ch(k).y + ch(k).h).toStringAsFixed(2)}${ch(k).pose == 'stand' ? '' : ' ${ch(k).pose}'})'].join(' ')}';

  void wait(double sec) {
    for (var t = 0.0; t < sec; t += 1 / 60) {
      step();
    }
  }

  void until(bool Function() ok, String what, [double max = 12]) {
    for (var t = 0.0; !ok(); t += 1 / 60) {
      if (t > max) throw TestFailure('$_where: tidak tercapai: $what');
      step();
    }
  }

  void who(String k) {
    if (s.active != k) step((i) => i.select = k);
  }

  /// Walks to [x] (measured from the room's left edge).
  void go(double x, {double max = 14, double close = 0.12}) {
    for (var t = 0.0; (at - x).abs() > close || c.vx.abs() > 0.6; t += 1 / 60) {
      if (t > max) throw TestFailure('$_where: tidak sampai ke $x');
      final d = x - at;
      step((i) => i.mx = d.abs() < close ? 0 : (d.abs() < 0.5 ? 0.45 * d.sign : d.sign));
    }
  }

  /// Runs toward [x] and jumps when passing [from]; [hold] glides.
  void leap(double from, double x, {bool hold = false, double max = 9}) {
    final dir = (x - from).sign;
    for (var t = 0.0; (from - at) * dir > 0; t += 1 / 60) {
      if (t > max) throw TestFailure('$_where: tidak sampai ke tepi $from');
      step((i) => i.mx = dir);
    }
    jump(x, hold: hold, max: max);
  }

  /// Jumps now, steering to [x], until standing again.
  void jump(double x, {bool hold = false, double max = 9, bool press = true}) {
    if (press) {
      until(() => c.onGround, 'pijakan untuk lompat', 2);
      step((i) {
        i
          ..jump = true
          ..jumpHeld = hold
          ..mx = (x - at).abs() < 0.1 ? 0 : (x - at).sign;
      });
    }
    for (var t = 0.0; t < 0.1 || !c.onGround; t += 1 / 60) {
      if (t > max) throw TestFailure('$_where: tidak mendarat');
      final d = x - at;
      step((i) {
        i
          ..jumpHeld = hold
          ..mx = d.abs() < 0.08 ? 0 : (d.abs() < 0.45 ? 0.5 * d.sign : d.sign);
      });
    }
  }

  /// Jumps onto something springy at [over], then steers the bounce to [x].
  void bounce(double over, double x, {bool hold = false}) {
    until(() => c.onGround, 'pijakan untuk lompat', 2);
    step((i) => i.jump = true);
    for (var t = 0.0; !(t > 0.15 && c.vy < -8); t += 1 / 60) {
      if (t > 3 || (t > 0.1 && c.onGround)) throw TestFailure('$_where: tidak memantul');
      final d = over - at;
      step((i) => i.mx = d.abs() < 0.08 ? 0 : (d.abs() < 0.45 ? 0.5 * d.sign : d.sign));
    }
    jump(x, hold: hold, press: false);
  }

  void face(double dir) => step((i) => i.mx = 0.4 * dir);
  void skill1() {
    step((i) => i.s1 = true);
    until(() => c.action == null, 'skill 1 selesai', 4);
  }

  void skill2() {
    step((i) => i.s2 = true);
    until(() => c.action == null, 'skill 2 selesai', 4);
  }

  void fold() {
    step((i) => i.s1 = true);
    wait(0.2);
  }

  Ent one(String type, [int i = 0]) => s.world!.ents.where((e) => e.type == type && e.x >= room.x0 && e.x <= room.x1).elementAt(i);

  /// Everybody walks to the checkpoint and the room counts as solved.
  void finish({bool call = true}) {
    final end = room.x1 - room.x0 + 3.5;
    if (call && at < end - 2) {
      go(end - 2, max: 20);
      step((i) => i.call = true);
    }
    go(end, max: 20);
    if (call) step((i) => i.call = true);
    until(() => solved, 'ruang tercatat selesai ${svc.said.reversed.take(3)}', 3);
  }
}

typedef Script = void Function(Bot b);

/// The three walk [each] in turn.
void _everyone(Bot b, void Function(String who) each, [List<String> turn = order]) {
  for (final k in turn) {
    b.who(k);
    each(k);
  }
}

final Map<String, List<Script>> scripts = {
  'gurun': [
    (b) {
      // Raut breaks the cardboard; everyone takes the tunnel.
      _everyone(b, (k) {
        b.go(7 + order.indexOf(k) * 0.3);
        b.until(() => b.c.onGround && b.c.y + b.c.h > 15.5, 'jatuh ke terowongan');
        b.go(13.3);
        for (final x in [14.5, 15.5, 16.5, 17.7]) {
          b.jump(x);
        }
        b.go(21 - order.indexOf(k) * 1.0);
      });
      b.finish();
    },
    (b) {
      b.who('pustaka');
      b.go(7.5);
      b.face(1);
      b.skill1();
      expect(b.c.pose, 'bridge');
      for (final k in ['raut', 'hapus']) {
        b.who(k);
        b.go(k == 'raut' ? 18.4 : 17.4, max: 20);
      }
      b.who('pustaka');
      b.fold();
      b.go(7.3);
      final fan = b.one('fan');
      b.until(() => fan.active, 'kipas meniup');
      b.until(() => !fan.active, 'kipas berhenti');
      b.jump(12.8, hold: true);
      b.go(16.6);
      b.who('raut');
      b.leap(19.2, 21);
      b.finish(call: true);
    },
    (b) {
      // Raut with a friend on his head is heavy enough.
      b.who('raut');
      b.go(6);
      b.who('hapus');
      b.go(4.2);
      b.jump(6);
      b.until(() => !b.one('fan').active, 'kipas mati');
      b.who('pustaka');
      b.skill2(); // a breath of dust ahead, just in case
      b.leap(9.7, 12.6);
      b.until(() => b.s.world!.ents.any((e) => e.kind == 'debu') == false || b.one('enemy').cx - b.c.center < 1.5, 'debu mendekat');
      if (b.s.world!.ents.any((e) => e.kind == 'debu')) b.skill2();
      b.go(18);
      _everyone(b, (k) {
        b.leap(9.6, 12.7);
        b.go(k == 'raut' ? 20 : 19);
      }, ['hapus', 'raut']);
      b.leap(20.2, 23);
      b.finish();
    },
    (b) {
      b.who('raut');
      b.go(6);
      b.who('pustaka');
      b.go(8.6);
      b.until(() => b.one('fan').active, 'kipas menyala');
      // Up the shaft, then over the edge.
      b.step((i) => i
        ..jump = true
        ..jumpHeld = true
        ..mx = 1);
      for (var t = 0.0; b.c.y + b.c.h > 3.4; t += 1 / 60) {
        if (t > 12) fail('${b._where}: tidak naik');
        final d = 9.5 - b.at;
        b.step((i) => i
          ..jump = b.c.onGround
          ..jumpHeld = true
          ..mx = d.abs() < 0.1 ? 0 : d.sign * 0.6);
      }
      b.jump(13.5, hold: true, press: false);
      b.go(17);
      b.until(() => b.one('door').t > 0.9, 'pintu terbuka');
      for (final k in ['hapus', 'raut']) {
        b.who(k);
        if (k == 'hapus') b.leap(8.1, 11, max: 4);
        if (k == 'raut') b.leap(8.1, 11, max: 4);
        b.go(k == 'raut' ? 23.6 : 24.4);
      }
      b.who('pustaka');
      b.go(23.4);
      b.who('raut');
      b.finish();
    },
  ],
  'danau': [
    (b) {
      _everyone(b, (k) {
        final hiu = b.one('enemy');
        b.go(3);
        b.until(() => b.s.world!.ents.every((e) => e.kind != 'sink' || (e.cool <= 0 && e.wear < 0.05)), 'kertas timbul lagi');
        b.leap(4.8, 8);
        b.until(() => hiu.fy > 12.4, 'hiu menyelam', 3);
        b.leap(8.7, 12);
        b.leap(12.7, 16);
        b.leap(16.7, 19.6);
        b.go(21.5 - order.indexOf(k) * 0.9);
      }, ['raut', 'hapus', 'pustaka']);
      b.finish();
    },
    (b) {
      b.who('hapus');
      b.go(5);
      final ubur = b.one('enemy');
      b.until(() => ubur.fy > 10.85, 'ubur turun');
      b.bounce(ubur.cx - b.room.x0, 13);
      if (b.c.y + b.c.h > 8.1) fail('${b._where}: tidak sampai atas');
      b.go(16);
      b.until(() => b.one('lift').t > 0.9 && b.one('door').t > 0.9, 'jembatan dan pintu');
      for (final k in ['raut', 'pustaka']) {
        b.who(k);
        // The jelly still floats over the bridge: hop past on its head side.
        b.go(k == 'raut' ? 21.5 : 20.5, max: 12);
      }
      b.finish();
    },
    (b) {
      b.who('raut');
      b.go(4.5);
      b.face(1);
      b.skill1();
      b.leap(7.2, 9.6);
      b.go(10.45);
      b.face(1);
      b.skill2();
      b.go(9.5);
      b.face(-1);
      b.skill1();
      b.go(11.6, close: 0.05);
      b.face(1);
      b.skill2();
      b.go(9.5);
      b.who('hapus');
      b.go(8);
      b.who('pustaka');
      b.jump(10.5, max: 4);
      b.go(12.4);
      b.face(1);
      b.skill1();
      expect(b.c.pose, 'bridge');
      b.who('raut');
      b.go(19.5);
      b.who('hapus');
      b.go(18.5);
      b.who('pustaka');
      b.fold();
      b.go(12.5);
      b.jump(17.5, hold: true);
      b.finish();
    },
    (b) {
      b.who('hapus');
      _climbJellies(b);
      b.go(14.4);
      b.face(1);
      b.skill1();
      b.wait(0.3);
      b.go(19);
      b.until(() => b.one('door').t > 0.9, 'pintu terbuka');
      for (final k in ['raut', 'pustaka']) {
        b.who(k);
        b.go(k == 'raut' ? 24.4 : 23.6);
      }
      b.finish();
    },
  ],
  'kota': [
    (b) {
      // Hop over the lamp to keep the light on.
      _everyone(b, (k) {
        b.leap(4.5, 6.45);
        b.leap(6.8, 9.5);
        b.leap(10.4, 12.45);
        b.go(12.45 - 0.0);
        b.jump(k == 'raut' ? 15.4 : (k == 'hapus' ? 14.7 : 14.3), max: 3);
      });
      if (b.s.world!.lit) {
        b.who('pustaka');
        b.go(13.5);
      }
      expect(b.s.world!.lit, isFalse);
      _everyone(b, (k) {
        b.leap(15.7, 18.5);
        b.leap(19.6, 21.6);
        b.go(23.5 - order.indexOf(k) * 0.8);
      });
      b.finish();
    },
    (b) {
      // Darkness for the snake, Pustaka's glide, then light for the others.
      b.who('pustaka');
      b.go(5.5);
      expect(b.s.world!.lit, isFalse);
      b.go(11);
      b.leap(11.7, 17.8, hold: true);
      for (final k in ['raut', 'hapus']) {
        b.who(k);
        b.leap(4.5, 6.45);
        b.go(k == 'raut' ? 11.4 : 10.6);
      }
      expect(b.s.world!.lit, isFalse);
      b.who('pustaka');
      b.go(19.5);
      expect(b.s.world!.lit, isTrue);
      b.go(21.5);
      for (final k in ['raut', 'hapus']) {
        b.who(k);
        b.leap(11.7, 14.5);
        b.leap(15.6, 17.8);
      }
      b.finish();
    },
    (b) {
      // Every change of friend flips the lamp: an odd number of changes helps.
      void turn(String k, bool lit) {
        for (var i = 0; i < 6 && !(b.s.active == k && b.s.world!.lit == lit); i++) {
          b.step((x) => x.swap = true);
          b.wait(0.1);
        }
        expect((b.s.active, b.s.world!.lit), (k, lit));
      }

      for (final (i, k) in order.indexed) {
        turn(k, false);
        b.leap(4.7, 7.5);
        b.leap(8.6, 10.7);
        b.go(13.0 - i * 0.9);
      }
      for (final (i, k) in order.indexed) {
        turn(k, true);
        b.leap(13.7, 16.5);
        b.leap(17.6, 19.7);
        b.go(22.5 - i * 0.9);
      }
      b.finish();
    },
    (b) {
      b.who('raut');
      b.leap(4.5, 6.45);
      b.leap(6.7, 9);
      b.leap(9.6, 11.7);
      b.go(14);
      b.who('hapus');
      b.leap(4.5, 6.45);
      b.leap(6.7, 9);
      b.leap(9.6, 11.7);
      b.jump(14, max: 3);
      b.until(() => b.one('door').t > 0.9, 'pintu terbuka');
      b.who('pustaka');
      b.go(5.5);
      expect(b.s.world!.lit, isFalse);
      b.leap(6.8, 11.7, hold: true);
      b.go(12.3);
      b.jump(15.4, hold: true, max: 5);
      b.go(22);
      for (final k in ['hapus', 'raut']) {
        b.who(k);
        b.go(k == 'raut' ? 23.4 : 22.8);
      }
      b.finish();
    },
  ],
  'laci': [
    (b) {
      _everyone(b, (k) {
        for (final (i, (edge, x)) in [(5.75, 8.0), (8.8, 11.0), (11.8, 14.0)].indexed) {
          final d = b.one('plat', i);
          b.until(() => rhythmOn(b.s, d) && rhythmLeft(b.s, d) > (i == 0 ? 2.2 : 1), 'laci ${i + 1} terbuka');
          b.leap(edge, x);
        }
        b.jump(16);
        b.go(24.5 - order.indexOf(k) * 0.8);
      });
      b.finish();
    },
    (b) {
      b.who('raut');
      b.go(4.5, close: 0.1);
      b.face(1);
      b.skill1();
      b.wait(0.3);
      b.go(9.4);
      b.who('hapus');
      b.go(7.6);
      b.jump(9.4);
      b.jump(11.6);
      b.go(11.9);
      b.until(() => b.one('door', 0).t > 0.9 && b.one('door', 1).t > 0.9, 'dua pintu');
      b.who('pustaka');
      b.go(7.6);
      b.jump(9.4);
      b.jump(10.5);
      b.go(20);
      for (final k in ['raut', 'hapus']) {
        b.who(k);
        b.go(k == 'raut' ? 22 : 21.2);
      }
      b.finish();
    },
    (b) {
      b.who('pustaka');
      b.leap(4.4, 9.3);
      b.go(9.4);
      b.who('hapus');
      b.go(2);
      b.who('raut');
      b.go(4.2);
      b.jump(5.9);
      expect(b.svc.said, contains('Jungkit!'));
      b.until(() => b.ch('pustaka').onGround, 'Pustaka mendarat', 4);
      expect(b.ch('pustaka').y + b.ch('pustaka').h, closeTo(6, 0.1));
      b.who('pustaka');
      b.leap(13.7, 23.7, hold: true);
      b.go(26);
      b.until(() => b.one('lift').t > 0.9, 'jembatan turun');
      for (final k in ['raut', 'hapus']) {
        b.who(k);
        b.go(k == 'raut' ? 24.6 : 23.6, max: 20);
      }
      b.finish();
    },
    (b) {
      b.who('raut');
      b.go(6);
      for (final k in ['hapus', 'pustaka']) {
        b.who(k);
        b.leap(4.0, 8.0);
        b.go(k == 'hapus' ? 12.6 : 11.5);
      }
      b.who('raut');
      b.until(() => b.one('door').t > 0.9, 'pintu terbuka');
      b.go(10.4);
      b.who('hapus');
      _machine(b, 25.6);
      b.who('pustaka');
      _machine(b, 24.9 + 1.4);
      b.who('raut');
      b.jump(12.4);
      _machine(b, 26.9);
      b.finish();
    },
  ],
  'akhir': [
    (b) {
      b.who('raut');
      for (final (from, to) in [(4.8, 7.0), (7.7, 11.0), (11.7, 15.0), (15.7, 17.0)]) {
        b.leap(from, to);
      }
      b.go(20);
      b.who('hapus');
      for (final (from, to) in [(4.8, 8.5), (8.7, 12.5), (12.8, 16.7)]) {
        b.leap(from, to);
      }
      b.go(19);
      b.who('pustaka');
      b.leap(4.8, 9, hold: true);
      b.leap(9.7, 13, hold: true);
      b.leap(13.7, 16.8, hold: true);
      b.finish();
    },
    (b) {
      void pair(String x, String y, double at) {
        for (final (i, k) in [x, y].indexed) {
          b.who(k);
          b.go(at + 0.5 + i * 1.0 - 0.0);
        }
      }

      pair('hapus', 'pustaka', 10);
      b.who('raut');
      b.until(() => b.one('door', 0).t > 0.9, 'pintu kuning');
      b.go(12.9);
      b.who('pustaka');
      b.go(13.2);
      b.who('raut');
      b.go(16.5);
      b.who('pustaka');
      b.go(17.4);
      b.until(() => b.one('door', 1).t > 0.9, 'pintu merah muda');
      b.who('hapus');
      b.leap(15.6, 18.7);
      b.who('raut');
      b.go(22.5);
      b.who('hapus');
      b.go(23.4);
      b.until(() => b.one('door', 2).t > 0.9, 'pintu toska');
      b.who('pustaka');
      b.leap(21.6, 25);
      b.finish();
    },
    (b) {
      // Pink: from Raut's head. Teal: off Hapus. Yellow: a stair of pages.
      b.who('raut');
      b.go(6.3);
      b.who('hapus');
      b.go(4.7);
      b.jump(6.3);
      b.jump(7.6);
      b.until(() => b.svc.said.any((t) => t.startsWith('Krayon ditemukan')), 'krayon merah muda');
      b.go(11.4);
      b.who('pustaka');
      b.go(9.9);
      b.bounce(11.4, 14);
      if (b.c.y + b.c.h > 7.1) fail('${b._where}: tidak sampai krayon toska');
      b.go(14.4);
      b.go(16);
      b.who('pustaka');
      b.go(17.5);
      b.face(1);
      b.skill1();
      expect(b.c.pose, 'stairs');
      b.who('raut');
      b.go(16.6);
      b.jump(17.6);
      b.jump(18.6);
      b.go(19.4);
      b.until(() => b.one('door').t > 0.9, 'pintu berwarna');
      b.go(25);
      b.who('pustaka');
      b.fold();
      b.jump(18.6);
      b.go(24);
      b.who('hapus');
      b.go(17.4);
      b.jump(18.6);
      b.go(23.5);
      b.who('raut');
      b.finish();
    },
    (b) {
      b.who('raut');
      b.go(8.6);
      b.who('hapus');
      b.go(9.5);
      b.until(() => b.one('door', 0).t > 0.9, 'pintu toska');
      b.who('pustaka');
      b.go(7.4);
      b.who('hapus');
      b.go(12.3);
      b.who('raut');
      b.go(7.3 + 1.2);
      b.who('pustaka');
      b.jump(10.0, hold: true);
      b.go(10.6);
      b.bounce(12.3, 20, hold: true);
      if (b.c.y + b.c.h > 8.1) fail('${b._where}: tidak sampai atas');
      b.go(23);
      b.until(() => b.one('door', 1).t > 0.9, 'pintu bawah');
      b.who('hapus');
      b.leap(12.7, 16);
      b.leap(16.6, 19.6);
      b.go(27.6);
      b.who('raut');
      b.leap(12.7, 16);
      b.leap(16.6, 19.6);
      b.go(28.4);
      b.finish();
    },
  ],
};

/// Up both jellies of the shaft in Danau Tinta, onto the high shelf.
void _climbJellies(Bot b) {
  final low = b.one('enemy', 0), high = b.one('enemy', 1);
  b.go(4);
  b.until(() => low.fy > 10.85, 'ubur bawah turun');
  b.bounce(low.cx - b.room.x0, 9);
  b.go(9.8);
  b.until(() => high.fy > 6, 'ubur atas turun');
  b.bounce(high.cx - b.room.x0, 14);
  if (b.c.y + b.c.h > 3.1) fail('${b._where}: tidak sampai rak atas');
}

/// The two drawers and the stapler of Mesin Laci, then stop at [x].
void _machine(Bot b, double x) {
  b.go(13.3);
  final d1 = b.one('plat', 0), d2 = b.one('plat', 1), jaw = b.one('enemy');
  b.until(() => rhythmOn(b.s, d1) && rhythmLeft(b.s, d1) > 1.5, 'laci 1');
  b.leap(13.7, 16);
  b.until(() => rhythmOn(b.s, d2) && rhythmLeft(b.s, d2) > 1.2 || !rhythmOn(b.s, d1), 'laci 2', 4);
  b.leap(16.7, 19);
  b.leap(19.6, 21.6);
  b.until(() => rhythmOn(b.s, jaw), 'rahang membuka', 4);
  b.until(() => !rhythmOn(b.s, jaw), 'rahang menutup', 4);
  b.go(x);
}

/// Holding right and hammering jump with one friend, then calling the others:
/// a room this passes is not a puzzle.
bool _mashed(String area, int n, String who) {
  final b = Bot(area, n)..who(who);
  try {
    for (var f = 0; f < 60 * 25 && !b.solved; f++) {
      b.step((i) => i
        ..mx = 1
        ..jumpHeld = f % 90 < 70
        ..jump = f % 18 == 0
        ..call = f % 30 == 0);
    }
  } on TestFailure {
    return false;
  }
  return b.solved;
}

void main() {
  test('tidak ada ruang yang selesai hanya dengan lari dan lompat', () {
    final easy = [
      for (final area in nextAreas)
        for (var n = 0; n < roomsPerArea; n++)
          for (final who in order)
            if (_mashed(area, n, who)) '$area ${n + 1} oleh $who',
    ];
    expect(easy, isEmpty);
  });

  test('pintu dunia baru terbuka berurutan dan kemajuannya tersimpan', () {
    final b = Bot('gurun', 0);
    scripts['gurun']![0](b);
    final save = SaveData.fromJson(b.s.save.toJson())!;
    expect(save.quest, {'gurun': 1});
    expect(nextAreaOpen(save, 'gurun'), isTrue);
    expect(nextAreaOpen(save, 'danau'), isFalse);
    expect(resumeSpot(save, 'gurun')!.x, greaterThan(b.room.x1));
    save.quest['gurun'] = roomsPerArea;
    expect(nextAreaOpen(save, 'danau'), isTrue);
    expect(resumeSpot(save, 'gurun'), isNull);
    expect(SaveData().toJson().containsKey('quest'), isFalse);
  });

  for (final area in nextAreas) {
    for (var n = 0; n < roomsPerArea; n++) {
      for (final upgraded in [false, true]) {
        test('$area ${n + 1} bisa diselesaikan${upgraded ? ' dengan semua kemampuan' : ''}', () {
          final b = Bot(area, n, upgraded: upgraded);
          scripts[area]![n](b);
          expect(b.solved, isTrue);
        });
      }
    }
  }
}
