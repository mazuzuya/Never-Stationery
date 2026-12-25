// The run's state: the trio, camera, effects and everything the HUD reads.
import 'config.dart';
import 'physics.dart';
import 'save.dart';
import 'world.dart';

class OneShot {
  OneShot(this.anim, this.lock);
  final String anim;
  final bool lock;
  double t = 0;
}

class CharAction {
  CharAction(this.type, this.need, {this.target, this.t = 0, this.pose = ''});
  final String type;
  final Ent? target;
  final double need;
  final String pose;
  double t;
  bool done = false;
}

class Bridge extends Box {
  Bridge(super.x, super.y, super.w, super.h, {required this.home, required this.face});
  final double home;
  final int face;
}

class Char extends Body {
  Char(this.key, double fx, double fy)
    : safeX = fx,
      safeY = fy,
      super(fx - charDefs[key]!.w / 2, fy - charDefs[key]!.h, charDefs[key]!.w, charDefs[key]!.h);

  @override
  final String key;
  int face = 1;
  bool onGround = false;
  Solid? support;
  String mode = 'rest'; // active | rest | follow
  double animT = 0;
  String? baseAnim;
  OneShot? oneShot;
  int shavings = 0;
  int size = 0;
  String pose = 'stand'; // stand | bridge | stairs
  Bridge? bridge;
  List<Box>? stairs;
  double bridgeLoad = 0;
  bool stepAnim = false;
  double glideT = 0;
  double wetT = 0;
  bool wetWarned = false;
  bool gliding = false;
  CharAction? action;
  double safeX, safeY;
  double coyote = 0;
  double launchVx = 0;
  double dx = 0;
  double windVx = 0;
  String? bubble;
  double bubbleT = 0;
  bool braced = false;
  bool blocked = false;
  bool onSwitch = false;

  double get center => x + w / 2;
  int get footRow => (y + h).round();
  int get weight => key == 'raut' ? charDefs['raut']!.baseWeight + shavings : 1;
}

class Fx {
  Fx(this.name, this.x, this.y, this.size);
  final String name;
  final double x, y, size;
  double t = 0;
}

class Shot {
  Shot(this.x, this.y, this.vx);
  double x, y, vx;
  bool friendly = false;
  double life = 3.5;
}

class Wave {
  Wave(this.x, this.y, this.vx);
  double x;
  final double y, vx;
  double life = 3;
  final Set<String> hit = {};
}

class Cutscene {
  int step = 0;
  double t = 0;
}

class Camera {
  double x = 0, y = 0, swapT = 0;
  bool snap = true;
}

class Tune {
  double speed = 1, jump = 1, gravity = 1, bounce = 1, bridgeLoad = 1, zoom = 1, shake = 1;
}

class Settings {
  bool music = true;
  bool sfx = true;
  bool haptics = true;
  int? lastSlot;

  Map<String, dynamic> toJson() => {'music': music, 'sfx': sfx, 'haptics': haptics, 'lastSlot': lastSlot};

  void merge(Map<dynamic, dynamic> j) {
    music = j['music'] as bool? ?? music;
    sfx = j['sfx'] as bool? ?? sfx;
    haptics = j['haptics'] as bool? ?? haptics;
    lastSlot = (j['lastSlot'] as num?)?.toInt() ?? lastSlot;
  }
}

class GameState {
  bool ready = false;
  String? screen = 'title';
  List<SaveData?> slots = [null, null, null];
  int? slot;
  final Settings settings = Settings();
  SaveData save = SaveData();
  World? world;
  String? areaId;
  Map<String, Char> chars = {};
  List<String> party = ['raut'];
  String active = 'raut';
  String followMode = 'rest';
  int hearts = maxHearts;
  double invT = 0;
  double defeatT = 0;
  final Camera cam = Camera();
  List<Fx> fx = [];
  List<Shot> shots = [];
  List<Wave> waves = [];
  List<Solid> solids = [];
  Ent? prompt;
  String hint = '';
  double hintT = 0;
  Set<String> hintsSeen = {};
  String toastMsg = '';
  double toastT = 0;
  Cutscene? cutscene;
  List<String> removedHere = [];
  List<(int, int)> moundsHere = [];
  double time = 0;
  double shake = 0;
  ({String area, String? ability})? reward;
  bool showHitboxes = false;

  /// Counts area changes, so the UI can play its arrival card.
  int arrivals = 0;

  /// True while the arrival card shows; small messages wait behind it.
  bool arriving = false;

  /// The latest celebration; [bannerSeq] changes with each new one.
  ({String title, String sub, String icon}) banner = (title: '', sub: '', icon: 'page');
  int bannerSeq = 0;

  /// Seconds since the lamps last changed.
  double lampT = 9;

  /// Real seconds of slow motion left, for the last hit on a boss.
  double slowT = 0;
  final Tune tune = Tune();
}

/// One frame of player intent.
class InputFrame {
  double mx = 0, my = 0;
  bool jumpHeld = false, jump = false, s1 = false, s2 = false, swap = false, follow = false;
  bool call = false, reset = false, interact = false, pause = false, tap = false;
  String? select;
}

/// What the rules may ask of the outside world.
abstract class Services {
  void sfx(String name, {String? char, double rate = 1, double vol = 1});
  void stopLoop(String name);
  void music(int index);
  void haptic(List<int> pattern);
  void toast(String text);
  void persist();
  void showScreen(String? id);
}
