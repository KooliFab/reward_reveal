import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reward_reveal/reward_reveal.dart';

const _lamp = Reward(child: FlutterLogo(key: Key('lamp')), label: 'Lamp');

final _shot = GlobalKey();

/// Everything that happened in one reveal.
class _Run {
  final phases = <RevealPhase>[];
  int stored = 0;
  bool finished = false;
}

Future<_Run> _open(
  WidgetTester tester, {
  List<Reward> rewards = const [_lamp],
  RewardRevealTheme? theme,
  RewardWrapping? wrapping,
  RewardRevealStyle? style,
  RewardRevealMotion? motion,
  Duration? openAfter,
  Duration? storeAfter,
  bool dismissible = true,
  bool screenReader = false,
}) async {
  final run = _Run();
  final target = GlobalKey();
  await tester.pumpWidget(
    RepaintBoundary(
      key: _shot,
      child: MaterialApp(
        key: UniqueKey(),
        theme: ThemeData(extensions: [if (theme != null) theme]),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            accessibleNavigation: screenReader,
          ),
          child: child!,
        ),
        home: Scaffold(
          body: Align(
            alignment: Alignment.topRight,
            child: Builder(
              builder: (context) => IconButton(
                key: target,
                icon: const Icon(Icons.inventory),
                onPressed: () async {
                  await showRewardReveal(
                    context,
                    rewards: rewards,
                    wrapping: wrapping,
                    style: style,
                    motion: motion,
                    openAfter: openAfter,
                    storeAfter: storeAfter,
                    dismissible: dismissible,
                    flyTo: target,
                    onPhase: run.phases.add,
                    onStored: (_) => run.stored++,
                  );
                  run.finished = true;
                },
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.byType(IconButton));
  await _pump(tester, 1200);
  return run;
}

Future<void> _pump(WidgetTester tester, int ms) async {
  for (var t = 0; t < ms; t += 50) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _tap(WidgetTester tester, [int ms = 1500]) async {
  await tester.tapAt(const Offset(400, 300));
  await _pump(tester, ms);
}

class _Spy extends RevealEffect {
  _Spy() : super(pixelSize: 6);

  final frames = <EffectFrame>[];

  @override
  void paint(Canvas canvas, EffectFrame frame) => frames.add(frame);
}

void main() {
  testWidgets('the parcel makes way for a reward that lands behind it', (
    tester,
  ) async {
    final target = GlobalKey();
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) {
            context = c;
            return Align(
              alignment: const Alignment(0, .7),
              child: SizedBox.square(key: target, dimension: 50),
            );
          },
        ),
      ),
    );
    showRewardReveal(
      context,
      rewards: const [_lamp, _lamp],
      flyTo: target,
      wrapping: ImageWrapping(
        closed: const SizedBox.square(dimension: 40),
        open: const SizedBox.square(key: Key('open'), dimension: 40),
      ),
    );
    double parcel() => tester
        .widget<Opacity>(
          find
              .ancestor(
                of: find.byKey(const Key('open')),
                matching: find.byType(Opacity),
              )
              .first,
        )
        .opacity;
    await _pump(tester, 1200);
    await _tap(tester);
    expect(parcel(), 1);
    await _tap(tester, 500);
    expect(parcel(), 0);
    // Back for the second reward.
    await _pump(tester, 1500);
    expect(parcel(), 1);
  });

  testWidgets('every combination of motion plays to the end', (tester) async {
    for (final entrance in RevealEntrance.values) {
      for (final idle in RevealIdle.values) {
        final run = await _open(
          tester,
          motion: RewardRevealMotion(entrance: entrance, idle: idle),
        );
        await _pump(tester, 1500);
        await _tap(tester);
        await _tap(tester);
        expect(run.finished, isTrue, reason: '$entrance $idle');
        expect(run.phases, RevealPhase.values);
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('without a parcel, the reward comes first', (tester) async {
    final run = await _open(tester, wrapping: const NoWrapping());
    expect(run.phases, [RevealPhase.presenting]);
    expect(find.byKey(const Key('lamp')), findsOneWidget);
    expect(tester.getCenter(find.byKey(const Key('lamp'))).dx, 400);
    await _tap(tester);
    expect(run.finished, isTrue);
  });

  testWidgets('image wrapping goes from closed to open', (tester) async {
    await _open(
      tester,
      wrapping: ImageWrapping(
        closed: const SizedBox.square(key: Key('closed'), dimension: 40),
        open: const SizedBox.square(key: Key('open'), dimension: 40),
        front: const SizedBox.square(key: Key('front'), dimension: 40),
        lid: const SizedBox.square(key: Key('lid'), dimension: 40),
      ),
    );
    expect(find.byKey(const Key('closed')), findsOneWidget);
    for (final key in ['open', 'front', 'lid']) {
      expect(find.byKey(Key(key)), findsNothing);
      // Already there, so already loaded.
      expect(find.byKey(Key(key), skipOffstage: false), findsOneWidget);
    }
    await _tap(tester, 600);
    expect(find.byKey(const Key('closed')), findsNothing);
    for (final key in ['open', 'front', 'lid']) {
      expect(find.byKey(Key(key)), findsOneWidget);
    }
    await _pump(tester, 1000);
    expect(find.byKey(const Key('lid')), findsNothing);
  });

  testWidgets('image wrapping plays each frame once, in order', (tester) async {
    await _open(
      tester,
      wrapping: ImageWrapping.frames([
        for (var i = 0; i < 5; i++)
          SizedBox.square(key: ValueKey(i), dimension: 40),
      ]),
    );
    final seen = <int>[];
    await tester.tapAt(const Offset(400, 300));
    for (var t = 0; t < 1500; t += 10) {
      await tester.pump(const Duration(milliseconds: 10));
      final now = [
        for (var i = 0; i < 5; i++)
          if (find.byKey(ValueKey(i)).evaluate().isNotEmpty) i,
      ];
      expect(now, hasLength(1));
      if (seen.isEmpty || seen.last != now.single) seen.add(now.single);
    }
    expect(seen, [0, 1, 2, 3, 4]);
  });

  testWidgets('custom effects are drawn, with the colour of the reward', (
    tester,
  ) async {
    final light = _Spy(), burst = _Spy(), landing = _Spy();
    const gold = Color(0xFFFFD700);
    final run = await _open(
      tester,
      rewards: const [
        Reward(child: FlutterLogo(), label: 'Crown', glowColor: gold),
      ],
      style: RewardRevealStyle(light: light, burst: burst, landing: landing),
    );
    expect([...light.frames, ...burst.frames, ...landing.frames], isEmpty);
    await _tap(tester);
    await _tap(tester);
    expect(run.finished, isTrue);
    for (final spy in [light, burst, landing]) {
      expect(spy.frames, isNotEmpty);
      expect(spy.frames.every((f) => f.color == gold && !f.smooth), isTrue);
      expect(
        spy.frames.every((f) => f.progress > 0 && f.progress <= 1),
        isTrue,
      );
    }
  });

  testWidgets('no effect at all', (tester) async {
    final run = await _open(
      tester,
      style: const RewardRevealStyle(light: null, burst: null, landing: null),
    );
    await _tap(tester);
    await _tap(tester);
    expect(run.finished, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the theme of the app applies, and parameters win', (
    tester,
  ) async {
    const theme = RewardRevealTheme(
      wrapping: NoWrapping(),
      labels: RewardRevealLabels(next: 'Encore'),
    );
    var run = await _open(tester, theme: theme);
    expect(run.phases, [RevealPhase.presenting]);
    expect(find.text('Encore'), findsOneWidget);

    run = await _open(tester, theme: theme, wrapping: const ParcelWrapping());
    expect(run.phases, [RevealPhase.waiting]);
    await _tap(tester);
    expect(find.text('Encore'), findsOneWidget);
  });

  testWidgets('pixel art keeps whole pixels', (tester) async {
    await _open(
      tester,
      wrapping: const NoWrapping(),
      rewards: const [
        Reward(
          child: SizedBox(key: Key('art'), width: 21, height: 33),
          label: 'Lantern',
          pixelArtSize: Size(21, 33),
        ),
      ],
    );
    final shown = tester.getRect(find.byKey(const Key('art')));
    final times = shown.width / 21;
    expect(times, greaterThan(1));
    expect(times, closeTo(times.roundToDouble(), 1e-6));
    expect(shown.height / 33, closeTo(times, 1e-6));
  });

  testWidgets('pixel-art images keep whole pixels too', (tester) async {
    await _open(
      tester,
      wrapping: ImageWrapping(
        closed: const SizedBox(key: Key('closed'), width: 46, height: 54),
        open: const SizedBox(width: 46, height: 54),
        pixelArtSize: const Size(46, 54),
      ),
      motion: const RewardRevealMotion(idle: RevealIdle.none),
    );
    final times = tester.getRect(find.byKey(const Key('closed'))).width / 46;
    expect(times, greaterThan(1));
    expect(times, closeTo(times.roundToDouble(), 1e-6));
  });

  testWidgets('an app can ask for reduced motion by itself', (tester) async {
    final phases = <RevealPhase>[];
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
      ),
    );
    showRewardReveal(
      context,
      rewards: const [_lamp],
      reducedMotion: true,
      onPhase: phases.add,
    );
    await _pump(tester, 500);
    expect(phases, [RevealPhase.presenting]);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('pixelated drawing is made of flat squares', (tester) async {
    const key = Key('paint');
    await tester.pumpWidget(
      const Center(
        child: RepaintBoundary(
          key: key,
          child: CustomPaint(size: Size(80, 80), painter: _Disc()),
        ),
      ),
    );
    await tester.runAsync(() async {
      final box = tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
      final image = await box.toImage();
      final data = (await image.toByteData(
        format: ui.ImageByteFormat.rawStraightRgba,
      ))!;
      final colors = <int>{};
      for (var y = 0; y < 80; y++) {
        for (var x = 0; x < 80; x++) {
          final color = data.getUint32((y * 80 + x) * 4);
          final corner = data.getUint32((y ~/ 8 * 8 * 80 + x ~/ 8 * 8) * 4);
          expect(color, corner, reason: 'at $x, $y');
          colors.add(color);
        }
      }
      expect(colors, hasLength(2));
      image.dispose();
    });
  });

  testWidgets('goes on by itself when asked', (tester) async {
    const second = Duration(seconds: 1);
    final run = await _open(tester, openAfter: second, storeAfter: second);
    expect(run.phases, [RevealPhase.waiting]);
    await _pump(tester, 6000);
    expect(run.finished, isTrue);
    expect(run.stored, 1);
  });

  testWidgets('a tap and the timer never count twice', (tester) async {
    const short = Duration(milliseconds: 300);
    for (var wait = 0; wait < 600; wait += 100) {
      final run = await _open(
        tester,
        rewards: const [_lamp, _lamp],
        openAfter: short,
        storeAfter: short,
      );
      await _pump(tester, wait);
      await _tap(tester, 100);
      await _tap(tester, 6000);
      expect(run.finished, isTrue);
      expect(run.stored, 2);
    }
  });

  testWidgets('waits for the user when a screen reader is on', (tester) async {
    final run = await _open(
      tester,
      openAfter: Duration.zero,
      storeAfter: Duration.zero,
      screenReader: true,
    );
    await _pump(tester, 3000);
    expect(run.phases, [RevealPhase.waiting]);
  });

  testWidgets('cannot be left early when not dismissible', (tester) async {
    final run = await _open(tester, dismissible: false);
    await tester.binding.handlePopRoute();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await _pump(tester, 500);
    expect(run.finished, isFalse);
    await _tap(tester);
    await _tap(tester);
    expect(run.finished, isTrue);
  });

  testWidgets('own details, background and buttons', (tester) async {
    final run = await _open(
      tester,
      style: RewardRevealStyle(
        background: const Text('a scene'),
        detailsBuilder: (_, reward) => Text('You got: ${reward.label}'),
        foregroundBuilder: (context, phase, _) => Align(
          alignment: Alignment.bottomLeft,
          child: TextButton(
            onPressed: Navigator.of(context).pop,
            child: Text('Skip ${phase.name}'),
          ),
        ),
      ),
    );
    expect(find.text('a scene'), findsOneWidget);
    expect(find.text('Skip waiting'), findsOneWidget);
    // Taps elsewhere still go to the reveal.
    await _tap(tester);
    expect(find.text('You got: Lamp'), findsOneWidget);
    expect(find.text('Lamp'), findsNothing);
    await tester.tap(find.text('Skip presenting'));
    await _pump(tester, 500);
    expect(run.finished, isTrue);
    expect(run.stored, 0);
  });
}

class _Disc extends CustomPainter {
  const _Disc();

  @override
  void paint(Canvas canvas, Size size) => paintPixelated(
        canvas,
        Offset.zero & size,
        8,
        (canvas) => canvas.drawCircle(
          size.center(Offset.zero),
          36,
          Paint()
            ..isAntiAlias = false
            ..color = const Color(0xFFFF0000),
        ),
      );

  @override
  bool shouldRepaint(_Disc old) => false;
}
