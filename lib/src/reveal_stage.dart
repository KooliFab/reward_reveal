import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'effects.dart';
import 'fitted_reward.dart';
import 'motion.dart';
import 'pixelated.dart';
import 'reward.dart';
import 'style.dart';
import 'theme.dart';
import 'wrapping.dart';

/// The full-screen scene. Private: use `showRewardReveal`.
class RevealStage extends StatefulWidget {
  /// Creates the scene. See `showRewardReveal`.
  const RevealStage({
    super.key,
    required this.rewards,
    required this.theme,
    this.flyTo,
    this.openAfter,
    this.storeAfter,
    this.dismissible = true,
    this.reducedMotion,
    this.onPhase,
    this.onStored,
  });

  /// Shown in order. Never empty.
  final List<Reward> rewards;

  /// Everything about the look.
  final RewardRevealTheme theme;

  /// Where rewards fly to.
  final GlobalKey? flyTo;

  /// Opens by itself after this time.
  final Duration? openAfter;

  /// Stores each reward by itself after this time.
  final Duration? storeAfter;

  /// Whether the escape key closes the reveal.
  final bool dismissible;

  /// Replaces the setting of the device.
  final bool? reducedMotion;

  /// Called at each step.
  final ValueChanged<RevealPhase>? onPhase;

  /// Called when a reward lands.
  final ValueChanged<Reward>? onStored;

  @override
  State<RevealStage> createState() => _RevealStageState();
}

