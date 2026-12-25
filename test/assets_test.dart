// Every picture, sound and data file must be registered and actually used.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mejaraya/ui/tower_painter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every file in the asset folders is registered', () async {
    final bundled = (await AssetManifest.loadFromAssetBundle(rootBundle)).listAssets().toSet();
    for (final folder in ['images', 'json', 'audio', 'tower']) {
      final files = Directory('assets/$folder').listSync().whereType<File>().map((f) => 'assets/$folder/${f.uri.pathSegments.last}').toList();
      expect(files, isNotEmpty);
      expect(files.where((f) => !bundled.contains(f)), isEmpty, reason: folder);
      for (final file in files) {
        expect((await rootBundle.load(file)).lengthInBytes, greaterThan(0), reason: file);
      }
    }
  });

  test('every tower picture is shown somewhere, and none is missing', () {
    final wanted = {
      ...TowerArt.menuSet().keys,
      ...TowerArt.bookSet(5).keys,
      ...TowerArt.climbSet([0, 1, 2, 3, 4], boss: true, stickers: ['menara_0', 'menara_12']).keys,
    };
    final files = Directory('assets/tower').listSync().map((f) => f.uri.pathSegments.last).where((f) => f.endsWith('.webp')).map((f) => f.replaceFirst('.webp', '')).toSet();
    expect(files, hasLength(60));
    expect(files.difference(wanted), isEmpty, reason: 'never shown');
    expect(wanted.difference(files), isEmpty, reason: 'missing');
  });
}
