// The in-game overlay: party, hearts, gems, hints, and the touch controls.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/config.dart';
import '../game/game.dart';
import '../game/library.dart';
import '../game/sim.dart';
import 'cinema.dart';
import 'common.dart';

const _skillIcons = {
  'raut': ('skill_serut', 'skill_tuang'),
  'hapus': ('skill_hapus', 'skill_remah'),
  'pustaka': ('skill_jembatan', 'skill_jepret'),
};

class Hud extends StatefulWidget {
  const Hud({super.key, required this.game, required this.frame});
  final Game game;
  final FrameSize frame;

  @override
  State<Hud> createState() => _HudState();
}

class _HudState extends State<Hud> {
  Object? _shown;

  Game get game => widget.game;
  FrameSize get f => widget.frame;
  Library get lib => game.lib!;
  Cell? _icon(String name) => lib.cells['icons']![name];

  @override
  void initState() {
    super.initState();
    game.tick.addListener(_refresh);
    game.ui.addListener(_refresh);
  }

  @override
  void dispose() {
    game.tick.removeListener(_refresh);
    game.ui.removeListener(_refresh);
    super.dispose();
  }

  /// Everything the overlay shows; it only rebuilds when one of these changes.
  Object _snapshot() {
    final s = game.state;
    final raut = s.chars['raut'];
    final hapus = s.chars['hapus'];
    final pustaka = s.chars['pustaka'];
    return (
      (s.screen == null && s.world != null, s.active, s.party.length, s.hearts, s.save.gems, s.followMode),
      (raut?.shavings, s.save.abilities['tangki'], hapus?.size, (pustaka?.wetT ?? 0) > 0, pustaka?.pose),
      (currentRoom(s)?.name, s.hintT > 0, s.hint, s.toastT > 0 && !s.arriving, s.toastMsg, s.prompt?.id, s.cutscene?.step),
    );
  }

  void _refresh() {
    final now = _snapshot();
    if (now != _shown) setState(() => _shown = now);
  }

