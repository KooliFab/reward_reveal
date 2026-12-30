import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reward_reveal/reward_reveal.dart';

const _lamp = Reward(child: FlutterLogo(key: Key('lamp')), label: 'Lamp');
const _rug = Reward(
  child: FlutterLogo(key: Key('rug')),
  label: 'Rug',
  caption: 'Very soft',
);

class _App {
  final inventory = GlobalKey();
  final phases = <RevealPhase>[];
  final stored = <String>[];
  bool finished = false;

  Future<void> open(
    WidgetTester tester, {
    List<Reward> rewards = const [_lamp],
    RewardRevealLabels labels = const RewardRevealLabels(),
    bool calm = false,
    bool withTarget = true,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: calm),
          child: child!,
        ),
        home: Scaffold(
          body: Align(
            alignment: Alignment.topRight,
            child: Builder(
              builder: (context) => IconButton(
                key: inventory,
                icon: const Icon(Icons.inventory),
                onPressed: () async {
                  await showRewardReveal(
                    context,
                    rewards: rewards,
                    labels: labels,
                    flyTo: withTarget ? inventory : null,
                    onPhase: phases.add,
                    onStored: (r) => stored.add(r.label),
                  );
                  finished = true;
                },
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(IconButton));
    await run(tester, 1200);
  }

  /// The parcel wiggles for ever: `pumpAndSettle` would never return.
  Future<void> run(WidgetTester tester, int ms) async {
    for (var t = 0; t < ms; t += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> tap(WidgetTester tester, [int ms = 1500]) async {
    await tester.tapAt(const Offset(400, 300));
    await run(tester, ms);
  }
}

void main() {
  testWidgets('waits, opens, presents, stores, ends', (tester) async {
    final app = _App();
    await app.open(tester);
    expect(app.phases, [RevealPhase.waiting]);
    expect(find.text('Tap to open'), findsOneWidget);
    expect(find.byKey(const Key('lamp')), findsNothing);

    await app.tap(tester);
    expect(find.byKey(const Key('lamp')), findsOneWidget);
    expect(find.text('Lamp'), findsOneWidget);
    expect(app.stored, isEmpty);

    await app.tap(tester);
    expect(app.stored, ['Lamp']);
    expect(app.finished, isTrue);
    expect(app.phases, RevealPhase.values);
    expect(find.byKey(const Key('lamp')), findsNothing);
  });

  testWidgets('the reward lands on its target', (tester) async {
    final app = _App();
    await app.open(tester);
    await app.tap(tester);
    await tester.tapAt(const Offset(400, 300));
    await app.run(tester, 600);
    final at = tester.getCenter(find.byKey(const Key('lamp')));
    final target = tester.getCenter(find.byKey(app.inventory));
    expect((at - target).distance, lessThan(12));
    await app.run(tester, 1000);
    expect(app.finished, isTrue);
  });

  testWidgets('several rewards come out one by one', (tester) async {
    final app = _App();
    await app.open(tester, rewards: const [_lamp, _rug]);
    await app.tap(tester);
    await app.tap(tester);
    expect(app.stored, ['Lamp']);
    expect(find.text('Rug'), findsOneWidget);
    expect(find.text('Very soft'), findsOneWidget);
    expect(app.finished, isFalse);
    await app.tap(tester);
    expect(app.stored, ['Lamp', 'Rug']);
    expect(app.finished, isTrue);
  });

  testWidgets('the background never jumps between two rewards', (
    tester,
  ) async {
    final app = _App();
    await app.open(tester, rewards: const [_lamp, _rug]);
    await app.tap(tester);
    double veil() =>
        tester.widgetList<ColoredBox>(find.byType(ColoredBox)).last.color.a;
    await tester.tapAt(const Offset(400, 300));
    var before = veil();
    var lightest = before;
    for (var i = 0; i < 100; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      final now = veil();
      expect((now - before).abs(), lessThan(.08));
      lightest = now < lightest ? now : lightest;
      before = now;
    }
    expect(lightest, lessThan(.7));
    expect(before, closeTo(.9, .01));
  });

  testWidgets('a tap finishes the presentation at once', (tester) async {
    final app = _App();
    await app.open(tester);
    await app.tap(tester, 500);
    expect(app.phases.last, RevealPhase.presenting);
    await app.tap(tester, 50);
    expect(app.phases.last, RevealPhase.presenting);
    await app.tap(tester);
    expect(app.finished, isTrue);
  });

  testWidgets('fast taps never break it', (tester) async {
    final app = _App();
    await app.open(tester, rewards: const [_lamp, _rug, _lamp]);
    for (var i = 0; i < 60 && !app.finished; i++) {
      await tester.tapAt(const Offset(400, 300));
      await tester.pump(const Duration(milliseconds: 60));
    }
    await app.run(tester, 1500);
    expect(app.stored, ['Lamp', 'Rug', 'Lamp']);
    expect(app.finished, isTrue);
  });

  testWidgets('without a target, the reward fades away', (tester) async {
    final app = _App();
    await app.open(tester, withTarget: false);
    await app.tap(tester);
    await app.tap(tester);
    expect(app.finished, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('going back closes at any moment', (tester) async {
    for (final ms in [0, 200, 500, 1500]) {
      final app = _App();
      await app.open(tester);
      if (ms > 0) await app.tap(tester, ms);
      await tester.binding.handlePopRoute();
      await app.run(tester, 1000);
      expect(app.finished, isTrue, reason: 'after $ms ms');
      expect(app.phases.last, RevealPhase.done);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('reduced motion: straight to the reward, no parcel', (
    tester,
  ) async {
    final app = _App();
    await app.open(tester, calm: true);
    expect(app.phases, [RevealPhase.presenting]);
    expect(find.text('Lamp'), findsOneWidget);
    // Nothing moves any more.
    expect(tester.hasRunningAnimations, isFalse);
    await app.tap(tester, 500);
    expect(app.finished, isTrue);
  });

  testWidgets('keyboard: enter goes on, escape leaves', (tester) async {
    final app = _App();
    await app.open(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await app.run(tester, 1500);
    expect(app.phases.last, RevealPhase.presenting);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await app.run(tester, 500);
    expect(app.finished, isTrue);
  });

  testWidgets('screen readers hear the name, even with hidden words', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final app = _App();
    await app.open(
      tester,
      rewards: const [_rug],
      labels: const RewardRevealLabels(
        hintsVisible: false,
        namesVisible: false,
      ),
    );
    expect(find.text('Tap to open'), findsNothing);
    expect(find.bySemanticsLabel('Tap to open'), findsOneWidget);
    await app.tap(tester);
    expect(find.text('Rug'), findsNothing);
    expect(
      find.bySemanticsLabel('Rug. Very soft. Tap to continue'),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('fits small, wide and large-text screens', (tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    for (final size in const [
      Size(320, 480),
      Size(740, 340),
      Size(1200, 900)
    ]) {
      tester.view.physicalSize = size;
      final app = _App();
      await app.open(tester, rewards: const [_rug]);
      await tester.tapAt(size.center(Offset.zero));
      await app.run(tester, 1500);
      expect(tester.takeException(), isNull, reason: '$size');
      final reward = tester.getRect(find.byKey(const Key('rug')));
      final label = tester.getRect(find.text('Rug'));
      final hint = tester.getRect(find.text('Tap to continue'));
      expect(reward.top, greaterThanOrEqualTo(0), reason: '$size');
      expect(label.top, greaterThanOrEqualTo(reward.bottom - 6),
          reason: '$size');
      expect(hint.top, greaterThan(label.bottom), reason: '$size');
      await tester.binding.handlePopRoute();
      await app.run(tester, 500);
    }
  });

  testWidgets('no reward: nothing opens', (tester) async {
    final app = _App();
    await app.open(tester, rewards: const []);
    expect(app.finished, isTrue);
    expect(app.phases, isEmpty);
  });
}