class _RevealStageState extends State<RevealStage>
    with TickerProviderStateMixin {
  AnimationController _controller(Duration duration) => AnimationController(
        vsync: this,
        duration: duration,
        // Reduced motion is handled here, by skipping steps.
        animationBehavior: AnimationBehavior.preserve,
      );

  /// The parcel lands.
  late final _enter = _controller(_motion.enterDuration);

  /// Wiggles, floating, turning rays.
  late final _idle = _controller(_motion.loopDuration);
  late final _open = _controller(_motion.openDuration);

  /// The current reward rises.
  late final _present = _controller(_motion.presentDuration);

  /// The current reward leaves.
  late final _store = _controller(_motion.flightDuration);

  /// The ring where it landed.
  late final _land = _controller(_motion.landingDuration);

  RevealPhase? _phase;
  Timer? _auto;
  int _index = 0;
  bool _calm = false;
  Rect? _target;
  ModalRoute<Object?>? _route;

  /// Gone, or fading out: no more steps, no more callbacks.
  bool get _over => !mounted || !(_route?.isActive ?? true);

  RewardWrapping get _wrapping => widget.theme.wrapping;
  RewardRevealStyle get _style => widget.theme.style;
  RewardRevealMotion get _motion => widget.theme.motion;
  RewardRevealLabels get _labels => widget.theme.labels;

  /// Whether there is a parcel to open.
  bool get _wrapped => !_calm && _wrapping is! NoWrapping;

  Reward get _reward => widget.rewards[_index];
  bool get _last => _index == widget.rewards.length - 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
    if (_phase != null) return;
    _calm = widget.reducedMotion ?? MediaQuery.disableAnimationsOf(context);
    _phase = RevealPhase.waiting;
    // After the frame: the callback may call setState in the app.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_over) return;
      if (_calm) {
        _open.value = 1;
        unawaited(_showReward());
        return;
      }
      _idle.repeat();
      if (_wrapped) {
        unawaited(_waitForTap());
      } else {
        _open.forward(from: _burstAt);
        unawaited(_showReward());
      }
    });
  }

  @override
  void dispose() {
    _auto?.cancel();
    for (final c in [_enter, _idle, _open, _present, _store, _land]) {
      c.dispose();
    }
    super.dispose();
  }

  void _go(RevealPhase phase) {
    _auto?.cancel();
    setState(() => _phase = phase);
    widget.onPhase?.call(phase);
  }

  /// Goes on by itself, unless a screen reader needs the time to speak.
  void _advanceAfter(Duration? delay) {
    if (delay == null || MediaQuery.accessibleNavigationOf(context)) return;
    _auto?.cancel();
    _auto = Timer(delay, _advance);
  }

  Future<void> _waitForTap() async {
    widget.onPhase?.call(RevealPhase.waiting);
    await _enter.forward();
    if (_over || _phase != RevealPhase.waiting) return;
    _advanceAfter(widget.openAfter);
  }

  /// One tap: go to the next step, or finish the current one at once.
  void _advance() {
    if (_over) return;
    switch (_phase) {
      case RevealPhase.waiting when _wrapped:
        unawaited(_openParcel());
      case RevealPhase.presenting when _present.isAnimating:
        _open.value = 1;
        _present.value = 1;
        _advanceAfter(widget.storeAfter);
      case RevealPhase.presenting:
        unawaited(_storeReward());
      default:
    }
  }

  Future<void> _openParcel() async {
    _go(RevealPhase.opening);
    _enter.value = 1;
    // The reward starts to rise while the lid is still in the air.
    await _open.animateTo(.36);
    if (_over) return;
    unawaited(_open.forward());
    await _showReward();
  }

  Future<void> _showReward() async {
    _store.value = 0;
    _go(RevealPhase.presenting);
    if (_calm) {
      _present.value = 1;
    } else {
      await _present.forward(from: 0);
    }
    if (_over || _phase != RevealPhase.presenting) return;
    _advanceAfter(widget.storeAfter);
  }

  Future<void> _storeReward() async {
    final reward = _reward;
    _target = _calm ? null : _rectOf(reward.flyTo ?? widget.flyTo);
    _go(RevealPhase.storing);
    if (_calm) {
      _store.value = 1;
    } else {
      await _store.forward(from: 0);
    }
    if (_over) return;
    widget.onStored?.call(reward);
    if (!_last) {
      _index++;
      return _showReward();
    }
    if (_target != null && _style.landing != null) {
      await _land.forward(from: 0);
    }
    if (!_over) _close();
  }

  void _close() {
    if (_route?.isCurrent ?? false) Navigator.of(context).pop();
  }

  /// Where [key] is, in this scene. Null if it cannot be seen.
  Rect? _rectOf(GlobalKey? key) {
    final box = key?.currentContext?.findRenderObject();
    final stage = context.findRenderObject();
    if (box is! RenderBox || stage is! RenderBox) return null;
    if (!box.attached || !box.hasSize) return null;
    final onScreen = MatrixUtils.transformRect(
      box.getTransformTo(null),
      Offset.zero & box.size,
    );
    final rect = onScreen.shift(-stage.localToGlobal(Offset.zero));
    return (Offset.zero & stage.size).contains(rect.center) ? rect : null;
  }

  @override
  Widget build(BuildContext context) {
    final waiting = _phase == RevealPhase.waiting && _wrapped;
    final presenting = _phase == RevealPhase.presenting;
    final labels = _labels;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.enter): _advance,
        const SingleActivator(LogicalKeyboardKey.space): _advance,
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (widget.dismissible) _close();
        },
      },
      child: Focus(
        autofocus: true,
        child: _withForeground(Semantics(
          container: true,
          button: waiting || presenting,
          liveRegion: true,
          label: switch (_phase) {
            RevealPhase.waiting when waiting => labels.open,
            RevealPhase.presenting => [
                _reward.label,
                if (_reward.caption case final caption?) caption,
                labels.next,
              ].join('. '),
            _ => null,
          },
          onTap: waiting || presenting ? _advance : null,
          child: ExcludeSemantics(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _advance,
              child: LayoutBuilder(
                builder: (context, box) => AnimatedBuilder(
                  animation: Listenable.merge([
                    _enter,
                    _idle,
                    _open,
                    _present,
                    _store,
                    _land,
                  ]),
                  builder: (context, _) => _scene(context, box.biggest),
                ),
              ),
            ),
          ),
        )),
      ),
    );
  }

  Widget _withForeground(Widget scene) {
    final builder = _style.foregroundBuilder;
    if (builder == null) return scene;
    return Stack(
      fit: StackFit.expand,
      children: [
        scene,
        builder(context, _phase ?? RevealPhase.waiting, _reward),
      ],
    );
  }

  /// When the parcel bursts, in the opening.
  static const _burstAt = .3;

  Widget _scene(BuildContext context, Size size) {
    final style = _style;
    final motion = _motion;
    final short = size.height < 480;
    final parcel = [size.width * .5, size.height * .3, style.wrappingSize]
        .reduce(math.min);
    final big = [size.width * .62, size.height * .32, style.rewardSize]
        .reduce(math.min);

    // The parcel waits in the middle, then moves down to leave some room.
    final down = Curves.easeInOutCubic.transform(_part(_open.value, .1, .7));
    final base = _mix(
      size.height / 2 + parcel / 2,
      size.height * (short ? .97 : .87),
      down,
    );
    final parcelBox = Rect.fromLTWH(
      size.width / 2 - parcel / 2,
      base - parcel,
      parcel,
      parcel,
    );
    // The parcel leaves with the last reward. It also makes way for a reward
    // that lands behind it, then comes back with the next one.
    final covers = _target?.overlaps(parcelBox) ?? false;
    final leaving = _last || covers ? _part(_store.value, 0, .4) : 0.0;
    final back = covers && _index > 0 && _store.value == 0
        ? _part(_present.value, 0, .3)
        : 1.0;

    // The reward: out of the box, on display, then to its place.
    final rise = motion.presentCurve.transform(_present.value);
    final grow = Curves.easeOutCubic.transform(_present.value);
    final show = Offset(size.width / 2, size.height * (short ? .34 : .35));
    final mouth = _wrapped ? _wrapping.mouth.withinRect(parcelBox) : show;
    final float =
        _calm ? 0.0 : math.sin(_idle.value * 2 * math.pi) * motion.float;
    var centre = Offset.lerp(mouth, show, rise)! + Offset(0, float * grow);
    var scale = _wrapped ? _mix(.15, 1, grow) : math.max(0.0, rise);
    var opacity = _phase == RevealPhase.waiting || _phase == RevealPhase.opening
        ? 0.0
        : 1.0;
    final go = motion.flightCurve.transform(_store.value);
    if (_target case final target?) {
      final bend =
          Offset.lerp(show, target.center, .35)! - Offset(0, motion.flightArc);
      centre = Offset.lerp(
        Offset.lerp(centre, bend, go),
        Offset.lerp(bend, target.center, go),
        go,
      )!;
      scale *= _mix(1, target.shortestSide * .9 / big, go);
      opacity *= 1 - _part(_store.value, .92, 1);
    } else {
      centre -= Offset(0, 30 * go);
      opacity *= (1 - go).clamp(0, 1);
    }
    // The scene clears to show where a reward lands, then darkens again
    // smoothly while the next one comes out.
    final lit = Curves.easeIn.transform(_store.value);
    final veil = _last && _store.value > 0
        ? 1 - lit
        : 1 - .35 * math.max(lit, _index > 0 ? 1 - grow : 0);
    final light = grow * (1 - Curves.easeOut.transform(_store.value)) * opacity;
    final words =
        _part(_present.value, .45, .85) * (1 - _part(_store.value, 0, .25));
    final glow = _reward.glowColor ?? style.glowColor;
    final burst = _calm ? 0.0 : _part(_open.value, _burstAt, 1);

    Widget effect(
      RevealEffect effect, {
      required Offset center,
      required double radius,
      required double progress,
    }) =>
        CustomPaint(
          painter: _EffectPainter(
            effect,
            EffectFrame(
              center: center,
              radius: radius,
              progress: progress,
              loop: _idle.value,
              color: glow,
              smooth: effect.pixelSize == null,
            ),
          ),
        );

    Widget wrapping(Widget child) => Positioned.fromRect(
          rect: parcelBox,
          child: Opacity(
            opacity: (1 - leaving) * back,
            child: _entering(size, parcel, _idling(child)),
          ),
        );

    final shown = Positioned.fromRect(
      rect: Rect.fromCenter(center: centre, width: big, height: big),
      child: Opacity(
        opacity: opacity.clamp(0, 1),
        child: Transform.scale(
          scale: scale,
          child: RepaintBoundary(
            child: FittedReward(
              pixelArtSize: _reward.pixelArtSize,
              child: _reward.child,
            ),
          ),
        ),
      ),
    );

    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.hardEdge,
      children: [
        ColoredBox(
          color: style.barrierColor.withValues(
            alpha: style.barrierColor.a * veil,
          ),
        ),
        if (style.background case final background?)
          Opacity(opacity: veil.clamp(0, 1), child: background),
        if (style.light case final it? when light > 0)
          effect(it, center: show, radius: big * 1.15, progress: light),
        if (_wrapped) wrapping(_wrapping.buildBack(context, _open)),
        // Behind the front of the box while it comes out, over it afterwards.
        if (opacity > 0 && !_present.isCompleted) shown,
        if (_wrapped) wrapping(_wrapping.buildFront(context, _open)),
        if (opacity > 0 && _present.isCompleted) shown,
        if (style.burst case final it? when burst > 0 && burst < 1)
          effect(
            it,
            center: mouth,
            radius: size.shortestSide * .55,
            progress: burst,
          ),
        if (style.landing case final it?)
          if (_target case final target? when _land.value > 0)
            effect(
              it,
              center: target.center,
              radius: target.shortestSide,
              progress: _land.value,
            ),
        if (_labels.namesVisible || style.detailsBuilder != null)
          Positioned(
            left: 24,
            right: 24,
            top: show.dy + big / 2 + (short ? 6 : 20),
            child: Opacity(
              opacity: words,
              child: style.detailsBuilder?.call(context, _reward) ??
                  _details(style),
            ),
          ),
        if (_labels.hintsVisible) _hint(context, style, short: short),
      ],
    );
  }

  Widget _details(RewardRevealStyle style) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _reward.label,
            textAlign: TextAlign.center,
            style: style.labelStyle,
          ),
          if (_reward.caption case final caption?)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                caption,
                textAlign: TextAlign.center,
                style: style.captionStyle,
              ),
            ),
        ],
      );

  Widget _hint(
    BuildContext context,
    RewardRevealStyle style, {
    required bool short,
  }) {
    final closed =
        _phase == RevealPhase.waiting || _phase == RevealPhase.opening;
    final ready = _phase == RevealPhase.waiting && _enter.isCompleted ||
        _phase == RevealPhase.presenting && _present.isCompleted;
    return Positioned(
      left: 24,
      right: 24,
      bottom:
          math.max(MediaQuery.paddingOf(context).bottom, 8) + (short ? 0 : 24),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 250),
        opacity: ready ? 1 : 0,
        child: Text(
          closed ? _labels.open : _labels.next,
          textAlign: TextAlign.center,
          style: style.hintStyle,
        ),
      ),
    );
  }

  /// The parcel on its way in.
  Widget _entering(Size size, double parcel, Widget child) {
    final curve = _motion.entranceCurve ??
        switch (_motion.entrance) {
          RevealEntrance.drop => Curves.bounceOut,
          RevealEntrance.rise || RevealEntrance.pop => Curves.easeOutBack,
          RevealEntrance.fade => Curves.easeOut,
        };
    final t = curve.transform(_enter.value);
    final away = (1 - t) * (size.height / 2 + parcel);
    return switch (_motion.entrance) {
      RevealEntrance.drop =>
        Transform.translate(offset: Offset(0, -away), child: child),
      RevealEntrance.rise =>
        Transform.translate(offset: Offset(0, away), child: child),
      RevealEntrance.pop =>
        Transform.scale(scale: math.max(0, t), child: child),
      RevealEntrance.fade => Opacity(opacity: t.clamp(0, 1), child: child),
    };
  }

  /// The parcel while it waits: two short moves, then a rest.
  Widget _idling(Widget child) {
    final still = _phase != RevealPhase.waiting || !_enter.isCompleted;
    final u = still ? 0.0 : _part(_idle.value, .45, .75);
    final by = _motion.idleStrength;
    final box = SizedBox.expand(child: child);
    return switch (_motion.idle) {
      RevealIdle.wiggle => Transform.rotate(
          angle: math.sin(u * math.pi * 6) * math.sin(u * math.pi) * .07 * by,
          alignment: Alignment.bottomCenter,
          child: box,
        ),
      RevealIdle.bounce => FractionalTranslation(
          translation: Offset(0, -math.sin(u * math.pi * 2).abs() * .09 * by),
          child: box,
        ),
      RevealIdle.breathe => Transform.scale(
          alignment: Alignment.bottomCenter,
          scale: still
              ? 1
              : 1 + (1 - math.cos(_idle.value * 2 * math.pi)) * .02 * by,
          child: box,
        ),
      RevealIdle.none => box,
    };
  }

  static double _mix(double a, double b, double t) => a + (b - a) * t;

  /// How far [t] is between [from] and [to], from 0 to 1.
  static double _part(double t, double from, double to) =>
      ((t - from) / (to - from)).clamp(0, 1).toDouble();
}

class _EffectPainter extends CustomPainter {
  const _EffectPainter(this.effect, this.frame);

  final RevealEffect effect;
  final EffectFrame frame;

  @override
  void paint(Canvas canvas, Size size) => paintPixelated(
        canvas,
        Offset.zero & size,
        effect.pixelSize,
        (canvas) => effect.paint(canvas, frame),
      );

  @override
  bool shouldRepaint(_EffectPainter old) =>
      old.effect != effect ||
      old.frame.progress != frame.progress ||
      old.frame.loop != frame.loop ||
      old.frame.center != frame.center ||
      old.frame.radius != frame.radius ||
      old.frame.color != frame.color;
}
