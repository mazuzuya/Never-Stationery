import 'dart:math' as math;

import 'config.dart' show charDefs, order;

const towerNames = [
  'Gurun Kipas',
  'Danau Tinta',
  'Kota Lampu',
  'Kolong Laci',
  'Halaman Terakhir',
];
const towerSlugs = ['gurun', 'danau', 'kota', 'laci', 'akhir'];
const towerBosses = [
  'Ratu Kipas',
  'Gurita Stabilo',
  'Raja Lampu',
  'Monster Laci',
  'Kusut Raksasa',
];
const towerRewards = [
  'Pita Panjang',
  'Sampul Anti Air',
  'Karet Super',
  'Kotak Baja',
];
const towerResidents = [
  'Kancing',
  'Kelereng Biru',
  'Baterai',
  'Prangko',
  'Lonceng',
  'Benang',
];
const towerStory = [
  'Di balik kardus, Raut menemukan sketsa pertama Naya. Naya menulis bahwa ia masih mencarinya.',
  'Tinta membuka pesan kedua. Naya menyimpan tempat untuk gambar yang belum selesai.',
  'Cahaya lampu memperlihatkan garis-garis yang pernah Naya coba sambungkan.',
  'Di laci terakhir, trio menemukan halaman yang bisa melengkapi tubuh Kusut.',
  'Trio melengkapi tiga garis terakhir. Kusut pulang ke Kampung dan menjaga Menara Tanpa Ujung.',
];

enum LedgeKind {
  plain,
  ribbon,
  fragile,
  absorb,
  light,
  dark,
  drawer,
  color,
  checkpoint,
  boss,
}

class TowerLedge {
  TowerLedge(
    this.x,
    this.y,
    this.width,
    this.kind, {
    this.color = 0,
    this.gem = false,
  }) : originalGem = gem;
  final double x, y, width;
  final LedgeKind kind;
  final int color;
  final bool originalGem;
  bool gem, spent = false;
  double wear = 0;
}

class TowerEnemy {
  TowerEnemy(this.x, this.y, this.theme, this.variant);
  final double x, y;
  final int theme, variant;
  double? defeatedAt;
  bool get defeated => defeatedAt != null;
}

enum TowerToyKind { balloon, chest }

/// Things beside the route: a balloon lifts whoever grabs it and grows back,
/// a chest at some checkpoints holds gems.
class TowerToy {
  TowerToy(this.kind, this.x, this.y);
  final TowerToyKind kind;
  final double x, y;
  double usedAt = -100;
  bool ready(double time) => time - usedAt > (kind == TowerToyKind.chest ? double.infinity : 3.5) || usedAt < 0;
}

class RelayStep {
  RelayStep(this.hero, this.x, this.y);
  final int hero;
  double x, y, age = 0;
}

class TowerRun {
  TowerRun({
    required this.tower,
    required int seed,
    this.endless = false,
    this.relaxed = false,
    this.upgrades = 0,
  }) : _random = math.Random(seed) {
    ledges.add(TowerLedge(0, 0, 8, LedgeKind.checkpoint));
    relayLeft = relayCapacity;
    _generate();
  }

  final int tower, upgrades;
  final bool endless, relaxed;
  final math.Random _random;
  final ledges = <TowerLedge>[];
  final enemies = <TowerEnemy>[];
  final steps = <RelayStep>[];
  final toys = <TowerToy>[];
  double x = 4,
      y = 0,
      vx = 0,
      vy = 0,
      time = 0,
      height = 0,
      checkpoint = 0,
      checkpointX = 4;
  double flood = -10,
      invincible = 0,
      jumpBuffer = 0,
      coyote = 0,
      wallHold = 0,
      wet = 0,
      delayedX = 4;
  double _generated = 0, _nextCheckpoint = 18, _hurtAt = -10;
  double relayAt = -10, turnAt = -10, bossHitAt = -10;
  bool _floodStarted = false;
  static const _fallGravity = 16.0;
  double _jumpTo(double altitude) => math.sqrt(2 * _fallGravity * altitude);
  bool _arenaBuilt = false;
  int _checkpoints = 0;
  final checkedGems = <int>{};
  final collectedGems = <int>{};
  int checkpointGems = 0, checkpointHero = 0;
  double checkpointTime = 0;
  bool get allGems =>
      collectedGems.length == ledges.where((ledge) => ledge.originalGem).length;
  bool get danger => chasing && y - flood < 6;

