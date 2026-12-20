import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';

import '../theme.dart';

/// The 10 celebration effects.
enum Celebration { confetti, starBurst, fireworks, bubbles, hearts, rainbow, balloons, sparkleRain, petals, jelly }

class _Particle {
  _Particle({
    required this.p,
    required this.v,
    required this.color,
    required this.size,
    required this.spin,
    this.life = 1.6,
    this.kind = 0,
  });
  Offset p;
  Offset v;
  final Color color;
  final double size;
  double angle = 0;
  final double spin;
  double age = 0;
  final double life;
  final int kind;
}

/// Plays one celebration over its child, then calls [onDone]. Ignores taps so the game
/// underneath stays usable. With [reduceMotion], shows a soft glow instead.
class CelebrationLayer extends StatefulWidget {
  const CelebrationLayer({super.key, required this.effect, this.onDone, this.reduceMotion = false, this.seed = 1});
  final Celebration effect;
  final VoidCallback? onDone;
  final bool reduceMotion;
  final int seed;

  @override
  State<CelebrationLayer> createState() => _CelebrationLayerState();
}

class _CelebrationLayerState extends State<CelebrationLayer> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final List<_Particle> _ps = [];
  Duration _last = Duration.zero;
  double _elapsed = 0;
  Size _size = Size.zero;
  late final math.Random _r = math.Random(widget.seed);
  bool _spawned = false;
  bool _done = false;

  static const _palette = [LarkColors.sun, LarkColors.berry, LarkColors.sky, LarkColors.leaf, LarkColors.plum, LarkColors.coral];

  double get _duration => widget.reduceMotion ? 0.9 : 1.9;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
  }

  void _spawn() {
    final w = _size.width, h = _size.height;
    final c = Offset(w / 2, h * 0.45);
    Color col() => _palette[_r.nextInt(_palette.length)];
    double rnd(double a, double b) => a + _r.nextDouble() * (b - a);
    switch (widget.effect) {
      case Celebration.confetti:
        for (var i = 0; i < 90; i++) {
          _ps.add(
            _Particle(
              p: Offset(rnd(0, w), rnd(-h * 0.3, 0)),
              v: Offset(rnd(-40, 40), rnd(160, 340)),
              color: col(),
              size: rnd(6, 12),
              spin: rnd(-8, 8),
            ),
          );
        }
      case Celebration.starBurst:
        for (var i = 0; i < 36; i++) {
          final a = i / 36 * 2 * math.pi;
          final sp = rnd(220, 420);
          _ps.add(
            _Particle(
              p: c,
              v: Offset(math.cos(a) * sp, math.sin(a) * sp),
              color: LarkColors.sun,
              size: rnd(10, 18),
              spin: rnd(-4, 4),
              kind: 1,
              life: 1.2,
            ),
          );
        }
      case Celebration.fireworks:
        for (var k = 0; k < 3; k++) {
          final o = Offset(rnd(w * 0.2, w * 0.8), rnd(h * 0.15, h * 0.45));
          final colr = col();
          for (var i = 0; i < 28; i++) {
            final a = i / 28 * 2 * math.pi;
            final sp = rnd(120, 220);
            _ps.add(
              _Particle(
                p: o,
                v: Offset(math.cos(a) * sp, math.sin(a) * sp),
                color: colr,
                size: rnd(4, 7),
                spin: 0,
                kind: 2,
                life: rnd(1.0, 1.5),
              ),
            );
          }
        }
      case Celebration.bubbles:
        for (var i = 0; i < 30; i++) {
          _ps.add(
            _Particle(
              p: Offset(rnd(0, w), h + rnd(0, h * 0.3)),
              v: Offset(rnd(-20, 20), rnd(-260, -140)),
              color: LarkColors.sky,
              size: rnd(12, 30),
              spin: 0,
              kind: 3,
              life: 2.2,
            ),
          );
        }
      case Celebration.hearts:
        for (var i = 0; i < 26; i++) {
          _ps.add(
            _Particle(
              p: Offset(rnd(w * 0.2, w * 0.8), h * 0.8),
              v: Offset(rnd(-90, 90), rnd(-380, -200)),
              color: i.isEven ? LarkColors.berry : LarkColors.coral,
              size: rnd(14, 24),
              spin: rnd(-1, 1),
              kind: 4,
            ),
          );
        }
      case Celebration.rainbow:
        for (var i = 0; i < 6; i++) {
          _ps.add(
            _Particle(
              p: Offset(-w * 0.1, h * 0.25 + i * 16),
              v: Offset(w * 0.9, 0),
              color: _palette[i],
              size: 14,
              spin: 0,
              kind: 5,
              life: 1.4,
            ),
          );
        }
      case Celebration.balloons:
        for (var i = 0; i < 12; i++) {
          _ps.add(
            _Particle(
              p: Offset(rnd(0, w), h + rnd(10, 160)),
              v: Offset(rnd(-15, 15), rnd(-300, -190)),
              color: col(),
              size: rnd(26, 40),
              spin: rnd(-0.5, 0.5),
              kind: 6,
              life: 2.4,
            ),
          );
        }
      case Celebration.sparkleRain:
        for (var i = 0; i < 60; i++) {
          _ps.add(
            _Particle(
              p: Offset(rnd(0, w), rnd(-h * 0.5, 0)),
              v: Offset(0, rnd(220, 400)),
              color: i.isEven ? LarkColors.sun : Colors.white,
              size: rnd(5, 11),
              spin: rnd(-6, 6),
              kind: 1,
            ),
          );
        }
      case Celebration.petals:
        for (var i = 0; i < 40; i++) {
          _ps.add(
            _Particle(
              p: Offset(rnd(0, w), rnd(-h * 0.4, 0)),
              v: Offset(rnd(30, 90), rnd(90, 180)),
              color: i.isEven ? const Color(0xFFFFB3C7) : const Color(0xFFFFD6E0),
              size: rnd(10, 16),
              spin: rnd(-3, 3),
              kind: 7,
              life: 2.2,
            ),
          );
        }
      case Celebration.jelly:
        for (var i = 0; i < 14; i++) {
          final a = i / 14 * 2 * math.pi;
          _ps.add(
            _Particle(
              p: c,
              v: Offset(math.cos(a) * 160, math.sin(a) * 160 - 120),
              color: col(),
              size: rnd(16, 24),
              spin: rnd(-2, 2),
              kind: 8,
              life: 1.6,
            ),
          );
        }
    }
  }

  void _tick(Duration now) {
    final dt = ((now - _last).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _last = now;
    if (_size == Size.zero) return;
    if (!_spawned) {
      _spawned = true;
      if (!widget.reduceMotion) _spawn();
    }
    _elapsed += dt;
    for (final p in _ps) {
      p.age += dt;
      final gravity = switch (p.kind) {
        0 => 60.0,
        2 => 90.0,
        3 => -10.0,
        6 => -10.0,
        7 => 20.0,
        8 => 380.0,
        _ => 140.0,
      };
      p.v = Offset(p.v.dx * (p.kind == 1 || p.kind == 2 ? 0.97 : 1.0), p.v.dy + gravity * dt);
      if (p.kind == 7) p.v = Offset(math.sin(p.age * 3) * 60, p.v.dy);
      p.p += p.v * dt;
      p.angle += p.spin * dt;
    }
    setState(() {});
    if (_elapsed >= _duration && !_done) {
      _done = true;
      _ticker.stop();
      widget.onDone?.call();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, c) {
          _size = c.biggest;
          return CustomPaint(
            size: c.biggest,
            painter: _CelebrationPainter(_ps, widget.reduceMotion ? (1 - (_elapsed / _duration)).clamp(0.0, 1.0) : 0),
          );
        },
      ),
    );
  }
}

