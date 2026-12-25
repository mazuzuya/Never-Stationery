import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'game/game.dart';
import 'game/render.dart';
import 'ui/cinema.dart';
import 'ui/common.dart';
import 'ui/hud.dart';
import 'perf.dart';
import 'ui/screens.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  startPerfLog();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(MejaRayaApp(game: Game()));
}

class MejaRayaApp extends StatelessWidget {
  const MejaRayaApp({super.key, required this.game});
  final Game game;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Never Stationery',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(fontFamily: 'Nunito', scaffoldBackgroundColor: Palette.desk),
    home: GamePage(game: game),
  );
}

class GamePage extends StatefulWidget {
  const GamePage({super.key, required this.game});
  final Game game;

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_onTick);
  late final AppLifecycleListener _lifecycle;
  Duration _last = Duration.zero;
  GameRenderer? _renderer;
  bool _booted = false;

  Game get game => widget.game;

  @override
  void initState() {
    super.initState();
    TapButton.onClick = () => game.sfx('click');
    HardwareKeyboard.instance.addHandler(_onKey);
    _lifecycle = AppLifecycleListener(
      onHide: () {
        game.input.clear();
        game.flush();
        game.audio.suspend();
      },
      onShow: game.audio.resume,
    );
    _ticker.start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_booted) {
      _booted = true;
      _boot();
    }
  }

  Future<void> _boot() async {
    final mq = MediaQuery.of(context);
    await game.boot(tilePx: tileSizeFor(mq.size) * mq.devicePixelRatio);
    if (mounted && game.lib != null) setState(() => _renderer = GameRenderer(game.lib!));
  }

  void _onTick(Duration now) {
    final dt = (now - _last).inMicroseconds / 1e6;
    _last = now;
    game.frame(dt);
  }

  bool _onKey(KeyEvent e) => game.input.handleKey(e) && game.state.screen == null;

  /// Android's back button: pause while playing, otherwise step back.
  void _onBack() {
    if (!game.state.ready) return;
    switch (game.state.screen) {
      case null:
        game.showScreen('pause');
      case 'title':
        game.flush();
        SystemNavigator.pop();
      case 'slots':
        game.showScreen('title');
      case 'map' || 'collection' || 'settings':
        game.showScreen('pause');
      default:
        game.showScreen(null);
    }
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _lifecycle.dispose();
    _ticker.dispose();
    game.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final renderer = _renderer;
    final mq = MediaQuery.of(context);
    final frame = FrameSize(mq.size);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        // The layout is sized to the frame, as in the original; a larger
        // system font would push the controls apart.
        body: MediaQuery.withNoTextScaling(
          child: Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (_) => game.audio.unlock(),
            child: renderer == null
                ? _Loading(game: game, frame: frame, onRetry: _boot)
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      Listener(
                        behavior: HitTestBehavior.opaque,
                        onPointerDown: (_) => game.input.press('tap'),
                        child: RepaintBoundary(
                          child: CustomPaint(size: Size.infinite, painter: _GamePainter(game, renderer, mq.devicePixelRatio)),
                        ),
                      ),
                      SafeArea(maintainBottomViewPadding: true, child: Hud(game: game, frame: frame)),
                      RepaintBoundary(child: CinemaLayer(game: game, frame: frame)),
                      GameScreen(game: game, frame: frame),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _GamePainter extends CustomPainter {
  _GamePainter(this.game, this.renderer, this.dpr) : super(repaint: Listenable.merge([game.tick, game.ui]));
  final Game game;
  final GameRenderer renderer;
  final double dpr;

  @override
  void paint(Canvas canvas, Size size) => renderer.draw(canvas, size, dpr, game.state);

  @override
  bool shouldRepaint(_GamePainter old) => old.renderer != renderer || old.dpr != dpr;
}

/// The three friends hop one after the other while the desk is tidied.
class _Trio extends StatelessWidget {
  const _Trio({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) => Loop(
    ms: 1200,
    builder: (context, t, _) => Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final (i, name) in const ['raut', 'hapus', 'pustaka'].indexed)
          () {
            // A quick arc, then a rest until the next turn.
            final p = ((t - i * 0.2) % 1.0) / 0.42;
            final up = p < 1 ? 4 * p * (1 - p) : 0.0;
            return Transform.translate(
              offset: Offset(0, -size * 0.38 * up),
              child: Transform.scale(
                scaleY: 1 + 0.08 * up - (p >= 1 && p < 1.25 ? 0.1 : 0),
                alignment: Alignment.bottomCenter,
                child: Image.asset('assets/images/${name}_base.webp', width: size, height: size, cacheWidth: 300, fit: BoxFit.contain, alignment: Alignment.bottomCenter),
              ),
            );
          }(),
      ],
    ),
  );
}

class _Loading extends StatelessWidget {
  const _Loading({required this.game, required this.frame, required this.onRetry});
  final Game game;
  final FrameSize frame;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([game.loadProgress, game.loadError]),
    builder: (context, _) {
      final error = game.loadError.value;
      final size = [frame.w * 0.14, frame.h * 0.2, 72.0].reduce((a, b) => a < b ? a : b);
      final width = frame.w * 0.6 < 280 ? frame.w * 0.6 : 280.0;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: error == null ? null : onRetry,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF6E5296), Color(0xFFF0B070)]),
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 14,
              children: [
                HoppingTitle('Never', size: size * 0.8, color: Palette.mustard),
                HoppingTitle('Stationery', size: size * 0.8, color: const Color(0xFF45C2AC), delay: 200),
                _Trio(size: (frame.h * 0.2).clamp(48, frame.w * 0.24)),
                Container(
                  width: width,
                  height: 14,
                  alignment: Alignment.centerLeft,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(color: Palette.shade(0.35), borderRadius: BorderRadius.circular(99)),
                  foregroundDecoration: BoxDecoration(borderRadius: BorderRadius.circular(99), border: Border.all(color: Palette.ink, width: 2)),
                  child: AnimatedContainer(duration: const Duration(milliseconds: 200), width: width * game.loadProgress.value, color: Palette.mustard),
                ),
                Text(error ?? 'Merapikan meja...', style: body(16, weight: 800)),
              ],
            ),
          ),
        ),
      );
    },
  );
}
