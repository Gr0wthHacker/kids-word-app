// Shapes that give each building game its own look: cookies on a tray, keyboard keys,
// stepping stones in a river, shirts and socks on a washing line, and leaves for a caterpillar.
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

TextStyle _letterStyle(double size, Color color) =>
    TextStyle(fontFamily: LarkText.body, fontWeight: FontWeight.w700, fontSize: size, height: 1, color: color);

/// A round cookie with chocolate chips and the letter piped in icing.
class CookieTile extends StatelessWidget {
  const CookieTile(this.letter, {super.key, required this.size, this.dim = false});
  final String letter;
  final double size;
  final bool dim;
  @override
  Widget build(BuildContext context) => Opacity(
    opacity: dim ? 0.35 : 1,
    child: SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _CookiePainter(letter.hashCode),
        child: Center(child: Text(letter, style: _letterStyle(size * 0.56, const Color(0xFF5A3415)))),
      ),
    ),
  );
}

class _CookiePainter extends CustomPainter {
  _CookiePainter(this.seed);
  final int seed;
  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    final r = s.width / 2;
    canvas.drawCircle(c.translate(0, 4), r, Paint()..color = Colors.black.withValues(alpha: 0.15));
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFFD9A05B));
    canvas.drawCircle(c, r * 0.86, Paint()..color = const Color(0xFFEDC27E));
    final chip = Paint()..color = const Color(0xFF6B3E1E);
    final rnd = Random(seed);
    for (var i = 0; i < 7; i++) {
      final a = rnd.nextDouble() * 2 * pi;
      final d = r * (0.62 + rnd.nextDouble() * 0.2);
      canvas.drawCircle(c + Offset(cos(a), sin(a)) * d, r * 0.07, chip);
    }
  }

  @override
  bool shouldRepaint(covariant _CookiePainter old) => old.seed != seed;
}

/// A dent in a baking tray where a cookie goes.
class TraySlot extends StatelessWidget {
  const TraySlot({super.key, required this.size, this.next = false, this.glow = false, this.child});
  final double size;
  final bool next;
  final bool glow;
  final Widget? child;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: glow ? LarkColors.sun.withValues(alpha: 0.5) : const Color(0xFF8E9AA6),
      border: Border.all(color: next ? LarkColors.berry : const Color(0xFF6E7A86), width: next ? 4 : 3),
    ),
    alignment: Alignment.center,
    child: child,
  );
}

/// A baking tray behind the dents.
class Tray extends StatelessWidget {
  const Tray({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: const Color(0xFFB7C2CC),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: const Color(0xFF8E9AA6), width: 4),
      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 8, offset: const Offset(0, 5))],
    ),
    child: child,
  );
}

/// A chunky keyboard key.
class KeyCap extends StatelessWidget {
  const KeyCap(this.letter, {super.key, required this.size, this.dim = false});
  final String letter;
  final double size;
  final bool dim;
  @override
  Widget build(BuildContext context) => Opacity(
    opacity: dim ? 0.35 : 1,
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF2F3B4A),
        borderRadius: BorderRadius.circular(size * 0.18),
        boxShadow: const [BoxShadow(color: Color(0xFF1A222C), offset: Offset(0, 5))],
      ),
      padding: EdgeInsets.all(size * 0.08),
      child: Container(
        decoration: BoxDecoration(color: const Color(0xFF45566A), borderRadius: BorderRadius.circular(size * 0.14)),
        alignment: Alignment.center,
        child: Text(letter, style: _letterStyle(size * 0.5, Colors.white)),
      ),
    ),
  );
}

/// One letter space on a sheet of paper, with a line to type on.
class PaperSlot extends StatelessWidget {
  const PaperSlot({super.key, required this.size, this.next = false, this.glow = false, this.letter});
  final double size;
  final bool next;
  final bool glow;
  final String? letter;
  @override
  Widget build(BuildContext context) => Container(
    width: size * 0.8,
    height: size,
    color: glow ? LarkColors.sun.withValues(alpha: 0.35) : Colors.transparent,
    alignment: Alignment.bottomCenter,
    child: Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (letter != null) Text(letter!, style: _letterStyle(size * 0.66, LarkColors.ink)),
        const SizedBox(height: 4),
        Container(height: 5, color: next ? LarkColors.berry : const Color(0xFF9DB7D3)),
      ],
    ),
  );
}

/// A sheet of paper rolled into a typewriter, for the spelling slots.
class PaperSheet extends StatelessWidget {
  const PaperSheet({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(6),
      border: const Border(left: BorderSide(color: Color(0xFFF2A0A0), width: 4)),
      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 8, offset: const Offset(0, 4))],
    ),
    child: child,
  );
}

