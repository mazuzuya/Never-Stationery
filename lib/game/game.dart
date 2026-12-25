// Never Stationery: ties the rules, input, audio and saving together. The page's
// ticker calls [frame]; game time only moves through its dt.
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio.dart';
import 'config.dart';
import 'input.dart';
import 'library.dart';
import 'save.dart';
import 'sim.dart';
import 'state.dart';

const _storeKey = 'meja_raya_state';

class Game implements Services {
  Game({GameAudio? audio}) : audio = audio ?? DeviceAudio();

  final GameState state = GameState();
  final GameInput input = GameInput();
  final GameAudio audio;
  Library? lib;

  /// Advances once per frame: repaints the canvas and refreshes the HUD.
  final ValueNotifier<int> tick = ValueNotifier(0);

  /// Advances when the open screen or its content changed.
  final ValueNotifier<int> ui = ValueNotifier(0);
  final ValueNotifier<double> loadProgress = ValueNotifier(0);
  final ValueNotifier<String?> loadError = ValueNotifier(null);

  SharedPreferences? _prefs;
  Timer? _saveTimer;
  bool _dirty = false;

  // ---------------------------------------------------------------- loading

  Future<void> boot({required double tilePx}) async {
    loadError.value = null;
    loadProgress.value = 0;
    try {
      await _loadTweaks();
      await _loadSaves();
      audio.configure(music: state.settings.music, sfx: state.settings.sfx);
      lib = await loadLibrary(tilePx: tilePx, onProgress: (p) => loadProgress.value = p);
      state.ready = true;
      audio.music(0);
      unawaited(audio.init());
      ui.value++;
    } catch (e, st) {
      debugPrint('[never-stationery] loading failed: $e\n$st');
      loadError.value = 'Gagal memuat. Ketuk untuk coba lagi.';
    }
  }

  Future<void> _loadTweaks() async {
    final t = jsonDecode(await rootBundle.loadString('assets/json/tweaks.json')) as Map<String, dynamic>;
    double v(String k) => ((t[k] as Map)['value'] as num).toDouble();
    state.tune
      ..speed = v('moveSpeed')
      ..jump = v('jumpScale')
      ..gravity = v('gravityScale')
      ..bounce = v('bounceScale')
      ..bridgeLoad = v('bridgeLoad')
      ..zoom = v('cameraZoom')
      ..shake = v('screenShake');
    state.showHitboxes = (t['showHitboxes'] as Map)['value'] == true;
    audio.configure(musicVol: v('musicVolume'), sfxVol: v('sfxVolume'));
  }

  Future<void> _loadSaves() async {
    // A broken save must not lock the player out of the game.
    try {
      _prefs = await SharedPreferences.getInstance();
      final text = _prefs!.getString(_storeKey);
      if (text == null) return;
      final raw = jsonDecode(text);
      if (raw is! Map || raw['version'] != 1 || raw['slots'] is! List) return;
      final slots = raw['slots'] as List;
      state.slots = [for (var i = 0; i < 3; i++) i < slots.length ? SaveData.fromJson(slots[i]) : null];
      if (raw['settings'] is Map) state.settings.merge(raw['settings'] as Map);
    } catch (e) {
      debugPrint('[never-stationery] could not read the save: $e');
    }
  }

  // ---------------------------------------------------------------- saving

  @override
  void persist() {
    final slot = state.slot;
    if (slot == null) return;
    // A checkpoint asks for this every frame you stand on it, so the copy and
    // the disk write are batched.
    _dirty = true;
    _saveTimer ??= Timer(const Duration(milliseconds: 400), flush);
  }

  /// Writes pending progress now.
  void flush() {
    _saveTimer?.cancel();
    _saveTimer = null;
    if (_dirty && state.slot != null) state.slots[state.slot!] = state.save.clone();
    _dirty = false;
    _store();
  }

  void _store() {
    final text = jsonEncode({'version': 1, 'slots': [for (final s in state.slots) s?.toJson()], 'settings': state.settings.toJson()});
    unawaited(_prefs?.setString(_storeKey, text).then((_) {}, onError: (Object e) => debugPrint('[never-stationery] save failed: $e')));
  }

  // ---------------------------------------------------------------- services for the rules

  @override
  void sfx(String name, {String? char, double rate = 1, double vol = 1}) => audio.sfx(name, char: char, rate: rate, vol: vol);
  @override
  void stopLoop(String name) => audio.stopLoop(name);
  @override
  void music(int index) {
    audio.music(index);
    if (index == 4) audio.sfx('rumble'); // a boss wakes
  }

  @override
  void haptic(List<int> pattern) {
    if (state.settings.haptics) unawaited(_vibrate(pattern));
  }

