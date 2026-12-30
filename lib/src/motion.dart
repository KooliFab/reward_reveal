import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';

/// How the parcel arrives.
enum RevealEntrance {
  /// Falls from the top and bounces.
  drop,

  /// Comes up from the bottom.
  rise,

  /// Grows from nothing.
  pop,

  /// Appears softly, in place.
  fade,
}

/// What the parcel does while it waits.
enum RevealIdle {
  /// Shakes from time to time.
  wiggle,

  /// Jumps from time to time.
  bounce,

  /// Grows and shrinks slowly.
  breathe,

  /// Stays still.
  none,
}

/// How everything moves.
///
/// Ignored when the device asks for reduced motion.
@immutable
class RewardRevealMotion {
  /// Creates the motion of a reveal.
  const RewardRevealMotion({
    this.entrance = RevealEntrance.drop,
    this.entranceCurve,
    this.idle = RevealIdle.wiggle,
    this.idleStrength = 1,
    this.presentCurve = Curves.easeOutBack,
    this.flightCurve = Curves.easeInOutCubic,
    this.flightArc = 70,
    this.float = 5,
    this.enterDuration = const Duration(milliseconds: 700),
    this.loopDuration = const Duration(milliseconds: 2600),
    this.openDuration = const Duration(milliseconds: 1000),
    this.presentDuration = const Duration(milliseconds: 700),
    this.flightDuration = const Duration(milliseconds: 650),
    this.landingDuration = const Duration(milliseconds: 320),
  });

  /// How the parcel arrives.
  final RevealEntrance entrance;

  /// Replaces the curve that goes with [entrance].
  final Curve? entranceCurve;

  /// What the parcel does while it waits.
  final RevealIdle idle;

  /// 1 is normal, 2 is twice as strong.
  final double idleStrength;

  /// How the reward comes up.
  final Curve presentCurve;

  /// How the reward leaves.
  final Curve flightCurve;

  /// How high it goes before falling on its target.
  final double flightArc;

  /// How far the reward floats up and down while on display.
  final double float;

  /// Time for the parcel to arrive.
  final Duration enterDuration;

  /// Time between two shakes, and for the rays to move by one.
  final Duration loopDuration;

  /// Time for the parcel to open.
  final Duration openDuration;

  /// Time for the reward to come up.
  final Duration presentDuration;

  /// Time for the reward to reach its place.
  final Duration flightDuration;

  /// Time for the landing effect.
  final Duration landingDuration;
}
