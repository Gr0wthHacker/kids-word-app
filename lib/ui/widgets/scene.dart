import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Soft, code-drawn backgrounds for each world and the sticker pages.
class SceneBackground extends StatelessWidget {
  const SceneBackground({super.key, required this.theme, this.child});
  final String theme;
  final Widget? child;

  @override
  Widget build(BuildContext context) => CustomPaint(painter: ScenePainter(theme), child: child ?? const SizedBox.expand());
}

class ScenePainter extends CustomPainter {
  ScenePainter(this.theme);
  final String theme;

  static const Map<String, List<Color>> skies = {
    'meadow': [Color(0xFFBDE8FF), Color(0xFFEFFAFF)],
    'pond': [Color(0xFFB4E4F7), Color(0xFFE6F7FF)],
    'forest': [Color(0xFFCDEFD3), Color(0xFFF1FFF0)],
    'hills': [Color(0xFFFFE3C2), Color(0xFFFFF6EA)],
    'beach': [Color(0xFFA8DDFB), Color(0xFFFFF4D8)],
    'sky': [Color(0xFFC9C2FF), Color(0xFFFCE8FF)],
    'farm': [Color(0xFFBDE8FF), Color(0xFFEFFAFF)],
    'ocean': [Color(0xFF6CC7F2), Color(0xFF1C7CC2)],
    'space': [Color(0xFF1B1F4B), Color(0xFF3C2F7A)],
    'garden': [Color(0xFFD7F5D0), Color(0xFFFFFBE6)],
    'city': [Color(0xFFCFE3F5), Color(0xFFF5F8FB)],
    'jungle': [Color(0xFF9ED8A0), Color(0xFFE3F6D0)],
    'snow': [Color(0xFFDDEBFA), Color(0xFFFFFFFF)],
    'party': [Color(0xFFFFD9E8), Color(0xFFFFF4D6)],
  };

