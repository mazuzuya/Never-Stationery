// Plays the game's sounds. The files in assets/audio are synthesized by
// tool/gen_audio.dart from the original game's Web Audio recipes.
import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

abstract class GameAudio {
  Future<void> init();
  void sfx(String name, {String? char, double rate = 1, double vol = 1});
  void stopLoop(String name);
  void music(int index);

  /// Applies switches and volumes; null keeps the current value.
  void configure({bool? music, bool? sfx, double? musicVol, double? sfxVol});

  /// Browsers only allow sound after a tap.
  void unlock();
  void suspend();
  void resume();
  void dispose();
}

class SilentAudio implements GameAudio {
  @override
  Future<void> init() async {}
  @override
  void sfx(String name, {String? char, double rate = 1, double vol = 1}) {}
  @override
  void stopLoop(String name) {}
  @override
  void music(int index) {}
  @override
  void configure({bool? music, bool? sfx, double? musicVol, double? sfxVol}) {}
  @override
  void unlock() {}
  @override
  void suspend() {}
  @override
  void resume() {}
  @override
  void dispose() {}
}

const _loops = {'grind', 'rub'};
const _perCharacter = {'jump', 'land', 'hurt', 'swap'};

/// Every one-shot file, and how many copies may overlap.
const Map<String, int> _files = {
  'jump_raut': 1, 'jump_hapus': 1, 'jump_pustaka': 1, 'land_raut': 1, 'land_hapus': 1, 'land_pustaka': 1,
  'hurt_raut': 1, 'hurt_hapus': 1, 'hurt_pustaka': 1, 'swap_raut': 1, 'swap_hapus': 1, 'swap_pustaka': 1,
  'boing_80': 1, 'boing_95': 1, 'boing_110': 1, 'boing_125': 1, 'boing_160': 1, 'click_80': 1, 'click_100': 2,
  'crunch': 2, 'erase': 1, 'flip': 1, 'flap': 1, 'snapwind': 1, 'slap': 1, 'pour': 1, 'crumbs': 1, 'grow': 1,
  'gem': 2, 'door': 1, 'splash': 1, 'lose': 1, 'jingle': 1, 'save': 1, 'nope': 1, 'ribbon': 1, 'charge': 1,
  'punch': 1, 'clank': 1, 'chomp': 1, 'buzz': 1, 'scratch': 1, 'rumble': 1, 'thud': 1, 'bosshit': 1, 'pop': 1,
};

class DeviceAudio implements GameAudio {
  final Map<String, List<AudioPlayer>> _sfx = {};
  final Map<String, int> _turn = {};
  final Map<String, AudioPlayer> _loopPlayers = {};
  final Set<String> _looping = {};
  final AudioPlayer _music = AudioPlayer();
  bool _ready = false;
  bool _suspended = false;
  bool _musicOn = true;
  bool _sfxOn = true;
  double _musicVol = 0.4;
  double _sfxVol = 0.9;
  int _track = -1;
  int _wanted = 0;

  /// Sound is optional: a failing player must never stop the game.
  void _guard(Future<void> Function() job) => unawaited(job().catchError((Object e) => debugPrint('[audio] $e')));

  @override
  Future<void> init() async {
    try {
      final context = AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build();
      await AudioPlayer.global.setAudioContext(context);
      await _music.setAudioContext(context); // it existed before the default was set
      await _music.setReleaseMode(ReleaseMode.loop);
      Future<AudioPlayer> load(String file, ReleaseMode mode) async {
        final p = AudioPlayer();
        await p.setPlayerMode(PlayerMode.lowLatency);
        await p.setReleaseMode(mode);
        await p.setSource(AssetSource('audio/$file.wav'));
        return p;
      }

      await Future.wait([
        for (final e in _files.entries)
          () async {
            _sfx[e.key] = [for (var i = 0; i < e.value; i++) await load(e.key, ReleaseMode.stop)];
          }(),
        for (final l in _loops)
          () async {
            _loopPlayers[l] = await load(l, ReleaseMode.loop);
          }(),
      ]);
      _ready = true;
      _syncMusic();
    } catch (e) {
      debugPrint('[audio] unavailable: $e');
    }
  }

  @override
  void sfx(String name, {String? char, double rate = 1, double vol = 1}) {
    if (!_ready || !_sfxOn || _suspended) return;
    if (_loops.contains(name)) {
      if (!_looping.add(name)) return;
      final p = _loopPlayers[name]!;
      _guard(() async {
        await p.setVolume(_sfxVol);
        await p.resume();
      });
      return;
    }
    final String file;
    if (_perCharacter.contains(name)) {
      file = '${name}_${char ?? 'pustaka'}';
    } else if (name == 'boing' || name == 'click') {
      file = '${name}_${(rate * 100).round()}';
    } else {
      file = name == 'victory' ? 'jingle' : name;
    }
    final players = _sfx[file];
    if (players == null) return;
    final turn = _turn[file] = ((_turn[file] ?? -1) + 1) % players.length;
    final p = players[turn];
    _guard(() async {
      await p.stop();
      await p.setVolume((_sfxVol * vol).clamp(0, 1));
      await p.resume();
    });
  }

  @override
  void stopLoop(String name) {
    if (_looping.remove(name)) _guard(() => _loopPlayers[name]!.stop());
  }

  @override
  void music(int index) {
    _wanted = index;
    _syncMusic();
  }

  void _syncMusic() {
    if (!_ready) return;
    if (!_musicOn || _suspended) {
      _guard(_music.pause);
      return;
    }
    if (_wanted == _track) {
      _guard(() async {
        await _music.setVolume(_musicVol);
        await _music.resume();
      });
      return;
    }
    _track = _wanted;
    final file = AssetSource('audio/music_$_track.wav');
    _guard(() => _music.play(file, volume: _musicVol));
  }

  @override
  void configure({bool? music, bool? sfx, double? musicVol, double? sfxVol}) {
    _musicOn = music ?? _musicOn;
    _sfxOn = sfx ?? _sfxOn;
    _musicVol = musicVol ?? _musicVol;
    _sfxVol = sfxVol ?? _sfxVol;
    if (!_sfxOn) _loops.forEach(stopLoop);
    _syncMusic();
  }

  @override
  void unlock() {
    if (kIsWeb && _ready && _music.state != PlayerState.playing) {
      _track = -1;
      _syncMusic();
    }
  }

  @override
  void suspend() {
    _suspended = true;
    _loops.forEach(stopLoop);
    _syncMusic();
  }

  @override
  void resume() {
    _suspended = false;
    _syncMusic();
  }

  @override
  void dispose() {
    for (final p in [_music, ..._loopPlayers.values, ..._sfx.values.expand((l) => l)]) {
      _guard(p.dispose);
    }
  }
}
