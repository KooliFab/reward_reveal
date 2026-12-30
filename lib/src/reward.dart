import 'package:flutter/widgets.dart';

/// Something the user has won.
@immutable
class Reward {
  /// Creates a reward drawn by [child] and named [label].
  const Reward({
    required this.child,
    required this.label,
    this.caption,
    this.flyTo,
    this.glowColor,
    this.pixelArtSize,
  });

  /// How the reward looks. It is scaled to fit, so any size works.
  final Widget child;

  /// Its name: shown under the reward and read by screen readers.
  final String label;

  /// A second, smaller line.
  final String? caption;

  /// Where this reward flies to. Overrides the `flyTo` of `showRewardReveal`.
  final GlobalKey? flyTo;

  /// The light behind this reward: gold for a rare one, for example.
  final Color? glowColor;

  /// For pixel art, the true size of the drawing, such as `Size(21, 33)`.
  ///
  /// The reward is then enlarged a whole number of times, so that all its
  /// pixels stay the same size. Load the image with `FilterQuality.none`.
  final Size? pixelArtSize;
}

/// The moments of a reveal, in order.
///
/// With several rewards, [presenting] and [storing] repeat for each of them.
/// When the device asks for reduced motion, the reveal starts at [presenting].
enum RevealPhase {
  /// The parcel has arrived and waits for a tap.
  waiting,

  /// The parcel opens.
  opening,

  /// A reward is on display.
  presenting,

  /// The reward leaves for its place.
  storing,

  /// Everything is over, or the user went back.
  done,
}

/// The words of a reveal. English by default.
@immutable
class RewardRevealLabels {
  /// Creates the words of a reveal.
  const RewardRevealLabels({
    this.open = 'Tap to open',
    this.next = 'Tap to continue',
    this.hintsVisible = true,
    this.namesVisible = true,
  });

  /// Said while the parcel waits.
  final String open;

  /// Said while a reward is on display.
  final String next;

  /// False hides [open] and [next]. Screen readers still say them.
  final bool hintsVisible;

  /// False hides the names of the rewards, for an audience that cannot read.
  /// Screen readers still say them.
  final bool namesVisible;
}
