import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'fitted_reward.dart';
import 'wrapping.dart';

/// A parcel made of your own images, or of any widget.
///
/// Only what changes needs a drawing: the movements are done for you. Use
/// images of the same size, with the object in the same place.
class ImageWrapping extends RewardWrapping {
  /// A [closed] image, then an [open] one.
  ImageWrapping({
    required Widget closed,
    required Widget open,
    Widget? front,
    Widget? lid,
    double squash = .1,
    Alignment mouth = const Alignment(0, .2),
    Size? pixelArtSize,
  }) : this.frames(
          [closed, open],
          front: front,
          lid: lid,
          squash: squash,
          mouth: mouth,
          pixelArtSize: pixelArtSize,
        );

  /// A small animation: the first image is closed, the last one is open.
  const ImageWrapping.frames(
    this.frames, {
    this.front,
    this.lid,
    this.squash = .1,
    this.mouth = const Alignment(0, .2),
    this.pixelArtSize,
  });

  /// From closed to open.
  final List<Widget> frames;

  /// The part of the open object that hides the reward while it comes out,
  /// such as the front of a chest. Without it, the reward comes out in front.
  final Widget? front;

  /// Thrown in the air when the object opens. Not drawn before that, so the
  /// closed image must show it too.
  final Widget? lid;

  /// How much the object is pressed down before it opens. 0 for none.
  final double squash;

  /// For pixel art, the true size of the images, such as `Size(46, 54)`: they
  /// are then enlarged a whole number of times.
  final Size? pixelArtSize;

  @override
  final Alignment mouth;

  /// When the first image gives way to the next ones.
  static const _start = .22;

  /// When the last image appears.
  static const _end = .36;

  int _frame(double t) => t < _start
      ? 0
      : math.min(
          frames.length - 1,
          1 + ((t - _start) / (_end - _start) * (frames.length - 1)).floor(),
        );

  Widget _pressed(double t, Widget child) => Transform.scale(
        alignment: Alignment.bottomCenter,
        scaleX: 1 + _press(t) * .6,
        scaleY: 1 - _press(t),
        child: child,
      );

  double _press(double t) => t < _start
      ? squash * math.sin(t / _start * math.pi / 2)
      : squash *
          math.max(0, 1 - (t - _start) / .2) *
          math.cos((t - _start) * 30);

  @override
  Widget buildBack(BuildContext context, Animation<double> opening) =>
      AnimatedBuilder(
        animation: opening,
        builder: (context, _) {
          final current = _frame(opening.value);
          return _pressed(
            opening.value,
            Stack(
              fit: StackFit.expand,
              children: [
                // All of them stay in the tree, so that they are loaded.
                for (final (i, frame) in frames.indexed)
                  Offstage(offstage: i != current, child: _fit(frame)),
              ],
            ),
          );
        },
      );

  @override
  Widget buildFront(BuildContext context, Animation<double> opening) =>
      AnimatedBuilder(
        animation: opening,
        builder: (context, _) {
          final t = opening.value;
          final fly = t < _start
              ? 0.0
              : Curves.easeOutCubic.transform((t - _start) / (1 - _start));
          return Stack(
            fit: StackFit.expand,
            clipBehavior: Clip.none,
            children: [
              if (front case final front?)
                Offstage(
                  offstage: _frame(t) == 0,
                  child: _pressed(t, _fit(front)),
                ),
              if (lid case final lid?)
                Offstage(
                  offstage: t < _start || t >= 1,
                  child: Opacity(
                    opacity: t < .65 ? 1 : (1 - (t - .65) / .35).clamp(0, 1),
                    child: FractionalTranslation(
                      translation: Offset(fly * .62, -fly * .84),
                      child: Transform.rotate(
                        angle: fly * 1.5,
                        child: _fit(lid),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      );

  Widget _fit(Widget child) => FittedReward(
        pixelArtSize: pixelArtSize,
        alignment: Alignment.bottomCenter,
        child: child,
      );
}