  /// Even entries are pulses, odd entries pauses, in milliseconds.
  Future<void> _vibrate(List<int> pattern) async {
    try {
      for (var i = 0; i < pattern.length; i++) {
        final ms = pattern[i];
        if (i.isEven) {
          await (ms <= 15 ? HapticFeedback.lightImpact() : (ms <= 25 ? HapticFeedback.mediumImpact() : HapticFeedback.heavyImpact()));
        }
        if (i < pattern.length - 1) await Future<void>.delayed(Duration(milliseconds: ms));
      }
    } catch (_) {
      // Not every device can vibrate.
    }
  }

  @override
  void toast(String text) {
    state.toastMsg = text;
    state.toastT = 2.4;
  }

  @override
  void showScreen(String? id) {
    if (id == null && state.world == null && state.ready) {
      continueGame();
      return;
    }
    state.screen = id;
    input.clear();
    audio.stopLoop('grind');
    audio.stopLoop('rub');
    ui.value++;
  }

  // ---------------------------------------------------------------- actions

  /// Continues the last slot played, or starts slot 1 fresh.
  void continueGame() {
    final last = state.settings.lastSlot;
    final hasLast = last != null && last >= 0 && last < 3 && state.slots[last] != null;
    playSlot(hasLast ? last : math.max(0, state.slots.indexWhere((s) => s != null)));
  }

  void playSlot(int i) {
    flush();
    state.slot = i;
    state.settings.lastSlot = i;
    state.save = state.slots[i]?.clone() ?? SaveData();
    state
      ..hearts = maxHearts
      ..active = 'raut'
      ..followMode = 'rest'
      ..removedHere = []
      ..moundsHere = [];
    final cp = state.save.checkpoint;
    enterArea(state, this, cp?.area ?? 'kampung', cp == null ? null : (x: cp.x, y: cp.y));
    showScreen(null);
    persist();
    flush();
  }

  void toTitle() {
    if (state.world != null) commitArea(state);
    persist();
    flush();
    state.world = null;
    audio.music(0);
    showScreen('title');
  }

  void deleteSlot(int i) {
    if (state.slot == i) {
      state.slot = null;
      _dirty = false;
    }
    state.slots[i] = null;
    _store();
    ui.value++;
  }

  void buySticker(String name, int price) {
    final sv = state.save;
    final who = state.active;
    if (sv.stickers.contains(name)) {
      sv.equip[who] = sv.equip[who] == name ? null : name;
    } else if (sv.gems >= price) {
      sv.gems -= price;
      sv.stickers.add(name);
      sv.equip[who] = name;
      audio.sfx('gem');
      haptic(const [15]);
    } else {
      toast('Berlian stiker belum cukup');
      audio.sfx('nope');
    }
    persist();
    ui.value++;
  }

  void toggleSetting(String k) {
    final st = state.settings;
    switch (k) {
      case 'music':
        st.music = !st.music;
      case 'sfx':
        st.sfx = !st.sfx;
      case 'haptics':
        st.haptics = !st.haptics;
    }
    audio.configure(music: st.music, sfx: st.sfx);
    _store();
    ui.value++;
  }

  void openPage(String area) {
    state.reward = (area: area, ability: null);
    showScreen('page');
  }

  /// Jumps to an area from the map.
  void travel(String id) {
    if (state.world == null || !canTravel(id)) return;
    commitArea(state);
    enterArea(state, this, id, resumeSpot(state.save, id));
    audio.sfx('flip');
    showScreen(null);
    persist();
  }

  bool canTravel(String id) {
    final sv = state.save;
    if (!sv.introDone || sv.met['pustaka'] != true) return false;
    return !(id == 'lorong' || nextAreas.contains(id)) || (sv.bosses.isNotEmpty && nextAreaOpen(sv, id));
  }

  /// Second chapter worlds bring their own pictures; the rules wait for them.
  bool get artReady => state.world == null || !state.world!.fresh || lib?.pack == state.world!.id;

  // ---------------------------------------------------------------- loop

  void frame(double dt) {
    if (!state.ready) return;
    final inp = input.snapshot();
    if (state.screen != null || state.world == null) return;
    if (!artReady) {
      unawaited(lib!.usePack(state.world!.id));
      tick.value++;
      return;
    }
    if (inp.pause) {
      showScreen('pause');
      return;
    }
    var step = math.min(dt, 1 / 30);
    if (state.slowT > 0) {
      state.slowT -= dt;
      step *= 0.3;
    }
    updateSim(state, inp, step, this);
    tick.value++;
  }

  void dispose() {
    flush();
    audio.dispose();
    tick.dispose();
    ui.dispose();
    loadProgress.dispose();
    loadError.dispose();
  }
}
