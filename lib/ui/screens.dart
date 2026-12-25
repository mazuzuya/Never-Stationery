// The title and the notebook-paper menu panels.
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../game/config.dart';
import '../game/game.dart';
import '../game/library.dart';
import '../game/save.dart';
import '../game/tower.dart';
import 'cinema.dart';
import 'common.dart';
import 'panel.dart';
import 'towers.dart';

class GameScreen extends StatelessWidget {
  const GameScreen({super.key, required this.game, required this.frame});
  final Game game;
  final FrameSize frame;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: game.ui,
    builder: (context, _) {
      final id = game.state.screen;
      final leaving = game.state.world != null;
      return AnimatedSwitcher(
        duration: const Duration(milliseconds: 260),
        reverseDuration: Duration(milliseconds: leaving ? 200 : 320),
        // The closing screen fades on top but no longer takes touches.
        layoutBuilder: (current, previous) => Stack(
          fit: StackFit.expand,
          children: [for (final p in previous) IgnorePointer(child: ExcludeSemantics(child: p)), ?current],
        ),
        child: KeyedSubtree(key: ValueKey(id), child: _screen(context, id)),
      );
    },
  );

  Widget _screen(BuildContext context, String? id) => switch (id) {
    null => const SizedBox.shrink(),
    'title' => _Title(game, frame),
    'page' => _PageScreen(game, frame),
    'slots' => Stack(
      fit: StackFit.expand,
      children: [
        RawImage(image: game.lib!.images['TITLE_ART'], fit: BoxFit.cover),
        _panel('Pilih Simpanan', 'title', _Slots(game, frame, key: ValueKey(game.ui.value))),
      ],
    ),
    'pause' => _panel('Jeda', null, _pauseMenu(context), color: Palette.mustard),
    'map' => _panel('Peta Meja', 'pause', _MapBook(game, frame), color: Palette.teal),
    'collection' => _panel('Koleksi', 'pause', _Collection(game), color: const Color(0xFFF2A0A8)),
    'tower-keeper' => _panel(
      'Kusut',
      null,
      Column(
        spacing: 16,
        children: [
          Text('Mau memanjat lagi? Aku akan menjaga menaranya.', textAlign: TextAlign.center, style: body(16)),
          BigButton('Menara Tanpa Ujung', frame: frame, onTap: () => _towers(context, (g) => TowersPage(game: g, openEndless: true))),
        ],
      ),
    ),
    'tower-gate' => _towerGate(context),
    'shop' => _panel('Toko Stiker', null, _Shop(game, frame), color: const Color(0xFFF2A0A8)),
    'settings' => _panel('Pengaturan', 'pause', _SettingsPanel(game)),
    _ => const SizedBox.shrink(),
  };

  void _towers(BuildContext context, Widget Function(Game) page) => Navigator.of(context).push<void>(cinemaRoute(page(game)));

  /// The door at the end of each world leads up its tower.
  Widget _towerGate(BuildContext context) {
    final i = towerSlugs.indexOf(game.state.world?.id ?? '');
    final open = i >= 0 && i <= (game.state.save.tower['unlocked'] as int? ?? 0);
    return _panel(
      i < 0 ? 'Menara' : 'Menara ${towerNames[i]}',
      null,
      Column(
        spacing: 14,
        children: [
          SizedBox(
            height: frame.fit(110, 32, 170),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Rays(size: frame.fit(150, 42, 220)),
                PopIn(child: CellIcon(game.lib!.cells['props_b']?['3'], size: frame.fit(96, 28, 150))),
              ],
            ),
          ),
          Text(
            open ? 'Lari otomatis, dua tombol, dan Kusut mengejar dari bawah. Di puncak ada ${towerBosses[i]}!' : 'Menara ini masih terkunci. Taklukkan Menara ${i > 0 ? towerNames[i - 1] : ''} dulu.',
            textAlign: TextAlign.center,
            style: body(frame.fit(14, 4, 17), height: 1.35),
          ),
          if (open) BigButton('Panjat!', frame: frame, onTap: () => _towers(context, (g) => TowersPage(game: g, openTower: i))),
        ],
      ),
      color: Palette.mustard,
    );
  }

  Widget _panel(String title, String? backTo, Widget child, {Color color = Palette.teal}) => PaperPanel(
    frame: frame,
    color: color,
    head: Row(
      children: [
        GlyphButton(backTo != null ? Glyph.back : Glyph.close, label: 'Kembali', onTap: () => game.showScreen(backTo)),
        const SizedBox(width: 12),
        Expanded(child: Text(title, style: display(frame.fit(18, 5.4, 26)))),
      ],
    ),
    child: child,
  );

  Widget _pauseMenu(BuildContext context) {
    final kusut = game.state.save.tower['unlocked'] == 5 && game.state.world?.id == 'kampung';
    final items = <(String, String, VoidCallback)>[
      ('Lanjut', 'icon_${game.state.active}', () => game.showScreen(null)),
      ('Peta', 'peta', () => game.showScreen('map')),
      (kusut ? 'Kusut · Menara' : 'Menara Estafet', 'swap', () => _towers(context, (g) => TowersPage(game: g))),
      ('Koleksi', 'page', () => game.showScreen('collection')),
      ('Pengaturan', 'tangki_dalam', () => game.showScreen('settings')),
      ('Ke Judul', 'panggil', game.toTitle),
    ];
    final icons = game.lib!.cells['icons']!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
      child: PaperGrid(
        minWidth: 240, // two columns on a wide screen
        gap: 11,
        children: [
          for (final (i, (label, icon, tap)) in items.indexed)
            PopIn(
              order: i + 1,
              from: Offset(i.isEven ? -46 : 46, 0),
              child: TapButton(
                onTap: tap,
                builder: (down) => SizedBox(
                  height: 54,
                  width: double.infinity,
                  child: ToyBox(
                    down: down,
                    color: i == 0 ? Palette.mustard : Palette.paper,
                    radius: 16,
                    depth: 4,
                    shade: 0.3,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        children: [
                          CellIcon(icons[icon], size: 38),
                          Expanded(child: Text(label, textAlign: TextAlign.center, style: display(frame.fit(16, 4.8, 21)))),
                          const SizedBox(width: 38),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ title

class _Title extends StatelessWidget {
  const _Title(this.game, this.frame);
  final Game game;
  final FrameSize frame;

  @override
  Widget build(BuildContext context) {
    // "Stationery" is ten letters wide; the logo fits it on any screen.
    final size = [frame.w * 0.145, frame.h * 0.17, 96.0].reduce(math.min);
    final safe = MediaQuery.viewPaddingOf(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        // The camera breathes slowly over the desk.
        ClipRect(
          child: Loop(
            ms: 24000,
            builder: (context, t, child) {
              final v = (1 - math.cos(t * math.pi * 2)) / 2;
              return Transform.translate(
                offset: Offset(-frame.w * 0.03 * v, -frame.h * 0.012 * v),
                child: Transform.scale(scale: 1.04 + 0.08 * v, child: child),
              );
            },
            child: ColoredBox(
              color: Palette.desk,
              child: RawImage(image: game.lib!.images['TITLE_ART'], fit: BoxFit.cover, filterQuality: FilterQuality.medium),
            ),
          ),
        ),
        const IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color.fromRGBO(48, 24, 60, 0.62), Color.fromRGBO(48, 24, 60, 0), Color.fromRGBO(48, 20, 30, 0), Color.fromRGBO(48, 20, 30, 0.62)],
                stops: [0, 0.36, 0.62, 1],
              ),
            ),
          ),
        ),
        const IgnorePointer(child: _DriftingPaper()),
        Positioned(
          top: safe.top + frame.h * (frame.wide ? 0.04 : 0.07),
          left: 0,
          right: 0,
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Flex(
                  direction: frame.wide ? Axis.horizontal : Axis.vertical,
                  mainAxisSize: MainAxisSize.min,
                  spacing: frame.wide ? size * 0.3 : 0,
                  children: [
                    HoppingTitle('Never', size: size * (frame.wide ? 1 : 1.12), color: Palette.mustard),
                    HoppingTitle('Stationery', size: size * (frame.wide ? 1 : 1.12), color: const Color(0xFF45C2AC), delay: 300),
                  ],
                ),
              ),
              SizedBox(height: size * 0.12),
              PopIn(
                order: 18,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                  decoration: BoxDecoration(color: Palette.shade(0.82), borderRadius: BorderRadius.circular(99)),
                  child: Text('Alat tulis yang tidak pernah bisa diam', textAlign: TextAlign.center, style: body(frame.fit(12, 3.6, 18), weight: 800, color: Palette.cream)),
                ),
              ),
            ],
          ),
        ),
        Positioned(
          bottom: safe.bottom + frame.h * 0.06,
          left: frame.w * 0.04,
          right: frame.w * 0.04,
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 14,
            runSpacing: 14,
            children: [
              PopIn(
                order: 12,
                from: const Offset(0, 90),
                child: Loop(
                  ms: 1800,
                  builder: (context, t, child) => Transform.scale(scale: 1 + 0.035 * math.sin(t * math.pi * 2), child: child),
                  child: BigButton('Main', frame: frame, onTap: game.continueGame),
                ),
              ),
              PopIn(
                order: 14,
                from: const Offset(0, 90),
                child: BigButton(
                  'Menara',
                  frame: frame,
                  color: const Color(0xFF45C2AC),
                  onTap: () {
                    if (game.state.slot == null) game.continueGame();
                    Navigator.of(context).push<void>(cinemaRoute(TowersPage(game: game)));
                    game.showScreen('title');
                  },
                ),
              ),
              PopIn(
                order: 16,
                from: const Offset(0, 90),
                child: BigButton('Simpanan', frame: frame, secondary: true, onTap: () => game.showScreen('slots')),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DriftingPaper extends StatefulWidget {
  const _DriftingPaper();

  @override
  State<_DriftingPaper> createState() => _DriftingPaperState();
}

class _DriftingPaperState extends State<_DriftingPaper> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 20))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(child: CustomPaint(size: Size.infinite, painter: PaperBits(_c, count: 24)));
}

// ------------------------------------------------------------------ save slots

class _Slots extends StatefulWidget {
  const _Slots(this.game, this.frame, {super.key});
  final Game game;
  final FrameSize frame;

  @override
  State<_Slots> createState() => _SlotsState();
}

class _SlotsState extends State<_Slots> {
  final Set<int> _confirm = {};

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Column(spacing: 12, children: [for (final (i, sv) in widget.game.state.slots.indexed) PopIn(order: i + 1, child: _card(i, sv))]),
  );

  Widget _card(int i, SaveData? sv) {
    final icons = widget.game.lib!.cells['icons']!;
    final asking = _confirm.contains(i);
    Widget stat(String icon, String text) => FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          CellIcon(icons[icon], size: 18),
          Text(text, style: body(13, height: 1.15)),
        ],
      ),
    );
    return Row(
      children: [
        Expanded(
          child: TapButton(
            onTap: () => widget.game.playSlot(i),
            builder: (_) => ToyBox(
              color: Palette.paper,
              radius: 16,
              shade: 0.3,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: Palette.teal, borderRadius: BorderRadius.circular(12)),
                      child: Text('${i + 1}', style: display(22, color: Palette.cream)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 2,
                        children: [
                          Text(sv == null ? 'Simpanan baru' : areaNames[sv.area.replaceAll('_back', '')] ?? 'Kampung Kotak Pensil', style: display(widget.frame.fit(15, 4.4, 19))),
                          if (sv == null)
                            Text('Mulai petualangan', style: body(13, height: 1.15))
                          else
                            Wrap(
                              spacing: 4,
                              children: [stat('page', '${sv.pages.length}/7'), stat('gem', '${sv.gems}'), stat('warga', '${sv.warga.length}/12 · ${sv.playTime ~/ 60} mnt')],
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (sv != null) ...[
          const SizedBox(width: 12),
          GlyphButton(
            Glyph.trash,
            small: true,
            label: asking ? 'Ketuk lagi untuk menghapus' : 'Hapus simpanan',
            color: asking ? Palette.red : Palette.cream,
            ink: asking ? Palette.cream : Palette.ink,
            onTap: () => asking ? widget.game.deleteSlot(i) : setState(() => _confirm.add(i)),
          ),
        ],
      ],
    );
  }
}

// ------------------------------------------------------------------ map

/// Left page: the first chapter. Right page: the second.
const List<(String, double, double)> _mapNodes = [
  ('kampung', 25, 15),
  ('hutan', 25, 40),
  ('lembah', 25, 64),
  ('tebing', 25, 88),
  ('gurun', 75, 13),
  ('danau', 75, 32),
  ('kota', 75, 51),
  ('laci', 75, 70),
  ('akhir', 75, 89),
];

class _MapBook extends StatelessWidget {
  const _MapBook(this.game, this.frame);
  final Game game;
  final FrameSize frame;

  @override
  Widget build(BuildContext context) {
    final sv = game.state.save;
    final here = (game.state.areaId ?? 'kampung').replaceAll('_back', '');
    final solved = nextAreas.fold<int>(0, (n, id) => n + (sv.quest[id] ?? 0));
    return Column(
      children: [
        Text('Ketuk tempat yang sudah terbuka untuk pergi ke sana.', textAlign: TextAlign.center, style: body(13, height: 1.3)),
        const SizedBox(height: 8),
        SizedBox(
          height: 400,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Palette.shade(0.4), width: 2),
              gradient: const LinearGradient(colors: [Color(0xFFFFF8E6), Color(0xFFE8D6B4), Color(0xFFFFF8E6)], stops: [0.494, 0.5, 0.506]),
            ),
            child: LayoutBuilder(
              builder: (context, box) => Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _TrailPainter([
                        for (final (_, x, y) in _mapNodes) Offset(box.maxWidth * x / 100, box.maxHeight * y / 100),
                      ]),
                    ),
                  ),
                  for (final (i, (id, x, y)) in _mapNodes.indexed)
                    Positioned(
                      left: box.maxWidth * (x / 100 - 0.23),
                      top: box.maxHeight * y / 100,
                      width: box.maxWidth * 0.46,
                      child: FractionalTranslation(
                        translation: const Offset(0, -0.5),
                        child: PopIn(order: i + 1, child: _node(id, id == here, sv)),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text('Teka-teki baru $solved/${nextAreas.length * roomsPerArea} · Halaman ${sv.pages.length}/7 · Warga ${sv.warga.length}/12', textAlign: TextAlign.center, style: body(14, weight: 800)),
      ],
    );
  }

  Widget _node(String id, bool here, SaveData sv) {
    final open = here || game.canTravel(id);
    final next = nextAreas.contains(id);
    final icons = game.lib!.cells['icons']!;
    final got = sv.pages.contains(id);
    final n = sv.quest[id] ?? 0;
    final chip = Container(
      constraints: const BoxConstraints(minHeight: 48),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: !open ? const Color(0xFFD9CDB8) : (here ? Palette.mustard : (next ? const Color(0xFF8C7AE6) : Palette.teal)),
        borderRadius: BorderRadius.circular(12),
        border: open ? Border.all(color: Palette.ink, width: 2.5) : null,
        boxShadow: open ? [BoxShadow(color: Palette.shade(0.3), offset: const Offset(0, 3))] : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(areaNames[id]!, style: display(frame.fit(12, 3.6, 16), color: !open ? const Color(0xFF6D5A4A) : (here ? Palette.ink : Palette.cream))),
          ),
          if (next)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [for (var i = 0; i < roomsPerArea; i++) CellIcon(icons['page'], size: 16, filter: i < n ? null : grayscale, opacity: i < n ? 1 : 0.45)],
            )
          else if (id != 'kampung')
            CellIcon(icons['page'], size: 18, filter: got ? null : grayscale, opacity: got ? 1 : 0.45),
        ],
      ),
    );
    if (!open) return CustomPaint(foregroundPainter: const DashedBorder(radius: 12, width: 2), child: chip);
    return TapButton(
      onTap: here ? () => game.showScreen(null) : () => game.travel(id),
      label: areaNames[id],
      builder: (_) => here ? Loop(ms: 1400, builder: (context, t, child) => Transform.scale(scale: 1 + 0.03 * math.sin(t * math.pi * 2), child: child), child: chip) : chip,
    );
  }
}

