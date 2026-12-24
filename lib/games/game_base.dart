import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../app_services.dart';
import '../audio/audio_service.dart';
import '../learning/mastery.dart';
import 'round_spec.dart';

/// Result for one item practised in a round.
class ItemResult {
  const ItemResult(this.itemId, this.outcome);
  final String itemId;
  final Outcome outcome;
}

/// What happened, so the lesson screen can make Bun react and show effects.
enum GameFeedback { correct, wrong, hint, stepDone }

typedef RoundDone = void Function(List<ItemResult> results);

/// Base for every game widget.
abstract class GameWidget extends StatefulWidget {
  const GameWidget({super.key, required this.spec, required this.onDone, this.onFeedback});
  final RoundSpec spec;
  final RoundDone onDone;
  final void Function(GameFeedback f)? onFeedback;
}

/// Shared round logic: steps, misses, hints, praise and results.
abstract class GameState<T extends GameWidget> extends State<T> {
  late final Random rng = Random(widget.spec.seed);
  late AppServices services;
  AudioService get audio => services.audio;

  final List<ItemResult> results = [];
  int step = 0;
  /// Wrong tries in this whole step (a word, a sentence), for the score.
  int misses = 0;

  /// Wrong tries since the last right action. Help is about this one letter or word only,
  /// so it resets the moment the child gets a part right.
  int stuck = 0;

  /// Whether help was shown at any point in this step (the step then counts as hinted).
  bool hintedThisStep = false;
  bool busy = false;
  bool finished = false;

  /// Two wrong tries on the same part show where the answer is, and so does the demo.
  /// It covers only the part the child is stuck on: the next right action hides it again.
  bool get showHint => stuck >= 2 || demoing;

  /// The first step of a game the child has never played shows where to tap.
  bool get demoing => widget.spec.demo && step == 0 && !_demoDone && !finished;
  bool _demoDone = false;

  /// Call on any correct part-action. The demo only guides the first one, and help
  /// given after mistakes ends here, so the child does the next part alone.
  void progressed() {
    final wasStuck = stuck != 0;
    stuck = 0;
    final endDemo = !_demoDone && widget.spec.demo;
    if (endDemo) _demoDone = true;
    if ((wasStuck || endDemo) && mounted) setState(() {});
  }

  /// Younger children hear the instruction on every step; older ones on the first.
  bool get sayInstruction => step == 0 || widget.spec.younger;

  /// Number of steps in the round (targets to answer).
  int get stepCount;

  static const praise = [
    'great_job',
    'well_done',
    'you_did_it',
    'awesome',
    'super',
    'fantastic',
    'nice_work',
    'wow',
    'brilliant',
    'hooray',
    'yes',
    'amazing',
    'you_got_it',
  ];

  @override
  void initState() {
    super.initState();
    services = AppScope.read(context);
    setupStep();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) onStepStart();
    });
  }

  /// Prepares the state for the current step, before it is built. No audio here.
  void setupStep() {}

  @override
  void dispose() {
    // Voice is not stopped here: the next round's prompt is already playing during the
    // page transition. The lesson screen stops voice when the child leaves.
    super.dispose();
  }

  /// Called at the start of each step (play the prompt here).
  void onStepStart();

  /// Test hook: performs one right or wrong action, as a child would.
  @visibleForTesting
  void debugAct(bool correct);

  /// Plays the game instruction then [then] clips. During the demo it adds "I'll show you".
  Future<void> say(List<String> clips) => audio.voices([...clips, if (demoing && demoClip != null) demoClip!]);

  /// Said after the instruction during the demo, while the hand points.
  String? get demoClip => 'p_show_me';

  /// Records a wrong attempt. Returns true when the hint is now showing.
  /// [said] is the clip for what the child picked (e.g. the word on a wrong picture), played first
  /// so they hear what they chose before the gentle nudge.
  bool miss({String? said}) {
    if (finished) return false;
    audio.sfx(Sfx.wrong);
    setState(() {
      misses++;
      stuck++;
      if (stuck >= 2) hintedThisStep = true;
    });
    widget.onFeedback?.call(GameFeedback.wrong);
    if (stuck == 2) widget.onFeedback?.call(GameFeedback.hint);
    final nudge = switch (stuck) {
      1 => ['p_so_close'],
      2 => ['p_look_here'],
      _ => retryClips(),
    };
    audio.voices([?said, ...nudge]);
    return showHint;
  }

  /// Clips replayed after the third miss onward (usually the prompt again).
  List<String> retryClips() => const ['p_try_again'];

  /// Records a correct answer for [itemIds] and moves on after [celebrate].
  Future<void> hit(List<String> itemIds, {bool finalForStep = true, List<String> sayAfter = const []}) async {
    if (finished || busy) return;
    final outcome = widget.spec.demo && step == 0 || hintedThisStep
        ? Outcome.hinted
        : (misses == 0 ? Outcome.firstTry : Outcome.retry);
    progressed();
    for (final id in itemIds) {
      results.add(ItemResult(id, outcome));
    }
    audio.sfx(Sfx.correct);
    widget.onFeedback?.call(GameFeedback.correct);
    if (!finalForStep) return;
    busy = true;
    setState(() {});
    await audio.voices([...sayAfter, 'p_${praise[rng.nextInt(praise.length)]}']);
    if (!mounted) return;
    await nextStep();
  }

  Future<void> nextStep() async {
    busy = false;
    misses = 0;
    stuck = 0;
    hintedThisStep = false;
    if (step + 1 >= stepCount) {
      finished = true;
      widget.onFeedback?.call(GameFeedback.stepDone);
      widget.onDone(List.unmodifiable(results));
      return;
    }
    setState(() {
      step++;
      setupStep();
    });
    onStepStart();
  }

  /// Plays a short correct tick without ending the step (multi-part steps).
  void partHit() {
    audio.sfx(Sfx.pop);
    progressed();
  }
}

/// Shakes its child when [trigger] changes.
class Wobble extends StatefulWidget {
  const Wobble({super.key, required this.trigger, required this.child});
  final int trigger;
  final Widget child;
  @override
  State<Wobble> createState() => _WobbleState();
}

class _WobbleState extends State<Wobble> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  @override
  void didUpdateWidget(covariant Wobble old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, child) =>
        Transform.translate(offset: Offset(sin(_c.value * pi * 6) * 10 * (1 - _c.value), 0), child: child),
    child: widget.child,
  );
}

/// Gently pulses its child (used for hints and the next lesson stone).
class Pulse extends StatefulWidget {
  const Pulse({super.key, required this.child, this.active = true, this.scale = 0.08});
  final Widget child;
  final bool active;
  final double scale;
  @override
  State<Pulse> createState() => _PulseState();
}

class _PulseState extends State<Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  @override
  void initState() {
    super.initState();
    if (widget.active) _c.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant Pulse old) {
    super.didUpdateWidget(old);
    if (widget.active && !_c.isAnimating) _c.repeat(reverse: true);
    if (!widget.active && _c.isAnimating) {
      _c.stop();
      _c.value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
    scale: Tween(begin: 1.0, end: 1 + widget.scale).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
    child: widget.child,
  );
}
