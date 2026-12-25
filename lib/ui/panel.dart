// The notebook sheet every pop-up is made of, and the parts placed on it.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'cinema.dart';
import 'common.dart';

/// Screens slide up out of the dark instead of the plain system transition.
Route<void> cinemaRoute(Widget page) => PageRouteBuilder<void>(
  transitionDuration: const Duration(milliseconds: 520),
  reverseTransitionDuration: const Duration(milliseconds: 320),
  pageBuilder: (_, _, _) => page,
  transitionsBuilder: (_, animation, _, child) {
    final t = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
    return FadeTransition(
      opacity: t,
      child: ScaleTransition(scale: Tween(begin: 1.12, end: 1.0).animate(t), child: child),
    );
  },
);

/// A sheet from Naya's notebook, taped to the screen, with a coloured heading.
class PaperPanel extends StatelessWidget {
  const PaperPanel({super.key, required this.frame, required this.child, this.head, this.color = Palette.teal});
  final FrameSize frame;
  final Widget? head;
  final Widget child;
  final Color color;

  @override
  Widget build(BuildContext context) {
    const side = BorderSide(color: Palette.ink, width: 3);
    const inner = Radius.circular(19);
    Widget tape(double angle) => Transform.rotate(
      angle: angle,
      child: Container(
        width: 74,
        height: 22,
        decoration: BoxDecoration(
          color: const Color(0xFFFFE08A).withValues(alpha: 0.9),
          border: Border.symmetric(vertical: BorderSide(color: Palette.shade(0.18), width: 2)),
        ),
      ),
    );
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: RadialGradient(radius: 1.1, colors: [Color.fromRGBO(40, 24, 34, 0.45), Color.fromRGBO(24, 12, 24, 0.82)]),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 20, 12, 12),
          child: Center(
            child: PopIn(
              from: const Offset(0, 70),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: Palette.cream,
                        border: const Border.fromBorderSide(side),
                        borderRadius: const BorderRadius.all(Radius.circular(22)),
                        boxShadow: [BoxShadow(color: Palette.shade(0.55), offset: const Offset(0, 9))],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (head != null)
                            Container(
                              margin: const EdgeInsets.fromLTRB(3, 3, 3, 0),
                              padding: const EdgeInsets.fromLTRB(12, 11, 12, 10),
                              decoration: BoxDecoration(
                                color: color,
                                borderRadius: const BorderRadius.vertical(top: inner),
                                border: const Border(bottom: side),
                              ),
                              child: head,
                            ),
                          Flexible(
                            child: ConstrainedBox(
                              constraints: BoxConstraints(maxHeight: math.min(frame.h * 0.78, 640)),
                              // Inside the outline, so scrolled content never covers it.
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(3, head == null ? 3 : 0, 3, 3),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.vertical(top: head == null ? inner : Radius.zero, bottom: inner),
                                  child: CustomPaint(
                                    painter: const _RuledPaper(),
                                    child: SingleChildScrollView(
                                      padding: head == null ? const EdgeInsets.all(16) : const EdgeInsets.fromLTRB(14, 10, 14, 16),
                                      child: SizedBox(width: double.infinity, child: child),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(top: -10, left: -12, child: IgnorePointer(child: tape(-0.5))),
                    Positioned(top: -10, right: -12, child: IgnorePointer(child: tape(0.5))),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RuledPaper extends CustomPainter {
  const _RuledPaper();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color.fromRGBO(79, 127, 196, 0.16);
    for (var y = 27.0; y < size.height; y += 28) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 1), paint);
    }
  }

  @override
  bool shouldRepaint(_RuledPaper old) => false;
}

class BigButton extends StatelessWidget {
  const BigButton(this.label, {super.key, required this.frame, required this.onTap, this.secondary = false, this.color = Palette.mustard});
  final Color color;
  final String label;
  final FrameSize frame;
  final VoidCallback onTap;
  final bool secondary;

  @override
  Widget build(BuildContext context) => TapButton(
    onTap: onTap,
    builder: (down) => ConstrainedBox(
      constraints: BoxConstraints(minHeight: 56, minWidth: secondary ? 0 : 160),
      child: ToyBox(
        down: down,
        color: secondary ? Palette.cream : color,
        radius: 99,
        depth: 5,
        shade: 0.45,
        sink: 3,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 11),
          child: Center(widthFactor: 1, heightFactor: 1, child: Text(label, style: display(frame.fit(18, 5.5, 26)))),
        ),
      ),
    ),
  );
}

/// Equal columns at least [minWidth] wide, rows as tall as their tallest cell.
class PaperGrid extends StatelessWidget {
  const PaperGrid({super.key, required this.minWidth, required this.children, this.gap = 8});
  final double minWidth, gap;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final cols = math.max(1, ((box.maxWidth + gap) / (minWidth + gap)).floor());
      return Column(
        spacing: gap,
        children: [
          for (var i = 0; i < children.length; i += cols)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: gap,
                children: [for (var j = i; j < i + cols; j++) Expanded(child: j < children.length ? children[j] : const SizedBox())],
              ),
            ),
        ],
      );
    },
  );
}

class CellBox extends StatelessWidget {
  const CellBox({super.key, required this.children, this.empty = false, this.color = Palette.paper});
  final List<Widget> children;
  final bool empty;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      constraints: const BoxConstraints(minHeight: 72),
      padding: EdgeInsets.all(empty ? 6.5 : 4), // a real border adds its own 2.5
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(14), border: empty ? null : Border.all(color: Palette.ink, width: 2.5)),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, spacing: 2, children: children),
    );
    if (!empty) return box;
    return Opacity(opacity: 0.45, child: CustomPaint(foregroundPainter: const DashedBorder(radius: 14, width: 2.5), child: box));
  }
}