/// The dotted pencil trail between the places.
class _TrailPainter extends CustomPainter {
  const _TrailPainter(this.stops);
  final List<Offset> stops;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Palette.shade(0.35);
    for (var i = 0; i < stops.length - 1; i++) {
      final a = stops[i], b = stops[i + 1];
      final n = (a - b).distance ~/ 10;
      for (var j = 0; j <= n; j++) {
        final p = Offset.lerp(a, b, j / n)!;
        canvas.drawCircle(p.translate(math.sin(j * 0.9) * 4, 0), 2, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_TrailPainter old) => false;
}

// ------------------------------------------------------------------ collection

class _AbilityRow extends StatelessWidget {
  const _AbilityRow(this.lib, this.def, {required this.got, this.color = Palette.paper, this.centered = false});
  final Library lib;
  final AbilityDef def;
  final bool got, centered;
  final Color color;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: got ? 1 : 0.55,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(14), border: Border.all(color: Palette.ink, width: 2.5)),
      child: Row(
        children: [
          CellIcon(lib.cells['icons']![def.icon], size: 48),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(def.name, style: body(16)),
                Text(got ? def.text : 'Belum ditemukan', textAlign: centered ? TextAlign.center : null, style: body(13, height: 1.3)),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _Collection extends StatelessWidget {
  const _Collection(this.game);
  final Game game;

  @override
  Widget build(BuildContext context) {
    final sv = game.state.save;
    final lib = game.lib!;
    final pageIcon = lib.cells['icons']!['page'];
    Widget title(String t) => Padding(padding: const EdgeInsets.only(top: 12, bottom: 6), child: Text(t, style: display(18, height: 1.2)));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        title('Halaman Naya ${sv.pages.length}/7'),
        PaperGrid(
          minWidth: 64,
          children: [
            for (final id in ['hutan', 'lembah', 'tebing', ...towerSlugs.take(4)])
              if (sv.pages.contains(id))
                TapButton(
                  onTap: () {
                    if (pageDefs.containsKey(id)) {
                      game.openPage(id);
                    } else {
                      Navigator.of(context).push<void>(cinemaRoute(TowersPage(game: game, openCollection: true)));
                    }
                  },
                  label: pageDefs[id]?.$1 ?? towerNames[towerSlugs.indexOf(id)],
                  builder: (_) => CellBox(children: [CellIcon(pageIcon, size: 48)]),
                )
              else
                CellBox(empty: true, children: [CellIcon(pageIcon, size: 48, filter: grayscale)]),
          ],
        ),
        title('Warga ${sv.warga.length}/12'),
        PaperGrid(
          minWidth: 64,
          children: [
            for (final MapEntry(:key, :value) in wargaNames.entries)
              if (sv.warga.contains(key))
                CellBox(
                  children: [
                    CellIcon(lib.anims['warga']!['${key}_idle']!.frames.first, size: 48),
                    Text(value, style: body(12, weight: 800, height: 1.2)),
                  ],
                )
              else
                _unknown(),
            for (final name in towerResidents)
              if (sv.warga.contains(name))
                CellBox(
                  children: [
                    CellIcon(lib.anims['warga']!['${name}_idle']?.frames.first, size: 48),
                    Text(name, textAlign: TextAlign.center, style: body(12, weight: 800, height: 1.2)),
                  ],
                )
              else
                _unknown(),
          ],
        ),
        title('Kemampuan'),
        Column(spacing: 8, children: [for (final e in abilityDefs.entries) _AbilityRow(lib, e.value, got: sv.abilities[e.key]!)]),
      ],
    );
  }

  Widget _unknown() => CellBox(empty: true, children: [Text('?', style: body(12, weight: 800, height: 1.2))]);
}

// ------------------------------------------------------------------ shop

class _Shop extends StatelessWidget {
  const _Shop(this.game, this.frame);
  final Game game;
  final FrameSize frame;

  @override
  Widget build(BuildContext context) {
    final sv = game.state.save;
    final who = game.state.active;
    final lib = game.lib!;
    return Column(
      children: [
        const SizedBox(height: 6),
        Row(
          children: [
            CellIcon(lib.cells['icons']!['icon_$who'], size: 44),
            const SizedBox(width: 10),
            Expanded(
              child: Text('Tempel di ${charDefs[who]!.name}', style: body(16, weight: 800)),
            ),
            GemBadge(lib: lib, count: sv.gems, fontSize: frame.fit(14, 4.5, 22)),
          ],
        ),
        const SizedBox(height: 10),
        PaperGrid(
          minWidth: 72,
          children: [
            for (final (name, price) in stickerDefs)
              TapButton(
                key: ValueKey('sticker-$name'),
                onTap: () => game.buySticker(name, price),
                label: name,
                builder: (_) => _sticker(lib, name, price, owned: sv.stickers.contains(name), worn: sv.equip[who] == name),
              ),
          ],
        ),
      ],
    );
  }

  Widget _sticker(Library lib, String name, int price, {required bool owned, required bool worn}) => CellBox(
    color: worn ? Palette.mustard : (owned ? const Color(0xFFE6F4EF) : Palette.paper),
    children: [
      CellIcon(lib.cells['stickers']![name], size: 48),
      if (owned)
        Text(worn ? 'Dipakai' : 'Pakai', style: body(12, weight: 800, height: 1.2))
      else
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 2,
          children: [
            CellIcon(lib.cells['icons']!['gem'], size: 16),
            Text('$price', style: body(12, weight: 800, height: 1.2)),
          ],
        ),
    ],
  );
}

// ------------------------------------------------------------------ settings

class _SettingsPanel extends StatelessWidget {
  const _SettingsPanel(this.game);
  final Game game;

