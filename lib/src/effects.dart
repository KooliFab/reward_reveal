import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Something drawn around the reward: light, confetti, a ring.
///
/// Extend it to draw your own.
abstract class RevealEffect {
  /// Allows subclasses to be const.
  const RevealEffect({this.pixelSize});

  /// Shows the effect as pixel art, with pixels this wide. Null for smooth.
  final double? pixelSize;

  /// Draws one frame.
  void paint(Canvas canvas, EffectFrame frame);
}

/// What an effect knows when it draws.
@immutable
class EffectFrame {
  /// Creates a frame.
  const EffectFrame({
    required this.center,
    required this.radius,
    required this.progress,
    required this.loop,
    required this.color,
    this.smooth = true,
  });

  /// The middle of the reward, the mouth of the parcel, or the target.
  final Offset center;

  /// A good size for the effect.
  final double radius;

  /// For a light: its strength, from 0 to 1, then back to 0.
  /// For the others: goes once from 0 to 1.
  final double progress;

  /// Turns for ever from 0 to 1. Stays still with reduced motion.
  final double loop;

  /// The glow colour of the reward.
  final Color color;

  /// False for pixel art: give it to `Paint.isAntiAlias`.
  final bool smooth;
}

/// A halo with turning rays, behind the reward.
class RaysEffect extends RevealEffect {
  /// Creates rays. With [count] at 0, only the halo is left.
  const RaysEffect({
    this.count = 12,
    this.thickness = .42,
    this.halo = .55,
    this.opacity = .4,
    super.pixelSize,
  });

  /// How many rays.
  final int count;

  /// How much of the circle the rays fill, from 0 to 1.
  final double thickness;

  /// Opacity of the halo.
  final double halo;

  /// Opacity of the rays.
  final double opacity;

  @override
  void paint(Canvas canvas, EffectFrame frame) {
    final center = frame.center;
    Paint glow(double radius, double alpha) => Paint()
      ..isAntiAlias = frame.smooth
      ..shader = RadialGradient(
        colors: [
          frame.color.withValues(alpha: alpha * frame.progress),
          frame.color.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, frame.radius, glow(frame.radius, halo));
    if (count < 1) return;
    final far = frame.radius * 1.25;
    final half = math.pi / count * thickness;
    final path = Path();
    for (var i = 0; i < count; i++) {
      // One turn of the loop moves by one ray: no visible jump.
      final a = (i + frame.loop) * 2 * math.pi / count;
      path
        ..moveTo(center.dx, center.dy)
        ..lineTo(
          center.dx + math.cos(a - half) * far,
          center.dy + math.sin(a - half) * far,
        )
        ..lineTo(
          center.dx + math.cos(a + half) * far,
          center.dy + math.sin(a + half) * far,
        )
        ..close();
    }
    canvas.drawPath(path, glow(far, opacity));
  }
}

/// The shape of a bit of confetti.
enum ConfettiShape {
  /// Small bits of paper.
  paper,

  /// Dots.
  circle,

  /// Five-pointed stars.
  star,
}

/// Bits thrown when the parcel opens.
class ConfettiEffect extends RevealEffect {
  /// Creates confetti.
  const ConfettiEffect({
    this.colors = const [
      Color(0xFFFFC857),
      Color(0xFFFF8A7A),
      Color(0xFF7ED6B2),
      Color(0xFF9BB8FF),
    ],
    this.count = 26,
    this.size = 10,
    this.shape = ConfettiShape.paper,
    super.pixelSize,
  });

  /// Used in turn.
  final List<Color> colors;

  /// How many bits.
  final int count;

  /// Their average width.
  final double size;

  /// Their shape.
  final ConfettiShape shape;

  @override
  void paint(Canvas canvas, EffectFrame frame) {
    final t = frame.progress;
    if (colors.isEmpty) return;
    // Always the same bits: nothing to store, nothing random to test.
    final random = math.Random(7);
    final out = Curves.easeOutCubic.transform(t);
    for (var i = 0; i < count; i++) {
      final angle = -math.pi / 2 + (random.nextDouble() - .5) * 2.5;
      final far = frame.radius * (.45 + random.nextDouble() * .75);
      final side = size * (.6 + random.nextDouble() * .8);
      final spin = (random.nextDouble() - .5) * 14;
      final paint = Paint()
        ..isAntiAlias = frame.smooth
        ..color = colors[i % colors.length].withValues(
          alpha: t < .7 ? 1 : (1 - t) / .3,
        );
      canvas
        ..save()
        ..translate(
          frame.center.dx + math.cos(angle) * far * out,
          frame.center.dy +
              math.sin(angle) * far * out +
              frame.radius * .7 * t * t,
        )
        ..rotate(spin * t);
      switch (shape) {
        case ConfettiShape.paper:
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: Offset.zero,
                width: side,
                height: side * .6,
              ),
              const Radius.circular(2),
            ),
            paint,
          );
        case ConfettiShape.circle:
          canvas.drawCircle(Offset.zero, side / 2, paint);
        case ConfettiShape.star:
          canvas.drawPath(_star(side * .8), paint);
      }
      canvas.restore();
    }
  }

  static Path _star(double radius) => Path()
    ..addPolygon([
      for (var i = 0; i < 10; i++)
        Offset.fromDirection(
          i * math.pi / 5 - math.pi / 2,
          i.isEven ? radius : radius * .48,
        ),
    ], true);
}

/// A ring that grows where the reward lands.
class RingEffect extends RevealEffect {
  /// Creates a ring.
  const RingEffect({this.thickness = 5, super.pixelSize});

  /// Its width when it appears.
  final double thickness;

  @override
  void paint(Canvas canvas, EffectFrame frame) => canvas.drawCircle(
        frame.center,
        frame.radius * (.5 + .5 * Curves.easeOut.transform(frame.progress)),
        Paint()
          ..isAntiAlias = frame.smooth
          ..style = PaintingStyle.stroke
          ..strokeWidth = thickness * (1 - frame.progress) + .5
          ..color = frame.color.withValues(alpha: 1 - frame.progress),
      );
}
