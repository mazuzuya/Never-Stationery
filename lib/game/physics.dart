// Axis-separated AABB collision against the tile grid and the entity solids
// the sim rebuilds each frame. Bodies are in tiles (top-left origin).
import 'config.dart';
import 'world.dart';

class Box {
  Box(this.x, this.y, this.w, this.h);
  double x, y, w, h;
}

/// A collision rect for this frame. [ref] is the entity or character behind it.
class Solid extends Box {
  Solid(super.x, super.y, super.w, super.h, this.kind, {this.oneWay = false, this.ref, this.only});
  final String kind;
  final bool oneWay;
  final Object? ref;

  /// Coloured things only stop the friend whose colour they carry.
  final String? only;
}

abstract class Body extends Box {
  Body(super.x, super.y, super.w, super.h);
  double vx = 0;
  double vy = 0;
  String get key;
}

int tileAt(World world, int x, int y) {
  if (x < 0 || x >= world.w) return tWood;
  if (y < 0 || y >= world.h) return 0;
  return world.tiles[y * world.w + x];
}

void setTile(World world, int x, int y, int v) {
  if (x >= 0 && x < world.w && y >= 0 && y < world.h) world.tiles[y * world.w + x] = v;
}

bool isBlock(int t) => t == tWood || t == tMound;

bool overlaps(Box a, Box b) => a.x < b.x + b.w && a.x + a.w > b.x && a.y < b.y + b.h && a.y + a.h > b.y;

List<Solid> _gather(World world, Box body, List<Solid> extra, Object? self) {
  final out = <Solid>[];
  final x0 = body.x.floor() - 1;
  final x1 = (body.x + body.w).floor() + 1;
  final y0 = body.y.floor() - 1;
  final y1 = (body.y + body.h).floor() + 1;
  for (var y = y0; y <= y1; y++) {
    for (var x = x0; x <= x1; x++) {
      final t = tileAt(world, x, y);
      if (isBlock(t)) {
        out.add(Solid(x.toDouble(), y.toDouble(), 1, 1, 'tile'));
      } else if (t == tBeam) {
        out.add(Solid(x.toDouble(), y.toDouble(), 1, 0.3, 'tile'));
      } else if (t == tLedge) {
        out.add(Solid(x.toDouble(), y.toDouble(), 1, 0.2, 'tile', oneWay: true));
      }
    }
  }
  for (final r in extra) {
    if (self != null && identical(r.ref, self)) continue;
    if (r.only != null && !(self is Body && self.key == r.only)) continue;
    if (r.x > body.x + body.w + 1 || r.x + r.w < body.x - 1 || r.y > body.y + body.h + 1 || r.y + r.h < body.y - 1) continue;
    out.add(r);
  }
  return out;
}

Solid? blockedAt(World world, Box body, List<Solid> extra, Object? self) {
  for (final r in _gather(world, body, extra, self)) {
    if (!r.oneWay && overlaps(body, r)) return r;
  }
  return null;
}

class MoveResult {
  Solid? hitX;
  Solid? landed;
}

/// Moves a body by its velocity and returns contact info.
MoveResult moveBody(World world, Body body, double dt, List<Solid> extra, Object? self, {double stepUp = 0.55, bool grounded = false}) {
  final res = MoveResult();
  // Horizontal.
  final dx = body.vx * dt;
  if (dx != 0) {
    body.x += dx;
    for (final r in _gather(world, body, extra, self)) {
      if (r.oneWay || !overlaps(body, r)) continue;
      final rise = body.y + body.h - r.y;
      // Grounded bodies step up small ledges; falling bodies get corner forgiveness.
      final lift = grounded ? stepUp : (body.vy >= 0 ? 0.42 : 0.0);
      if (rise > 0 && rise <= lift) {
        final prevY = body.y;
        body.y = r.y - body.h - 0.001;
        if (blockedAt(world, body, extra, self) == null) continue;
        body.y = prevY;
      }
      if (dx > 0) {
        body.x = r.x - body.w - 0.0005;
      } else {
        body.x = r.x + r.w + 0.0005;
      }
      res.hitX = r;
      body.vx = 0;
    }
  }
  // Vertical.
  final prevBottom = body.y + body.h;
  final dy = body.vy * dt;
  body.y += dy;
  for (final r in _gather(world, body, extra, self)) {
    if (!overlaps(body, r)) continue;
    if (r.oneWay) {
      if (body.vy < 0 || prevBottom > r.y + 0.05) continue;
      body.y = r.y - body.h;
      res.landed = r;
      body.vy = 0;
      continue;
    }
    if (dy >= 0 && prevBottom <= r.y + 0.3) {
      body.y = r.y - body.h;
      res.landed = r;
      body.vy = 0;
    } else if (dy < 0) {
      body.y = r.y + r.h + 0.0005;
      body.vy = 0;
    } else {
      // Embedded sideways (e.g. a door closed on it): push up and out.
      body.y = r.y - body.h;
      res.landed = r;
      body.vy = 0;
    }
  }
  // Ground probe so standing still keeps contact.
  if (res.landed == null && body.vy >= 0) {
    final probe = Box(body.x, body.y + body.h, body.w, 0.04);
    for (final r in _gather(world, body, extra, self)) {
      if (!overlaps(probe, r)) continue;
      if ((r.y - (body.y + body.h)).abs() < 0.06) {
        res.landed = r;
        break;
      }
    }
  }
  return res;
}

bool inInk(World world, Box body) {
  final x0 = (body.x + 0.1).floor();
  final x1 = (body.x + body.w - 0.1).floor();
  final y = (body.y + body.h - 0.25).floor();
  for (var x = x0; x <= x1; x++) {
    if (tileAt(world, x, y) == tInk) return true;
  }
  return false;
}
