import 'package:flutter/widgets.dart';

import 'effects.dart';
import 'reward.dart';

/// Builds a widget about one [reward].
typedef RewardWidgetBuilder = Widget Function(
  BuildContext context,
  Reward reward,
);

/// Builds a widget for one moment of the reveal.
typedef RevealPhaseBuilder = Widget Function(
  BuildContext context,
  RevealPhase phase,
  Reward reward,
);

/// How a reveal looks, apart from the parcel.
@immutable
class RewardRevealStyle {
  /// Creates a smooth look.
  const RewardRevealStyle({
    this.barrierColor = const Color(0xE6221A33),
    this.background,
    this.glowColor = const Color(0xFFFFE3A3),
    this.light = const RaysEffect(),
    this.burst = const ConfettiEffect(),
    this.landing = const RingEffect(),
    this.rewardSize = 260,
    this.wrappingSize = 210,
    this.labelStyle = const TextStyle(
      color: Color(0xFFFFFFFF),
      fontSize: 28,
      fontWeight: FontWeight.w700,
    ),
    this.captionStyle = const TextStyle(color: Color(0xE6FFFFFF), fontSize: 16),
    this.hintStyle = const TextStyle(color: Color(0xB3FFFFFF), fontSize: 15),
    this.detailsBuilder,
    this.foregroundBuilder,
  });

  /// Creates a pixel-art look: the effects are drawn with big square pixels.
  ///
  /// Goes well with `ParcelWrapping(pixelSize: ...)` or an `ImageWrapping`,
  /// and with `Reward.pixelArtSize`. Give your own pixel font to the texts.
  RewardRevealStyle.pixelArt({
    double pixelSize = 5,
    Color barrierColor = const Color(0xE6221A33),
    Widget? background,
    Color glowColor = const Color(0xFFFFE3A3),
    TextStyle labelStyle = const TextStyle(
      color: Color(0xFFFFFFFF),
      fontSize: 28,
      fontWeight: FontWeight.w700,
    ),
    TextStyle captionStyle =
        const TextStyle(color: Color(0xE6FFFFFF), fontSize: 16),
    TextStyle hintStyle =
        const TextStyle(color: Color(0xB3FFFFFF), fontSize: 15),
    double rewardSize = 260,
    double wrappingSize = 210,
    RewardWidgetBuilder? detailsBuilder,
    RevealPhaseBuilder? foregroundBuilder,
  }) : this(
          barrierColor: barrierColor,
          background: background,
          glowColor: glowColor,
          light: RaysEffect(pixelSize: pixelSize),
          burst: ConfettiEffect(pixelSize: pixelSize, size: pixelSize * 2.4),
          landing: RingEffect(pixelSize: pixelSize, thickness: pixelSize * 2),
          labelStyle: labelStyle,
          captionStyle: captionStyle,
          hintStyle: hintStyle,
          rewardSize: rewardSize,
          wrappingSize: wrappingSize,
          detailsBuilder: detailsBuilder,
          foregroundBuilder: foregroundBuilder,
        );

  /// Covers the app during the reveal.
  final Color barrierColor;

  /// Drawn over [barrierColor]: an image, a gradient, a scene.
  final Widget? background;

  /// The colour of the light. [Reward.glowColor] replaces it.
  final Color glowColor;

  /// Behind the reward. Null for none.
  final RevealEffect? light;

  /// When the parcel opens. Null for none.
  final RevealEffect? burst;

  /// Where the last reward lands. Null for none.
  final RevealEffect? landing;

  /// The largest side of the reward. Smaller on small screens.
  final double rewardSize;

  /// The side of the parcel. Smaller on small screens.
  final double wrappingSize;

  /// Style of [Reward.label].
  final TextStyle labelStyle;

  /// Style of [Reward.caption].
  final TextStyle captionStyle;

  /// Style of [RewardRevealLabels.open] and [RewardRevealLabels.next].
  final TextStyle hintStyle;

  /// Replaces the name and the caption, under the reward.
  final RewardWidgetBuilder? detailsBuilder;

  /// Drawn over everything: a skip button, a mascot, a counter.
  ///
  /// It fills the screen. Its buttons work; elsewhere, taps go to the reveal.
  final RevealPhaseBuilder? foregroundBuilder;
}
