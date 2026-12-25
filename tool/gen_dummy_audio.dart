// Writes a silent placeholder MP3 for every sound that has no file yet. Files
// that already exist are left alone, so real recordings are never overwritten.
// Run from the project root: dart run tool/gen_dummy_audio.dart
import 'dart:io';
import 'dart:typed_data';

const sounds = [
  'jump', 'land', 'hurt', 'swap', 'boing', 'click', 'hit', 'shoot', 'die', 'crunch', 'whoosh', 'erase', 'flip',
  'scratch', 'buzz', 'rumble', 'pour', 'splash', 'crumbs', 'grow', 'coin', 'reward', 'win', 'lose', 'save', 'door',
  'nope', 'grind', 'rub', //
  'bgm_1', 'bgm_2', 'bgm_3', 'bgm_4',
];

/// Silent MPEG-1 Layer III frames (128 kbps, 44.1 kHz, mono, 26 ms each).
Uint8List silence(int frames) {
  const size = 417;
  final out = Uint8List(size * frames);
  for (var i = 0; i < frames; i++) {
    out.setAll(i * size, const [0xFF, 0xFB, 0x90, 0xC4]);
  }
  return out;
}

void main() {
  Directory('assets/audio').createSync(recursive: true);
  var made = 0;
  for (final name in sounds) {
    final file = File('assets/audio/$name.mp3');
    if (file.existsSync()) continue;
    file.writeAsBytesSync(silence(name.startsWith('bgm_') ? 77 : 8));
    made++;
  }
  stdout.writeln('$made silent files written, ${sounds.length - made} already there');
}