  @override
  Widget build(BuildContext context) {
    final st = game.state.settings;
    Widget toggle(String key, String label, Glyph glyph, bool on) => TapButton(
      onTap: () => game.toggleSetting(key),
      builder: (_) => Semantics(
        toggled: on,
        child: Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            color: on ? Palette.teal : const Color(0xFFD9CBB4),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Palette.ink, width: 3),
          ),
          padding: const EdgeInsets.fromLTRB(4, 10, 4, 6),
          child: Column(
            children: [
              SizedBox(height: 44, child: Center(child: GlyphIcon(glyph, size: 40, color: on ? Palette.cream : Palette.ink))),
              const SizedBox(height: 2),
              Expanded(child: Center(child: Text(label, style: display(15, color: on ? Palette.cream : Palette.ink)))),
            ],
          ),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Center(
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.center,
              children: [toggle('music', 'Musik', Glyph.music, st.music), toggle('sfx', 'Suara', Glyph.sound, st.sfx), toggle('haptics', 'Getar', Glyph.vibrate, st.haptics)],
            ),
          ),
        ),
        if (defaultTargetPlatform != TargetPlatform.android && defaultTargetPlatform != TargetPlatform.iOS) ...[
          const SizedBox(height: 8),
          Text('Keyboard', style: body(13, weight: 800, height: 1.35)),
          const SizedBox(height: 4),
          Text(
            'Panah/WASD jalan · Spasi lompat (tahan untuk melayang) · J skill 1 · K skill 2 · Q swap · 1-2-3 pilih · F diam/ikut · R panggil · E masuk',
            style: body(13, height: 1.35),
          ),
        ],
      ],
    );
  }
}