  @override
  void paint(Canvas canvas, Size s) {
    final sky = skies[theme] ?? skies['meadow']!;
    canvas.drawRect(
      Offset.zero & s,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: sky,
        ).createShader(Offset.zero & s),
    );
    final r = math.Random(theme.hashCode);
    switch (theme) {
      case 'space':
        for (var i = 0; i < 80; i++) {
          canvas.drawCircle(
            Offset(r.nextDouble() * s.width, r.nextDouble() * s.height),
            r.nextDouble() * 2 + 0.5,
            Paint()..color = Colors.white.withValues(alpha: 0.5 + r.nextDouble() * 0.5),
          );
        }
        canvas.drawCircle(Offset(s.width * 0.8, s.height * 0.2), s.shortestSide * 0.1, Paint()..color = const Color(0xFFFFD36B));
        _hill(canvas, s, 0.9, const Color(0xFF8E8AB8), 0.06);
      case 'ocean':
        for (var i = 0; i < 25; i++) {
          canvas.drawCircle(
            Offset(r.nextDouble() * s.width, r.nextDouble() * s.height),
            r.nextDouble() * 6 + 2,
            Paint()
              ..color = Colors.white.withValues(alpha: 0.25)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2,
          );
        }
        _hill(canvas, s, 0.88, const Color(0xFFF3D9A4), 0.05);
        _seaweed(canvas, s, r);
      case 'pond':
      case 'beach':
        _sun(canvas, s);
        _clouds(canvas, s, r);
        _hill(canvas, s, 0.62, theme == 'beach' ? const Color(0xFF5BC0EB) : const Color(0xFF7FD0A0), 0.03);
        _hill(canvas, s, 0.78, theme == 'beach' ? const Color(0xFFF6DDA3) : const Color(0xFF59B97C), 0.05);
      case 'snow':
        _clouds(canvas, s, r);
        _hill(canvas, s, 0.7, const Color(0xFFF4F8FF), 0.06);
        for (var i = 0; i < 60; i++) {
          canvas.drawCircle(
            Offset(r.nextDouble() * s.width, r.nextDouble() * s.height * 0.8),
            r.nextDouble() * 3 + 1,
            Paint()..color = Colors.white,
          );
        }
      case 'city':
        _sun(canvas, s);
        for (var i = 0; i < 9; i++) {
          final w = s.width / 9;
          final h = s.height * (0.25 + r.nextDouble() * 0.3);
          canvas.drawRect(
            Rect.fromLTWH(i * w, s.height * 0.85 - h, w - 6, h),
            Paint()..color = [const Color(0xFF9FB8D6), const Color(0xFFB9C9E2), const Color(0xFF8AA6C8)][i % 3],
          );
        }
        canvas.drawRect(Rect.fromLTWH(0, s.height * 0.85, s.width, s.height * 0.15), Paint()..color = const Color(0xFF8E9AA8));
      case 'party':
        for (var i = 0; i < 40; i++) {
          canvas.drawCircle(
            Offset(r.nextDouble() * s.width, r.nextDouble() * s.height),
            r.nextDouble() * 5 + 2,
            Paint()
              ..color = [const Color(0xFFFF8FB1), const Color(0xFFFFC93C), const Color(0xFF6CC4FF)][i % 3].withValues(alpha: 0.5),
          );
        }
        _hill(canvas, s, 0.85, const Color(0xFFFFB1C8), 0.03);
      default:
        _sun(canvas, s);
        _clouds(canvas, s, r);
        _hill(canvas, s, 0.66, theme == 'hills' ? const Color(0xFFE9B97A) : const Color(0xFF9ADF8F), 0.08);
        _hill(canvas, s, 0.8, theme == 'hills' ? const Color(0xFFD99A5B) : const Color(0xFF6CC56F), 0.06);
        if (theme == 'forest' || theme == 'jungle') _trees(canvas, s, r);
        if (theme == 'meadow' || theme == 'garden' || theme == 'farm') _flowers(canvas, s, r);
    }
  }

  void _sun(Canvas c, Size s) =>
      c.drawCircle(Offset(s.width * 0.85, s.height * 0.12), s.shortestSide * 0.08, Paint()..color = const Color(0xFFFFD84D));

  void _clouds(Canvas c, Size s, math.Random r) {
    final p = Paint()..color = Colors.white.withValues(alpha: 0.9);
    for (var i = 0; i < 3; i++) {
      final o = Offset(s.width * (0.15 + i * 0.3 + r.nextDouble() * 0.1), s.height * (0.1 + r.nextDouble() * 0.15));
      final k = s.shortestSide * 0.05;
      c.drawCircle(o, k, p);
      c.drawCircle(o + Offset(k, -k * 0.4), k * 1.2, p);
      c.drawCircle(o + Offset(k * 2.1, 0), k, p);
    }
  }

  void _hill(Canvas c, Size s, double top, Color color, double wave) {
    final path = Path()..moveTo(0, s.height * top);
    for (var x = 0.0; x <= s.width; x += s.width / 40) {
      path.lineTo(x, s.height * (top + math.sin(x / s.width * math.pi * 2 + top * 10) * wave));
    }
    path
      ..lineTo(s.width, s.height)
      ..lineTo(0, s.height)
      ..close();
    c.drawPath(path, Paint()..color = color);
  }

  void _trees(Canvas c, Size s, math.Random r) {
    for (var i = 0; i < 6; i++) {
      final x = s.width * (0.05 + i * 0.18 + r.nextDouble() * 0.05);
      final y = s.height * (0.72 + r.nextDouble() * 0.06);
      final k = s.shortestSide * (0.06 + r.nextDouble() * 0.03);
      c.drawRect(
        Rect.fromCenter(center: Offset(x, y), width: k * 0.3, height: k * 1.4),
        Paint()..color = const Color(0xFF8B5E3C),
      );
      c.drawCircle(Offset(x, y - k), k, Paint()..color = const Color(0xFF3E9B5B));
    }
  }

  void _flowers(Canvas c, Size s, math.Random r) {
    for (var i = 0; i < 14; i++) {
      final o = Offset(r.nextDouble() * s.width, s.height * (0.82 + r.nextDouble() * 0.15));
      final col = [const Color(0xFFFF8FB1), const Color(0xFFFFE066), const Color(0xFFB39DFF)][i % 3];
      for (var k = 0; k < 5; k++) {
        final a = k * 2 * math.pi / 5;
        c.drawCircle(o + Offset(math.cos(a) * 5, math.sin(a) * 5), 4, Paint()..color = col);
      }
      c.drawCircle(o, 3, Paint()..color = const Color(0xFFFFC93C));
    }
  }

  void _seaweed(Canvas c, Size s, math.Random r) {
    final p = Paint()
      ..color = const Color(0xFF2E9E6B)
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < 6; i++) {
      final x = s.width * (0.08 + i * 0.17);
      final path = Path()..moveTo(x, s.height);
      for (var k = 1; k <= 5; k++) {
        path.lineTo(x + math.sin(k) * 12, s.height * (1 - k * 0.05));
      }
      c.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(covariant ScenePainter old) => old.theme != theme;
}
