import 'package:flutter/material.dart';

import 'image_wrapping.dart';
import 'motion.dart';
import 'reveal_stage.dart';
import 'reward.dart';
import 'style.dart';
import 'theme.dart';
import 'wrapping.dart';

/// Shows [rewards] one after the other, on top of the whole app.
///
/// The user taps to open the [wrapping], then taps again to send each reward to
/// its place. Completes when the reveal is over, or when the user goes back.
///
/// ```dart
/// await showRewardReveal(
///   context,
///   rewards: [Reward(child: Image.asset('lamp.png'), label: 'Lamp')],
///   flyTo: inventoryKey,
/// );
/// ```
///
/// Give an [ImageWrapping] for a treasure chest or a loot box, or [NoWrapping]
/// for an achievement that has no box to open.
///
/// This only shows the rewards. Save them **before** calling, so that closing
/// the app during the animation loses nothing.
///
/// [flyTo] is the key of the widget that receives the rewards, such as an
/// inventory button. Without it, or if it is not on screen, rewards fade away.
/// [onStored] is called as each one lands: a good time to refresh a counter.
/// [onPhase] is a good time to play a sound or a vibration.
///
/// [wrapping], [style], [motion] and [labels] come from the
/// [RewardRevealTheme] of the app when they are not given.
///
/// With [openAfter] and [storeAfter], the reveal goes on by itself after that
/// time. It still waits for a tap when a screen reader is on. With
/// [dismissible] at false, going back does nothing. [reducedMotion] replaces
/// the setting of the device, for an app that has its own.
Future<void> showRewardReveal(
  BuildContext context, {
  required List<Reward> rewards,
  GlobalKey? flyTo,
  RewardWrapping? wrapping,
  RewardRevealStyle? style,
  RewardRevealMotion? motion,
  RewardRevealLabels? labels,
  Duration? openAfter,
  Duration? storeAfter,
  bool dismissible = true,
  bool? reducedMotion,
  ValueChanged<RevealPhase>? onPhase,
  ValueChanged<Reward>? onStored,
}) async {
  if (rewards.isEmpty) return;
  final theme = (Theme.of(context).extension<RewardRevealTheme>() ??
          const RewardRevealTheme())
      .copyWith(
    wrapping: wrapping,
    style: style,
    motion: motion,
    labels: labels,
  );
  await Navigator.of(context, rootNavigator: true).push<void>(
    PageRouteBuilder<void>(
      opaque: false,
      transitionDuration: const Duration(milliseconds: 250),
      reverseTransitionDuration: const Duration(milliseconds: 200),
      transitionsBuilder: (_, animation, __, child) =>
          FadeTransition(opacity: animation, child: child),
      pageBuilder: (_, __, ___) => PopScope(
        canPop: dismissible,
        child: Material(
          type: MaterialType.transparency,
          child: RevealStage(
            rewards: List.unmodifiable(rewards),
            theme: theme,
            flyTo: flyTo,
            openAfter: openAfter,
            storeAfter: storeAfter,
            dismissible: dismissible,
            reducedMotion: reducedMotion,
            onPhase: onPhase,
            onStored: onStored,
          ),
        ),
      ),
    ),
  );
  onPhase?.call(RevealPhase.done);
}
