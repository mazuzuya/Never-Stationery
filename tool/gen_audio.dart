// Synthesizes the old WAV sounds into old_audio_wav/ (the game now plays the
// MP3 files in assets/audio). The recipes (pitches, envelopes,
// filters, note patterns) are the original game's Web Audio ones.
// Run from the project root: dart run tool/gen_audio.dart
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

final _rand = math.Random(7);

class Track {
  const Track(this.bpm, this.root, this.scale, this.chords, this.seed);
  final int bpm, root, seed;
  final List<int> scale, chords;
}

const tracks = [
  Track(96, 53, [0, 2, 4, 7, 9], [0, -3, 5, 7], 3), // Kampung, F
  Track(104, 55, [0, 2, 4, 7, 9], [0, 5, -3, 7], 7), // Hutan, G
  Track(92, 50, [0, 2, 3, 7, 9], [0, -2, 3, 5], 11), // Lembah, D dorian-ish
  Track(100, 57, [0, 2, 4, 7, 9, 11], [0, 7, -3, 5], 5), // Tebing, A
  Track(132, 52, [0, 3, 5, 7, 10], [0, -4, -2, 3], 9), // Boss, E minor
];

double mtof(num m) => 440 * math.pow(2, (m - 69) / 12).toDouble();

List<int> makePattern(Track t) {
  var r = t.seed * 9301 + 49297;
  double rnd() => (r = (r * 9301 + 49297) % 233280) / 233280;
  return [
    for (var i = 0; i < 32; i++)
      if (i % 4 == 0 || rnd() < 0.42) (rnd() * t.scale.length).floor() + (rnd() < 0.3 ? t.scale.length : 0) else -1,
  ];
}

/// A mono buffer. With [wrap], anything past the end lands at the start, so
/// the buffer loops without a seam.
class Buf {
  Buf(double seconds, {this.rate = 44100, this.wrap = false}) : d = Float64List((seconds * rate).round());
  final int rate;
  final bool wrap;
  final Float64List d;

  void add(int i, double v) {
    if (wrap) {
      d[i % d.length] += v;
    } else if (i < d.length) {
      d[i] += v;
    }
  }
}

double _env(double t, double dur, double vol, double attack) {
  if (t < attack) return 0.0001 * math.pow(vol / 0.0001, t / attack);
  if (t < dur) return vol * math.pow(0.0001 / vol, (t - attack) / (dur - attack));
  return 0;
}

/// Band-limited oscillator sample at [phase] (in cycles).
double _osc(String type, double phase, double freq, int rate) {
  final p = 2 * math.pi * phase;
  if (type == 'sine') return math.sin(p);
  final top = math.min(40, (rate / 2 / freq).floor());
  var v = 0.0;
  for (var n = 1; n <= top; n++) {
    switch (type) {
      case 'triangle':
        if (n.isOdd) v += (n % 4 == 1 ? 1 : -1) * 8 / (math.pi * math.pi * n * n) * math.sin(n * p);
      case 'square':
        if (n.isOdd) v += 4 / (math.pi * n) * math.sin(n * p);
      case 'sawtooth':
        v += (n.isOdd ? 1 : -1) * 2 / (math.pi * n) * math.sin(n * p);
    }
  }
  return v;
}

void tone(Buf b, double freq, double dur, {String type = 'sine', double vol = 0.25, double slide = 0, double when = 0, double attack = 0.005}) {
  final start = (when * b.rate).round();
  var phase = 0.0;
  for (var i = 0; i < dur * b.rate; i++) {
    final t = i / b.rate;
    final f = slide == 0 ? freq : freq * math.pow(math.max(30, slide) / freq, t / dur);
    b.add(start + i, _osc(type, phase, f, b.rate) * _env(t, dur, vol, attack));
    phase += f / b.rate;
  }
}

void pluck(Buf b, double freq, double when, double dur, double vol, [double bright = 1]) {
  final start = (when * b.rate).round();
  for (var i = 0; i < dur * b.rate; i++) {
    final t = i / b.rate;
    final v = math.sin(2 * math.pi * freq * t) + 0.18 * bright * _osc('triangle', freq * 3.01 * t, freq * 3.01, b.rate);
    b.add(start + i, v * _env(t, dur, vol, 0.006));
  }
}