  void restoreCheckpoint(Map snapshot) {
    final altitude = (snapshot['y'] as num?)?.toDouble() ?? 0;
    if (endless || altitude <= 0) return;
    final spot = ledges
        .where(
          (ledge) =>
              ledge.kind == LedgeKind.checkpoint &&
              (ledge.y - altitude).abs() < .01,
        )
        .firstOrNull;
    if (spot == null) return;
    checkpoint = y = height = spot.y;
    checkpointX = x = ((snapshot['x'] as num?)?.toDouble() ?? 4).clamp(
      .33,
      7.67,
    );
    checkpointHero = hero = (snapshot['hero'] as int? ?? 0).clamp(0, 2);
    checkpointTime = time = (snapshot['time'] as num?)?.toDouble() ?? 0;
    checkpointGems = gems = snapshot['gems'] as int? ?? 0;
    checkedGems.addAll((snapshot['collected'] as List? ?? []).whereType<int>());
    collectedGems.addAll(checkedGems);
    for (final index in collectedGems) {
      if (index >= 0 && index < ledges.length) ledges[index].gem = false;
    }
    flood = y - 12;
    for (final toy in toys) {
      if (toy.kind == TowerToyKind.chest && toy.y <= y + .01) toy.usedAt = 0;
    }
  }

  Map<String, dynamic> checkpointJson() => {
    'y': checkpoint,
    'x': checkpointX,
    'hero': checkpointHero,
    'time': checkpointTime,
    'gems': checkpointGems,
    'collected': checkedGems.toList(),
  };
  final _trail = <({double time, double x})>[];
  int hero = 0,
      direction = 1,
      hearts = 3,
      relayLeft = 1,
      gems = 0,
      combo = 0,
      bestCombo = 0,
      bossHits = 0;
  bool grounded = true,
      lit = true,
      finished = false,
      failed = false,
      jumpHeld = false,
      slammed = false,
      bossStunned = false;
  bool get chasing => endless
      ? height >= 20
      : height >= length - 22 && checkpoint < length - 7.5;
  double get length => 120.0 + tower * 12;

  /// Finishing faster than this earns the stopwatch medal.
  double get par => length * 1.8;
  int get nextHero => (hero + 1) % 3;
  int get score => height.floor() + bestCombo * 5 + gems * 3;
  int get relayCapacity => upgrades >= 1 ? 2 : 1;
  int get theme => endless ? (height ~/ 50) % 5 : tower;
  double get beat => time % 1.8;
  double get wind => time % 3;
  bool get bossActive => !endless && height >= length - 6 && bossHits < 3;

  int themeAt(double altitude) => endless ? (altitude ~/ 50) % 5 : tower;

