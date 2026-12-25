// The towers: the list, the sticker book, and a climb with its HUD.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../game/config.dart' show order;
import '../game/game.dart';
import '../game/library.dart';
import '../game/tower.dart';
import '../game/world.dart';
import 'cinema.dart';
import 'common.dart';
import 'panel.dart';
import 'tower_painter.dart';

const _heroes = ['Raut', 'Hapus', 'Pustaka'];
const towerMottos = [
  'Kardus rapuh dan angin yang bernapas',
  'Kertas isap, ubur-ubur, dan hiu pena',
  'Terang dan gelap saling bergantian',
  'Laci bergerak mengikuti irama',
  'Tiga warna untuk tiga sahabat',
];
const _bossTips = [
  'Jatuhkan Raut, lalu pantul ke mahkota',
  'Loncat ke kepala dari garis neon',
  'Padamkan lampu, lalu Hentak',
  'Masuk saat lidah meteran terbuka',
  'Lengkapi garisnya bergantian',
];
const _stickerNames = [
  'Panda',
  'Rubah',
  'Kelinci',
  'Pinguin',
  'Kura-kura',
  'Gurita',
  'Kupu-kupu',
  'Kepik',
  'Bunga Matahari',
  'Kaktus',
  'Stroberi',
  'Semangka',
  'Es Krim',
  'Kue Mangkuk',
  'Boba',
  'Sushi',
  'Kontroler',
  'Headphone',
  'Kamera',
  'Pesawat Kertas',
  'Payung',
  'Keping Salju',
  'Robot',
  'Bola Kristal',
];
const _stickerPrice = 12;

class TowersPage extends StatefulWidget {
  const TowersPage({super.key, required this.game, this.openCollection = false, this.openEndless = false, this.openTower});
  final Game game;
  final bool openCollection;
  final bool openEndless;

  /// Starts this tower at once, skipping the list.
  final int? openTower;
  @override
  State<TowersPage> createState() => _TowersPageState();
}

/// Everything the climb's HUD shows; it only rebuilds when one of these changes.
typedef _Hud = ({int hearts, int gems, int metres, int combo, int hero, int nextHero, bool canRelay, int relays, String warning, bool boss, int hits, bool hint, bool danger});

