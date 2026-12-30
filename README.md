# reward_reveal

A reward animation for Flutter. When the user wins something, a gift box lands
on the screen, opens with confetti, presents the reward, then sends it flying to
its place, such as an inventory button.

![A gift box, an egg, a pixel-art parcel and a trophy open and fly to their button](doc/reveals.webp)

Use it for a daily reward, a loot box, a treasure chest, a mystery gift, a
hatching egg, an unlocked achievement or badge, a level up, a new item or a
collectible card.

- **One call:** `await showRewardReveal(context, rewards: [...])`.
- **Any widget** as a reward: image, icon, drawing, pixel art, Lottie or Rive.
- **One or several rewards**, shown one after the other.
- **Your look:** the parcel, the light, the confetti, the movement and the texts
  can all be replaced.
- **For everyone:** reduced motion, screen readers and keyboard are supported.
- **Nothing to add:** no dependency, no asset. It works on every platform, and
  above a Flame game too.

## Show a reward

```bash
flutter pub add reward_reveal
```

Until the first release on pub.dev, add it from GitHub:

```bash
flutter pub add reward_reveal --git-url=https://github.com/KooliFab/reward_reveal.git
```

```dart
import 'package:reward_reveal/reward_reveal.dart';

final inventory = GlobalKey(); // on your inventory button

await showRewardReveal(
  context,
  rewards: [Reward(child: Image.asset('lamp.png'), label: 'Lamp')],
  flyTo: inventory,
);
```

Save the reward **before** calling: this package only shows it. It holds no
points, no random draw and no storage.

## Recipes

### Daily reward or streak

```dart
await showRewardReveal(
  context,
  rewards: [
    Reward(
      child: Image.asset('coins.png'),
      label: '50 coins',
      caption: '7 days in a row',
    ),
  ],
  flyTo: walletKey,
  onStored: (_) => refreshBalance(),
);
```

### Treasure chest or loot box

Give the images of your chest. Rewards come out one by one.

```dart
await showRewardReveal(
  context,
  wrapping: ImageWrapping(
    closed: Image.asset('chest_closed.png'),
    open: Image.asset('chest_open.png'),
    front: Image.asset('chest_front.png'), // rewards come out behind it
  ),
  rewards: [
    for (final item in loot)
      Reward(
        child: Image.asset(item.image),
        label: item.name,
        glowColor: item.isRare ? Colors.amber : null,
      ),
  ],
  flyTo: inventory,
);
```

### Achievement, badge or level up

No box to open: the trophy comes first.

```dart
await showRewardReveal(
  context,
  wrapping: const NoWrapping(),
  rewards: const [
    Reward(
      child: Icon(Icons.emoji_events, color: Colors.amber),
      label: 'Level 10',
      caption: 'Achievement unlocked',
    ),
  ],
);
```

## When to use something else

- Confetti alone, without a reward to present: a confetti package.
- A scratch card or a wheel of fortune: a package made for that gesture.
- Points, streaks, quests or a leaderboard: this package has no such rules. It
  shows the result of yours.

## Sound and vibration

```dart
onPhase: (phase) {
  if (phase == RevealPhase.opening) HapticFeedback.mediumImpact();
},
```

Phases: `waiting`, `opening`, `presenting`, `storing`, `done`. `onStored` is
called as each reward lands, unless the user leaves first.

## Your own look

Set it once in the theme of the app. Anything given to `showRewardReveal` wins.

```dart
MaterialApp(
  theme: ThemeData(extensions: const [
    RewardRevealTheme(
      wrapping: ParcelWrapping(color: Colors.teal),
      style: RewardRevealStyle(glowColor: Colors.amber),
      motion: RewardRevealMotion(entrance: RevealEntrance.pop),
      labels: RewardRevealLabels(open: 'Touche pour ouvrir'),
    ),
  ]),
)
```

### The parcel

| Wrapping | For |
|---|---|
| `ParcelWrapping` | The built-in parcel, in your colours, smooth or pixel art |
| `ImageWrapping` | Your images: closed, open, and a front or a lid if you like |
| `ImageWrapping.frames` | A small animation, image by image |
| `NoWrapping` | No parcel: the reward comes first |
| Your own class | Extend `RewardWrapping` to draw anything (see the egg in the example) |

### Light, confetti, landing

Each one is a `RevealEffect`. Use `RaysEffect`, `ConfettiEffect` (paper, dots or
stars) and `RingEffect`, extend `RevealEffect` to draw your own, or pass `null`
for none. `Reward.glowColor` changes the light of one reward, for a rare one.

### Movement

`RewardRevealMotion` sets how the parcel arrives (`drop`, `rise`, `pop`,
`fade`), what it does while it waits (`wiggle`, `bounce`, `breathe`, `none`),
the height of the flight, and every duration and curve.

### Pixel art

```dart
showRewardReveal(
  context,
  style: RewardRevealStyle.pixelArt(),
  wrapping: const ParcelWrapping(pixelSize: 5),
  rewards: [
    Reward(
      label: 'Lantern',
      pixelArtSize: const Size(21, 33), // enlarged a whole number of times
      child: Image.asset('lantern.png', filterQuality: FilterQuality.none),
    ),
  ],
);
```

### Texts and buttons

`RewardRevealLabels` translates the hints. It can also hide them, and the names
of the rewards, for children who cannot read yet: screen readers still say them.
`detailsBuilder` replaces the name under the reward. `foregroundBuilder` adds
anything on top, such as a skip button. `background` puts your own scene behind.

### Behaviour

- `openAfter` and `storeAfter`: goes on without a tap.
- `dismissible: false`: going back does nothing.

## Reduced motion

When the device asks for it, the parcel is skipped and the reward appears at
once. Nothing moves. `reducedMotion` replaces that setting, for an app that has
its own.

## With an AI coding assistant

This package ships a skill that teaches its API to Claude, Codex, Cursor and
others. Once it is in your `pubspec.yaml`:

```bash
dart run skills@ get reward_reveal
```