/// A word on a round grey stepping stone.
class StoneBlock extends StatelessWidget {
  const StoneBlock(this.text, {super.key, required this.fontSize, this.dim = false, this.wet = false});
  final String text;
  final double fontSize;
  final bool dim;

  /// A stone already laid in the river is darker and wet.
  final bool wet;
  @override
  Widget build(BuildContext context) => Opacity(
    opacity: dim ? 0.3 : 1,
    child: Container(
      padding: EdgeInsets.symmetric(horizontal: fontSize * 0.7, vertical: fontSize * 0.35),
      decoration: BoxDecoration(
        color: wet ? const Color(0xFF8C97A1) : const Color(0xFFC9CED3),
        borderRadius: BorderRadius.all(Radius.elliptical(fontSize * 1.6, fontSize * 1.2)),
        border: Border.all(color: wet ? const Color(0xFF6E7881) : const Color(0xFFA9B1B8), width: 3),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 4, offset: const Offset(0, 4))],
      ),
      child: Text(text, style: _letterStyle(fontSize, wet ? Colors.white : LarkColors.ink)),
    ),
  );
}

/// The river the stones are laid across.
class River extends StatelessWidget {
  const River({super.key, required this.child, this.minHeight = 80});
  final Widget child;
  final double minHeight;
  @override
  Widget build(BuildContext context) => Container(
    constraints: BoxConstraints(minHeight: minHeight),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF7ACBEB), Color(0xFF3E9FCB)],
      ),
      borderRadius: BorderRadius.circular(28),
      border: Border.all(color: const Color(0xFFE9D7A8), width: 6),
    ),
    child: child,
  );
}

/// A T-shirt on the washing line with a big letter on its front.
class ShirtTile extends StatelessWidget {
  const ShirtTile(this.letter, {super.key, required this.size, required this.color});
  final String letter;
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(
      painter: _ShirtPainter(color),
      child: Align(
        alignment: const Alignment(0, 0.3),
        child: Text(letter, style: _letterStyle(size * 0.46, Colors.white)),
      ),
    ),
  );
}

class _ShirtPainter extends CustomPainter {
  _ShirtPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final p = Path()
      ..moveTo(w * 0.32, h * 0.06)
      ..quadraticBezierTo(w * 0.5, h * 0.2, w * 0.68, h * 0.06)
      ..lineTo(w * 0.98, h * 0.22)
      ..lineTo(w * 0.86, h * 0.42)
      ..lineTo(w * 0.78, h * 0.36)
      ..lineTo(w * 0.78, h * 0.98)
      ..lineTo(w * 0.22, h * 0.98)
      ..lineTo(w * 0.22, h * 0.36)
      ..lineTo(w * 0.14, h * 0.42)
      ..lineTo(w * 0.02, h * 0.22)
      ..close();
    canvas.drawPath(p.shift(const Offset(0, 4)), Paint()..color = Colors.black.withValues(alpha: 0.14));
    canvas.drawPath(p, Paint()..color = color);
    // two pegs
    final peg = Paint()..color = const Color(0xFFB07A4A);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.2, -h * 0.04, w * 0.07, h * 0.16), const Radius.circular(3)), peg);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.73, -h * 0.04, w * 0.07, h * 0.16), const Radius.circular(3)), peg);
  }

  @override
  bool shouldRepaint(covariant _ShirtPainter old) => old.color != color;
}

/// A little sock with a small letter, to pair with its shirt.
class SockTile extends StatelessWidget {
  const SockTile(this.letter, {super.key, required this.size, required this.color, this.dim = false});
  final String letter;
  final double size;
  final Color color;
  final bool dim;
  @override
  Widget build(BuildContext context) => Opacity(
    opacity: dim ? 0.35 : 1,
    child: SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _SockPainter(color),
        child: Align(
          alignment: const Alignment(-0.12, -0.25),
          child: Text(letter, style: _letterStyle(size * 0.44, Colors.white)),
        ),
      ),
    ),
  );
}

