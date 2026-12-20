import 'package:material_ui/material_ui.dart';

import '../audio/audio_service.dart';
import '../learning/mastery.dart';
import '../tracing/letter_strokes.dart';
import '../ui/theme.dart';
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
        final h = c.maxHeight * 0.86;
        final w = h * Strokes.width / Strokes.height;
        final box = Size(w.clamp(0, c.maxWidth), h);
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
                builder: (context, _) => CustomPaint(size: box, painter: _TracePainter(tracker, demo.value)),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TracePainter extends CustomPainter {
  _TracePainter(this.t, this.demo);
  final TraceTracker t;
  final double demo;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.height / Strokes.height;
    canvas.save();
    canvas.translate((size.width - Strokes.width * scale) / 2, 0);
    canvas.scale(scale);

    // writing lines
    final guide = Paint()
      ..color = LarkColors.sky.withValues(alpha: 0.35)
      ..strokeWidth = 1.2;
    for (final y in [10.0, 45.0, 95.0]) {
      canvas.drawLine(Offset(-5, y), Offset(105, y), guide);
    }

    // full letter, thick and pale
    final pale = Paint()
      ..color = const Color(0xFFE9E1D3)
      ..strokeWidth = 16
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    for (final s in t.strokes) {
      if (s.length == 1) {
        canvas.drawCircle(s.first, 8, Paint()..color = const Color(0xFFE9E1D3));
      } else {
        canvas.drawPath(Path()..addPolygon(s, false), pale);
      }
    }
    // dotted center line of the current stroke
    if (!t.done) {
      final dots = Paint()..color = LarkColors.inkSoft.withValues(alpha: 0.6);
      final cur = t.current;
      for (var i = t.index; i < cur.length; i += 3) {
        canvas.drawCircle(cur[i], 1.4, dots);
      }
      // start dot and demo dot
      final next = t.nextPoint!;
      canvas.drawCircle(next, 7, Paint()..color = LarkColors.good);
      canvas.drawCircle(next, 3, Paint()..color = Colors.white);
      if (demo > 0 && demo < 1 && t.index == 0 && cur.length > 1) {
        // The guide draws the stroke ahead of the child: a golden line growing from the start
        // in the writing direction, with a dot at its tip.
        final upto = ((cur.length - 1) * demo).floor();
        final trail = Paint()
          ..color = LarkColors.sun.withValues(alpha: 0.75)
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke;
        if (upto > 0) canvas.drawPath(Path()..addPolygon(cur.sublist(0, upto + 1), false), trail);
        canvas.drawCircle(cur[upto], 6.5, Paint()..color = LarkColors.sunDeep);
      }
    }
    // child's trail
    final ink = Paint()
      ..shader = const LinearGradient(colors: [LarkColors.berry, LarkColors.plum])
          .createShader(const Rect.fromLTWH(0, 0, 100, 120))
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    for (final tr in t.trails) {
      if (tr.length == 1) {
        canvas.drawCircle(tr.first, 7, Paint()..color = LarkColors.berry);
      } else {
        canvas.drawPath(Path()..addPolygon(tr, false), ink);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TracePainter old) => true;
}