class _TowersPageState extends State<TowersPage> with TickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_frame);
  late final AnimationController _curtain = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));
  late final AnimationController _ribbon = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400), value: 1);
  late final AnimationController _confetti = AnimationController(vsync: this, duration: const Duration(milliseconds: 1900), value: 1);
  final _paint = ValueNotifier(0);
  final _art = TowerArt();
  final _hud = ValueNotifier<_Hud?>(null);
  TowerView _view = TowerView();
  ({String title, String sub, bool boss, Cell? icon}) _news = (title: '', sub: '', boss: false, icon: null);
  Duration _last = Duration.zero;
  TowerRun? _run;
  bool _paused = false, _daily = false, _loading = false, _book = false;
  bool _sawResult = false, _bossSeen = false;
  double _outro = -1; // seconds left between the last moment and the result
  int _oldMedals = 0, _newMedals = 0;
  double _savedCheckpoint = 0;
  String? _dailyKey;
  int _dressHero = 0;
  int _loadedTheme = -1;

  Game get game => widget.game;
  Map<String, dynamic> get data => game.state.save.tower;
  int get unlocked => (data['unlocked'] as int? ?? 0).clamp(0, 5);
  bool get relaxed => data['relaxed'] == true;
  bool get swapButtons => data['swapButtons'] == true;
  bool get dim => data['dim'] == true;
  Map<String, dynamic> get medals => Map<String, dynamic>.from(data['medals'] as Map? ?? {});
  String get day {
    final now = DateTime.now().toUtc();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Cell? _icon(String name) => game.lib?.cells['icons']?[name];

  @override
  void initState() {
    super.initState();
    _book = widget.openCollection;
    _ticker.start();
    if (widget.openTower case final tower?) {
      _start(tower);
    } else if (widget.openEndless && unlocked > 0) {
      _start(0, endless: true);
    } else {
      unawaited(_openList());
    }
  }

  @override
  void dispose() {
    game.audio.music(game.state.screen == 'title' ? 0 : game.state.world?.music ?? 0);
    _ticker.dispose();
    _curtain.dispose();
    _ribbon.dispose();
    _confetti.dispose();
    _paint.dispose();
    _hud.dispose();
    _art.dispose();
    super.dispose();
  }

  void _save() {
    game.persist();
    game.flush();
  }

  Future<void> _openList() async {
    if (await _art.load(_book ? TowerArt.bookSet(unlocked) : TowerArt.menuSet()) && mounted) setState(() {});
  }

  void _start(int tower, {bool endless = false, bool daily = false}) {
    final seed = daily
        ? int.parse(day.replaceAll('-', ''))
        : endless
        ? math.Random().nextInt(1 << 30)
        : 3407 + tower * 19;
    _daily = daily;
    _dailyKey = daily ? 'daily:$day' : null;
    final run = TowerRun(tower: tower, seed: seed, endless: endless, relaxed: relaxed, upgrades: daily ? 0 : unlocked);
    final snapshot = data['checkpoint:$tower'];
    if (!endless && snapshot is Map) run.restoreCheckpoint(snapshot);
    _loadedTheme = run.theme;
    _savedCheckpoint = run.checkpoint;
    _bossSeen = false;
    _outro = -1;
    _view = TowerView()..y = run.y + 11;
    _curtain.value = 0;
    _ribbon.value = 1;
    _confetti.value = 1;
    setState(() {
      _run = run;
      _loading = true;
      _paused = false;
      _sawResult = false;
    });
    _hud.value = _read(run);
    game.audio.music(run.theme % 4 + 1);
    unawaited(_loadClimb(run));
  }

  Future<void> _loadClimb(TowerRun run) async {
    final themes = run.endless ? {run.theme, (run.theme + 1) % 5} : {run.tower};
    if (!await _art.load(TowerArt.climbSet(themes, boss: !run.endless, stickers: game.state.save.equip.values)) || !mounted) return;
    if (_loading) {
      setState(() => _loading = false);
      unawaited(_curtain.forward(from: 0));
    }
    _paint.value++;
  }

  // -------------------------------------------------------------- the climb

  void _frame(Duration now) {
    final dt = math.min((now - _last).inMicroseconds / 1e6, .034);
    _last = now;
    final run = _run;
    if (run == null || _paused || _loading || _sawResult) return;
    if (_curtain.isAnimating) {
      // The camera glides down the tower to the trio before the run starts.
      final t = Curves.easeInOutCubic.transform(_curtain.value);
      _view.y = run.y + 11 * (1 - t);
      _paint.value++;
      return;
    }
    if (_outro >= 0) {
      _outro -= dt;
      run.time += dt * 0.35; // the last blow plays slowly
      _view.shake = math.max(0, _view.shake - dt * 2);
      _paint.value++;
      if (_outro < 0) setState(() => _sawResult = true);
      return;
    }
    _step(run, dt);
    if (run.failed || run.finished) _finish(run);
    final hud = _read(run);
    if (hud != _hud.value) _hud.value = hud;
    _paint.value++;
  }

  void _step(TowerRun run, double dt) {
    final (gems, hearts, hits, grounded, fall) = (run.gems, run.hearts, run.bossHits, run.grounded, run.vy);
    final (hurt, checkpoint) = (run.invincible, run.checkpoint);
    final toys = [for (final toy in run.toys) toy.usedAt];
    run.update(dt);
    for (final (i, toy) in run.toys.take(toys.length).indexed) {
      if (toy.usedAt == toys[i]) continue;
      if (toy.kind == TowerToyKind.chest) {
        game.sfx('jingle');
        _fx('fx_d', 0, toy.x, toy.y + 0.6, size: 2.4);
        _announce('Harta Karun!', '+5 permata stiker', icon: _art.cell('props_b', 5));
      } else {
        game.sfx('boing', rate: 1.25);
        _fx('fx_d', 1, toy.x, toy.y - 0.3, size: 1.8);
      }
    }
    if (run.gems > gems) {
      game.sfx('gem');
      _fx('fx_d', 3, run.x, run.y + 0.6);
      _view.fx.add(TowerFx('', 0, run.x, run.y, run.time, text: '+${run.gems - gems}'));
    }
    if (run.grounded && !grounded && fall < -3) {
      game.sfx('land', char: order[run.hero]);
      _view.landedAt = run.time;
      _fx('fx_c', 1, run.x, run.y + 0.05, size: 0.9);
    }
    if (run.hearts < hearts || run.invincible > hurt && run.bossHits == hits) {
      game.sfx('hurt', char: order[run.hero]);
      game.haptic(const [40]);
      _view.shake = 1;
    }
    if (run.bossHits > hits) {
      game.sfx('bosshit');
      game.haptic(const [60]);
      _view.shake = 1.4;
      _fx('fx_d', 0, 4, run.length - .6, size: 3.4);
    }
    if (run.checkpoint > checkpoint) {
      _fx('fx_d', 0, 4, run.checkpoint + 0.6, size: 2);
      if (run.checkpoint < run.length - 8 || run.endless) _announce('Titik Simpan!', '${run.checkpoint.floor()} m · hati penuh lagi', icon: _art.cell('props_b', 2));
    }
    if (!run.endless && run.checkpoint > _savedCheckpoint) {
      _savedCheckpoint = run.checkpoint;
      data['checkpoint:${run.tower}'] = run.checkpointJson();
      game.sfx('save');
      _save();
    }
    if (run.bossActive && !_bossSeen) {
      _bossSeen = true;
      game.sfx('rumble');
      _view.shake = 1.2;
      _announce(towerBosses[run.tower], _bossTips[run.tower], boss: true);
    }
    if (run.theme != _loadedTheme) {
      _loadedTheme = run.theme;
      game.audio.music(run.theme % 4 + 1);
      _announce(towerNames[run.theme], towerMottos[run.theme], icon: _art.cell('icons_b', 8));
      unawaited(_loadClimb(run));
    }
    _view.shake = math.max(0, _view.shake - dt * 3);
    _view.fx.removeWhere((fx) => run.time - fx.at > 0.8);
    _view.y += (run.y - _view.y) * (1 - math.exp(-dt * 11));
  }

  void _fx(String key, int row, double x, double y, {double size = 1.4}) => _view.fx.add(TowerFx(key, row, x, y, _run!.time, size: size));

  void _announce(String title, String sub, {bool boss = false, Cell? icon}) {
    setState(() => _news = (title: title, sub: sub, boss: boss, icon: icon));
    unawaited(_ribbon.forward(from: 0));
  }

  _Hud _read(TowerRun run) => (
    hearts: run.hearts,
    gems: run.gems,
    metres: run.height.floor(),
    combo: run.grounded ? 0 : run.combo,
    hero: run.hero,
    nextHero: run.nextHero,
    canRelay: run.grounded || run.relayLeft > 0,
    relays: run.grounded ? run.relayCapacity : run.relayLeft,
    warning: run.danger
        ? 'Kusut mendekat!'
        : run.time > 6 && run.theme == 0 && run.wind > 1.85 && run.wind < 2.25
        ? 'Angin sebentar lagi'
        : run.time > 6 && run.theme == 3 && run.beat > .88 && run.beat < 1.15
        ? 'Laci akan bergerak'
        : '',
    boss: run.bossActive,
    hits: run.bossHits,
    hint: run.time < 8 && run.checkpoint == 0,
    danger: run.danger || run.hearts == 1,
  );

  void _finish(TowerRun run) {
    if (run.endless) {
      _record(run);
    } else if (run.finished) {
      final records = medals;
      _oldMedals = records['${run.tower}'] as int? ?? 0;
      data.remove('checkpoint:${run.tower}');
      game.sfx('victory');
      _newMedals = 1 | (run.allGems ? 2 : 0) | (run.time < run.par ? 4 : 0);
      records['${run.tower}'] = _oldMedals | _newMedals;
      data['medals'] = records;
      data['unlocked'] = math.max(unlocked, run.tower + 1);
      final world = game.state.world;
      if (world != null && !world.ents.any((ent) => ent.type == 'tower-keeper')) {
        final keeper = towerKeeper(world.id, game.state.save);
        if (keeper != null) world.ents.add(keeper);
      }
      final save = game.state.save;
      if (run.tower < 4) {
        final page = towerSlugs[run.tower];
        if (!save.pages.contains(page)) save.pages.add(page);
      }
      final count = [1, 2, 3, 4, 6][run.tower];
      for (final resident in towerResidents.take(count)) {
        if (!save.warga.contains(resident)) save.warga.add(resident);
      }
      save.gems += run.gems;
      _view.shake = 1.5;
      _confetti.forward(from: 0);
    }
    if (run.failed) game.sfx('lose');
    _save();
    _outro = run.finished ? 1.5 : 0.6;
  }

  void _record(TowerRun run) {
    final key = _dailyKey ?? 'record';
    data[key] = math.max(data[key] as int? ?? 0, run.score);
  }

  /// The first touch ends the opening shot.
  bool get _ready {
    if (_paused || _loading || _sawResult || _outro >= 0) return false;
    if (_curtain.isAnimating) {
      _curtain.value = 1;
      _view.y = _run!.y;
    }
    return true;
  }

  void _jump(TowerRun run) {
    if (!_ready) return;
    final wasGrounded = run.grounded || run.coyote > 0;
    run.jump();
    if (wasGrounded) {
      game.sfx('jump', char: order[run.hero]);
      _fx('fx_c', 1, run.x, run.y, size: 0.8);
    }
  }

  void _relay(TowerRun run) {
    if (!_ready) return;
    final old = run.hero;
    run.relay();
    if (run.hero == old) return;
    game.sfx('swap', char: order[run.hero]);
    _fx('fx_c', const [0, 2, 3][old], run.x, run.y + 0.2, size: 1.9);
    if (run.theme == 2 && !dim) _fx('fx_d', 0, run.x, run.y + 0.4, size: 2.2);
    _hud.value = _read(run);
  }

  void _menu() {
    if (_run case final run? when run.endless && !_sawResult) {
      _record(run);
      _save();
    }
    game.audio.music(0);
    setState(() {
      _run = null;
      _book = false;
      _loading = false;
    });
    unawaited(_openList());
  }

  void _setting(String key) {
    setState(() => data[key] = data[key] != true);
    _save();
  }

  void _showBook(bool open) {
    setState(() => _book = open);
    unawaited(_openList());
  }

  // -------------------------------------------------------------- pages

  @override
  Widget build(BuildContext context) {
    final run = _run;
    return PopScope(
      canPop: run == null && !_book,
      onPopInvokedWithResult: (popped, _) {
        if (popped) return;
        if (_book) {
          widget.openCollection ? Navigator.pop(context) : _showBook(false);
        } else if (_sawResult) {
          _menu();
        } else if (run != null) {
          setState(() => _paused = !_paused);
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF32231C),
        body: LayoutBuilder(
          builder: (context, box) {
            final f = FrameSize(box.biggest);
            return AnimatedSwitcher(
              duration: const Duration(milliseconds: 380),
              child: KeyedSubtree(
                key: ValueKey((run == null, _book)),
                child: run != null
                    ? _play(run, f)
                    : _book
                    ? _bookPage(f)
                    : _list(f),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _backdropArt(FrameSize f) => Stack(
    fit: StackFit.expand,
    children: [
      if (_art['title_menara'] case final image?)
        ClipRect(
          child: Loop(
            ms: 26000,
            builder: (context, t, child) => Transform.scale(scale: 1.05 + 0.07 * (1 - math.cos(t * math.pi * 2)) / 2, child: child),
            child: RawImage(image: image, fit: BoxFit.cover, filterQuality: FilterQuality.low),
          ),
        ),
      const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xB3301840), Color(0x66301840), Color(0xCC24101E)], stops: [0, 0.4, 1]),
        ),
      ),
    ],
  );

  Widget _head(FrameSize f, String title, VoidCallback back, {Widget? end}) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
    child: Row(
      children: [
        GlyphButton(Glyph.back, onTap: back, label: 'Kembali'),
        const SizedBox(width: 12),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: ToyLetters(title, size: f.fit(26, 8, 40), color: Palette.mustard),
          ),
        ),
        ?end,
      ],
    ),
  );

  Widget _list(FrameSize f) => Stack(
    fit: StackFit.expand,
    children: [
      _backdropArt(f),
      SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(
              children: [
                _head(
                  f,
                  'Menara Estafet',
                  () => Navigator.pop(context),
                  end: TapButton(
                    onTap: () => _showBook(true),
                    label: 'Koleksi',
                    builder: (down) => SizedBox.square(
                      dimension: 52,
                      child: ToyBox(down: down, radius: 14, child: Padding(padding: const EdgeInsets.all(4), child: CellIcon(_icon('page')))),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                    children: [
                      for (var i = 0; i < 5; i++) Padding(padding: const EdgeInsets.only(bottom: 14), child: PopIn(order: i + 1, from: Offset(i.isEven ? -60 : 60, 0), child: _towerCard(f, i))),
                      PopIn(
                        order: 7,
                        child: IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: 12,
                            children: [
                              Expanded(child: _modeCard(f, 'Tanpa Ujung', 8, 'Rekor ${data['record'] ?? 0}', () => _start(0, endless: true))),
                              Expanded(child: _modeCard(f, 'Harian', 9, 'Hari ini ${data['daily:$day'] ?? 0}', () => _start(0, endless: true, daily: true))),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      PopIn(order: 9, child: _toggles(Palette.cream)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ],
  );

  Widget _towerCard(FrameSize f, int i) {
    final locked = i > unlocked;
    final climb = (data['checkpoint:$i'] as Map?)?['y'] as num?;
    final length = TowerRun(tower: i, seed: 0).length;
    final picture = SizedBox(
      width: 96,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: towerColors[i]),
          if (_art['bg_menara_${towerSlugs[i]}'] case final bg?)
            Positioned.fill(
              child: ColorFiltered(
                colorFilter: locked ? grayscale : const ColorFilter.mode(Color(0x00000000), BlendMode.dst),
                child: RawImage(image: bg, fit: BoxFit.cover, alignment: const Alignment(0, -0.2), filterQuality: FilterQuality.low),
              ),
            ),
          Center(child: locked ? CellIcon(_art.cell('props_b', 4), size: 52, filter: grayscale) : ToyLetters('${i + 1}', size: 44, color: Palette.cream)),
        ],
      ),
    );
    final card = ToyBox(
      radius: 20,
      depth: 5,
      shade: 0.6,
      color: locked ? const Color(0xFFD9CDB8) : Palette.cream,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              picture,
              Container(width: 3, color: Palette.ink),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 9, 10, 9),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(towerNames[i], style: display(f.fit(18, 5.2, 24), height: 1.1)),
                      Text(
                        locked ? 'Taklukkan ${towerNames[i - 1]} dulu' : (climb != null && climb > 0 ? 'Lanjut dari ${climb.floor()} m' : towerMottos[i]),
                        style: body(13, height: 1.25, color: Palette.shade(0.8)),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          _medalRow(medals['$i'] as int? ?? 0, f.w < 360 ? 24 : 30),
                          const SizedBox(width: 6),
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text('${length.floor()} m', style: display(15, color: Palette.brown)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (!locked) const Padding(padding: EdgeInsets.only(right: 12), child: Center(child: RotatedBox(quarterTurns: 2, child: GlyphIcon(Glyph.back, size: 24, stroke: 3.4)))),
            ],
          ),
        ),
      ),
    );
    return TapButton(onTap: locked ? null : () => _start(i), label: towerNames[i], builder: (_) => card);
  }

  static const _medalArt = [('props_b', 2, 'Sampai puncak'), ('props_b', 9, 'Semua permata'), ('icons_b', 11, 'Cepat')];

  Widget _medalRow(int mask, double size) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 6,
    children: [
      for (final (i, (sheet, cell, name)) in _medalArt.indexed)
        Semantics(
          label: name,
          child: CellIcon(_art.cell(sheet, cell), size: size, filter: mask & (1 << i) != 0 ? null : grayscale, opacity: mask & (1 << i) != 0 ? 1 : 0.35),
        ),
    ],
  );

  Widget _modeCard(FrameSize f, String title, int icon, String sub, VoidCallback start) {
    final open = unlocked > 0;
    return TapButton(
      onTap: open ? start : null,
      label: title,
      builder: (down) => ToyBox(
        down: down,
        radius: 20,
        depth: 5,
        shade: 0.6,
        color: open ? Palette.mustard : const Color(0xFFD9CDB8),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              CellIcon(_art.cell('icons_b', icon), size: 64, filter: open ? null : grayscale),
              const SizedBox(height: 4),
              Text(title, textAlign: TextAlign.center, style: display(f.fit(16, 4.6, 21), height: 1.1)),
              Text(open ? sub : 'Selesaikan 1 menara', textAlign: TextAlign.center, style: body(13)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _toggles(Color ink) {
    Widget toggle(String key, String label, Cell? icon) {
      final on = data[key] == true;
      return TapButton(
        onTap: () => _setting(key),
        label: label,
        builder: (_) => Semantics(
          toggled: on,
          child: SizedBox(
            width: 92,
            child: Column(
              children: [
                ToyBox(
                  color: on ? Palette.teal : const Color(0xFFD9CBB4),
                  radius: 18,
                  child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), child: CellIcon(icon, size: 44, filter: on ? null : grayscale)),
                ),
                const SizedBox(height: 7),
                Text(label, textAlign: TextAlign.center, style: body(13, weight: 800, color: ink, height: 1.15)),
              ],
            ),
          ),
        ),
      );
    }

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 12,
      runSpacing: 10,
      children: [
        toggle('relaxed', 'Mode Santai', _art.cell('props_b', 6)),
        toggle('swapButtons', 'Tukar Tombol', _art.cell('icons_b', 0)),
        toggle('dim', 'Redupkan Kilat', _art.cell('props_c', 7)),
      ],
    );
  }

  Widget _bookPage(FrameSize f) {
    final save = game.state.save;
    Widget title(String t) => Padding(padding: const EdgeInsets.only(top: 14, bottom: 6), child: Text(t, style: display(18, height: 1.2)));
    final count = math.min(unlocked * 6, _stickerNames.length);
    return Stack(
      fit: StackFit.expand,
      children: [
        _backdropArt(f),
        SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Column(
                children: [
                  _head(f, 'Buku Menara', () => widget.openCollection ? Navigator.pop(context) : _showBook(false), end: GemBadge(lib: game.lib!, count: save.gems, fontSize: 18)),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 14),
                      child: PopIn(
                        child: ToyBox(
                          radius: 20,
                          depth: 6,
                          shade: 0.6,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(17),
                            child: ListView(
                              padding: const EdgeInsets.fromLTRB(14, 4, 14, 18),
                              children: [
                                if (unlocked == 0) ...[
                                  const SizedBox(height: 40),
                                  CellIcon(_art.cell('props_b', 4), size: 96),
                                  const SizedBox(height: 10),
                                  Text('Taklukkan satu menara untuk mengisi buku ini.', textAlign: TextAlign.center, style: body(16, height: 1.35)),
                                ] else ...[
                                  title('Halaman'),
                                  for (var i = 0; i < unlocked; i++)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 10),
                                      child: CellBox(
                                        children: [
                                          if (_art[i == 4 ? 'tamat_art' : 'halaman_${towerSlugs[i]}'] case final art?)
                                            ClipRRect(borderRadius: BorderRadius.circular(10), child: RawImage(image: art, height: 200, fit: BoxFit.contain)),
                                          Text(towerNames[i], textAlign: TextAlign.center, style: display(17)),
                                          Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: Text(towerStory[i], textAlign: TextAlign.center, style: body(13, height: 1.3))),
                                        ],
                                      ),
                                    ),
                                  title('Warga'),
                                  PaperGrid(
                                    minWidth: 78,
                                    children: [
                                      for (final (i, name) in towerResidents.indexed)
                                        if (save.warga.contains(name))
                                          CellBox(
                                            children: [
                                              CellIcon(_art.frame(const ['warga_c', 'warga_d', 'warga_e'][i ~/ 2], i % 2 * 2, 0), size: 52),
                                              Text(name, textAlign: TextAlign.center, style: body(12, weight: 800, height: 1.15)),
                                            ],
                                          )
                                        else
                                          CellBox(empty: true, children: [Text('?', textAlign: TextAlign.center, style: body(14, weight: 800))]),
                                    ],
                                  ),
                                  title('Stiker'),
                                  Row(
                                    spacing: 8,
                                    children: [
                                      for (final (i, hero) in _heroes.indexed)
                                        Expanded(
                                          child: TapButton(
                                            onTap: () => setState(() => _dressHero = i),
                                            label: hero,
                                            builder: (_) => CellBox(color: _dressHero == i ? Palette.mustard : Palette.paper, children: [CellIcon(_icon('icon_${order[i]}'), size: 36), Text(hero, textAlign: TextAlign.center, style: body(12, weight: 800, height: 1.1))]),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  PaperGrid(minWidth: 78, children: [for (var i = 0; i < count; i++) _stickerCell(i)]),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _stickerCell(int i) {
    final save = game.state.save;
    final key = 'menara_$i';
    final owned = save.stickers.contains(key);
    final worn = save.equip[order[_dressHero]] == key;
    return TapButton(
      onTap: () => _sticker(i),
      label: _stickerNames[i],
      builder: (_) => CellBox(
        color: worn ? Palette.mustard : (owned ? const Color(0xFFE6F4EF) : Palette.paper),
        children: [
          CellIcon(_art.cell(i < 12 ? 'stickers_c' : 'stickers_d', i % 12), size: 48),
          Text(_stickerNames[i], textAlign: TextAlign.center, style: body(11, weight: 800, height: 1.1)),
          if (owned)
            Text(worn ? 'Dipakai' : 'Pakai', textAlign: TextAlign.center, style: body(11, height: 1.1))
          else
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 2,
              children: [
                CellIcon(_icon('gem'), size: 15),
                Text('$_stickerPrice', style: body(12, weight: 800, height: 1.1)),
              ],
            ),
        ],
      ),
    );
  }

  void _sticker(int index) {
    final save = game.state.save;
    final key = 'menara_$index';
    final hero = order[_dressHero];
    if (!save.stickers.contains(key)) {
      if (save.gems < _stickerPrice) {
        game.sfx('nope');
        return;
      }
      save.gems -= _stickerPrice;
      save.stickers.add(key);
    }
    setState(() => save.equip[hero] = save.equip[hero] == key ? null : key);
    _save();
  }

  // -------------------------------------------------------------- climb widgets

  Widget _play(TowerRun run, FrameSize f) => Focus(
    autofocus: true,
    onKeyEvent: (_, event) {
      final key = event.logicalKey;
      if (key == LogicalKeyboardKey.space) {
        if (event is KeyDownEvent) _jump(run);
        if (event is KeyUpEvent) run.release();
      } else if (key == LogicalKeyboardKey.keyX || key == LogicalKeyboardKey.shiftLeft) {
        if (event is KeyDownEvent) _relay(run);
      } else if (key == LogicalKeyboardKey.escape) {
        if (event is KeyDownEvent) _sawResult ? _menu() : setState(() => _paused = !_paused);
      } else {
        return KeyEventResult.ignored;
      }
      return KeyEventResult.handled;
    },
    child: Stack(
      fit: StackFit.expand,
      children: [
        if (!_loading)
          RepaintBoundary(
            child: CustomPaint(painter: TowerPainter(run, _art, _view, _paint, dim: dim, equip: game.state.save.equip), isComplex: true, willChange: true),
          ),
        if (!_loading && !_sawResult) RepaintBoundary(child: ValueListenableBuilder(valueListenable: _hud, builder: (context, hud, _) => hud == null ? const SizedBox() : _overlay(run, hud, f))),
        IgnorePointer(
          child: Stack(
            fit: StackFit.expand,
            children: [
              AnimatedBuilder(
                animation: _ribbon,
                builder: (_, _) => _ribbon.isCompleted || _sawResult || _paused ? const SizedBox() : RibbonShow(_ribbon, frame: f, title: _news.title, sub: _news.sub, icon: _news.icon, boss: _news.boss),
              ),
              AnimatedBuilder(
                animation: _curtain,
                builder: (_, _) => _curtain.isCompleted ? const SizedBox() : _opening(run, f),
              ),
            ],
          ),
        ),
        if (_paused) _pausePanel(f),
        if (_sawResult) _result(run, f),
        IgnorePointer(
          child: AnimatedBuilder(
            animation: _confetti,
            builder: (_, _) => _confetti.isCompleted ? const SizedBox() : CustomPaint(size: Size.infinite, painter: PaperBits(_confetti, burst: true, count: 70, origin: const Alignment(0, -0.25))),
          ),
        ),
      ],
    ),
  );

  /// Black with the tower's name; the circle opens on the climb.
  Widget _opening(TowerRun run, FrameSize f) {
    final t = _curtain.value;
    final name = run.endless ? (_daily ? 'Tantangan Harian' : 'Tanpa Ujung') : towerNames[run.tower];
    final gone = ((t - 0.72) / 0.24).clamp(0.0, 1.0);
    return Stack(
      fit: StackFit.expand,
      children: [
        if (t < 0.6) CustomPaint(painter: Iris(Curves.easeInOutCubic.transform((t / 0.6).clamp(0, 1)), 0.5)),
        Align(
          alignment: const Alignment(0, -0.4),
          child: Opacity(
            opacity: 1 - gone,
            child: Transform.translate(
              offset: Offset(0, -40 * gone),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: FittedBox(child: ToyLetters(name, size: f.fit(34, 11, 58), color: Palette.mustard)),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    run.endless ? 'Seberapa tinggi kamu bisa naik?' : towerMottos[run.tower],
                    style: body(f.fit(14, 4, 18), weight: 800, color: Palette.cream).copyWith(shadows: const [Shadow(color: Palette.ink, offset: Offset(0, 2))]),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _pill(String text, {Color color = Palette.ink, Color ink = Palette.cream, Cell? icon}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(99),
      border: Border.all(color: Palette.ink, width: 2.5),
      boxShadow: [BoxShadow(color: Palette.shade(0.35), offset: const Offset(0, 3))],
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) Padding(padding: const EdgeInsets.only(right: 6), child: CellIcon(icon, size: 24)),
        Flexible(child: Text(text, textAlign: TextAlign.center, style: display(15, color: ink, height: 1.15))),
      ],
    ),
  );

  Widget _overlay(TowerRun run, _Hud hud, FrameSize f) {
    final relay = _Control(
      key: const ValueKey('tower-relay'),
      label: 'Estafet · ${_heroes[hud.nextHero]}',
      icon: _icon('icon_${order[hud.nextHero]}'),
      color: heroColor(hud.nextHero),
      size: f.fit(76, 22, 100),
      dots: hud.relays,
      enabled: hud.canRelay,
      onDown: () => _relay(run),
    );
    final jump = _Control(
      key: const ValueKey('tower-jump'),
      label: 'Lompat',
      icon: _art.cell('icons_b', hud.hero + 1),
      color: heroColor(hud.hero),
      size: f.fit(88, 25, 116),
      onDown: () => _jump(run),
      onUp: run.release,
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        if (hud.danger) const DangerEdges(ms: 900),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
            child: Column(
              children: [
                Row(
                  children: [
                    GlyphButton(Glyph.pause, onTap: () => setState(() => _paused = true), label: 'Jeda'),
                    const SizedBox(width: 10),
                    for (var i = 0; i < 3; i++) Bump(value: i < hud.hearts, scale: 0.8, child: CellIcon(_icon(i < hud.hearts ? 'heart' : 'heart_empty'), size: 26)),
                    const Spacer(),
                    Bump(value: hud.gems, child: GemBadge(lib: game.lib!, count: hud.gems, fontSize: 18, minDigits: 2)),
                  ],
                ),
                const SizedBox(height: 8),
                ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460), child: _climbBar(run, hud)),
                const SizedBox(height: 10),
                if (hud.boss) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(child: _pill(towerBosses[run.tower], color: Palette.red)),
                      const SizedBox(width: 6),
                      for (var i = 0; i < 3; i++) Bump(value: i < hud.hits, scale: 1, child: CellIcon(_icon(i < hud.hits ? 'heart_empty' : 'heart'), size: 28)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _pill(run.tower == 4 ? 'Lengkapi garis dengan ${_heroes[hud.hits.clamp(0, 2)]}' : _bossTips[run.tower], color: Palette.cream, ink: Palette.ink),
                ] else if (hud.warning.isNotEmpty)
                  PopIn(key: ValueKey(hud.warning), ms: 260, from: const Offset(0, -16), child: _pill(hud.warning, color: hud.warning.startsWith('Kusut') ? Palette.red : Palette.mustard, ink: hud.warning.startsWith('Kusut') ? Palette.cream : Palette.ink))
                else if (hud.hint)
                  PopIn(
                    order: 8,
                    child: Column(
                      children: [
                        _pill('Tahan Lompat untuk naik lebih tinggi', color: Palette.cream, ink: Palette.ink),
                        const SizedBox(height: 6),
                        _pill('Estafet di udara membuat pijakan', color: Palette.cream, ink: Palette.ink),
                      ],
                    ),
                  ),
                if (hud.combo > 1) ...[
                  const SizedBox(height: 14),
                  Bump(value: hud.combo, scale: 0.7, child: ToyLetters('Estafet ×${hud.combo}', size: 30, color: Palette.mustard)),
                ],
              ],
            ),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [for (final button in swapButtons ? [jump, relay] : [relay, jump]) Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: button))],
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// How far up: the hero walks along the bar to the castle.
  Widget _climbBar(TowerRun run, _Hud hud) {
    if (run.endless) return _pill('${hud.metres} m', icon: _art.cell('icons_b', 8));
    final t = (hud.metres / run.length).clamp(0.0, 1.0);
    return SizedBox(
      height: 32,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 6,
            right: 22,
            top: 11,
            height: 12,
            child: Container(
              decoration: BoxDecoration(color: Palette.cream, borderRadius: BorderRadius.circular(9), border: Border.all(color: Palette.ink, width: 2.5)),
              child: TweenAnimationBuilder(
                tween: Tween(end: t),
                duration: const Duration(milliseconds: 260),
                builder: (_, v, _) => FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: math.max(v, 0.02),
                  child: DecoratedBox(decoration: BoxDecoration(color: towerColors[run.tower], borderRadius: BorderRadius.circular(6))),
                ),
              ),
            ),
          ),
          Positioned.fill(
            right: 26,
            child: TweenAnimationBuilder(
              tween: Tween(end: t),
              duration: const Duration(milliseconds: 260),
              builder: (_, v, child) => Align(alignment: Alignment(v * 2 - 1, 0), child: child),
              child: CellIcon(_icon('icon_${order[hud.hero]}'), size: 30),
            ),
          ),
          Align(alignment: Alignment.centerRight, child: CellIcon(_art.cell('icons_b', 8), size: 36)),
        ],
      ),
    );
  }

  Widget _heading(FrameSize f, String text, {Color ink = Palette.ink}) => Center(
    child: Text(text, textAlign: TextAlign.center, style: display(f.fit(22, 6.6, 32), color: ink)),
  );

  Widget _pausePanel(FrameSize f) => PaperPanel(
    frame: f,
    color: Palette.mustard,
    head: _heading(f, 'Jeda'),
    child: Column(
      spacing: 14,
      children: [
        const SizedBox(height: 2),
        PopIn(order: 1, child: BigButton('Lanjut', frame: f, onTap: () => setState(() => _paused = false))),
        PopIn(order: 2, child: BigButton('Daftar Menara', frame: f, secondary: true, onTap: _menu)),
        PopIn(order: 3, child: _toggles(Palette.ink)),
      ],
    ),
  );

  Widget _result(TowerRun run, FrameSize f) {
    final won = run.finished;
    final page = won ? _art[run.tower == 4 ? 'tamat_art' : 'halaman_${towerSlugs[run.tower]}'] : null;
    final got = _oldMedals | _newMedals;
    return PaperPanel(
      frame: f,
      color: won ? Palette.mustard : (run.endless ? const Color(0xFF8C7AE6) : const Color(0xFFF2A0A8)),
      head: _heading(f, won ? 'Menara Ditaklukkan!' : (run.endless ? 'Skor ${run.score}' : 'Hampir Sampai!')),
      child: Column(
        spacing: 10,
        children: [
          if (won) ...[
            SizedBox(
              height: math.min(190, f.h * 0.26),
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  Rays(size: math.min(320, f.h * 0.4)),
                  if (page != null)
                    PopIn(
                      order: 2,
                      ms: 700,
                      child: DecoratedBox(
                        decoration: BoxDecoration(border: Border.all(color: Palette.ink, width: 3), borderRadius: BorderRadius.circular(10), color: Palette.cream),
                        child: ClipRRect(borderRadius: BorderRadius.circular(7), child: RawImage(image: page, height: math.min(170, f.h * 0.23), fit: BoxFit.contain)),
                      ),
                    ),
                ],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 14,
              children: [
                for (final (i, (sheet, cell, name)) in _medalArt.indexed)
                  PopIn(
                    order: 10 + i * 5,
                    from: const Offset(0, -70),
                    child: Column(
                      children: [
                        CellIcon(_art.cell(sheet, cell), size: 58, filter: got & (1 << i) != 0 ? null : grayscale, opacity: got & (1 << i) != 0 ? 1 : 0.35),
                        Text(name, style: body(12, weight: 800)),
                      ],
                    ),
                  ),
              ],
            ),
            Text(towerStory[run.tower], textAlign: TextAlign.center, style: body(14, height: 1.35)),
            if (run.tower < 4) PopIn(order: 26, child: _pill('Hadiah: ${towerRewards[run.tower]}', color: Palette.teal, icon: _art.cell('icons_b', 4 + run.tower))),
          ] else ...[
            PopIn(order: 2, ms: 700, child: CellIcon(_art.frame('kusut_wajah', 0, 0), size: math.min(130, f.h * 0.2))),
            Text(
              run.endless ? 'Tinggi ${run.height.floor()} m · Rekor ${data[_dailyKey ?? 'record'] ?? 0}' : 'Sampai ${run.height.floor()} dari ${run.length.floor()} m. ${_savedCheckpoint > 0 ? 'Bendera di ${_savedCheckpoint.floor()} m masih menunggu.' : 'Coba sekali lagi!'}',
              textAlign: TextAlign.center,
              style: body(16, height: 1.35),
            ),
          ],
          const SizedBox(height: 2),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 14,
            children: [
              if (won && run.tower < 4) BigButton('Menara Berikutnya', frame: f, onTap: () => _start(run.tower + 1)),
              BigButton(won ? 'Main Lagi' : 'Coba Lagi', frame: f, secondary: won && run.tower < 4, onTap: () => _start(run.tower, endless: run.endless, daily: _daily)),
              BigButton('Daftar Menara', frame: f, secondary: true, onTap: _menu),
            ],
          ),
        ],
      ),
    );
  }
}

/// A big round toy button that acts the moment the finger lands.
class _Control extends StatefulWidget {
  const _Control({super.key, required this.label, required this.icon, required this.color, required this.size, required this.onDown, this.onUp, this.enabled = true, this.dots = 0});
  final String label;
  final Cell? icon;
  final Color color;
  final double size;
  final VoidCallback onDown;
  final VoidCallback? onUp;
  final bool enabled;

  /// Small lights for the relays left.
  final int dots;

  @override
  State<_Control> createState() => _ControlState();
}

class _ControlState extends State<_Control> {
  bool _down = false;

  void _press() {
    if (!widget.enabled) return;
    setState(() => _down = true);
    widget.onDown();
  }

  void _release() {
    if (!_down) return;
    setState(() => _down = false);
    widget.onUp?.call();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.label,
    button: true,
    enabled: widget.enabled,
    onTap: widget.enabled
        ? () {
            widget.onDown();
            Timer(const Duration(milliseconds: 180), () => widget.onUp?.call());
          }
        : null,
    child: Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) => _press(),
      onPointerUp: (_) => _release(),
      onPointerCancel: (_) => _release(),
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              scale: _down ? 0.9 : 1,
              duration: Duration(milliseconds: _down ? 50 : 240),
              curve: _down ? Curves.easeOut : Curves.easeOutBack,
              child: SizedBox.square(
                dimension: widget.size,
                child: ToyBox(
                  down: _down,
                  color: widget.enabled ? widget.color : const Color(0xFFB9AB98),
                  radius: widget.size / 2,
                  depth: 6,
                  shade: 0.45,
                  sink: 4,
                  child: Center(child: CellIcon(widget.icon, size: widget.size * 0.68, filter: widget.enabled ? null : grayscale)),
                ),
              ),
            ),
            const SizedBox(height: 9),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              decoration: BoxDecoration(color: Palette.shade(0.82), borderRadius: BorderRadius.circular(99)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(widget.label, style: body(13, weight: 800, color: Palette.cream, height: 1.25)),
                  for (var i = 0; i < widget.dots; i++)
                    Container(
                      margin: const EdgeInsets.only(left: 4),
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(color: Palette.mustard, shape: BoxShape.circle),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