class _CelebrationPainter extends CustomPainter {
  _CelebrationPainter(this.ps, this.glow);
  final List<_Particle> ps;
  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    if (glow > 0) {
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            LarkColors.sun.withValues(alpha: 0.45 * glow),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: size.center(Offset.zero), radius: size.shortestSide * 0.6));
      canvas.drawRect(Offset.zero & size, paint);
    }
    for (final p in ps) {
      final fade = (1 - p.age / p.life).clamp(0.0, 1.0);
      if (fade <= 0) continue;
      final paint = Paint()..color = p.color.withValues(alpha: fade * (p.kind == 3 ? 0.5 : 1));
      canvas.save();
      canvas.translate(p.p.dx, p.p.dy);
      canvas.rotate(p.angle);
      switch (p.kind) {
        case 0:
          canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.6), paint);
        case 1:
          canvas.drawPath(starPath(p.size / 2, p.size / 4.5), paint);
        case 2:
          canvas.drawCircle(Offset.zero, p.size / 2, paint);
        case 3:
          canvas.drawCircle(
            Offset.zero,
            p.size / 2,
            paint
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.5,
          );
          canvas.drawCircle(
            Offset(-p.size * 0.18, -p.size * 0.18),
            p.size * 0.1,
            Paint()..color = Colors.white.withValues(alpha: fade),
          );
        case 4:
          canvas.drawPath(heartPath(p.size), paint);
        case 5:
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(-size.width * 0.4, -p.size / 2, size.width * 0.4, p.size),
              const Radius.circular(8),
            ),
            paint,
          );
        case 6:
          canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 1.2), paint);
          canvas.drawLine(
            Offset(0, p.size * 0.6),
            Offset(0, p.size * 1.6),
            Paint()
              ..color = LarkColors.inkSoft.withValues(alpha: fade)
              ..strokeWidth = 1.5,
          );
        case 7:
          canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.6), paint);
        case 8:
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size),
              Radius.circular(p.size / 3),
            ),
            paint,
          );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

Path starPath(double outer, double inner, {int points = 5}) {
  final p = Path();
  for (var i = 0; i < points * 2; i++) {
    final r = i.isEven ? outer : inner;
    final a = -math.pi / 2 + i * math.pi / points;
    final o = Offset(math.cos(a) * r, math.sin(a) * r);
    if (i == 0) {
      p.moveTo(o.dx, o.dy);
    } else {
      p.lineTo(o.dx, o.dy);
    }
  }
  return p..close();
}

Path heartPath(double s) {
  final p = Path()
    ..moveTo(0, s * 0.3)
    ..cubicTo(-s * 0.6, -s * 0.1, -s * 0.3, -s * 0.6, 0, -s * 0.25)
    ..cubicTo(s * 0.3, -s * 0.6, s * 0.6, -s * 0.1, 0, s * 0.3)
    ..close();
  return p;
}
