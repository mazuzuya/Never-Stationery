// The app as a player meets it: from the title into play, through the menus,
// and back again after a restart.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mejaraya/game/audio.dart';
import 'package:mejaraya/game/game.dart';
import 'package:mejaraya/game/sim.dart';
import 'package:mejaraya/game/state.dart';
import 'package:mejaraya/main.dart';
import 'package:mejaraya/ui/towers.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Toasts implements Services {
  final List<String> said = [];
  @override
  void toast(String text) => said.add(text);
  @override
  void sfx(String name, {String? char, double rate = 1, double vol = 1}) {}
  @override
  void stopLoop(String name) {}
  @override
  void music(int index) {}
  @override
  void haptic(List<int> pattern) {}
  @override
  void persist() {}
  @override
  void showScreen(String? id) {}
}

Future<Game> _open(WidgetTester tester) async {
  rootBundle.clear(); // cached loads belong to the previous test's clock
  final game = Game(audio: SilentAudio());
  await tester.runAsync(() async {
    await tester.pumpWidget(MejaRayaApp(key: UniqueKey(), game: game));
    for (var i = 0; i < 1500 && !game.state.ready; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
  });
  expect(game.loadError.value, isNull);
  expect(game.state.ready, isTrue);
  await _run(tester, 100); // the title and its buttons fly in
  return game;
}

Future<void> _run(WidgetTester tester, int frames) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

Future<void> _tap(WidgetTester tester, Finder what) async {
  await tester.tap(what);
  await _run(tester, 3);
}

void main() {
  testWidgets('tower routes open from the title and expose both controls', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final game = await _open(tester);
    await _tap(tester, find.text('Menara'));
    await _run(tester, 24);
    expect(find.text('Menara Estafet'), findsWidgets);
    expect(find.text('Halaman Terakhir'), findsOneWidget);
    await tester.tap(find.text('Gurun Kipas'));
    await tester.runAsync(() async {
      for(var i=0;i<80;i++){
        await tester.pump();
        if(find.text('Estafet · Hapus').evaluate().isNotEmpty) break;
        await Future<void>.delayed(const Duration(milliseconds:20));
      }
    });
    await _run(tester, 4);
    expect(find.text('Lompat'), findsOneWidget);
    expect(find.text('Estafet · Hapus'), findsOneWidget);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
    await _run(tester, 5);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyX);
    await _run(tester, 3);
    expect(find.text('Estafet · Pustaka'), findsOneWidget);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyX);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
    expect(game.state.slot, 0);
  });

  testWidgets('every page fits narrow phones, tablets and landscape', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final game = await _open(tester);
    game.playSlot(0);
    game.state.save
      ..tower = {'unlocked': 5, 'medals': {'0': 7}}
      ..gems = 99;
    const sizes = [Size(320, 568), Size(450, 800), Size(892, 412), Size(1280, 800)];
    for (final size in sizes) {
      tester.view.physicalSize = size;
      for (final screen in ['pause', 'map', 'collection', 'settings', 'shop', 'tower-keeper', 'tower-gate', 'slots', 'title', null]) {
        game.showScreen(screen);
        await _run(tester, 90);
        expect(tester.takeException(), isNull, reason: '$size $screen');
      }
    }
    for (final size in sizes) {
      tester.view.physicalSize = size;
      for (final page in [
        TowersPage(key: UniqueKey(), game: game),
        TowersPage(key: UniqueKey(), game: game, openCollection: true),
        TowersPage(key: UniqueKey(), game: game, openTower: 2),
      ]) {
        await tester.pumpWidget(MaterialApp(home: page));
        await tester.runAsync(() async {
          for (var i = 0; i < 500; i++) {
            await tester.pump();
            await Future<void>.delayed(const Duration(milliseconds: 20));
            if (page.openTower == null ? i > 20 : find.text('Lompat').evaluate().isNotEmpty) break;
          }
        });
        await _run(tester, 160);
        expect(tester.takeException(), isNull, reason: '$size ${page.openCollection ? 'book' : page.openTower ?? 'list'}');
        if (page.openTower == null) continue;
        expect(find.text('Lompat'), findsOneWidget, reason: '$size');
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await _run(tester, 60);
        expect(find.text('Daftar Menara'), findsOneWidget, reason: '$size');
        expect(tester.takeException(), isNull, reason: '$size pause');
      }
    }
    await tester.pumpWidget(const SizedBox());
    game.flush();
    await tester.pump(const Duration(seconds: 1));
  });

  test('Raut landing on the ruler throws Hapus up', () {
    final s = GameState()..screen = null;
    s.save.introDone = true;
    s.save.met = {'raut': true, 'hapus': true, 'pustaka': true};
    final svc = _Toasts();
    enterArea(s, svc, 'lembah', null);
    final ruler = s.world!.ents.firstWhere((e) => e.type == 'ruler');
    s.active = 'raut';
    s.followMode = 'rest';
    final hapus = s.chars['hapus']!..mode = 'rest';
    hapus
      ..x = ruler.x + 1.6
      ..y = ruler.y - 1.5;
    s.chars['pustaka']!.mode = 'rest';
    final raut = s.chars['raut']!;
    raut
      ..x = ruler.x - 20
      ..y = 5;
    for (var i = 0; i < 60; i++) {
      updateSim(s, InputFrame(), 1 / 60, svc);
    }
    final rest = hapus.y;
    raut
      ..x = ruler.x - 1.6
      ..y = ruler.y - 6
      ..vx = 0
      ..vy = 0;
    var top = rest;
    for (var i = 0; i < 90; i++) {
      updateSim(s, InputFrame(), 1 / 60, svc);
      if (hapus.y < top) top = hapus.y;
    }
    expect(svc.said, contains('Jungkit!'));
    expect(rest - top, greaterThan(6));
  });

  testWidgets('title, play, menus, and the save after a restart', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(892, 412);
    addTearDown(tester.view.reset);

    var game = await _open(tester);
    expect(game.state.screen, 'title');
    await _tap(tester, find.text('Main'));
    expect(game.state.screen, isNull);

    // The opening scene moves on by touch.
    for (var i = 0; i < 40 && game.state.cutscene != null; i++) {
      await tester.tapAt(const Offset(450, 150));
      await _run(tester, 40);
    }
    expect(game.state.cutscene, isNull);
    await _run(tester, 20);

    // Walk with one thumb and jump with the other at the same time.
    final raut = game.state.chars['raut']!;
    final fromX = raut.x;
    final stick = await tester.startGesture(const Offset(75, 335), pointer: 7);
    await stick.moveTo(const Offset(140, 335));
    await _run(tester, 30);
    expect(raut.x, greaterThan(fromX + 0.5));
    final floor = raut.y;
    final jump = await tester.startGesture(tester.getCenter(find.byKey(const ValueKey('jump'))), pointer: 8);
    await _run(tester, 10);
    expect(raut.y, lessThan(floor - 0.3));
    await jump.up();
    await stick.up();
    await _run(tester, 60);
    final stopped = raut.x;
    await _run(tester, 20);
    expect(raut.x, closeTo(stopped, 0.05));

    // Pausing stops the world; each menu opens and leads back.
    game.showScreen('pause');
    await _run(tester, 3);
    for (final (button, title, screen) in [('Peta', 'Peta Meja', 'map'), ('Koleksi', 'Koleksi', 'collection'), ('Pengaturan', 'Pengaturan', 'settings')]) {
      await _tap(tester, find.text(button));
      await _run(tester, 30); // the last sheet has left, the new one landed
      expect(game.state.screen, screen);
      expect(find.text(title), findsOneWidget);
      if (screen == 'settings') await _tap(tester, find.text('Musik'));
      await tester.binding.handlePopRoute(); // Android back
      await _run(tester, 3);
      expect(game.state.screen, 'pause');
      await _run(tester, 60);
    }
    expect(raut.x, closeTo(stopped, 0.05));

    game.state.save.gems = 20;
    game.showScreen('shop');
    await _run(tester, 3);
    await _tap(tester, find.byKey(const ValueKey('sticker-heart')));
    expect(game.state.save.stickers, contains('heart'));
    final gems = game.state.save.gems;
    expect(gems, lessThan(20));
    await tester.binding.handlePopRoute();
    await _run(tester, 3);
    expect(game.state.screen, isNull);

    // Keyboard.
    final before = raut.x;
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyD);
    await _run(tester, 20);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyD);
    expect(raut.x, greaterThan(before));

    game.flush();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpWidget(const SizedBox());

    game = await _open(tester);
    expect(game.state.settings.music, isFalse);
    await _tap(tester, find.text('Main'));
    expect(game.state.cutscene, isNull);
    expect(game.state.save.gems, gems);
    expect(game.state.save.stickers, contains('heart'));
    game.flush();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });
}