// ------------------------------------------------------------------ a page of Naya's book

class _PageScreen extends StatefulWidget {
  const _PageScreen(this.game, this.frame);
  final Game game;
  final FrameSize frame;

  @override
  State<_PageScreen> createState() => _PageScreenState();
}

class _PageScreenState extends State<_PageScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _bob = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat(reverse: true);

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.frame;
    final lib = widget.game.lib!;
    final reward = widget.game.state.reward;
    final (title, text) = pageDefs[reward?.area] ?? pageDefs['hutan']!;
    final ability = abilityDefs[reward?.ability];
    return PaperPanel(
      frame: f,
      child: Column(
        spacing: 8,
        children: [
          AnimatedBuilder(
            animation: _bob,
            builder: (context, child) {
              final v = Curves.easeInOut.transform(_bob.value);
              return Transform.translate(offset: Offset(0, -6 * v), child: Transform.rotate(angle: 2 * math.pi / 180 * v, child: child));
            },
            child: SizedBox(
              height: math.min(f.min * 0.46, 200),
              child: OverflowBox(
                maxHeight: 400,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Rays(size: math.min(f.min * 0.8, 340)),
                    PopIn(ms: 800, child: CellIcon(lib.cells['props']!['naya_page'], size: math.min(f.min * 0.46, 200))),
                  ],
                ),
              ),
            ),
          ),
          Text(title, textAlign: TextAlign.center, style: display(f.fit(20, 6, 28))),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 330),
            child: Text(text, textAlign: TextAlign.center, style: body(f.fit(14, 4, 17), height: 1.4)),
          ),
          if (ability != null) PopIn(order: 10, child: _AbilityRow(lib, ability, got: true, centered: true, color: const Color(0xFFFFF1C9))),
          BigButton('Lanjut', frame: f, onTap: () => widget.game.showScreen(null)),
        ],
      ),
    );
  }
}