  void _generate() {
    const chunks = [
      [2.2, 3.5, 4.8, 4.0, 2.7, 3.6],
      [4.4, 5.1, 3.9, 2.6, 3.4, 4.5],
      [3.0, 4.1, 5.2, 4.2, 3.0, 2.4],
      [5.0, 3.9, 2.8, 3.9, 5.0, 4.3],
      [2.4, 2.4, 3.6, 5.2, 5.4, 4.2],
      [4.0, 2.6, 4.9, 3.1, 5.3, 4.0],
      [5.3, 4.6, 3.4, 2.3, 3.2, 4.4],
      [3.6, 5.0, 5.4, 4.4, 2.9, 2.3],
    ];
    final target = endless ? height + 34 : length;
    while (_generated < target) {
      final chunkIndex = endless
          ? _random.nextInt(chunks.length)
          : _generated < 60
          ? ((_generated ~/ 10) + tower * 2) % 4
          : ((_generated ~/ 10) + tower * 3) % chunks.length;
      final chunk = chunks[chunkIndex];
      for (
        var i = 0;
        i < chunk.length && (endless || _generated < target);
        i++
      ) {
        final difficulty = endless ? (_generated ~/ 100).clamp(0, 4) : tower;
        _generated += i == 4 ? 1.8 + difficulty * .09 : 1.45 + difficulty * .09;
        if (!endless) _generated = math.min(_generated, length);
        final t = themeAt(_generated);
        final arena = !endless && !_arenaBuilt && _generated >= length - 7.5;
        if (arena) _arenaBuilt = true;
        final regularCheckpoint =
            _generated >= _nextCheckpoint &&
            (endless || _generated < length - 8);
        final isCheckpoint = arena || regularCheckpoint;
        final isBoss = !endless && _generated >= length - 6;
        final early = !endless && _generated < 7;
        final center = early ? 4.0 : chunk[i];
        final width = isCheckpoint || isBoss
            ? 8.0
            : early
            ? 5.6
            : 3.7 - difficulty * .12;
        final left = isCheckpoint || isBoss
            ? 0.0
            : (center - width / 2).clamp(0.2, 8 - width - .2);
        ledges.add(
          TowerLedge(
            left,
            _generated,
            width,
            isCheckpoint
                ? LedgeKind.checkpoint
                : isBoss
                ? LedgeKind.boss
                : LedgeKind.plain,
            gem: !isCheckpoint && !isBoss && i.isEven,
          ),
        );
        if (regularCheckpoint) {
          _nextCheckpoint += 18;
          if ((++_checkpoints).isEven) {
            toys.add(TowerToy(TowerToyKind.chest, center > 4 ? 1.1 : 6.9, _generated));
          }
        }
        if (i == 2 && !isCheckpoint && _generated > 12 && (endless || _generated < length - 14)) {
          toys.add(TowerToy(TowerToyKind.balloon, center > 4 ? 1.3 : 6.7, _generated + 1.3));
        }
        if (!isCheckpoint && !isBoss && i.isOdd) {
          final side = center > 4 ? .12 : 6.55;
          final kind = switch (t) {
            0 => LedgeKind.fragile,
            1 => LedgeKind.absorb,
            2 => i == 1 ? LedgeKind.light : LedgeKind.dark,
            3 => LedgeKind.drawer,
            _ => LedgeKind.color,
          };
          ledges.add(
            TowerLedge(
              side,
              _generated + (i == 5 ? 2.85 : .75),
              1.32,
              kind,
              color: _random.nextInt(3),
              gem: true,
            ),
          );
          if (i == 3) {
            ledges.add(
              TowerLedge(side, _generated + 1.35, 1.0, LedgeKind.ribbon),
            );
          }
        }
        if (i == 3 && _generated > 8 && !isBoss) {
          enemies.add(
            TowerEnemy(center, _generated + .28, t, _random.nextInt(2)),
          );
        }
      }
    }
  }

  bool solid(TowerLedge ledge) =>
      !ledge.spent &&
      switch (ledge.kind) {
        LedgeKind.ribbon => false,
        LedgeKind.light => lit,
        LedgeKind.dark => !lit,
        LedgeKind.drawer => beat < 1.15,
        LedgeKind.color => hero == ledge.color,
        LedgeKind.boss when !endless && tower == 1 && ledge.y < length - .25 =>
          beat < (ledge.y > length - 3 ? 1.0 : 1.5),
        LedgeKind.boss
            when !endless &&
                tower == 3 &&
                ledge.y > length - 2 &&
                ledge.y < length - .25 =>
          beat < 1.25,
        _ => true,
      };

