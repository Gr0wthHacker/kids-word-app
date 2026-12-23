import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Bun's poses. Each pose is a looping motion drawn in code.
enum BunMood { idle, wave, hop, cheer, spin, dance, think, point, sleep, surprised, fly, blink }

/// Hats Bun can wear (bought with stars in Bun's home).
enum BunHat { none, party, crown, cap, flower, bow, wizard, beanie, topHat, headphones, chef, pirate }

/// Bun, the app's bunny guide. Animated and drawn with vector shapes so it is sharp at any size.
class Bun extends StatefulWidget {
  const Bun({
    super.key,
    this.size = 160,
    this.mood = BunMood.idle,
    this.color = 0,
    this.hat = BunHat.none,
    this.reduceMotion = false,
    this.onTap,
    this.semanticLabel = 'Bun the bunny',
  });

  final double size;
  final BunMood mood;
  final int color;
  final BunHat hat;
  final bool reduceMotion;
  final VoidCallback? onTap;
  final String semanticLabel;

  @override
  State<Bun> createState() => _BunState();
}

class _BunState extends State<Bun> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  @override
  void initState() {
    super.initState();
    if (!widget.reduceMotion) _c.repeat();
  }

  @override
  void didUpdateWidget(covariant Bun old) {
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
              painter: BunPainter(
                t: widget.reduceMotion ? 0.25 : _c.value,
                mood: widget.mood,
                fur: LarkColors.bunFurs[widget.color % LarkColors.bunFurs.length],
                hat: widget.hat,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class BunPainter extends CustomPainter {
  BunPainter({required this.t, required this.mood, required this.fur, required this.hat});

  final double t; // 0..1 loop phase
  final BunMood mood;
  final Color fur;
  final BunHat hat;

  static const _ink = Color(0xFF2A2230);
  static const _pink = Color(0xFFFF9FB8);
  static const _nose = Color(0xFFFF7D9C);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100; // design on a 100 x 115 grid
    canvas.scale(s, s);
    final w = 2 * math.pi * t;

    var bob = math.sin(w) * 1.6;
    var tilt = 0.0;
    var squash = 1.0;
    var lift = 0.0;
    // Ear angles (radians, outward is positive) and arm raise (0 down, 1 up).
    var earL = math.sin(w) * 0.06, earR = -math.sin(w) * 0.06;
    var armL = 0.0, armR = 0.0;
    var eyesClosed = false;
    var mouthOpen = 0.0;
    var look = Offset.zero;

    switch (mood) {
      case BunMood.idle:
        eyesClosed = t > 0.92;
      case BunMood.blink:
        eyesClosed = t > 0.45 && t < 0.6;
      case BunMood.wave:
        armR = 0.9 + math.sin(w * 3) * 0.25;
        earR = 0.12 + math.sin(w * 3) * 0.08;
      case BunMood.hop:
        lift = -math.max(0, math.sin(w * 2)) * 14;
        squash = lift == 0 ? 1.06 : 0.97;
        earL = earR = lift == 0 ? 0.0 : -0.12;
      case BunMood.cheer:
        lift = -math.max(0, math.sin(w * 2)) * 10;
        armL = armR = 0.9 + math.sin(w * 4) * 0.15;
        earL = 0.18 + math.sin(w * 4) * 0.1;
        earR = 0.18 - math.sin(w * 4) * 0.1;
        mouthOpen = 0.8;
      case BunMood.spin:
        tilt = w;
        armL = armR = 0.5;
        mouthOpen = 0.5;
      case BunMood.dance:
        tilt = math.sin(w * 2) * 0.22;
        bob = math.sin(w * 4) * 3;
        armL = 0.5 + math.sin(w * 4) * 0.4;
        armR = 0.5 - math.sin(w * 4) * 0.4;
        earL = math.sin(w * 4) * 0.15;
        earR = -math.sin(w * 4) * 0.15;
        mouthOpen = 0.4;
      case BunMood.think:
        tilt = 0.1;
        look = const Offset(1.6, -1.6);
        armR = 0.55;
        earR = 0.55; // one ear flops while thinking
      case BunMood.point:
        armR = 0.65 + math.sin(w * 2) * 0.08;
        look = const Offset(2, 0.5);
      case BunMood.sleep:
        eyesClosed = true;
        bob = math.sin(w) * 1.2;
        earL = 0.5;
        earR = 0.5;
      case BunMood.surprised:
        mouthOpen = 1;
        squash = 1.05 + math.sin(w * 2) * 0.02;
        earL = earR = -0.1;
        armL = armR = 0.35;
      case BunMood.fly:
        lift = math.sin(w) * 6 - 8;
        earL = 0.3 + math.sin(w * 6) * 0.35;
        earR = 0.3 - math.sin(w * 6) * 0.35;
        armL = armR = 0.6;
    }

    final furDark = Color.lerp(fur, const Color(0xFF8A5A44), 0.16)!;
    final outline = Paint()
      ..color = Color.lerp(fur, const Color(0xFF8A5A44), 0.3)!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    // shadow (stays on the ground)
    canvas.drawOval(
      Rect.fromCenter(center: Offset(50, 109), width: 52 - lift.abs(), height: 7),
      Paint()..color = Colors.black.withValues(alpha: 0.10),
    );

    canvas.save();
    canvas.translate(50, 104 + bob + lift);
    canvas.rotate(tilt);
    canvas.scale(1 / squash, squash);
    canvas.translate(-50, -104);

    // ears, pivoting at their base on the head
    void ear(double x, double angle, bool left) {
      canvas.save();
      canvas.translate(x, 50);
      canvas.rotate(left ? -angle : angle);
      final r = Rect.fromCenter(center: const Offset(0, -21), width: 17, height: 46);
      canvas.drawOval(r, Paint()..color = furDark);
      canvas.drawOval(r, outline);
      canvas.drawOval(Rect.fromCenter(center: const Offset(0, -19), width: 9, height: 34), Paint()..color = _pink);
      canvas.restore();
    }

    ear(37, earL, true);
    ear(63, earR, false);

    // cotton tail peeks out on the right
    canvas.drawCircle(const Offset(82, 92), 6, Paint()..color = Colors.white);

    // feet
    for (final x in [31.0, 69.0]) {
      final r = Rect.fromCenter(center: Offset(x, 103), width: 20, height: 11);
      canvas.drawOval(r, Paint()..color = furDark);
      canvas.drawOval(r, outline);
    }

    // body and belly
    final body = Rect.fromCenter(center: const Offset(50, 75), width: 66, height: 62);
    canvas.drawOval(body, Paint()..color = fur);
    canvas.drawOval(body, outline);
    canvas.drawOval(Rect.fromCenter(center: const Offset(50, 87.5), width: 38, height: 30), Paint()..color = Colors.white);

    // arms, raised from the shoulder
    void arm(double x, double raise, bool left) {
      canvas.save();
      canvas.translate(x, 74);
      canvas.rotate((left ? 1 : -1) * raise * 2.2);
      final r = Rect.fromCenter(center: const Offset(0, 6), width: 12, height: 18);
      canvas.drawOval(r, Paint()..color = furDark);
      canvas.drawOval(r, outline);
      canvas.restore();
    }

    arm(21, armL, true);
    arm(79, armR, false);

    // cheeks
    final blush = Paint()..color = const Color(0xFFFFB3C6).withValues(alpha: 0.85);
    canvas.drawOval(Rect.fromCenter(center: const Offset(31, 76), width: 10, height: 6), blush);
    canvas.drawOval(Rect.fromCenter(center: const Offset(69, 76), width: 10, height: 6), blush);

    // eyes
    final ink = Paint()..color = _ink;
    for (final x in [39.0, 61.0]) {
      if (eyesClosed) {
        final lid = Paint()
          ..color = _ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(Rect.fromCenter(center: Offset(x, 66), width: 9, height: 6), 0.2, math.pi - 0.4, false, lid);
      } else {
        canvas.drawOval(Rect.fromCenter(center: Offset(x + look.dx * 0.4, 66 + look.dy * 0.4), width: 9, height: 12), ink);
        canvas.drawCircle(Offset(x + 1.5 + look.dx, 63.5 + look.dy), 1.8, Paint()..color = Colors.white);
      }
    }

    // nose and mouth
    canvas.drawPath(
      Path()
        ..moveTo(47, 72.5)
        ..quadraticBezierTo(50, 76, 53, 72.5)
        ..close(),
      Paint()..color = _nose,
    );
    final line = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(50, 75), const Offset(50, 77.5), line);
    if (mouthOpen > 0) {
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(50, 80.5), width: 6 + mouthOpen * 2, height: 3 + mouthOpen * 4),
        Paint()..color = const Color(0xFF9C3B57),
      );
    } else {
      canvas.drawPath(
        Path()
          ..moveTo(46, 78)
          ..quadraticBezierTo(48, 80.5, 50, 77.5)
          ..quadraticBezierTo(52, 80.5, 54, 78),
        line,
      );
    }

    // Hats were drawn for a smaller head: move them down onto Bun's head, between the ears.
    canvas.save();
    canvas.translate(0, 14);
    _drawHat(canvas);
    canvas.restore();
    canvas.restore();

    if (mood == BunMood.sleep) {
      final tp = TextPainter(
        text: TextSpan(
          text: 'z',
          style: TextStyle(fontFamily: LarkText.body, fontWeight: FontWeight.w700, fontSize: 12 + 4 * t, color: LarkColors.inkSoft.withValues(alpha: 1 - t)),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(76 + 8 * t, 30 - 12 * t));
    }
  }

  void _drawHat(Canvas canvas) {
    switch (hat) {
      case BunHat.none:
        return;
      case BunHat.party:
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
      case BunHat.crown:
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
      case BunHat.cap:
        canvas.drawArc(const Rect.fromLTWH(32, 16, 36, 30), math.pi, math.pi, true, Paint()..color = LarkColors.skyDeep);
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(48, 28, 30, 6), const Radius.circular(3)),
          Paint()..color = LarkColors.skyDeep,
        );
      case BunHat.flower:
        for (var i = 0; i < 6; i++) {
          final a = i * math.pi / 3;
          canvas.drawCircle(Offset(64 + math.cos(a) * 6, 26 + math.sin(a) * 6), 4.5, Paint()..color = LarkColors.berry);
        }
        canvas.drawCircle(const Offset(64, 26), 4, Paint()..color = LarkColors.sun);
      case BunHat.bow:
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
      case BunHat.wizard:
        final p = Path()
          ..moveTo(32, 34)
          ..lineTo(68, 34)
          ..lineTo(54, 0)
          ..close();
        canvas.drawPath(p, Paint()..color = LarkColors.plum);
        canvas.drawCircle(const Offset(48, 22), 2.5, Paint()..color = LarkColors.sun);
        canvas.drawCircle(const Offset(56, 12), 2, Paint()..color = LarkColors.sun);
      case BunHat.beanie:
        canvas.drawArc(const Rect.fromLTWH(32, 14, 36, 36), math.pi, math.pi, true, Paint()..color = LarkColors.coral);
        canvas.drawRect(const Rect.fromLTWH(32, 28, 36, 6), Paint()..color = Color.lerp(LarkColors.coral, Colors.white, 0.4)!);
        canvas.drawCircle(const Offset(50, 13), 5, Paint()..color = Colors.white);
      case BunHat.topHat:
        canvas.drawRect(const Rect.fromLTWH(38, 6, 24, 24), Paint()..color = LarkColors.ink);
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(30, 28, 40, 6), const Radius.circular(3)),
          Paint()..color = LarkColors.ink,
        );
        canvas.drawRect(const Rect.fromLTWH(38, 22, 24, 4), Paint()..color = LarkColors.berry);
      case BunHat.headphones:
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
      case BunHat.chef:
        final w = Paint()..color = Colors.white;
        canvas.drawRect(const Rect.fromLTWH(38, 22, 24, 12), w);
        canvas.drawCircle(const Offset(42, 18), 8, w);
        canvas.drawCircle(const Offset(50, 14), 9, w);
        canvas.drawCircle(const Offset(58, 18), 8, w);
        canvas.drawRect(const Rect.fromLTWH(38, 30, 24, 4), Paint()..color = const Color(0xFFE0E0E0));
      case BunHat.pirate:
        final p = Path()
          ..moveTo(28, 34)
          ..quadraticBezierTo(50, 4, 72, 34)
          ..close();
        canvas.drawPath(p, Paint()..color = LarkColors.ink);
        canvas.drawCircle(const Offset(50, 24), 4, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant BunPainter old) => old.t != t || old.mood != mood || old.fur != fur || old.hat != hat;
}
