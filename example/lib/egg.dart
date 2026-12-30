import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:reward_reveal/reward_reveal.dart';

/// Your own wrapping, drawn in code: an egg that breaks in two.
class EggWrapping extends RewardWrapping {
  const EggWrapping({
    this.color = const Color(0xFFFFF1DC),
    this.spots = const Color(0xFFF7B7C5),
    this.outline = const Color(0xFF8A5A6B),
  });

  final Color color;
  final Color spots;
  final Color outline;

  @override
  Alignment get mouth => const Alignment(0, .1);

  // The lower half hides the reward while it comes out.
  @override
  Widget buildFront(BuildContext context, Animation<double> opening) =>
      CustomPaint(painter: _EggPainter(this, opening));
}

/// Draws in a 100 × 100 square.
class _EggPainter extends CustomPainter {
  _EggPainter(this.egg, this.opening) : super(repaint: opening);

  final EggWrapping egg;
  final Animation<double> opening;

  static final _crack = [
    for (var i = 0; i <= 8; i++) Offset(10 + i * 10, i.isEven ? 50 : 59),
  ];

  static final _shell = Path()
    ..moveTo(50, 6)
    ..cubicTo(74, 6, 88, 40, 88, 62)
    ..cubicTo(88, 84, 71, 98, 50, 98)
    ..cubicTo(29, 98, 12, 84, 12, 62)
    ..cubicTo(12, 40, 26, 6, 50, 6)
    ..close();

  void _half(Canvas canvas, {required bool top}) {
    final edge = top ? -20.0 : 120.0;
    final side = Path()
      ..addPolygon(
        [Offset(-20, edge), ..._crack, Offset(120, edge)],
        true,
      );
    final half = Path.combine(PathOperation.intersect, _shell, side);
    canvas
      ..drawPath(half, Paint()..color = egg.color)
      ..save()
      ..clipPath(half);
    for (final (x, y, r) in const [
      (34.0, 32.0, 7.0),
      (62.0, 24.0, 5.0),
      (28.0, 74.0, 9.0),
      (68.0, 80.0, 7.0),
      (74.0, 48.0, 6.0),
    ]) {
      canvas.drawCircle(Offset(x, y), r, Paint()..color = egg.spots);
    }
    canvas
      ..restore()
      ..drawPath(
        half,
        Paint()
          ..color = egg.outline
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 2.2,
      );
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100, size.height / 100);
    final t = opening.value;
    _half(canvas, top: false);
    final fade = t < .65 ? 1.0 : 1 - (t - .65) / .35;
    if (fade <= 0) return;
    final fly = t < .3 ? 0.0 : Curves.easeOutCubic.transform((t - .3) / .7);
    // It trembles, then flies away.
    final shake = t < .3 ? math.sin(t * 90) * .04 * (t / .3) : 0.0;
    canvas
      ..saveLayer(
        const Rect.fromLTRB(-150, -200, 250, 150),
        Paint()..color = Color.fromRGBO(0, 0, 0, fade),
      )
      ..translate(50 - fly * 60, 50 - fly * 80)
      ..rotate(shake - fly * 1.4)
      ..translate(-50, -50);
    _half(canvas, top: true);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_EggPainter old) =>
      old.egg != egg || old.opening != opening;
}