  double enemyX(TowerEnemy enemy) {
    if (enemy.theme == 4 && enemy.variant == 0) return delayedX;
    if (enemy.theme == 2 && enemy.variant == 0) {
      return lit ? 4 + math.sin(time * 3) * 2 : enemy.x;
    }
    return (enemy.x +
            math.sin(time * (enemy.variant == 0 ? 2 : 3) + enemy.y) *
                (enemy.variant == 0 ? 0.65 : 1.2))
        .clamp(.4, 7.6);
  }

  double enemyY(TowerEnemy enemy) =>
      enemy.y +
      switch (enemy.theme) {
        0 when enemy.variant == 1 => .55 + math.sin(time * 4) * .3,
        1 =>
          enemy.variant == 0
              ? .5 + math.sin(time * 3) * .5
              : math.max(0, math.sin(time * 2.5)) * 1.4,
        3 when enemy.variant == 1 => -((time + enemy.y) % 1.3) * .5,
        _ => 0.0,
      };

  void jump() {
    if (finished || failed) return;
    jumpHeld = true;
    if (grounded || coyote > 0) {
      _launch();
    } else if (hero == 0 && !slammed && vy < 4) {
      slammed = true;
      vy = -12;
    } else if (hero == 1 && (x < .8 || x > 7.2) && wallHold == 0) {
      wallHold = .09;
      direction = x < 4 ? 1 : -1;
      vy = 0;
    } else {
      jumpBuffer = .12;
    }
  }

  void release() {
    jumpHeld = false;
    if (vy > 3 && !grounded) vy *= .63;
  }

  void _launch() {
    vy = _jumpTo(charDefs[order[hero]]!.jump);
    grounded = false;
    coyote = 0;
    jumpBuffer = 0;
    slammed = false;
  }

  void relay() {
    if (finished || failed || (!grounded && relayLeft == 0)) return;
    final previous = hero;
    hero = nextHero;
    if (theme == 2) lit = !lit;
    relayAt = time;
    if (grounded) return;
    relayLeft--;
    steps.add(RelayStep(previous, x, y));
    vy = _jumpTo([2.2, upgrades >= 3 ? 5.15 : 4.15, 1.3][previous]);
    slammed = false;
    bestCombo = math.max(bestCombo, ++combo);
    if (combo > 1) gems++;
  }

  void _damage() {
    if (invincible > 0) return;
    invincible = 1.4;
    _hurtAt = time;
    if (!relaxed) hearts--;
    if (hearts <= 0) {
      failed = true;
      return;
    }
    y = math.max(y, flood + .6);
    vy = 8;
    grounded = false;
  }

  void _land(TowerLedge ledge) {
    y = ledge.y;
    vy = 0;
    grounded = true;
    combo = 0;
    relayLeft = relayCapacity;
    if (ledge.gem) {
      ledge.gem = false;
      if (!endless) collectedGems.add(ledges.indexOf(ledge));
      gems++;
    }
    if (ledge.kind == LedgeKind.checkpoint && ledge.y > checkpoint) {
      checkpoint = ledge.y;
      checkpointX = x;
      checkpointHero = hero;
      checkpointGems = gems;
      checkpointTime = time;
      checkedGems
        ..clear()
        ..addAll(collectedGems);
      hearts = 3;
    }
    if (jumpBuffer > 0) _launch();
  }

