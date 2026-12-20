import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Lark's poses. Each pose is a looping motion drawn in code.
enum LarkMood { idle, wave, hop, cheer, spin, dance, think, point, sleep, surprised, fly, blink }

/// Hats Lark can wear (bought with stars in Lark's nest).
enum LarkHat { none, party, crown, cap, flower, bow, wizard, beanie, topHat, headphones, chef, pirate }

/// The Lark mascot. Animated and drawn with vector paths so it is sharp at any size.
class Lark extends StatefulWidget {
  const Lark({
    super.key,
    this.size = 160,
    this.mood = LarkMood.idle,
    this.color = 0,
    this.hat = LarkHat.none,
    this.reduceMotion = false,
    this.onTap,
    this.semanticLabel = 'Lark the bird',
  });

  final double size;
  final LarkMood mood;
  final int color;
  final LarkHat hat;
  final bool reduceMotion;
  final VoidCallback? onTap;
  final String semanticLabel;

  @override
  State<Lark> createState() => _LarkState();
}

class _LarkState extends State<Lark> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  @override
  void initState() {
    super.initState();
    if (!widget.reduceMotion) _c.repeat();
  }

  @override
  void didUpdateWidget(covariant Lark old) {
    super.didUpdateWidget(old);
    if (widget.reduceMotion && _c.isAnimating) {
      _c.stop();
    } else if (!widget.reduceMotion && !_c.isAnimating) {
      _c.repeat();
    }
    if (old.mood != widget.mood && !widget.reduceMotion) _c.forward(from: 0).then((_) => mounted ? _c.repeat() : null);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.semanticLabel,
      button: widget.onTap != null,
      child: GestureDetector(
        onTap: widget.onTap,
        child: SizedBox(
          width: widget.size,
          height: widget.size * 1.15,
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => CustomPaint(
              painter: LarkPainter(
                t: widget.reduceMotion ? 0.25 : _c.value,
                mood: widget.mood,
                body: LarkColors.larkBodies[widget.color % LarkColors.larkBodies.length],
                hat: widget.hat,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class LarkPainter extends CustomPainter {
  LarkPainter({required this.t, required this.mood, required this.body, required this.hat});

  final double t; // 0..1 loop phase
  final LarkMood mood;
  final Color body;
  final LarkHat hat;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100; // design on a 100 x 115 grid
    canvas.scale(s, s);
    final w = 2 * math.pi * t;

    double bob = math.sin(w) * 2;
    double tilt = 0;
    double wing = math.sin(w * 2) * 0.15;
    double squash = 1;
    double lift = 0;
    var eyesClosed = false;
    var beakOpen = 0.0;
    var pupilDx = 0.0, pupilDy = 0.0;
    var rightWingUp = false;

    switch (mood) {
      case LarkMood.idle:
        eyesClosed = t > 0.92;
      case LarkMood.blink:
        eyesClosed = t > 0.45 && t < 0.6;
      case LarkMood.wave:
        rightWingUp = true;
        wing = math.sin(w * 3) * 0.5;
      case LarkMood.hop:
        lift = -math.max(0, math.sin(w * 2)) * 14;
        squash = 1 + (lift == 0 ? 0.06 : -0.03);
      case LarkMood.cheer:
        lift = -math.max(0, math.sin(w * 2)) * 10;
        wing = 0.9 + math.sin(w * 4) * 0.3;
        beakOpen = 0.6;
      case LarkMood.spin:
        tilt = w;
        wing = 0.6;
        beakOpen = 0.4;
      case LarkMood.dance:
        tilt = math.sin(w * 2) * 0.25;
        bob = math.sin(w * 4) * 3;
        wing = 0.4 + math.sin(w * 4) * 0.4;
        beakOpen = 0.3;
      case LarkMood.think:
        tilt = 0.12;
        pupilDx = 2;
        pupilDy = -2;
        rightWingUp = true;
        wing = 0.3;
      case LarkMood.point:
        rightWingUp = true;
        wing = 0.2 + math.sin(w * 2) * 0.1;
        pupilDx = 2.5;
      case LarkMood.sleep:
        eyesClosed = true;
        bob = math.sin(w) * 1.2;
        wing = 0;
      case LarkMood.surprised:
        beakOpen = 1;
        squash = 1.05 + math.sin(w * 2) * 0.02;
        wing = 0.7;
      case LarkMood.fly:
        lift = math.sin(w) * 6 - 8;
        wing = math.sin(w * 6) * 1.1;
    }

    canvas.save();
    canvas.translate(50, 62 + bob + lift);
    canvas.rotate(tilt);
    canvas.scale(1 / squash, squash);
    canvas.translate(-50, -62);

    final bodyPaint = Paint()..color = body;
    final dark = Paint()..color = Color.lerp(body, Colors.black, 0.22)!;
    final belly = Paint()..color = Color.lerp(body, Colors.white, 0.65)!;
    final ink = Paint()..color = LarkColors.ink;
    final white = Paint()..color = Colors.white;
    final orange = Paint()..color = const Color(0xFFFF9A2E);

    // shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(50, 108 - bob - lift), width: 48 - lift.abs(), height: 7),
      Paint()..color = Colors.black.withValues(alpha: 0.10),
    );

    // feet
    final feet = Paint()
      ..color = const Color(0xFFFF9A2E)
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final x in [41.0, 59.0]) {
      canvas.drawLine(Offset(x, 92), Offset(x, 101), feet);
      canvas.drawLine(Offset(x, 101), Offset(x - 4, 104), feet);
      canvas.drawLine(Offset(x, 101), Offset(x + 4, 104), feet);
    }

    // tail
    final tail = Path()
      ..moveTo(78, 74)
      ..quadraticBezierTo(96, 66, 94, 56)
      ..quadraticBezierTo(88, 70, 80, 66)
      ..close();
    canvas.drawPath(tail, dark);

    // wings (behind body edge)
    void drawWing(bool right, double angle) {
      canvas.save();
      final pivot = Offset(right ? 80 : 20, 62);
      canvas.translate(pivot.dx, pivot.dy);
      canvas.rotate(right ? -angle : angle);
      final p = Path()
        ..moveTo(0, -10)
        ..quadraticBezierTo(right ? 20 : -20, 0, right ? 6 : -6, 18)
        ..quadraticBezierTo(right ? -2 : 2, 8, 0, -10)
        ..close();
      canvas.drawPath(p, dark);
      canvas.restore();
    }

    drawWing(false, wing);
    drawWing(true, rightWingUp ? 1.3 + wing : wing);

    // body
    canvas.drawOval(const Rect.fromLTWH(18, 28, 64, 68), bodyPaint);
    canvas.drawOval(const Rect.fromLTWH(31, 56, 38, 36), belly);

    // head tuft
    final tuft = Path()
      ..moveTo(46, 30)
      ..quadraticBezierTo(44, 16, 52, 14)
      ..quadraticBezierTo(50, 22, 56, 29)
      ..close();
    canvas.drawPath(tuft, dark);

    // cheeks
    final blush = Paint()..color = const Color(0xFFFF7FA0).withValues(alpha: 0.45);
    canvas.drawOval(const Rect.fromLTWH(25, 56, 10, 6), blush);
    canvas.drawOval(const Rect.fromLTWH(65, 56, 10, 6), blush);

    // eyes
    for (final x in [39.0, 61.0]) {
      if (eyesClosed) {
        final lid = Paint()
          ..color = LarkColors.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(Rect.fromCenter(center: Offset(x, 49), width: 11, height: 8), 0.2, math.pi - 0.4, false, lid);
      } else {
        canvas.drawOval(Rect.fromCenter(center: Offset(x, 47), width: 14, height: 16), white);
        canvas.drawCircle(Offset(x + 1 + pupilDx, 48 + pupilDy), 4.6, ink);
        canvas.drawCircle(Offset(x + 2.6 + pupilDx, 46 + pupilDy), 1.6, white);
      }
    }

    // beak
    final top = Path()
      ..moveTo(44, 56)
      ..lineTo(56, 56)
      ..lineTo(50, 62 - beakOpen * 1.5)
      ..close();
    final bottom = Path()
      ..moveTo(45.5, 57 + beakOpen * 3)
      ..lineTo(54.5, 57 + beakOpen * 3)
      ..lineTo(50, 63 + beakOpen * 4)
      ..close();
    if (beakOpen > 0) canvas.drawPath(bottom, Paint()..color = const Color(0xFFE6731B));
    canvas.drawPath(top, orange);

    _drawHat(canvas);
    canvas.restore();

    if (mood == LarkMood.sleep) {
      final tp = TextPainter(
        text: TextSpan(
          text: 'z',
          style: TextStyle(
            fontSize: 12 + 4 * t,
            color: LarkColors.inkSoft.withValues(alpha: 1 - t),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(74 + 8 * t, 20 - 12 * t));
    }
  }

  void _drawHat(Canvas canvas) {
    switch (hat) {
      case LarkHat.none:
        return;
      case LarkHat.party:
        final p = Path()
          ..moveTo(38, 32)
          ..lineTo(62, 32)
          ..lineTo(50, 2)
          ..close();
        canvas.drawPath(p, Paint()..color = LarkColors.berry);
        final stripe = Paint()
          ..color = LarkColors.sun
          ..strokeWidth = 3;
        canvas.drawLine(const Offset(42, 24), const Offset(58, 24), stripe);
        canvas.drawLine(const Offset(46, 14), const Offset(54, 14), stripe);
        canvas.drawCircle(const Offset(50, 3), 4, Paint()..color = LarkColors.sun);
      case LarkHat.crown:
        final p = Path()
          ..moveTo(34, 34)
          ..lineTo(34, 16)
          ..lineTo(42, 24)
          ..lineTo(50, 10)
          ..lineTo(58, 24)
          ..lineTo(66, 16)
          ..lineTo(66, 34)
          ..close();
        canvas.drawPath(p, Paint()..color = LarkColors.sun);
        canvas.drawCircle(const Offset(50, 28), 3, Paint()..color = LarkColors.berry);
      case LarkHat.cap:
        canvas.drawArc(const Rect.fromLTWH(32, 16, 36, 30), math.pi, math.pi, true, Paint()..color = LarkColors.skyDeep);
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(48, 28, 30, 6), const Radius.circular(3)),
          Paint()..color = LarkColors.skyDeep,
        );
      case LarkHat.flower:
        for (var i = 0; i < 6; i++) {
          final a = i * math.pi / 3;
          canvas.drawCircle(Offset(64 + math.cos(a) * 6, 26 + math.sin(a) * 6), 4.5, Paint()..color = LarkColors.berry);
        }
        canvas.drawCircle(const Offset(64, 26), 4, Paint()..color = LarkColors.sun);
      case LarkHat.bow:
        final paint = Paint()..color = LarkColors.berry;
        canvas.drawPath(
          Path()
            ..moveTo(50, 26)
            ..lineTo(36, 18)
            ..lineTo(36, 34)
            ..close(),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(50, 26)
            ..lineTo(64, 18)
            ..lineTo(64, 34)
            ..close(),
          paint,
        );
        canvas.drawCircle(const Offset(50, 26), 4, Paint()..color = Color.lerp(LarkColors.berry, Colors.black, 0.2)!);
      case LarkHat.wizard:
        final p = Path()
          ..moveTo(32, 34)
          ..lineTo(68, 34)
          ..lineTo(54, 0)
          ..close();
        canvas.drawPath(p, Paint()..color = LarkColors.plum);
        canvas.drawCircle(const Offset(48, 22), 2.5, Paint()..color = LarkColors.sun);
        canvas.drawCircle(const Offset(56, 12), 2, Paint()..color = LarkColors.sun);
      case LarkHat.beanie:
        canvas.drawArc(const Rect.fromLTWH(32, 14, 36, 36), math.pi, math.pi, true, Paint()..color = LarkColors.coral);
        canvas.drawRect(const Rect.fromLTWH(32, 28, 36, 6), Paint()..color = Color.lerp(LarkColors.coral, Colors.white, 0.4)!);
        canvas.drawCircle(const Offset(50, 13), 5, Paint()..color = Colors.white);
      case LarkHat.topHat:
        canvas.drawRect(const Rect.fromLTWH(38, 6, 24, 24), Paint()..color = LarkColors.ink);
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(30, 28, 40, 6), const Radius.circular(3)),
          Paint()..color = LarkColors.ink,
        );
        canvas.drawRect(const Rect.fromLTWH(38, 22, 24, 4), Paint()..color = LarkColors.berry);
      case LarkHat.headphones:
        final band = Paint()
          ..color = LarkColors.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4;
        canvas.drawArc(const Rect.fromLTWH(20, 22, 60, 50), math.pi, math.pi, false, band);
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(14, 42, 10, 16), const Radius.circular(4)),
          Paint()..color = LarkColors.berry,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(76, 42, 10, 16), const Radius.circular(4)),
          Paint()..color = LarkColors.berry,
        );
      case LarkHat.chef:
        final w = Paint()..color = Colors.white;
        canvas.drawRect(const Rect.fromLTWH(38, 22, 24, 12), w);
        canvas.drawCircle(const Offset(42, 18), 8, w);
        canvas.drawCircle(const Offset(50, 14), 9, w);
        canvas.drawCircle(const Offset(58, 18), 8, w);
        canvas.drawRect(const Rect.fromLTWH(38, 30, 24, 4), Paint()..color = const Color(0xFFE0E0E0));
      case LarkHat.pirate:
        final p = Path()
          ..moveTo(28, 34)
          ..quadraticBezierTo(50, 4, 72, 34)
          ..close();
        canvas.drawPath(p, Paint()..color = LarkColors.ink);
        canvas.drawCircle(const Offset(50, 24), 4, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant LarkPainter old) => old.t != t || old.mood != mood || old.body != body || old.hat != hat;
}
