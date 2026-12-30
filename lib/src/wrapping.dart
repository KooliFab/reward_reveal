import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'pixelated.dart';

/// What hides the reward before it opens.
///
/// Extend it to draw your own: an egg, a chest, an envelope. The reward comes
/// out between [buildBack] and [buildFront].
abstract class RewardWrapping {
  /// Allows subclasses to be const.
  const RewardWrapping();

  /// Where the reward comes out, inside the parcel.
  Alignment get mouth => const Alignment(0, .2);

  /// The part behind the reward, such as the inside of a box.
  Widget buildBack(BuildContext context, Animation<double> opening) =>
      const SizedBox.shrink();

  /// The part in front of the reward. [opening] goes from 0, closed, to 1.
  Widget buildFront(BuildContext context, Animation<double> opening);
}

/// No parcel: the reveal starts with the reward itself.
class NoWrapping extends RewardWrapping {
  /// Creates nothing to open.
  const NoWrapping();

  @override
  Widget buildFront(BuildContext context, Animation<double> opening) =>
      const SizedBox.shrink();
}

/// A cardboard parcel with a ribbon. Its lid pops off.
class ParcelWrapping extends RewardWrapping {
  /// Creates a parcel in the given colours.
  const ParcelWrapping({
    this.color = const Color(0xFFD9A066),
    this.ribbonColor = const Color(0xFFE4574F),
    this.outlineColor = const Color(0xFF5B3A29),
    this.outlineWidth = 2.2,
    this.pixelSize,
  });

  /// The cardboard.
  final Color color;

  /// The ribbon and its bow.
  final Color ribbonColor;

  /// The line around every shape.
  final Color outlineColor;

  /// Its width, for a parcel 100 wide. 0 for no line.
  final double outlineWidth;

  /// Shows the parcel as pixel art, with pixels this wide. Null for smooth.
  final double? pixelSize;

  @override
  Widget buildBack(BuildContext context, Animation<double> opening) =>
      CustomPaint(painter: _ParcelPainter(this, opening, front: false));

  @override
  Widget buildFront(BuildContext context, Animation<double> opening) =>
      CustomPaint(painter: _ParcelPainter(this, opening, front: true));
}

/// Draws in a 100 × 100 square. The box stands on y = 98.
class _ParcelPainter extends CustomPainter {
  _ParcelPainter(this.look, this.opening, {required this.front})
      : super(repaint: opening);

  final ParcelWrapping look;
  final Animation<double> opening;
  final bool front;

  static const _body = Rect.fromLTRB(12, 44, 88, 98);
  static const _lid = Rect.fromLTRB(7, 28, 93, 48);

  Color _shade(Color c, double by) => by < 0
      ? Color.lerp(c, const Color(0xFF3A2030), -by)!
      : Color.lerp(c, const Color(0xFFFFFFFF), by)!;

  Paint _fill(Color color) => Paint()
    ..isAntiAlias = look.pixelSize == null
    ..color = color;

  void _shape(Canvas canvas, Path path, Color fill) {
    canvas.drawPath(path, _fill(fill));
    if (look.outlineWidth <= 0) return;
    canvas.drawPath(
      path,
      _fill(look.outlineColor)
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = look.outlineWidth,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Wider than the parcel: the lid flies away.
    final area = Rect.fromLTRB(
      -size.width * .5,
      -size.height,
      size.width * 2,
      size.height * 1.1,
    );
    paintPixelated(canvas, area, look.pixelSize, (canvas) {
      canvas
        ..save()
        ..scale(size.width / 100, size.height / 100);
      _draw(canvas);
      canvas.restore();
    });
  }

  void _draw(Canvas canvas) {
    final t = opening.value;
    if (!front) {
      // The dark inside, seen once the lid is gone.
      _shape(
        canvas,
        Path()
          ..addPolygon(const [
            Offset(12, 46),
            Offset(20, 36),
            Offset(80, 36),
            Offset(88, 46),
          ], true),
        _shade(look.color, -.55),
      );
      return;
    }
    // The box: it squashes just before the lid pops, then settles.
    final squash = t < .3
        ? math.sin(t / .3 * math.pi / 2) * .1
        : math.max(0, .1 * (1 - (t - .3) / .15)) * math.cos((t - .3) * 30);
    canvas
      ..save()
      ..translate(50, 98)
      ..scale(1 + squash * .6, 1 - squash)
      ..translate(-50, -98);
    _shape(
      canvas,
      Path()
        ..addRRect(
          RRect.fromRectAndCorners(
            _body,
            bottomLeft: const Radius.circular(5),
            bottomRight: const Radius.circular(5),
          ),
        ),
      look.color,
    );
    canvas.drawRect(
      const Rect.fromLTRB(13.2, 48, 86.8, 54),
      _fill(_shade(look.color, -.2)),
    );
    _shape(
      canvas,
      Path()..addRect(const Rect.fromLTRB(43, 45, 57, 98)),
      look.ribbonColor,
    );
    canvas.restore();

    // The lid: pressed down, then thrown up and to the side.
    final fly = t < .3 ? 0.0 : Curves.easeOutCubic.transform((t - .3) / .7);
    final fade = t < .65 ? 1.0 : 1 - (t - .65) / .35;
    if (fade <= 0) return;
    if (fade < 1) {
      canvas.saveLayer(
        const Rect.fromLTRB(-150, -200, 250, 150),
        Paint()..color = Color.fromRGBO(0, 0, 0, fade),
      );
    } else {
      canvas.save();
    }
    canvas
      ..translate(50 + fly * 62, 48 + squash * 54 * (t < .3 ? 1 : 0) - fly * 84)
      ..rotate(fly * 1.5)
      ..translate(-50, -48);
    _shape(
      canvas,
      Path()..addRRect(RRect.fromRectAndRadius(_lid, const Radius.circular(4))),
      _shade(look.color, .14),
    );
    _shape(
      canvas,
      Path()..addRect(const Rect.fromLTRB(42, 28, 58, 48)),
      look.ribbonColor,
    );
    for (final side in const [-1.0, 1.0]) {
      _shape(
        canvas,
        Path()
          ..moveTo(50, 27)
          ..cubicTo(50 + side * 8, 8, 50 + side * 30, 8, 50 + side * 27, 19)
          ..cubicTo(50 + side * 25, 28, 50 + side * 10, 28, 50, 27)
          ..close(),
        _shade(look.ribbonColor, .1),
      );
    }
    _shape(
      canvas,
      Path()..addOval(const Rect.fromLTRB(44.5, 20, 55.5, 31)),
      look.ribbonColor,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ParcelPainter old) =>
      old.look != look || old.opening != opening;
}