/// The Web Audio biquad: Q is linear for bandpass, decibels for the others.
class Biquad {
  Biquad(this.type, this.q, this.rate);
  final String type;
  final double q;
  final int rate;
  double _b0 = 0, _b1 = 0, _b2 = 0, _a1 = 0, _a2 = 0, _x1 = 0, _x2 = 0, _y1 = 0, _y2 = 0;

  void tune(double freq) {
    final w = 2 * math.pi * freq / rate;
    final c = math.cos(w);
    final alpha = math.sin(w) / (2 * (type == 'bandpass' ? q : math.pow(10, q / 20)));
    final a0 = 1 + alpha;
    switch (type) {
      case 'bandpass':
        _set(alpha, 0, -alpha);
      case 'lowpass':
        _set((1 - c) / 2, 1 - c, (1 - c) / 2);
      case 'highpass':
        _set((1 + c) / 2, -(1 + c), (1 + c) / 2);
    }
    _b0 /= a0;
    _b1 /= a0;
    _b2 /= a0;
    _a1 = -2 * c / a0;
    _a2 = (1 - alpha) / a0;
  }

  void _set(double b0, double b1, double b2) {
    _b0 = b0;
    _b1 = b1;
    _b2 = b2;
  }

  double step(double x) {
    final y = _b0 * x + _b1 * _x1 + _b2 * _x2 - _a1 * _y1 - _a2 * _y2;
    _x2 = _x1;
    _x1 = x;
    _y2 = _y1;
    return _y1 = y;
  }
}

void noise(Buf b, double dur, {String filter = 'bandpass', double freq = 1200, double q = 1, double vol = 0.25, double sweep = 0, double when = 0}) {
  final start = (when * b.rate).round();
  final f = Biquad(filter, q, b.rate)..tune(freq);
  for (var i = 0; i < dur * b.rate; i++) {
    final t = i / b.rate;
    if (sweep != 0 && i % 32 == 0) f.tune(freq * math.pow(sweep / freq, t / dur));
    b.add(start + i, f.step(_rand.nextDouble() * 2 - 1) * _env(t, dur, vol, 0.005));
  }
}

/// Two seconds of wobbling filtered noise that loops cleanly ([lfo] in whole Hz).
Buf loopNoise(double freq, int lfo, double vol) {
  final b = Buf(2);
  final src = [for (var i = 0; i < b.d.length; i++) _rand.nextDouble() * 2 - 1];
  final f = Biquad('bandpass', 2.5, b.rate)..tune(freq);
  src.forEach(f.step); // settle the filter so the end meets the start
  for (var i = 0; i < src.length; i++) {
    b.d[i] = f.step(src[i]) * vol * 0.5 * (1 + math.sin(2 * math.pi * lfo * i / b.rate));
  }
  return b;
}

Buf music(int index) {
  final tr = tracks[index];
  final boss = index == 4;
  final pattern = makePattern(tr);
  final stepDur = 60 / tr.bpm / 4;
  final b = Buf(stepDur * 64, rate: 32000, wrap: true);
  for (var step = 0; step < 64; step++) {
    final at = step * stepDur;
    final chordRoot = tr.root + tr.chords[(step ~/ 16) % tr.chords.length];
    final s16 = step % 16;
    final deg = pattern[step % pattern.length];
    if (deg >= 0) {
      final note = tr.root + 12 + tr.scale[deg % tr.scale.length] + (deg ~/ tr.scale.length) * 12;
      pluck(b, mtof(note), at, 0.7, boss ? 0.1 : 0.12);
    }
    if (s16 % 8 == 0) pluck(b, mtof(chordRoot - 12), at, 0.9, 0.16, 0.3);
    if (s16 % 4 == 2) pluck(b, mtof(chordRoot + 7), at, 0.35, 0.05, 0.6);
    if (s16.isOdd || boss) noise(b, 0.03, freq: 2600, q: 2, vol: boss ? 0.06 : 0.035, when: at);
    if (boss && s16 % 4 == 0) tone(b, 70, 0.12, vol: 0.2, slide: 40, when: at);
  }
  return b;
}

