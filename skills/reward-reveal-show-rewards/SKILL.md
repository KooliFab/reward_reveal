---
name: reward-reveal-show-rewards
description: Use when a Flutter app that depends on reward_reveal must show or animate something the user just won - a daily reward, gift box, loot box, treasure chest, mystery box, egg, achievement, badge, level up, new item or collectible - or when changing the look of such a reveal.
metadata:
  install-from: package
---

# Show rewards with reward_reveal

`showRewardReveal` opens a full-screen scene above the app: a parcel arrives and
waits, a tap opens it, each reward is presented, then a tap sends it to its
place. It returns a `Future` that completes when the scene is over.

```dart
import 'package:reward_reveal/reward_reveal.dart';

await showRewardReveal(
  context,
  rewards: [Reward(child: Image.asset('lamp.png'), label: 'Lamp')],
  flyTo: inventoryKey, // GlobalKey on the widget that receives the reward
  onStored: (reward) => refreshInventory(),
);
```

## Rules

- Save the reward before the call. The package only shows it: it has no points,
  no random draw and no storage. The user can leave before the end.
- Do not rely on `onStored` to grant anything: it is not called when the user
  leaves early.
- After an `await`, check `context.mounted` before the call.
- `flyTo` must be the key of a widget on screen. Otherwise the reward fades away.
- Pass several rewards in one call, not one call for each.
- Do not add your own confetti, dialog or `AnimationController`: change `style`
  and `motion` instead.
- Do not turn reduced motion off. It follows the device by default.

## Choose the wrapping

| Need | `wrapping` |
|---|---|
| Gift box | Nothing: `ParcelWrapping` is the default. It takes `color` and `ribbonColor` |
| Chest or loot box, with images | `ImageWrapping(closed: ..., open: ..., front: ...)` |
| Several frames | `ImageWrapping.frames([...])` |
| Achievement or level up, no box | `const NoWrapping()` |
| Something drawn in code | A class that extends `RewardWrapping` |

## Change the look

- Whole app: add a `RewardRevealTheme` to `ThemeData.extensions`. Arguments of
  `showRewardReveal` win over it.
- `RewardRevealStyle`: `barrierColor`, `background`, `glowColor`, `labelStyle`,
  `detailsBuilder`, `foregroundBuilder` (a skip button, for example).
- `light`, `burst` and `landing` are effects: `RaysEffect`, `ConfettiEffect`,
  `RingEffect`, a class that extends `RevealEffect`, or `null` for none.
- Rare reward: set `Reward.glowColor`.
- Translations: `RewardRevealLabels(open: ..., next: ...)`.
- Movement: `RewardRevealMotion(entrance: ..., idle: ...)`, with durations and
  curves.
- Pixel art: `RewardRevealStyle.pixelArt()`, `ParcelWrapping(pixelSize: 5)`, and
  `Reward.pixelArtSize` with images loaded with `FilterQuality.none`.

## Sound, vibration, no tap

```dart
await showRewardReveal(
  context,
  rewards: rewards,
  openAfter: const Duration(seconds: 2),
  storeAfter: const Duration(seconds: 3),
  onPhase: (phase) {
    if (phase == RevealPhase.opening) HapticFeedback.mediumImpact();
  },
);
```

## Test it

The idle animation loops, so `pumpAndSettle` never ends while the scene is open.
Pump durations instead:

```dart
await tester.pump(const Duration(seconds: 1)); // the parcel has arrived
await tester.tapAt(const Offset(200, 400)); // opens it
await tester.pump(const Duration(seconds: 2)); // the reward is on display
```