class _SockPainter extends CustomPainter {
  _SockPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final p = Path()
      ..moveTo(w * 0.2, h * 0.04)
      ..lineTo(w * 0.62, h * 0.04)
      ..lineTo(w * 0.62, h * 0.56)
      ..quadraticBezierTo(w * 0.98, h * 0.6, w * 0.96, h * 0.8)
      ..quadraticBezierTo(w * 0.94, h * 0.98, w * 0.6, h * 0.96)
      ..lineTo(w * 0.34, h * 0.96)
      ..quadraticBezierTo(w * 0.18, h * 0.94, w * 0.2, h * 0.74)
      ..close();
    canvas.drawPath(p.shift(const Offset(0, 3)), Paint()..color = Colors.black.withValues(alpha: 0.14));
    canvas.drawPath(p, Paint()..color = color);
    canvas.drawRect(Rect.fromLTWH(w * 0.2, h * 0.04, w * 0.42, h * 0.12), Paint()..color = Colors.white.withValues(alpha: 0.6));
  }

  @override
  bool shouldRepaint(covariant _SockPainter old) => old.color != color;
}

/// A green leaf carrying a letter, for the caterpillar to eat in order.
class LeafTile extends StatelessWidget {
  const LeafTile(this.letter, {super.key, required this.size});
  final String letter;
  final double size;
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(
      painter: const _LeafPainter(),
      child: Center(child: Text(letter, style: _letterStyle(size * 0.46, Colors.white))),
    ),
  );
}

class _LeafPainter extends CustomPainter {
  const _LeafPainter();
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final p = Path()
      ..moveTo(w * 0.06, h * 0.94)
      ..quadraticBezierTo(w * 0.0, h * 0.1, w * 0.94, h * 0.06)
      ..quadraticBezierTo(w * 1.0, h * 0.9, w * 0.06, h * 0.94)
      ..close();
    canvas.drawPath(p.shift(const Offset(0, 4)), Paint()..color = Colors.black.withValues(alpha: 0.14));
    canvas.drawPath(p, Paint()..color = const Color(0xFF4CAF64));
    canvas.drawLine(
      Offset(w * 0.1, h * 0.9),
      Offset(w * 0.88, h * 0.12),
      Paint()
        ..color = const Color(0xFF7FD08F)
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// One round body part of the caterpillar.
class CaterpillarSegment extends StatelessWidget {
  const CaterpillarSegment({super.key, required this.size, required this.filled, this.letter, this.next = false, this.faint});
  final double size;
  final bool filled;
  final String? letter;
  final bool next;

  /// A pale letter shown in the first empty segment, so the child knows where to start.
  final String? faint;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: filled ? const Color(0xFF8BD449) : Colors.white.withValues(alpha: 0.75),
      border: Border.all(color: next ? LarkColors.berry : const Color(0xFF5E9F2E), width: next ? 4 : 3),
    ),
    alignment: Alignment.center,
    child: Text(
      letter ?? faint ?? '',
      style: _letterStyle(size * 0.56, letter != null ? const Color(0xFF2E5A12) : LarkColors.inkSoft.withValues(alpha: 0.35)),
    ),
  );
}

/// The caterpillar's head, which smiles wider as the body grows.
class CaterpillarHead extends StatelessWidget {
  const CaterpillarHead({super.key, required this.size, this.happy = false});
  final double size;
  final bool happy;
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size * 1.15,
    child: CustomPaint(painter: _HeadPainter(happy)),
  );
}

class _HeadPainter extends CustomPainter {
  _HeadPainter(this.happy);
  final bool happy;
  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset(0, s.height * 0.06));
    final r = s.width * 0.42;
    final ant = Paint()
      ..color = const Color(0xFF3B5A1E)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(c.translate(-r * 0.4, -r * 0.8), c.translate(-r * 0.7, -r * 1.25), ant);
    canvas.drawLine(c.translate(r * 0.4, -r * 0.8), c.translate(r * 0.7, -r * 1.25), ant);
    canvas.drawCircle(c.translate(-r * 0.7, -r * 1.25), r * 0.12, Paint()..color = LarkColors.coral);
    canvas.drawCircle(c.translate(r * 0.7, -r * 1.25), r * 0.12, Paint()..color = LarkColors.coral);
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFF6CC23A));
    for (final dx in [-0.35, 0.35]) {
      canvas.drawCircle(c.translate(r * dx, -r * 0.15), r * 0.2, Paint()..color = Colors.white);
      canvas.drawCircle(c.translate(r * dx, -r * 0.1), r * 0.1, Paint()..color = LarkColors.ink);
    }
    final mouth = Rect.fromCenter(center: c.translate(0, r * 0.35), width: r * (happy ? 0.9 : 0.6), height: r * (happy ? 0.6 : 0.35));
    canvas.drawArc(
      mouth,
      0.1,
      pi - 0.2,
      false,
      Paint()
        ..color = LarkColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _HeadPainter old) => old.happy != happy;
}