void main() {
  Directory('old_audio_wav').createSync(recursive: true);
  final out = <String, Buf>{};
  void make(String name, double seconds, void Function(Buf) draw) {
    final b = Buf(seconds + 0.02);
    draw(b);
    out[name] = b;
  }

  void plucks(Buf b, List<double> notes, double gap, double dur, double vol) {
    for (var i = 0; i < notes.length; i++) {
      pluck(b, notes[i], i * gap, dur, vol);
    }
  }

  const pitch = {'raut': 0.8, 'hapus': 1.25, 'pustaka': 1.05};
  const motif = {'raut': [0, 7], 'hapus': [-12, -5], 'pustaka': [7, 12]};
  for (final MapEntry(key: who, value: p) in pitch.entries) {
    make('jump_$who', 0.14, (b) => tone(b, 300 * p, 0.14, type: 'triangle', vol: 0.16, slide: 620 * p));
    make('land_$who', 0.12, (b) {
      tone(b, 140 * p, 0.12, vol: 0.22, slide: 60);
      noise(b, 0.06, filter: 'lowpass', freq: 900, vol: 0.08);
    });
    make('hurt_$who', 0.2, (b) => tone(b, 420 * p, 0.2, type: 'square', vol: 0.08, slide: 180 * p));
    make('swap_$who', 0.6, (b) {
      pluck(b, mtof(72 + motif[who]![0]), 0, 0.4, 0.22);
      pluck(b, mtof(72 + motif[who]![1]), 0.09, 0.5, 0.2);
      noise(b, 0.12, freq: 3000, vol: 0.06);
    });
  }
  for (final r in const [80, 95, 110, 125, 160]) {
    final rate = r / 100;
    make('boing_$r', 0.38, (b) {
      tone(b, 190 * rate, 0.38, vol: 0.3, slide: 560 * rate);
      tone(b, 380 * rate, 0.25, type: 'triangle', vol: 0.08, slide: 900 * rate);
    });
  }
  for (final r in const [80, 100]) {
    make('click_$r', 0.04, (b) => tone(b, 9.0 * r, 0.04, type: 'square', vol: 0.06));
  }
  make('crunch', 0.22, (b) {
    noise(b, 0.22, filter: 'lowpass', freq: 2200, sweep: 500, vol: 0.32);
    tone(b, 110, 0.1, vol: 0.15);
  });
  make('erase', 0.3, (b) => noise(b, 0.3, filter: 'highpass', freq: 1800, sweep: 5000, vol: 0.18));
  make('flip', 0.16, (b) {
    noise(b, 0.07, freq: 3200, q: 0.8, vol: 0.18);
    noise(b, 0.08, freq: 2600, q: 0.8, vol: 0.14, when: 0.08);
  });
  make('flap', 0.12, (b) => noise(b, 0.12, freq: 1800, q: 0.6, vol: 0.12));
  make('snapwind', 0.12, (b) => noise(b, 0.12, freq: 1400, q: 0.6, vol: 0.1, sweep: 3000));
  make('slap', 0.05, (b) {
    noise(b, 0.05, filter: 'highpass', freq: 1500, vol: 0.4);
    tone(b, 700, 0.05, type: 'square', vol: 0.06);
  });
  make('pour', 0.6, (b) => noise(b, 0.6, filter: 'lowpass', freq: 1400, sweep: 400, vol: 0.2));
  make('crumbs', 0.22, (b) {
    for (final (i, f) in const [1568.0, 2093.0, 2637.0].indexed) {
      tone(b, f, 0.12, vol: 0.07, when: i * 0.05);
    }
  });
  make('grow', 0.42, (b) => plucks(b, const [523, 659, 784], 0.06, 0.3, 0.16));
  make('gem', 0.28, (b) {
    tone(b, 1319, 0.12, vol: 0.12);
    tone(b, 1976, 0.22, vol: 0.1, when: 0.06);
  });
  make('door', 0.3, (b) {
    tone(b, 85, 0.3, type: 'sawtooth', vol: 0.06, slide: 60);
    noise(b, 0.25, filter: 'lowpass', freq: 500, vol: 0.12);
  });
  make('splash', 0.35, (b) {
    noise(b, 0.35, filter: 'lowpass', freq: 900, sweep: 200, vol: 0.3);
    tone(b, 420, 0.2, vol: 0.08, slide: 120);
  });
  make('lose', 0.82, (b) => plucks(b, const [392, 330, 262], 0.16, 0.5, 0.2));
  make('jingle', 0.97, (b) => plucks(b, const [523, 659, 784, 1047], 0.09, 0.7, 0.2));
  make('save', 0.7, (b) {
    pluck(b, 784, 0, 0.5, 0.18);
    pluck(b, 1175, 0.1, 0.6, 0.16);
  });
  make('nope', 0.18, (b) {
    tone(b, 220, 0.07, type: 'square', vol: 0.06);
    tone(b, 180, 0.09, type: 'square', vol: 0.06, when: 0.09);
  });
  make('ribbon', 0.35, (b) => noise(b, 0.35, freq: 600, sweep: 3200, q: 1.5, vol: 0.16));
  make('charge', 0.4, (b) => noise(b, 0.4, freq: 500, sweep: 1600, vol: 0.12));
  make('punch', 0.08, (b) {
    tone(b, 260, 0.08, type: 'square', vol: 0.08, slide: 120);
    noise(b, 0.05, filter: 'highpass', freq: 2500, vol: 0.15);
  });
  make('clank', 0.15, (b) {
    tone(b, 900, 0.15, type: 'square', vol: 0.05, slide: 700);
    noise(b, 0.08, filter: 'highpass', freq: 3000, vol: 0.2);
  });
  make('chomp', 0.24, (b) {
    noise(b, 0.12, filter: 'lowpass', freq: 1200, vol: 0.3);
    noise(b, 0.1, filter: 'lowpass', freq: 1000, vol: 0.25, when: 0.14);
  });
  make('buzz', 0.5, (b) => tone(b, 120, 0.5, type: 'sawtooth', vol: 0.04, slide: 160));
  make('scratch', 0.45, (b) => noise(b, 0.45, freq: 2200, q: 3, vol: 0.14, sweep: 900));
  make('rumble', 0.5, (b) => noise(b, 0.5, filter: 'lowpass', freq: 200, vol: 0.25));
  make('thud', 0.25, (b) {
    tone(b, 90, 0.25, vol: 0.35, slide: 40);
    noise(b, 0.15, filter: 'lowpass', freq: 400, vol: 0.2);
  });
  make('bosshit', 0.3, (b) {
    tone(b, 200, 0.3, type: 'square', vol: 0.1, slide: 80);
    noise(b, 0.25, filter: 'lowpass', freq: 1600, vol: 0.3);
  });
  make('pop', 0.1, (b) => tone(b, 600, 0.1, vol: 0.15, slide: 1200));
  out['grind'] = loopNoise(1100, 13, 0.32);
  out['rub'] = loopNoise(2600, 17, 0.26);
  for (var i = 0; i < tracks.length; i++) {
    out['music_$i'] = music(i);
  }

  var peak = 0.0;
  for (final e in out.entries) {
    peak = math.max(peak, e.value.d.fold(0.0, (m, v) => math.max(m, v.abs())));
    File('old_audio_wav/${e.key}.wav').writeAsBytesSync(wav(e.value));
  }
  stdout.writeln('${out.length} files, loudest peak ${peak.toStringAsFixed(2)}');
}

Uint8List wav(Buf b) {
  final n = b.d.length * 2;
  final h = ByteData(44 + n);
  void str(int at, String s) {
    for (var i = 0; i < s.length; i++) {
      h.setUint8(at + i, s.codeUnitAt(i));
    }
  }

  str(0, 'RIFF');
  h.setUint32(4, 36 + n, Endian.little);
  str(8, 'WAVEfmt ');
  h.setUint32(16, 16, Endian.little);
  h.setUint16(20, 1, Endian.little);
  h.setUint16(22, 1, Endian.little);
  h.setUint32(24, b.rate, Endian.little);
  h.setUint32(28, b.rate * 2, Endian.little);
  h.setUint16(32, 2, Endian.little);
  h.setUint16(34, 16, Endian.little);
  str(36, 'data');
  h.setUint32(40, n, Endian.little);
  for (var i = 0; i < b.d.length; i++) {
    h.setInt16(44 + i * 2, (b.d[i].clamp(-1.0, 1.0) * 32767).round(), Endian.little);
  }
  return h.buffer.asUint8List();
}
