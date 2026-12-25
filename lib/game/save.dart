// What one save slot remembers. Same JSON shape as the original game.

class AreaSave {
  AreaSave({List<String>? removed, List<(int, int)>? mounds}) : removed = removed ?? [], mounds = mounds ?? [];
  final List<String> removed;
  final List<(int, int)> mounds;
}

class Checkpoint {
  const Checkpoint(this.area, this.x, this.y);
  final String area;
  final double x, y;
}

class SaveData {
  String area = 'kampung';
  Checkpoint? checkpoint;
  bool introDone = false;
  Map<String, bool> met = {'raut': true, 'hapus': false, 'pustaka': false};
  int gems = 0;
  Map<String, bool> abilities = {'tangki': false, 'sisiBiru': false, 'halaman': false};
  List<String> pages = [];
  List<String> warga = [];
  List<String> stickers = [];
  Map<String, String?> equip = {'raut': null, 'hapus': null, 'pustaka': null};
  Map<String, AreaSave> areas = {};
  List<String> bosses = [];
  double playTime = 0;
  Map<String, dynamic> tower = {};

  /// Puzzle rooms solved per second chapter area.
  Map<String, int> quest = {};

  Map<String, dynamic> toJson() => {
    'version': 1,
    'area': area,
    'checkpoint': checkpoint == null ? null : {'area': checkpoint!.area, 'x': checkpoint!.x, 'y': checkpoint!.y},
    'introDone': introDone,
    'met': {...met},
    'gems': gems,
    'abilities': {...abilities},
    'pages': [...pages],
    'warga': [...warga],
    'stickers': [...stickers],
    'equip': {...equip},
    'areas': {
      for (final a in areas.entries)
        a.key: {
          'removed': [...a.value.removed],
          'mounds': [for (final m in a.value.mounds) [m.$1, m.$2]],
        },
    },
    'bosses': [...bosses],
    'playTime': playTime,
    if (tower.isNotEmpty) 'tower': tower,
    if (quest.isNotEmpty) 'quest': {...quest},
  };

  /// Returns null for anything that is not a version 1 save.
  static SaveData? fromJson(Object? raw) {
    if (raw is! Map || raw['version'] != 1) return null;
    final s = SaveData();
    List<String> strings(String k) => [for (final v in (raw[k] as List? ?? const [])) v as String];
    s.area = raw['area'] as String? ?? s.area;
    final cp = raw['checkpoint'];
    if (cp is Map) s.checkpoint = Checkpoint(cp['area'] as String, (cp['x'] as num).toDouble(), (cp['y'] as num).toDouble());
    s.introDone = raw['introDone'] == true;
    s.met.addAll({for (final e in (raw['met'] as Map? ?? const {}).entries) e.key as String: e.value == true});
    s.gems = (raw['gems'] as num? ?? 0).toInt();
    s.abilities.addAll({for (final e in (raw['abilities'] as Map? ?? const {}).entries) e.key as String: e.value == true});
    s.pages = strings('pages');
    s.warga = strings('warga');
    s.stickers = strings('stickers');
    s.equip.addAll({for (final e in (raw['equip'] as Map? ?? const {}).entries) e.key as String: e.value as String?});
    for (final e in (raw['areas'] as Map? ?? const {}).entries) {
      final v = e.value as Map;
      s.areas[e.key as String] = AreaSave(
        removed: [for (final r in v['removed'] as List) r as String],
        mounds: [for (final m in v['mounds'] as List) ((m[0] as num).toInt(), (m[1] as num).toInt())],
      );
    }
    s.bosses = strings('bosses');
    final tower = raw['tower'];
    if (tower is Map) s.tower = _copyTower(tower);
    s.quest = {for (final e in (raw['quest'] as Map? ?? const {}).entries) e.key as String: (e.value as num).toInt()};
    s.playTime = (raw['playTime'] as num? ?? 0).toDouble();
    return s;
  }

  static Map<String, dynamic> _copyTower(Map source) => {
    for (final entry in source.entries)
      if (entry.key is String) entry.key as String: entry.value is Map
          ? _copyTower(entry.value as Map) : entry.value,
  };

  SaveData clone() => fromJson(toJson())!;
}
