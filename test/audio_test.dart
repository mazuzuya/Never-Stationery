// Every sound the game can ask for has its MP3 file.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mejaraya/game/audio.dart';

void main() {
  test('every sound and music track has a file, and nothing is left over', () {
    final wanted = {
      ...soundFiles.values,
      ...loopSounds,
      for (var i = 1; i <= bgmCount; i++) 'bgm_$i',
    }.map((n) => '$n.mp3').toSet();
    expect(Directory('assets/audio').listSync().map((f) => f.uri.pathSegments.last).toSet(), wanted);
  });

  test('every sound named in the code is mapped', () {
    final call = RegExp(r"sfx\('(\w+)'");
    final names = {
      for (final f in Directory('lib').listSync(recursive: true).whereType<File>())
        for (final m in call.allMatches(f.readAsStringSync())) m[1]!,
    };
    expect(names.difference({...soundFiles.keys, ...loopSounds}), isEmpty);
  });
}
