import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:mejaraya/game/config.dart' show charDefs, order;
import 'package:mejaraya/game/save.dart';
import 'package:mejaraya/game/tower.dart';

void main() {
  test('relay uses the previous hero and refills on a normal ledge', () {
    final run = TowerRun(tower: 0, seed: 1);
    run.jump();
    run.update(.03);
    run.relay();
    expect(run.hero, 1);
    expect(run.steps.single.hero, 0);
    expect(run.relayLeft, 0);
    run.relay();
    expect(run.hero, 1);
    run
      ..y = .05
      ..vy = -5
      ..x = 4;
    run.update(.02);
    expect(run.grounded, true);
    expect(run.relayLeft, 1);
  });

  test('upgrades and lamp platforms are active from the first jump', () {
    final run = TowerRun(tower: 2, seed: 1, upgrades: 2);
    final light = TowerLedge(0, 0, 1, LedgeKind.light);
    final dark = TowerLedge(0, 0, 1, LedgeKind.dark);
    expect(run.solid(light), true);
    expect(run.relayLeft, 2);
    run.jump();
    run.relay();
    expect(run.solid(light), false);
    expect(run.solid(dark), true);
    run.relay();
    expect(run.hero, 2);
    expect(run.relayLeft, 0);
  });

  test('all finite towers have reachable mandatory vertical gaps', () {
    for (var i = 0; i < towerNames.length; i++) {
      final run = TowerRun(tower: i, seed: 3407 + i * 19);
      final main = run.ledges
          .where(
            (ledge) => {
              LedgeKind.plain,
              LedgeKind.checkpoint,
              LedgeKind.boss,
            }.contains(ledge.kind),
          )
          .toList();
      expect(main.last.y, run.length);
      expect(run.length, inInclusiveRange(110, 170));
      for (var j = 1; j < main.length; j++) {
        expect(main[j].y - main[j - 1].y, lessThanOrEqualTo(2.5));
      }
    }
  });

  test('daily tower layout is reproducible for the same date seed', () {
    final a = TowerRun(tower: 0, seed: 20261224, endless: true);
    final b = TowerRun(tower: 0, seed: 20261224, endless: true);
    expect(
      a.ledges.map((l) => (l.x, l.y, l.kind)),
      b.ledges.map((l) => (l.x, l.y, l.kind)),
    );
    expect(a.themeAt(51), 1);
    expect(a.themeAt(101), 2);
  });

  test('tower checkpoint survives a v1 save round trip', () {
    final original = TowerRun(tower: 0, seed: 1);
    final spot = original.ledges.firstWhere(
      (l) => l.kind == LedgeKind.checkpoint && l.y > 0,
    );
    original
      ..grounded = false
      ..x = 4
      ..y = spot.y + .02
      ..vy = -4;
    original.update(.02);
    expect(original.checkpoint, spot.y);
    final data = SaveData()..tower['checkpoint:0'] = original.checkpointJson();
    final restored = SaveData.fromJson(data.toJson())!;
    (data.tower['checkpoint:0'] as Map)['hero'] = 2;
    final newRun = TowerRun(tower: 0, seed: 1);
    newRun.restoreCheckpoint(restored.tower['checkpoint:0'] as Map);
    expect(newRun.y, spot.y);
    expect(newRun.hero, 0);
    expect(SaveData.fromJson({'version': 1})!.tower, isEmpty);
  });

  test('each boss can finish through its tower-specific hit condition', () {
    for (var tower = 0; tower < 5; tower++) {
      final run = TowerRun(tower: tower, seed: 1, relaxed: true);
      for (var hit = 0; hit < 3; hit++) {
        run
          ..time = (hit + 1) * 3.6
          ..height = run.length
          ..x = 4
          ..y = run.length + .22
          ..grounded = false
          ..vy = 6
          ..invincible = 0
          ..hero = 0
          ..lit = true
          ..slammed = false;
        switch (tower) {
          case 0:
            run.steps.add(RelayStep(0, 4, run.length - 1.40)..age = .55);
          case 1:
            break;
          case 2:
            run
              ..lit = false
              ..slammed = true
              ..vy = -12;
          case 3:
            run
              ..y = run.length + .01
              ..grounded = true
              ..vy = -2;
          case 4:
            run.hero = hit;
        }
        run.update(.03);
        expect(run.bossHits, hit + 1, reason: towerNames[tower]);
      }
      expect(run.finished, true, reason: towerNames[tower]);
    }
  });

  test('a player can climb every tower from the desk to the boss', () {
    for (var tower = 0; tower < 5; tower++) {
      TowerRun start() => TowerRun(tower: tower, seed: 3407 + tower * 19, upgrades: tower);
      var run = start();
      var tries = 1;
      var (top, hurt) = _climb(run, tries);
      // Out of hearts: go on from the last flag, like the game offers.
      while (run.failed && tries < 6) {
        final flag = run.checkpointJson();
        run = start()..restoreCheckpoint(flag);
        final (t, h) = _climb(run, ++tries);
        (top, hurt) = (t, hurt + h);
      }
      expect(top, greaterThan(run.length - 6), reason: '${towerNames[tower]} after $tries tries');
      // ignore: avoid_print
      print('${towerNames[tower]}: ${run.length} m in ${run.time.toStringAsFixed(0)} s (medal: ${run.par.toStringAsFixed(0)} s), $tries tries, hurt $hurt times, ${run.gems} gems');
    }
  });

  test('balloons lift and chests pay once', () {
    final run = TowerRun(tower: 0, seed: 1);
    final balloon = run.toys.firstWhere((t) => t.kind == TowerToyKind.balloon);
    run
      ..grounded = false
      ..x = balloon.x
      ..y = balloon.y - .45
      ..vy = -1;
    run.update(.016);
    expect(run.vy, greaterThan(10));
    expect(balloon.ready(run.time), false);
    expect(balloon.ready(run.time + 4), true);
    final chest = run.toys.firstWhere((t) => t.kind == TowerToyKind.chest);
    final gems = run.gems;
    for (var i = 0; i < 2; i++) {
      run
        ..x = chest.x
        ..y = chest.y + .02
        ..vy = 0;
      run.update(.016);
    }
    expect(run.gems, gems + 5);
    expect(chest.ready(run.time + 1000), false);
  });
}