  @override
  Widget build(BuildContext context) {
    final s = game.state;
    final playing = s.screen == null && s.world != null;
    final pad = f.fit(6, 2, 12);
    final trio = f.fit(44, 12, 60);
    final cutscene = s.cutscene;
    final prompt = s.prompt;
    final many = s.party.length > 1;
    return Visibility(
      visible: playing,
      maintainState: true,
      child: LayoutBuilder(
        builder: (context, box) => Stack(
          children: [
            if (playing && s.hearts == 1 && cutscene == null) const Positioned.fill(child: DangerEdges()),
            Positioned(left: pad, top: pad, child: _party(trio, many)),
            Positioned(right: pad, top: pad, child: _corner()),
            Positioned(
              top: f.wide ? pad : pad + trio + 96,
              left: 0,
              right: 0,
              child: _Fading(
                show: s.hintT > 0 && s.hint.isNotEmpty && cutscene == null,
                ms: 250,
                child: Container(
                  constraints: BoxConstraints(maxWidth: f.wide ? math.min(box.maxWidth * 0.46, 420) : math.min(box.maxWidth * 0.86, 460)),
                  padding: f.wide ? const EdgeInsets.symmetric(horizontal: 12, vertical: 6) : const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color.fromRGBO(255, 246, 224, 0.95),
                    border: Border.all(color: Palette.ink, width: 2.5),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [BoxShadow(color: Palette.shade(0.3), offset: const Offset(0, 4))],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CellIcon(_icon('page'), size: f.fit(24, 7, 34)),
                      const SizedBox(width: 8),
                      Flexible(child: Text(s.hint, style: body(f.wide ? f.fit(12, 3.6, 15) : f.fit(13, 3.8, 16), height: 1.3))),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              top: box.maxHeight * (f.wide ? 0.26 : 0.3),
              left: 0,
              right: 0,
              child: _Fading(
                show: s.toastT > 0 && !s.arriving && s.toastMsg != s.banner.title,
                ms: 200,
                child: Container(
                  constraints: BoxConstraints(maxWidth: math.min(box.maxWidth * 0.84, 420)),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(color: Palette.shade(0.86), borderRadius: BorderRadius.circular(99)),
                  child: Text(s.toastMsg, textAlign: TextAlign.center, style: display(f.fit(14, 4, 18), color: Palette.cream, height: 1.2)),
                ),
              ),
            ),
            if (cutscene == null) ...[
              Positioned(left: 0, bottom: 0, width: box.maxWidth * 0.46, height: box.maxHeight * 0.46, child: _Stick(game: game, frame: f)),
              Positioned(right: f.fit(10, 3.5, 26), bottom: f.fit(10, 3.5, 26), child: _actionPad(many)),
            ],
            if (prompt != null && cutscene == null)
              Positioned(
                left: 0,
                right: 0,
                bottom: f.wide ? box.maxHeight * 0.3 : math.max(box.maxHeight * 0.275, 150),
                child: Center(
                  child: _Bobbing(
                    child: PadButton(
                      key: const ValueKey('prompt'),
                      game: game,
                      action: 'interact',
                      label: 'Masuk',
                      builder: (down) => Container(
                        constraints: BoxConstraints(minHeight: 48, maxWidth: box.maxWidth * 0.8),
                        child: ToyBox(
                          color: Palette.mustard,
                          radius: 99,
                          depth: 4,
                          shade: 0.4,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
                            child: Center(
                              widthFactor: 1,
                              heightFactor: 1,
                              child: Text(
                                prompt.type == 'shop' ? 'Buka Toko Stiker' : (prompt.type == 'fold' ? prompt.label : 'Masuk: ${prompt.label}'),
                                style: display(f.fit(15, 4.2, 19)),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (cutscene != null && cutscene.step < introLines.length)
              Positioned(left: 0, right: 0, bottom: f.fit(12, 4, 28), child: IgnorePointer(child: Center(child: _dialog(introLines[cutscene.step], box.maxWidth)))),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- top corners

  Widget _party(double size, bool many) {
    final s = game.state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (final k in order)
              if (s.party.contains(k)) Padding(padding: const EdgeInsets.only(right: 4), child: _face(k, size)),
          ],
        ),
        const SizedBox(height: 4),
        IgnorePointer(
          child: Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Row(
              children: [
                for (var i = 0; i < maxHearts; i++)
                  Padding(
                    padding: EdgeInsets.only(right: (f.w * 0.008).clamp(2, 6)),
                    child: Bump(value: i < s.hearts, scale: 0.8, child: CellIcon(_icon(i < s.hearts ? 'heart' : 'heart_empty'), size: f.fit(16, 4.6, 22))),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (many)
          Row(
            children: [
              _round('follow', s.followMode == 'rest' ? 'diam' : 'ikut', 'Diam atau Ikut'),
              const SizedBox(width: 12),
              _round('call', 'panggil', 'Panggil'),
            ],
          ),
      ],
    );
  }

  Widget _face(String k, double size) {
    final s = game.state;
    final active = s.active == k;
    final c = s.chars[k];
    final wet = k == 'pustaka' && (c?.wetT ?? 0) > 0;
    final cap = s.save.abilities['tangki']! ? 3 : 1;
    return Semantics(
      button: true,
      label: charDefs[k]!.name,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => game.input.select(k),
        child: AnimatedScale(
          scale: active ? 1.14 : 1,
          duration: const Duration(milliseconds: 150),
          child: SizedBox.square(
            dimension: size,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                if (active)
                  const Positioned(
                    left: -3,
                    top: -3,
                    right: -3,
                    bottom: -3,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(radius: 0.7, colors: [Color.fromRGBO(255, 238, 170, 0.55), Color.fromRGBO(255, 238, 170, 0)], stops: [0, 0.68]),
                      ),
                    ),
                  ),
                AnimatedScale(
                  scale: k == 'hapus' ? const [1.0, 0.82, 0.66][c?.size ?? 0] : 1,
                  duration: const Duration(milliseconds: 250),
                  child: CellIcon(_icon('icon_$k'), size: size, shadow: !wet, filter: wet ? _wetFilter : (active ? null : _dimFilter)),
                ),
                if (k == 'raut')
                  Positioned(
                    left: -20,
                    right: -20,
                    bottom: -4,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
                        decoration: BoxDecoration(color: Palette.cream, borderRadius: BorderRadius.circular(6)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [for (var i = 0; i < cap; i++) _pip(i < (c?.shavings ?? 0))]),
                      ),
                    ),
                  ),
                if (wet)
                  Positioned(
                    right: 2,
                    top: 2,
                    child: Transform.rotate(
                      angle: -math.pi / 4,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: const Color(0xFF2B2D5C),
                          border: Border.all(color: Palette.cream, width: 1.5),
                          borderRadius: const BorderRadius.only(topLeft: Radius.circular(6), topRight: Radius.circular(6), bottomRight: Radius.circular(6)),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// A belly slot: filled while it holds shavings.
  Widget _pip(bool full) => Container(
    width: 7,
    height: 7,
    margin: const EdgeInsets.symmetric(horizontal: 1),
    decoration: BoxDecoration(shape: BoxShape.circle, color: full ? Palette.brown : null, border: Border.all(color: Palette.brown)),
  );

  Widget _round(String action, String icon, String label) => PadButton(
    key: ValueKey(action),
    game: game,
    action: action,
    label: label,
    builder: (down) => SizedBox.square(
      dimension: 44,
      child: ToyBox(down: down, color: const Color.fromRGBO(255, 246, 224, 0.88), radius: 22, border: 2.5, child: Center(child: CellIcon(_icon(icon), size: 30))),
    ),
  );

  Widget _corner() {
    final s = game.state;
    final room = currentRoom(s);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Row(
          children: [
            IgnorePointer(child: Bump(value: s.save.gems, child: GemBadge(lib: lib, count: s.save.gems, fontSize: f.fit(14, 4.5, 22), minDigits: 2))),
            const SizedBox(width: 10),
            GlyphButton(Glyph.pause, label: 'Jeda', onTap: () => game.showScreen('pause')),
          ],
        ),
        const SizedBox(height: 10),
        if (room != null)
          Container(
            padding: const EdgeInsets.fromLTRB(10, 2, 2, 2),
            decoration: BoxDecoration(
              color: const Color.fromRGBO(255, 246, 224, 0.92),
              border: Border.all(color: Palette.red, width: 2),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Text(room.name, style: display(f.fit(12, 3.4, 15), color: Palette.red)),
                const SizedBox(width: 8),
                PadButton(
                  key: const ValueKey('reset'),
                  game: game,
                  action: 'reset',
                  label: 'Ulang ruang',
                  builder: (down) => SizedBox.square(
                    dimension: 44,
                    child: ToyBox(down: down, radius: 12, border: 2.5, child: const Center(child: GlyphIcon(Glyph.reset, size: 22))),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // ---------------------------------------------------------------- thumb controls

  Widget _actionPad(bool many) {
    final s = game.state;
    final w = f.fit(178, 48, 236);
    final h = w * 1.08;
    final (i1, i2) = _skillIcons[s.active]!;
    final folded = s.active == 'pustaka' && s.chars['pustaka']?.pose != 'stand';
    Widget button(String action, String label, double right, double bottom, double size, Widget child, Color color) => Positioned(
      right: w * right,
      bottom: h * bottom,
      width: w * size,
      height: w * size,
      child: PadButton(
        key: ValueKey(action),
        game: game,
        action: action,
        label: label,
        builder: (down) => ToyBox(down: down, color: color, radius: w, depth: 4, shade: 0.38, sink: 3, child: Center(child: child)),
      ),
    );
    Widget icon(String name, double size) => CellIcon(_icon(name), size: (w * size - 6) * 0.76);
    return SizedBox(
      width: w,
      height: h,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (many) button('swap', 'Swap', 0.02, 0.52, 0.28, icon('swap', 0.28), const Color(0xFFFBE6C8)),
          button('s2', 'Skill 2', 0.3, 0.4, 0.3, icon(i2, 0.3), Palette.cream),
          button('s1', 'Skill 1', 0.49, 0.02, 0.3, icon(folded ? 'skill_tangga' : i1, 0.3), Palette.cream),
          button('jump', 'Lompat', 0, 0, 0.44, GlyphIcon(Glyph.jump, size: (w * 0.44 - 6) * 0.56, color: Palette.cream, stroke: 3.4, shadow: true), Palette.mustard),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- cutscene

  Widget _dialog(({String who, String text}) line, double maxWidth) {
    final face = f.fit(52, 14, 72);
    return SizedBox(
      width: math.min(maxWidth * 0.92, 560),
      child: ToyBox(
        radius: 18,
        depth: 5,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 13),
          child: Row(
            children: [
              CellIcon(line.who == 'kusut' ? lib.anims['kusut']!['idle']!.frames.first : _icon('icon_${line.who}'), size: face),
              const SizedBox(width: 12),
              Expanded(child: Text(line.text, style: body(f.fit(14, 4, 18), weight: 800, height: 1.3))),
              const SizedBox(width: 12),
              SizedBox(
                height: face,
                child: Align(alignment: Alignment.bottomRight, child: Text('Ketuk', style: body(12, weight: 800, color: Palette.brown))),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// saturate(0.75) then brightness(0.92)
const _dimFilter = ColorFilter.matrix([
  0.7389, 0.1645, 0.0166, 0, 0, //
  0.0489, 0.8545, 0.0166, 0, 0,
  0.0489, 0.1645, 0.7066, 0, 0,
  0, 0, 0, 1, 0,
]);

final _wetFilter = ColorFilter.matrix(_wetMatrix());

/// hue-rotate(160deg) saturate(1.4) brightness(0.8), the soaked-in-ink look.
List<double> _wetMatrix() {
  final c = math.cos(160 * math.pi / 180);
  final s = math.sin(160 * math.pi / 180);
  final hue = [
    [0.213 + c * 0.787 - s * 0.213, 0.715 - c * 0.715 - s * 0.715, 0.072 - c * 0.072 + s * 0.928],
    [0.213 - c * 0.213 + s * 0.143, 0.715 + c * 0.285 + s * 0.140, 0.072 - c * 0.072 - s * 0.283],
    [0.213 - c * 0.213 - s * 0.787, 0.715 - c * 0.715 + s * 0.715, 0.072 + c * 0.928 + s * 0.072],
  ];
  const k = 1.4;
  const lum = [0.213, 0.715, 0.072];
  double sat(int r, int col) => (lum[col] * (1 - k) + (r == col ? k : 0)) * 0.8;
  double cell(int r, int col) => sat(r, 0) * hue[0][col] + sat(r, 1) * hue[1][col] + sat(r, 2) * hue[2][col];
  return [
    for (var r = 0; r < 3; r++) ...[cell(r, 0), cell(r, 1), cell(r, 2), 0, 0],
    0, 0, 0, 1, 0,
  ];
}

/// A control that acts the moment it is touched, also with other fingers down.
class PadButton extends StatefulWidget {
  const PadButton({super.key, required this.game, required this.action, required this.label, required this.builder});
  final Game game;
  final String action, label;
  final Widget Function(bool down) builder;

  @override
  State<PadButton> createState() => _PadButtonState();
}

class _PadButtonState extends State<PadButton> {
  bool _down = false;

  void _release() {
    if (!_down) return;
    widget.game.input.buttonUp(widget.action);
    if (mounted) setState(() => _down = false);
  }

  @override
  void dispose() {
    if (_down) widget.game.input.buttonUp(widget.action);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: widget.label,
    child: Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) {
        widget.game.input.buttonDown(widget.action);
        setState(() => _down = true);
      },
      onPointerUp: (_) => _release(),
      onPointerCancel: (_) => _release(),
      child: widget.builder(_down),
    ),
  );
}

/// The walking stick. A touch anywhere in its corner steers it.
class _Stick extends StatefulWidget {
  const _Stick({required this.game, required this.frame});
  final Game game;
  final FrameSize frame;

  @override
  State<_Stick> createState() => _StickState();
}

class _StickState extends State<_Stick> {
  int? _pointer;

  @override
  void dispose() {
    if (_pointer != null) widget.game.input.releaseStick();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.frame;
    final input = widget.game.input;
    final inset = f.fit(12, 4, 28);
    final size = f.fit(104, 28, 150);
    final radius = math.max(36.0, size * 0.42);
    return LayoutBuilder(
      builder: (context, box) {
        final center = Offset(inset + size / 2, box.maxHeight - inset - size / 2);
        void move(PointerEvent e) {
          if (e.pointer == _pointer) input.moveStick((e.localPosition - center) / radius);
        }

        void end(PointerEvent e) {
          if (e.pointer != _pointer) return;
          _pointer = null;
          input.releaseStick();
        }

        return Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) {
            _pointer = e.pointer;
            move(e);
            input.press('tap');
          },
          onPointerMove: move,
          onPointerUp: end,
          onPointerCancel: end,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: inset,
                bottom: inset,
                width: size,
                height: size,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Palette.shade(0.55), width: 3),
                    gradient: const RadialGradient(radius: 0.7, colors: [Color.fromRGBO(255, 246, 224, 0.55), Color.fromRGBO(255, 246, 224, 0.28)]),
                  ),
                  child: Center(
                    child: ValueListenableBuilder(
                      valueListenable: input.stick,
                      builder: (context, v, child) => Transform.translate(offset: v * radius * 0.6, child: child),
                      child: SizedBox.square(dimension: (size - 6) * 0.46, child: ToyBox(radius: size, child: const SizedBox.expand())),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Fading extends StatelessWidget {
  const _Fading({required this.show, required this.ms, required this.child});
  final bool show;
  final int ms;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedOpacity(
      opacity: show ? 1 : 0,
      duration: Duration(milliseconds: ms),
      child: AnimatedSlide(
        offset: Offset(0, show ? 0 : -0.35),
        duration: Duration(milliseconds: show ? 380 : ms),
        curve: show ? Curves.easeOutBack : Curves.easeIn,
        child: Center(child: child),
      ),
    ),
  );
}

class _Bobbing extends StatefulWidget {
  const _Bobbing({required this.child});
  final Widget child;

  @override
  State<_Bobbing> createState() => _BobbingState();
}

class _BobbingState extends State<_Bobbing> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 600))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, child) => Transform.translate(offset: Offset(0, -4 * Curves.easeInOut.transform(_c.value)), child: child),
    child: widget.child,
  );
}
