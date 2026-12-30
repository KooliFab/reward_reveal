import 'package:flutter/material.dart';

import 'motion.dart';
import 'reward.dart';
import 'style.dart';
import 'wrapping.dart';

/// The look of every reveal of an app, set once.
///
/// ```dart
/// MaterialApp(
///   theme: ThemeData(extensions: const [
///     RewardRevealTheme(wrapping: ParcelWrapping(color: Colors.teal)),
///   ]),
/// )
/// ```
///
/// Anything given to `showRewardReveal` wins over the theme.
@immutable
class RewardRevealTheme extends ThemeExtension<RewardRevealTheme> {
  /// Creates the look of an app.
  const RewardRevealTheme({
    this.wrapping = const ParcelWrapping(),
    this.style = const RewardRevealStyle(),
    this.motion = const RewardRevealMotion(),
    this.labels = const RewardRevealLabels(),
  });

  /// What hides the reward.
  final RewardWrapping wrapping;

  /// Colours, light, confetti and texts.
  final RewardRevealStyle style;

  /// How everything moves.
  final RewardRevealMotion motion;

  /// The words.
  final RewardRevealLabels labels;

  @override
  RewardRevealTheme copyWith({
    RewardWrapping? wrapping,
    RewardRevealStyle? style,
    RewardRevealMotion? motion,
    RewardRevealLabels? labels,
  }) =>
      RewardRevealTheme(
        wrapping: wrapping ?? this.wrapping,
        style: style ?? this.style,
        motion: motion ?? this.motion,
        labels: labels ?? this.labels,
      );

  @override
  RewardRevealTheme lerp(RewardRevealTheme? other, double t) =>
      t < .5 || other == null ? this : other;
}
