import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../audio/audio_service.dart';
import '../learning/mastery.dart';
import '../tracing/letter_strokes.dart';
import '../tracing/letter_tracer.dart';
import 'game_base.dart';

/// Trace It: trace the big then the small letter along dotted strokes.
class TraceGame extends GameWidget {
  const TraceGame({super.key, required super.spec, required super.onDone, super.onFeedback});
  @override
  State<TraceGame> createState() => _TraceState();
}

class _TraceState extends GameState<TraceGame> with SingleTickerProviderStateMixin {
  late List<String> glyphs; // e.g. ['S', 's']
  TraceTracker tracker = TraceTracker(const []);
  late final AnimationController demo = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
  int totalSlips = 0;

  @override
  int get stepCount => glyphs.length;

  @override
  void initState() {
    final l = widget.spec.letters.first.letter;
    glyphs = widget.spec.upperFirst ? [l.toUpperCase(), l] : [l.toUpperCase(), l];
    super.initState();
  }

  TraceTracker _tracker() => TraceTracker(Strokes.of(glyphs[step]), tolerance: widget.spec.younger ? 17 : 13);

  @override
  void debugAct(bool correct) {
    if (!correct) {
      tracker.start(const Offset(-200, -200));
      setState(() {});
      return;
    }
    while (!tracker.done) {
      final pts = tracker.current;
      tracker.start(pts.first);
      for (final p in pts.skip(1)) {
        tracker.move(p);
      }
    }
    setState(() {});
    _check();
  }

  @override
  void dispose() {
    demo.dispose();
    super.dispose();
  }

  @override
  void setupStep() => tracker = _tracker();

  // Tracing has its own moving guide, so there is no "tap here".
  @override
  String? get demoClip => null;

  @override
  void onStepStart() {
    final l = widget.spec.letters.first;
    say([step == 0 ? 'p_trace' : 'p_trace_lower', l.nameAudio, l.soundAudio]);
    _guide();
  }

  Offset _toGrid(Offset local, Size box) {
    final scale = box.height / Strokes.height;
    final dx = (box.width - Strokes.width * scale) / 2;
    return Offset((local.dx - dx) / scale, local.dy / scale);
  }

  /// Plays the stroke guide over and over until the child puts a finger on the start dot.
  void _guide() {
    if (!mounted) return;
    demo.repeat(period: const Duration(milliseconds: 1800));
  }

  void _start(Offset local, Size box) {
    if (busy) return;
    final ok = tracker.start(_toGrid(local, box));
    if (ok) {
      demo
        ..stop()
        ..value = 0;
      audio.sfx(Sfx.tap);
      _check();
    }
    setState(() {});
  }

  void _move(Offset local, Size box) {
    if (busy) return;
    final strokeDone = tracker.move(_toGrid(local, box));
    if (strokeDone) {
      audio.sfx(Sfx.sparkle);
      _check();
      if (!tracker.done) _guide();
    }
    setState(() {});
  }

  void _check() {
    if (tracker.done) {
      demo.stop();
      totalSlips += tracker.slips;
      final id = widget.spec.letters.first.id;
      if (step + 1 >= stepCount) {
        // Tracing is never wrong: lots of slips only means "try again later".
        results.add(ItemResult(id, totalSlips > 6 ? Outcome.retry : Outcome.firstTry));
        audio.sfx(Sfx.correct);
        widget.onFeedback?.call(GameFeedback.correct);
        busy = true;
        audio
            .voices([
              widget.spec.letters.first.soundAudio,
              'p_${GameState.praise[rng.nextInt(GameState.praise.length)]}',
            ])
            .then((_) {
              if (mounted) nextStep();
            });
      } else {
        audio.sfx(Sfx.star);
        widget.onFeedback?.call(GameFeedback.correct);
        busy = true;
        Future<void>.delayed(const Duration(milliseconds: 900), () {
          if (mounted) nextStep();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final k = min(c.maxHeight * 0.86 / Strokes.height, c.maxWidth / Strokes.width);
        final box = Size(Strokes.width * k, Strokes.height * k);
        return Center(
          child: Semantics(
            label: 'Trace the letter ${glyphs[step]}',
            child: GestureDetector(
              onPanStart: (d) => _start(d.localPosition, box),
              onPanUpdate: (d) => _move(d.localPosition, box),
              onPanEnd: (_) => tracker.end(),
              onTapDown: (d) => _start(d.localPosition, box),
              child: AnimatedBuilder(
                animation: demo,
                builder: (context, _) => CustomPaint(size: box, painter: TracePainter(tracker, demo.value)),
              ),
            ),
          ),
        );
      },
    );
  }
}