/// Climbs like a patient player: jumps when the arc ends on a higher ledge
/// and no enemy is in the way.
(double, int) _climb(TowerRun run, int seed) {
  const dt = 1 / 60;
  var hurt = 0;
  var bold = false;
  final dice = math.Random(seed);
  var (best, since) = (0.0, 0.0);
  while (!run.failed && run.height < run.length - 5.9 && run.time < 600) {
    if (run.grounded) {
      // Hapus jumps highest, so he does the climbing.
      if (run.hero != 1) run.relay();
      // Three quick relays flip the lamp and give the turn back to Hapus.
      // In the city it keeps the light off, where everything sleeps.
      if (run.theme == 2 && run.lit && run.hero == 1) {
        for (var i = 0; i < 3; i++) {
          run.relay();
        }
      }
      final stay = _landing(run, 0, bold);
      final leap = _landing(run, math.sqrt(32 * charDefs[order[run.hero]]!.jump), bold);
      final blocked = stay == -50 && leap > run.y - .5; // hop over an enemy
      // Going round in circles is broken by jumping at another moment.
      if (bold && dice.nextInt(12) > 0) {
        // wait
      } else if (leap > run.y + .5 || blocked || stay < run.y - .1 && leap > stay) {
        run.jump();
      }
    } else if (bold && run.hero == 1 && run.vy < 1 && run.relayLeft > 0) {
      run.relay(); // passing the ribbon at the top throws the next one higher
    }
    if (run.height > best + .1) {
      (best, since) = (run.height, run.time);
      bold = false;
    }
    if (run.time - since > 8) {
      since = run.time;
      bold = !bold; // no safe way up: take a risk
    }
    final before = run.invincible;
    run.update(dt);
    if (run.invincible > before) hurt++;
  }
  return (run.height, hurt);
}

/// Where a jump with speed [vy] would come down, stepping like the game does.
double _landing(TowerRun run, double vy, bool bold) {
  final now = run.time;
  var (x, y, v, dir) = (run.x, run.y, vy, run.direction);
  try {
    for (var i = 0; i < 180; i++) {
      run.time += 1 / 60;
      final wind = run.theme == 0 && run.wind > 2.25 ? 1.2 : 0;
      x += (dir * 3.5 + wind) / 60;
      if (x < .33 || x > 7.67) dir = x < 4 ? 1 : -1;
      final old = y;
      v -= 16 / 60;
      y += v / 60;
      for (final e in run.enemies) {
        if (!bold && !e.defeated && (e.theme != 2 || run.lit) && (x - run.enemyX(e)).abs() < .7 && (y - run.enemyY(e)).abs() < .8) return -50;
      }
      if (v > 0) continue;
      for (final l in run.ledges) {
        if (!run.solid(l) || x < l.x - .1 || x > l.x + l.width + .1 || old + .035 < l.y || y > l.y) continue;
        // Standing on: only the edge matters, look a little further.
        if (vy == 0 && i < 20) {
          y = l.y;
          v = 0;
          break;
        }
        // Coming down right in front of an enemy leaves no room to hop.
        final trap = !bold && run.enemies.any((e) => !e.defeated && (e.theme != 2 || run.lit) && (run.enemyY(e) - l.y).abs() < .8 && (run.enemyX(e) - x) * dir > 0 && (run.enemyX(e) - x) * dir < 1.2);
        return trap ? -50 : l.y;
      }
    }
  } finally {
    run.time = now;
  }
  return -100;
}
