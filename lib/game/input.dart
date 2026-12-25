// Touch controls and keyboard. Handlers only record intent; the game reads a
// snapshot each frame and the one-shot presses are cleared after it.
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'state.dart';

final Map<PhysicalKeyboardKey, String> _keymap = {
  PhysicalKeyboardKey.arrowLeft: 'left',
  PhysicalKeyboardKey.keyA: 'left',
  PhysicalKeyboardKey.arrowRight: 'right',
  PhysicalKeyboardKey.keyD: 'right',
  PhysicalKeyboardKey.arrowUp: 'up',
  PhysicalKeyboardKey.keyW: 'up',
  PhysicalKeyboardKey.arrowDown: 'down',
  PhysicalKeyboardKey.keyS: 'down',
  PhysicalKeyboardKey.space: 'jump',
  PhysicalKeyboardKey.keyZ: 'jump',
  PhysicalKeyboardKey.keyJ: 's1',
  PhysicalKeyboardKey.keyX: 's1',
  PhysicalKeyboardKey.keyK: 's2',
  PhysicalKeyboardKey.keyC: 's2',
  PhysicalKeyboardKey.keyQ: 'swap',
  PhysicalKeyboardKey.keyF: 'follow',
  PhysicalKeyboardKey.keyR: 'call',
  PhysicalKeyboardKey.keyE: 'interact',
  PhysicalKeyboardKey.escape: 'pause',
  PhysicalKeyboardKey.keyP: 'pause',
  PhysicalKeyboardKey.digit1: 'raut',
  PhysicalKeyboardKey.digit2: 'hapus',
  PhysicalKeyboardKey.digit3: 'pustaka',
  PhysicalKeyboardKey.backspace: 'reset',
};
const _oneShot = {'jump', 's1', 's2', 'swap', 'follow', 'call', 'interact', 'pause', 'reset'};
const _characters = {'raut', 'hapus', 'pustaka'};

class GameInput {
  final Set<String> _held = {};
  final Set<String> _pressed = {};
  String? _select;
  bool _touchJump = false;

  /// Virtual stick, each axis -1..1.
  final ValueNotifier<Offset> stick = ValueNotifier(Offset.zero);

  void press(String name) => _pressed.add(name);

  void select(String who) {
    _select = who;
    press('tap');
  }

  /// Returns true for keys the game uses.
  bool handleKey(KeyEvent e) {
    final k = _keymap[e.physicalKey];
    if (k == null) return false;
    if (e is KeyUpEvent) {
      _held.remove(k);
    } else if (e is KeyDownEvent) {
      if (_oneShot.contains(k)) press(k);
      if (_characters.contains(k)) _select = k;
      if (k == 'up') press('upTap');
      press('tap');
      _held.add(k);
    }
    return true;
  }

  void buttonDown(String action) {
    if (action == 'jump') _touchJump = true;
    press(action);
    press('tap');
  }

  void buttonUp(String action) {
    if (action == 'jump') _touchJump = false;
  }

  /// Moves the stick; [d] is the thumb offset divided by the stick's radius.
  void moveStick(Offset d) {
    final m = d.distance;
    final v = m > 1 ? d / m : d;
    if (v.dy < -0.7 && stick.value.dy >= -0.7) press('upTap');
    stick.value = v;
  }

  void releaseStick() => stick.value = Offset.zero;

  InputFrame snapshot() {
    final out = InputFrame()
      ..mx = _held.contains('right') ? 1 : (_held.contains('left') ? -1 : stick.value.dx)
      ..my = _held.contains('down') ? 1 : (_held.contains('up') ? -1 : stick.value.dy)
      ..jumpHeld = _touchJump || _held.contains('jump')
      ..jump = _pressed.contains('jump')
      ..s1 = _pressed.contains('s1')
      ..s2 = _pressed.contains('s2')
      ..swap = _pressed.contains('swap')
      ..follow = _pressed.contains('follow')
      ..call = _pressed.contains('call')
      ..reset = _pressed.contains('reset')
      ..interact = _pressed.contains('interact') || _pressed.contains('upTap')
      ..pause = _pressed.contains('pause')
      ..tap = _pressed.contains('tap')
      ..select = _select;
    // A stick held up keeps reporting it; prompts use the first push instead.
    if (out.my <= -0.7) out.my = 0;
    _pressed.clear();
    _select = null;
    return out;
  }

  void clear() {
    _held.clear();
    _pressed.clear();
    _select = null;
    _touchJump = false;
    stick.value = Offset.zero;
  }
}
