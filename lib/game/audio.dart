// Plays the game's sounds: the MP3 files in assets/audio. Replace any of them
// with a real recording under the same name; no code has to change.
import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

abstract class GameAudio {
  Future<void> init();
  void sfx(String name, {String? char, double rate = 1, double vol = 1});
  void stopLoop(String name);

  /// Marks a new scene: a different background track is picked at random.
  /// [index] is the original game's theme number and does not choose the file.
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

/// Background tracks are bgm_1.mp3 up to this number.
const bgmCount = 4;

/// Sounds that repeat until [GameAudio.stopLoop].
const loopSounds = {'grind', 'rub'};

/// Which file each event plays. Similar events share one file.
const Map<String, String> soundFiles = {
  'jump': 'jump',
  'land': 'land',
  'hurt': 'hurt',
  'swap': 'swap',
  'boing': 'boing',
  'click': 'click',
  'bosshit': 'hit', 'slap': 'hit', 'thud': 'hit', 'clank': 'hit',
  'punch': 'shoot',
  'pop': 'die',
  'crunch': 'crunch', 'chomp': 'crunch',
  'flap': 'whoosh', 'snapwind': 'whoosh', 'ribbon': 'whoosh', 'charge': 'whoosh',
  'erase': 'erase',
  'flip': 'flip',
  'scratch': 'scratch',
  'buzz': 'buzz',
  'rumble': 'rumble',
  'pour': 'pour',
  'splash': 'splash',
  'crumbs': 'crumbs',
  'grow': 'grow',
  'gem': 'coin',
  'jingle': 'reward',
  'victory': 'win',
  'lose': 'lose',
  'save': 'save',
  'door': 'door',
  'nope': 'nope',
};

/// Files that may overlap with themselves.
const _doubled = {'click', 'coin', 'crunch', 'hit'};

class DeviceAudio implements GameAudio {
  final Map<String, List<AudioPlayer>> _sfx = {};
  final Map<String, int> _turn = {};
  final Map<String, AudioPlayer> _loopPlayers = {};
  final Set<String> _looping = {};
  final AudioPlayer _music = AudioPlayer();
  final math.Random _random = math.Random();
  bool _ready = false;
  bool _suspended = false;
  bool _musicOn = true;
  bool _sfxOn = true;
  double _musicVol = 0.4;
  double _sfxVol = 0.9;
  int _track = 0; // the chosen bgm number, 0 before the first scene
  int _loaded = 0; // the one the player holds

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
        await p.setSource(AssetSource('audio/$file.mp3'));
        return p;
      }

      await Future.wait([
        for (final file in soundFiles.values.toSet())
          () async {
            _sfx[file] = [for (var i = 0; i < (_doubled.contains(file) ? 2 : 1); i++) await load(file, ReleaseMode.stop)];
          }(),
        for (final l in loopSounds)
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
    if (loopSounds.contains(name)) {
      if (!_looping.add(name)) return;
      final p = _loopPlayers[name]!;
      _guard(() async {
        await p.setVolume(_sfxVol);
        await p.resume();
      });
      return;
    }
    final file = soundFiles[name];
    final players = _sfx[file];
    if (file == null || players == null) return;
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
    // Any track but the one already chosen.
    var next = 1 + _random.nextInt(_track == 0 ? bgmCount : bgmCount - 1);
    if (_track != 0 && next >= _track) next++;
    _track = next;
    _syncMusic();
  }

  void _syncMusic() {
    if (!_ready || _track == 0) return;
    if (!_musicOn || _suspended) {
      _guard(_music.pause);
      return;
    }
    if (_track == _loaded) {
      _guard(() async {
        await _music.setVolume(_musicVol);
        await _music.resume();
      });
      return;
    }
    _loaded = _track;
    final file = AssetSource('audio/bgm_$_track.mp3');
    _guard(() => _music.play(file, volume: _musicVol));
  }

  @override
  void configure({bool? music, bool? sfx, double? musicVol, double? sfxVol}) {
    _musicOn = music ?? _musicOn;
    _sfxOn = sfx ?? _sfxOn;
    _musicVol = musicVol ?? _musicVol;
    _sfxVol = sfxVol ?? _sfxVol;
    if (!_sfxOn) loopSounds.forEach(stopLoop);
    _syncMusic();
  }

  @override
  void unlock() {
    if (kIsWeb && _ready && _music.state != PlayerState.playing) {
      _loaded = 0;
      _syncMusic();
    }
  }

  @override
  void suspend() {
    _suspended = true;
    loopSounds.forEach(stopLoop);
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