  void update(double dt) {
    if (finished || failed || dt <= 0) return;
    time += dt;
    invincible = math.max(0, invincible - dt);
    jumpBuffer = math.max(0, jumpBuffer - dt);
    wet = math.max(0, wet - dt);
    _trail.add((time: time, x: x));
    while (_trail.length > 1 && _trail[1].time < time - 1) {
      _trail.removeAt(0);
    }
    delayedX = _trail.first.x;
    final force = theme == 0 && wind > 2.25 ? [0.0, 1.2, 3.3][hero] : 0.0;
    vx = direction * [3.05, 3.5, 2.9][hero] + force;
    if (wallHold > 0) {
      wallHold = math.max(0, wallHold - dt);
      if (wallHold == 0) vy = 8.4;
    } else {
      x += vx * dt;
      if (x < .33 || x > 7.67) {
        direction = x < 4 ? 1 : -1;
        turnAt = time;
        x = x.clamp(.33, 7.67);
      }
    }
    final oldY = y;
    final wasGrounded = grounded;
    grounded = false;
    final gliding =
        hero == 2 && jumpHeld && vy < 0 && (wet == 0 || upgrades >= 2);
    if (wallHold == 0) vy -= dt * (gliding ? 5 : _fallGravity);
    if (gliding) vy = math.max(-2.2, vy);
    y += vy * dt;
    for (final step in steps) {
      step.age += dt;
      if (step.hero == 0) {
        final previousY = step.y;
        step.y -= step.age * 7 * dt;
        if (bossActive &&
            tower == 0 &&
            (step.x - 4).abs() < 1.55 &&
            previousY >= length - 1.45 &&
            step.y <= length - 1.45) {
          bossStunned = true;
        }
        if (upgrades >= 4) {
          for (final ledge in ledges) {
            if (ledge.kind == LedgeKind.fragile &&
                (ledge.y - step.y).abs() < .35 &&
                step.x >= ledge.x &&
                step.x <= ledge.x + ledge.width) {
              ledge.spent = true;
            }
          }
        }
      }
    }
    steps.removeWhere((step) => step.age > (step.hero == 2 ? 1.5 : .75));
    if (vy <= 0) {
      TowerLedge? landing;
      for (final ledge in ledges) {
        if (!solid(ledge) ||
            x < ledge.x - .19 ||
            x > ledge.x + ledge.width + .19 ||
            oldY + .035 < ledge.y ||
            y > ledge.y) {
          continue;
        }
        if (slammed && ledge.kind == LedgeKind.fragile) {
          ledge.spent = true;
          continue;
        }
        if (landing == null || ledge.y > landing.y) landing = ledge;
      }
      RelayStep? support;
      for (final step in steps) {
        if (step.age < .12 ||
            oldY < step.y ||
            y > step.y ||
            (x - step.x).abs() > (step.hero == 2 ? 1.5 : .55)) {
          continue;
        }
        if ((landing == null || step.y > landing.y) &&
            (support == null || step.y > support.y)) {
          support = step;
        }
      }
      if (support != null) {
        y = support.y;
        vy = support.hero == 1 ? _jumpTo(upgrades >= 3 ? 5.15 : 4.15) : 0;
        grounded = support.hero != 1;
      } else if (landing != null) {
        _land(landing);
        if (landing.kind == LedgeKind.absorb) {
          wet = 2;
          landing.wear += dt * (hero == 0 ? 2 : 1);
          if (landing.wear >= 2) landing.spent = true;
        }
      }
    }
    if (grounded) {
      coyote = .10;
    } else {
      coyote = math.max(0, coyote - dt);
      if (wasGrounded) coyote = .10;
    }
    for (final ledge in ledges) {
      if (ledge.kind == LedgeKind.ribbon &&
          !ledge.spent &&
          (ledge.y - y).abs() < .62 &&
          x > ledge.x - .25 &&
          x < ledge.x + ledge.width + .25) {
        ledge.spent = true;
        relayLeft = relayCapacity;
      }
    }
    for (final toy in toys) {
      if (!toy.ready(time) || (x - toy.x).abs() > .6 || (y + .45 - toy.y - (toy.kind == TowerToyKind.chest ? .4 : 0)).abs() > .75) {
        continue;
      }
      toy.usedAt = time;
      if (toy.kind == TowerToyKind.chest) {
        gems += 5;
      } else {
        vy = _jumpTo(4.4);
        grounded = false;
        slammed = false;
        coyote = 0;
        relayLeft = relayCapacity;
      }
    }
    for (final enemy in enemies) {
      if (enemy.defeated ||
          (x - enemyX(enemy)).abs() > .54 ||
          (y - enemyY(enemy)).abs() > .63) {
        continue;
      }
      if (vy < 0 &&
          (slammed ||
              (enemy.theme == 1 && enemy.variant == 0) ||
              (enemy.theme == 3 && enemy.variant == 0 && beat < .75))) {
        if (slammed) enemy.defeatedAt = time;
        vy = 7;
      } else if (enemy.theme != 2 || lit) {
        // In the dark the moths sleep and the plugs have no power.
        if (enemy.theme == 0 && enemy.variant == 1) {
          x = (x + direction * .5).clamp(.3, 7.7);
        }
        if (enemy.theme == 4 && enemy.variant == 1) {
          for (final ledge in ledges) {
            if (ledge.kind == LedgeKind.color && (ledge.y - y).abs() < 1.3) {
              ledge.spent = true;
            }
          }
        }
        _damage();
      }
    }
    height = math.max(height, y);
    if (chasing) {
      if (!_floodStarted) {
        _floodStarted = true;
        flood = height - 8;
      }
      final gap = y - flood;
      flood +=
          dt *
          // Towers with a top have an even chase; the endless one speeds up.
          (endless ? 1.2 + (time / 90).clamp(0, 1) : 1.2 + tower * .05) *
          (gap > 9
              ? 1.2
              : gap < 3
              ? 0.75
              : 1) *
          (relaxed ? 0.6 : 1);
      for (final ledge in ledges) {
        if (ledge.y < flood && ledge.y > checkpoint) ledge.spent = true;
      }
      if (y < flood) {
        final hurt = invincible <= 0;
        _damage();
        if (hurt) flood -= 3; // a lost heart buys some room
      }
    }
    if (y < checkpoint - 7) {
      if (endless && !relaxed) {
        failed = true;
        return;
      }
      _damage();
      x = checkpointX;
      y = checkpoint;
      vy = 0;
      flood = y - 9;
      for (final ledge in ledges) {
        if (ledge.y >= checkpoint &&
            ledge.kind != LedgeKind.ribbon &&
            ledge.kind != LedgeKind.absorb) {
          ledge.spent = false;
        }
      }
    }
    if (bossActive) _boss(oldY);
    if (!endless && bossHits >= 3 && y >= length - .2) finished = true;
    if (endless) {
      _generate();
      ledges.removeWhere((ledge) => ledge.y < checkpoint - 10);
      enemies.removeWhere((enemy) => enemy.y < checkpoint - 10);
      toys.removeWhere((toy) => toy.y < checkpoint - 10);
    }
  }

  void _boss(double oldY) {
    final close = (x - 4).abs() < 1.25 && y >= length - 1.85 && y < length + 2;
    final beatOpen = beat < .8;
    if (tower == 0 && !bossStunned && y > length - 5) {
      x = (x + (4 - x).sign * (wind < 1.5 ? 0.035 : -.025)).clamp(.33, 7.67);
    }
    final hit =
        close &&
        switch (tower) {
          0 => bossStunned && vy > 0,
          1 => vy > 0 && beatOpen,
          2 => !lit && slammed && oldY > y,
          3 => beatOpen && grounded,
          _ => hero == bossHits && vy > 0,
        };
    if (hit && time - _hurtAt > .35 && invincible < .8) {
      bossHits++;
      bossHitAt = time;
      bossStunned = false;
      invincible = 1.2;
      vy = 7;
    } else if (close &&
        invincible == 0 &&
        (tower == 2 ? lit : !beatOpen) &&
        tower != 4) {
      _damage();
    }
  }
}
