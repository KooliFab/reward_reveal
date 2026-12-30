import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:reward_reveal/reward_reveal.dart';

import 'drawings.dart';
import 'egg.dart';

void main() => runApp(const ExampleApp());

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: const Color(0xFFD9863B)),
        home: const HomePage(),
      );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _inventory = GlobalKey();
  int _stored = 0;

  static const _lamp = Reward(
    child: Drawing(paintLamp),
    label: 'Bedside lamp',
    caption: '3 days in a row',
  );
  static const _plant = Reward(child: Drawing(paintPlant), label: 'Fern');
  static const _pixelKey = Reward(
    child: PixelKey(),
    label: 'Old key',
    pixelArtSize: Size(12, 7),
  );

  Future<void> _win(
    List<Reward> rewards, {
    RewardWrapping? wrapping,
    RewardRevealStyle? style,
    RewardRevealMotion? motion,
  }) =>
      showRewardReveal(
        context,
        rewards: rewards,
        wrapping: wrapping,
        style: style,
        motion: motion,
        flyTo: _inventory,
        onStored: (_) => setState(() => _stored++),
        onPhase: (phase) {
          if (phase == RevealPhase.opening) HapticFeedback.mediumImpact();
          if (phase == RevealPhase.presenting) HapticFeedback.lightImpact();
        },
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('reward_reveal'),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Badge(
                label: Text('$_stored'),
                child:
                    Icon(Icons.inventory_2_outlined, key: _inventory, size: 32),
              ),
            ),
          ],
        ),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 16,
            children: [
              FilledButton(
                onPressed: () => _win(const [_lamp]),
                child: const Text('Win a lamp'),
              ),
              FilledButton(
                onPressed: () => _win(const [_lamp, _plant, _pixelKey]),
                child: const Text('Win three at once'),
              ),
              FilledButton(
                onPressed: () => _win(
                  const [_pixelKey],
                  wrapping: const ParcelWrapping(
                    color: Color(0xFF7B6BB0),
                    ribbonColor: Color(0xFFFFC857),
                    outlineColor: Color(0xFF2E2447),
                    outlineWidth: 3,
                    pixelSize: 5,
                  ),
                  style: RewardRevealStyle.pixelArt(),
                ),
                child: const Text('Pixel art'),
              ),
              FilledButton(
                onPressed: () => _win(
                  const [_plant],
                  wrapping: const EggWrapping(),
                  style: const RewardRevealStyle(
                    barrierColor: Color(0xE65B4B7A),
                    burst: ConfettiEffect(shape: ConfettiShape.star, size: 16),
                  ),
                  motion: const RewardRevealMotion(
                    entrance: RevealEntrance.pop,
                    idle: RevealIdle.bounce,
                  ),
                ),
                child: const Text('An egg'),
              ),
              FilledButton(
                onPressed: () => _win(
                  const [_lamp],
                  wrapping: const NoWrapping(),
                  style: const RewardRevealStyle(light: RaysEffect(count: 0)),
                ),
                child: const Text('No parcel'),
              ),
            ],
          ),
        ),
      );
}
