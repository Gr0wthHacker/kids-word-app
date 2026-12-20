import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../audio/audio_service.dart';
import '../ui/theme.dart';
import 'letter_strokes.dart';

/// One letter to trace with a finger: the pale letter, a golden guide that draws each stroke
/// in the writing direction until the child starts it, and the child's own ink.
/// Used by the Tracing corner; Trace It in lessons draws with the same [TracePainter].
class LetterTracer extends StatefulWidget {
  const LetterTracer({
    super.key,
    required this.glyph,
    required this.onDone,
    required this.audio,
    this.tolerance = 15,
    this.active = true,
  });

  /// A letter in [Strokes], e.g. 'S' or 's'.
  final String glyph;

  /// Called once when every stroke is traced, with the number of slips.
  final void Function(int slips) onDone;
  final AudioService audio;
  final double tolerance;

  /// A finished or waiting letter shows without the guide and ignores touches.
  final bool active;

  @override
  State<LetterTracer> createState() => LetterTracerState();
}

class LetterTracerState extends State<LetterTracer> with SingleTickerProviderStateMixin {
  late TraceTracker tracker = TraceTracker(Strokes.of(widget.glyph), tolerance: widget.tolerance);
  late final AnimationController demo = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));
  bool _reported = false;

  @override
  void initState() {
    super.initState();
    if (widget.active) demo.repeat();
  }

  @override
  void didUpdateWidget(covariant LetterTracer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.glyph != widget.glyph) {
      tracker = TraceTracker(Strokes.of(widget.glyph), tolerance: widget.tolerance);
      _reported = false;
    }
    if (widget.active && !tracker.done && !demo.isAnimating) demo.repeat();
    if (!widget.active && demo.isAnimating) demo.stop();
  }

  @override
  void dispose() {
    demo.dispose();
    super.dispose();
  }

  /// Test hook: traces every remaining stroke perfectly. Not used by the app itself.
  void debugTraceAll() {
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

  Offset _toGrid(Offset local, Size box) {
    final scale = box.height / Strokes.height;
    final dx = (box.width - Strokes.width * scale) / 2;
    return Offset((local.dx - dx) / scale, local.dy / scale);
  }

  void _start(Offset local, Size box) {
    if (!widget.active) return;
    if (tracker.start(_toGrid(local, box))) {
      demo
        ..stop()
        ..value = 0;
      widget.audio.sfx(Sfx.tap);
      _check();
    }
    setState(() {});
  }

  void _move(Offset local, Size box) {
    if (!widget.active) return;
    if (tracker.move(_toGrid(local, box))) {
      widget.audio.sfx(Sfx.sparkle);
      _check();
      if (!tracker.done) demo.repeat();
    }
    setState(() {});
  }

  void _check() {
    if (tracker.done && !_reported) {
      _reported = true;
      demo.stop();
      widget.onDone(tracker.slips);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        // Fit the whole letter box inside the space, so wide letters like G never spill off a phone.
        final k = min(c.maxHeight / Strokes.height, c.maxWidth / Strokes.width);
        final box = Size(Strokes.width * k, Strokes.height * k);
        return Center(
          child: Semantics(
            label: 'Trace the letter ${widget.glyph}',
            child: GestureDetector(
              onPanStart: (d) => _start(d.localPosition, box),
              onPanUpdate: (d) => _move(d.localPosition, box),
              onPanEnd: (_) => tracker.end(),
              onTapDown: (d) => _start(d.localPosition, box),
              child: AnimatedBuilder(
                animation: demo,
                builder: (context, _) => CustomPaint(
                  size: box,
                  painter: TracePainter(tracker, widget.active ? demo.value : 0, showGuide: widget.active),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class TracePainter extends CustomPainter {
  TracePainter(this.t, this.demo, {this.showGuide = true});
  final TraceTracker t;
  final double demo;

  /// False for a letter that is waiting its turn: no dots or start point yet.
  final bool showGuide;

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
    if (!t.done && showGuide) {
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
  bool shouldRepaint(covariant TracePainter old) => true;
}
