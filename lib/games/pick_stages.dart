// Scenes for the tap-the-answer games, so each one looks and moves differently:
// letters go in a mailbox, pictures feed a monster, a frog hops between lily pads, and so on.
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../ui/theme.dart';
import '../ui/widgets/common.dart';
import 'game_base.dart';
import 'pick_game.dart';

/// How a pick game lays out its choices and what happens to the right one.
enum PickStage {
  /// Plain cards in a grid.
  cards,

  /// Letter envelopes; the right one is posted into a mailbox.
  mailbox,

  /// Pictures on plates; the right one is fed to a hungry monster holding the letter.
  monster,

  /// Scattered photos; the right one flies up and straightens into a frame.
  photos,

  /// Pictures on lily pads; a frog hops onto the one that rhymes.
  pond,

  /// Letters on keys; the right key flies up into the word's gap.
  keys,

  /// Pictures on gift boxes; the right box pops its lid.
  gifts,

  /// Pictures in a sheep pen; the odd one hops over the fence.
  pen,
}

/// Lays [n] rects of [aspect] (width / height) across [area], as large as fits, centered.
List<Rect> gridSlots(Rect area, int n, double aspect, {required int perRow, double gap = 18, double maxSide = 230}) {
  if (n == 0) return const [];
  final rows = (n / perRow).ceil();
  var w = (area.width - gap * (perRow + 1)) / perRow;
  var h = w / aspect;
  final maxH = (area.height - gap * (rows + 1)) / rows;
  if (h > maxH) {
    h = maxH;
    w = h * aspect;
  }
  if (max(w, h) > maxSide) {
    final k = maxSide / max(w, h);
    w *= k;
    h *= k;
  }
  final out = <Rect>[];
  final totalH = rows * h + (rows - 1) * gap;
  for (var i = 0; i < n; i++) {
    final r = i ~/ perRow;
    final inRow = min(perRow, n - r * perRow);
    final rowW = inRow * w + (inRow - 1) * gap;
    final x = area.left + (area.width - rowW) / 2 + (i % perRow) * (w + gap);
    final y = area.top + (area.height - totalH) / 2 + r * (h + gap);
    out.add(Rect.fromLTWH(x, y, w, h));
  }
  return out;
}

/// The board of a pick game: its scene, its choices, and the flight of the right answer.
class PickBoard extends StatelessWidget {
  const PickBoard({super.key, required this.host, required this.header});
  final PickGameState host;
  final Widget? header;

  PickStage get stage => host.stage;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final size = Size(c.maxWidth, c.maxHeight);
        return Wobble(
          trigger: host.wobble,
          child: SizedBox.fromSize(
            size: size,
            child: switch (stage) {
              PickStage.cards => _cards(size),
              _ => _scene(size),
            },
          ),
        );
      },
    );
  }

  // ------------------------------------------------------------------ plain cards
  Widget _cards(Size s) {
    final n = max(1, host.choices.length);
    final wide = s.width > s.height;
    final perRow = max(1, wide ? n : (n <= 3 ? n : 2));
    final headH = header == null ? 0.0 : s.height * 0.42;
    final area = Rect.fromLTWH(0, headH, s.width, s.height - headH);
    final slots = gridSlots(area, host.choices.length, 1, perRow: perRow, gap: 20, maxSide: 220);
    return Stack(
      children: [
        if (header != null) Positioned(left: 0, right: 0, top: 0, height: headH, child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: header))),
        for (var i = 0; i < host.choices.length; i++)
          _place(slots[i], slots[i], host.choices[i], (ch, side, st) => _card(ch, side, st)),
      ],
    );
  }

  Widget _card(Choice ch, double side, ChoiceState st) => _Plain(color: ch.color, child: ch.build(side));

  // ------------------------------------------------------------------ scenes
  Widget _scene(Size s) {
    final n = host.choices.length;
    final wide = s.width > s.height;
    final done = host.correctKey != null;
    switch (stage) {
      case PickStage.mailbox:
        // On a wide screen the mailbox stands to the left of the letters; on a tall one, below them.
        final boxH = wide ? min(s.height * 0.8, 230.0) : min(s.height * 0.36, 190.0);
        final box = wide
            ? Rect.fromCenter(center: Offset(s.width * 0.18, s.height / 2), width: boxH * 0.9, height: boxH)
            : Rect.fromCenter(center: Offset(s.width / 2, s.height - boxH / 2 - 4), width: boxH * 0.9, height: boxH);
        final area = wide ? Rect.fromLTWH(s.width * 0.34, 0, s.width * 0.66, s.height) : Rect.fromLTWH(0, 0, s.width, s.height - boxH - 8);
        final slots = gridSlots(area, n, 1.4, perRow: wide ? (n <= 3 ? n : 2) : (n <= 2 ? n : 2), maxSide: 210);
        final slot = Rect.fromCenter(center: Offset(box.center.dx, box.top + boxH * 0.30), width: boxH * 0.32, height: boxH * 0.2);
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fromRect(
              rect: box,
              child: _Drop(host: host, child: CustomPaint(painter: _MailboxPainter(flagUp: done))),
            ),
            for (var i = 0; i < n; i++)
              _place(slots[i], slot, host.choices[i], (ch, side, st) => _Envelope(choice: ch, height: side), drag: true),
          ],
        );
      case PickStage.monster:
        // Wide screens put the monster at the left and the plates beside it.
        final monsterH = wide ? min(s.height * 0.92, 300.0) : min(s.height * 0.42, 260.0);
        final mon = wide
            ? Rect.fromCenter(center: Offset(monsterH * 0.6, s.height / 2), width: monsterH * 1.1, height: monsterH)
            : Rect.fromCenter(center: Offset(s.width / 2, monsterH / 2 + 4), width: monsterH * 1.1, height: monsterH);
        final mouth = Rect.fromCenter(center: Offset(mon.left + mon.width * 0.41, mon.top + monsterH * 0.68), width: monsterH * 0.2, height: monsterH * 0.16);
        final area = wide
            ? Rect.fromLTWH(mon.right + 8, 0, s.width - mon.right - 8, s.height)
            : Rect.fromLTWH(0, monsterH + 8, s.width, s.height - monsterH - 8);
        final slots = gridSlots(area, n, 1, perRow: wide ? (n <= 3 ? n : 2) : (n <= 2 ? n : 2), maxSide: 200, gap: 14);
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fromRect(
              rect: mon,
              child: _Drop(host: host, child: _Monster(eating: done, sign: header)),
            ),
            for (var i = 0; i < n; i++)
              _place(slots[i], mouth, host.choices[i], (ch, side, st) => _Plate(child: ch.build(side * 0.95)), drag: true),
          ],
        );
      case PickStage.photos:
        final headH = header == null ? 0.0 : s.height * 0.22;
        final area = Rect.fromLTWH(0, headH, s.width, s.height - headH);
        final slots = gridSlots(area, n, 0.82, perRow: wide ? n : (n <= 2 ? n : 2), maxSide: 210, gap: 26);
        final frame = Rect.fromCenter(center: area.center, width: min(area.width * 0.7, 300), height: min(area.width * 0.7, 300) / 0.82);
        return Stack(
          clipBehavior: Clip.none,
          children: [
            if (header != null) Positioned(left: 0, right: 0, top: 0, height: headH, child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: header))),
            for (var i = 0; i < n; i++)
              _place(
                slots[i],
                frame,
                host.choices[i],
                (ch, side, st) => _Photo(golden: host.correctKey == ch.key, child: ch.build(side)),
                turn: host.correctKey == host.choices[i].key ? 0 : const [-0.12, 0.09, -0.06, 0.13, -0.1][i % 5],
              ),
          ],
        );
      case PickStage.pond:
        final headH = header == null ? 0.0 : s.height * 0.36;
        final pond = Rect.fromLTWH(8, headH + 4, s.width - 16, s.height - headH - 8);
        final slots = gridSlots(pond.deflate(14), n, 1.25, perRow: wide ? n : (n <= 2 ? n : 2), maxSide: 200, gap: 16);
        final chosen = host.choices.indexWhere((c) => c.key == host.correctKey);
        final frogSide = min(pond.height * 0.26, 90.0);
        final frogAt = chosen < 0
            ? Rect.fromLTWH(pond.left + 6, pond.bottom - frogSide - 4, frogSide, frogSide)
            : Rect.fromCenter(center: slots[chosen].center.translate(0, -slots[chosen].height * 0.2), width: frogSide, height: frogSide);
        return Stack(
          clipBehavior: Clip.none,
          children: [
            if (header != null) Positioned(left: 0, right: 0, top: 0, height: headH, child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: header))),
            Positioned.fromRect(rect: pond, child: const CustomPaint(painter: _PondPainter())),
            for (var i = 0; i < n; i++)
              _place(slots[i], slots[i], host.choices[i], (ch, side, st) => _LilyPad(child: ch.build(side * 0.78))),
            _Frog(rect: frogAt, hop: chosen),
          ],
        );
      case PickStage.keys:
        final headH = header == null ? 0.0 : s.height * 0.42;
        final area = Rect.fromLTWH(0, headH + 18, s.width, s.height - headH - 18);
        final slots = gridSlots(area, n, 0.62, perRow: wide ? n : min(n, 4), maxSide: 190, gap: 14);
        final goal = Rect.fromCenter(center: Offset(s.width / 2, headH * 0.75), width: 40, height: 64);
        return Stack(
          clipBehavior: Clip.none,
          children: [
            if (header != null) Positioned(left: 0, right: 0, top: 0, height: headH, child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: header))),
            if (slots.isNotEmpty)
              Positioned(
                left: slots.first.left - 10,
                right: s.width - slots.last.right - 10,
                top: slots.first.top - 10,
                height: 8,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: const Color(0xFF9AA5B1), borderRadius: BorderRadius.circular(4)),
                ),
              ),
            if (header != null) Positioned.fromRect(rect: goal.inflate(60), child: _Drop(host: host, child: const SizedBox.expand())),
            for (var i = 0; i < n; i++)
              _place(slots[i], goal, host.choices[i], (ch, side, st) => _Key(choice: ch, height: side), drag: true, fade: true),
          ],
        );
      case PickStage.gifts:
        final headH = header == null ? 0.0 : s.height * 0.34;
        final area = Rect.fromLTWH(0, headH, s.width, s.height - headH);
        final slots = gridSlots(area, n, 0.9, perRow: wide ? n : (n <= 2 ? n : 2), maxSide: 200, gap: 22);
        return Stack(
          clipBehavior: Clip.none,
          children: [
            if (header != null) Positioned(left: 0, right: 0, top: 0, height: headH, child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: _Tag(child: header!)))),
            for (var i = 0; i < n; i++)
              _place(slots[i], slots[i], host.choices[i], (ch, side, st) => _Gift(index: i, open: host.correctKey == ch.key, child: ch.build(side))),
          ],
        );
      case PickStage.pen:
        final pen = Rect.fromLTWH(14, s.height * 0.12, s.width - 28, s.height * 0.8);
        final slots = gridSlots(pen.deflate(22), n, 1, perRow: wide ? n : 2, maxSide: 190, gap: 22);
        final out = Rect.fromLTWH(s.width - 120, -10, 100, 100);
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fromRect(rect: pen, child: const CustomPaint(painter: _FencePainter())),
            for (var i = 0; i < n; i++)
              _place(slots[i], out, host.choices[i], (ch, side, st) => _Patch(child: ch.build(side)),
                  turn: host.correctKey == host.choices[i].key ? 0.3 : 0),
          ],
        );
      case PickStage.cards:
        return _cards(s);
    }
  }

  /// One choice at [home]; the right one flies to [goal] once chosen.
  Widget _place(
    Rect home,
    Rect goal,
    Choice ch,
    Widget Function(Choice ch, double side, ChoiceState st) skin, {
    bool drag = false,
    bool fade = false,
    double turn = 0,
  }) {
    final st = host.stateOf(ch);
    final chosen = host.correctKey == ch.key;
    final r = chosen ? goal : home;
    final side = home.shortestSide;
    Widget body = SizedBox.fromSize(size: home.size, child: skin(ch, side, st));
    body = PickPiece(
      key: ValueKey('choice-${ch.key}'),
      choice: ch,
      state: st,
      speaking: host.speakingKey == ch.key,
      size: home.size,
      onTap: () => host.onTap(ch),
      draggable: drag && host.correctKey == null && st != ChoiceState.disabled,
      child: body,
    );
    return AnimatedPositioned(
      key: ValueKey('slot-${ch.key}'),
      duration: Duration(milliseconds: chosen ? 650 : 250),
      curve: Curves.easeInOutCubic,
      left: r.left,
      top: r.top,
      width: r.width,
      height: r.height,
      child: AnimatedOpacity(
        opacity: chosen && fade ? 0 : 1,
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeIn,
        child: AnimatedRotation(
          turns: turn / (2 * pi),
          duration: const Duration(milliseconds: 500),
          child: FittedBox(child: body),
        ),
      ),
    );
  }
}

/// Accepts a dragged choice and treats the drop as a tap on it.
class _Drop extends StatelessWidget {
  const _Drop({required this.host, required this.child});
  final PickGameState host;
  final Widget child;
  @override
  Widget build(BuildContext context) => DragTarget<Choice>(
    onAcceptWithDetails: (d) => host.onTap(d.data),
    builder: (context, cands, _) => AnimatedScale(
      scale: cands.isEmpty ? 1 : 1.06,
      duration: const Duration(milliseconds: 150),
      child: child,
    ),
  );
}

/// A choice with its hint hand, naming glow, faded look once tried, and tap or drag.
class PickPiece extends StatelessWidget {
  const PickPiece({
    super.key,
    required this.choice,
    required this.state,
    required this.speaking,
    required this.size,
    required this.onTap,
    required this.child,
    this.draggable = false,
  });
  final Choice choice;
  final ChoiceState state;
  final bool speaking;
  final Size size;
  final VoidCallback onTap;
  final Widget child;
  final bool draggable;

  @override
  Widget build(BuildContext context) {
    final glow = speaking || state == ChoiceState.hint;
    Widget body = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size.shortestSide * 0.5),
        boxShadow: [
          if (glow)
            BoxShadow(
              color: (state == ChoiceState.hint ? LarkColors.hint : LarkColors.skyDeep).withValues(alpha: 0.75),
              blurRadius: 26,
              spreadRadius: 4,
            ),
        ],
      ),
      child: AnimatedOpacity(
        opacity: state == ChoiceState.disabled ? 0.4 : 1,
        duration: const Duration(milliseconds: 200),
        child: child,
      ),
    );
    body = AnimatedScale(
      scale: speaking ? 1.08 : 1,
      duration: const Duration(milliseconds: 200),
      child: Pointed(active: state == ChoiceState.hint, size: size.shortestSide, child: body),
    );
    if (draggable) {
      body = Draggable<Choice>(
        data: choice,
        feedback: Material(type: MaterialType.transparency, child: SizedBox.fromSize(size: size * 1.05, child: child)),
        childWhenDragging: Opacity(opacity: 0.25, child: body),
        child: body,
      );
    }
    return Semantics(
      button: true,
      label: choice.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: state == ChoiceState.disabled ? null : onTap,
        child: body,
      ),
    );
  }
}

// ------------------------------------------------------------------ skins

class _Plain extends StatelessWidget {
  const _Plain({required this.color, required this.child});
  final Color color;
  final Widget child;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) => Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(c.maxWidth * 0.2),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.10), blurRadius: 10, offset: const Offset(0, 6))],
      ),
      alignment: Alignment.center,
      child: child,
    ),
  );
}

/// An envelope in the choice's color with its letter on a round stamp.
class _Envelope extends StatelessWidget {
  const _Envelope({required this.choice, required this.height});
  final Choice choice;
  final double height;
  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _EnvelopePainter(choice.color),
    child: Center(
      child: Container(
        width: height * 0.62,
        height: height * 0.62,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 4, offset: const Offset(0, 2))],
        ),
        alignment: Alignment.center,
        child: IconTheme(
          data: const IconThemeData(color: LarkColors.ink),
          child: DefaultTextStyle.merge(
            style: TextStyle(color: choice.color),
            child: FittedBox(child: Padding(padding: const EdgeInsets.all(4), child: _Recolor(color: choice.color, child: choice.build(height * 0.9)))),
          ),
        ),
      ),
    ),
  );
}

/// Shows a white letter face in another color (the choices draw letters in white).
class _Recolor extends StatelessWidget {
  const _Recolor({required this.color, required this.child});
  final Color color;
  final Widget child;
  @override
  Widget build(BuildContext context) => ColorFiltered(colorFilter: ColorFilter.mode(color, BlendMode.srcIn), child: child);
}

class _EnvelopePainter extends CustomPainter {
  _EnvelopePainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size s) {
    final r = RRect.fromRectAndRadius(Offset.zero & s, Radius.circular(s.height * 0.1));
    canvas.drawRRect(r.shift(const Offset(0, 4)), Paint()..color = Colors.black.withValues(alpha: 0.12));
    canvas.drawRRect(r, Paint()..color = color);
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s.height * 0.04
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      Path()
        ..moveTo(s.width * 0.05, s.height * 0.08)
        ..lineTo(s.width / 2, s.height * 0.55)
        ..lineTo(s.width * 0.95, s.height * 0.08),
      line,
    );
  }

  @override
  bool shouldRepaint(covariant _EnvelopePainter old) => old.color != color;
}

class _MailboxPainter extends CustomPainter {
  _MailboxPainter({required this.flagUp});
  final bool flagUp;
  @override
  void paint(Canvas canvas, Size s) {
    final post = Rect.fromLTWH(s.width * 0.44, s.height * 0.52, s.width * 0.12, s.height * 0.48);
    canvas.drawRect(post, Paint()..color = const Color(0xFF8A5A3B));
    final box = RRect.fromLTRBAndCorners(
      s.width * 0.08,
      s.height * 0.12,
      s.width * 0.92,
      s.height * 0.6,
      topLeft: Radius.circular(s.width * 0.4),
      topRight: Radius.circular(s.width * 0.4),
      bottomLeft: Radius.circular(s.width * 0.06),
      bottomRight: Radius.circular(s.width * 0.06),
    );
    canvas.drawRRect(box.shift(const Offset(0, 4)), Paint()..color = Colors.black.withValues(alpha: 0.15));
    canvas.drawRRect(box, Paint()..color = const Color(0xFF3B82C4));
    final slot = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(s.width / 2, s.height * 0.3), width: s.width * 0.4, height: s.height * 0.06),
      Radius.circular(s.height * 0.03),
    );
    canvas.drawRRect(slot, Paint()..color = const Color(0xFF1E3A5F));
    // The flag goes up once a letter is posted.
    canvas.save();
    canvas.translate(s.width * 0.9, s.height * 0.42);
    canvas.rotate(flagUp ? -pi / 2 : 0);
    canvas.drawRect(Rect.fromLTWH(0, -s.height * 0.02, s.width * 0.08, s.height * 0.04), Paint()..color = const Color(0xFF555555));
    canvas.drawRect(Rect.fromLTWH(s.width * 0.06, -s.height * 0.08, s.width * 0.12, s.height * 0.1), Paint()..color = LarkColors.coral);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MailboxPainter old) => old.flagUp != flagUp;
}

/// A round, friendly monster holding the letter on a sign. Its mouth opens wide to eat.
class _Monster extends StatelessWidget {
  const _Monster({required this.eating, this.sign});
  final bool eating;
  final Widget? sign;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) => Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: eating ? 1 : 0),
            duration: const Duration(milliseconds: 500),
            builder: (context, t, _) => CustomPaint(painter: _MonsterPainter(open: t)),
          ),
        ),
        if (sign != null)
          Positioned(
            right: 0,
            top: 0,
            width: c.maxWidth * 0.36,
            height: c.maxHeight * 0.36,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFFFF4DC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF8A5A3B), width: 4),
              ),
              padding: const EdgeInsets.all(4),
              child: FittedBox(child: sign),
            ),
          ),
      ],
    ),
  );
}

class _MonsterPainter extends CustomPainter {
  _MonsterPainter({required this.open});
  final double open;
  @override
  void paint(Canvas canvas, Size s) {
    final body = Rect.fromLTWH(s.width * 0.1, s.height * 0.18, s.width * 0.62, s.height * 0.8);
    final fur = Paint()..color = const Color(0xFF7C6CE0);
    // feet, then body
    canvas.drawOval(Rect.fromLTWH(body.left + body.width * 0.12, body.bottom - 22, body.width * 0.3, 26), Paint()..color = const Color(0xFF5B4CC0));
    canvas.drawOval(Rect.fromLTWH(body.right - body.width * 0.42, body.bottom - 22, body.width * 0.3, 26), Paint()..color = const Color(0xFF5B4CC0));
    canvas.drawRRect(RRect.fromRectAndRadius(body, Radius.circular(body.width * 0.45)), fur);
    // horns
    for (final dx in [0.22, 0.78]) {
      final x = body.left + body.width * dx;
      canvas.drawPath(
        Path()
          ..moveTo(x - 10, body.top + 14)
          ..lineTo(x, body.top - 16)
          ..lineTo(x + 10, body.top + 14)
          ..close(),
        Paint()..color = const Color(0xFFFFD36E),
      );
    }
    // arm holding the sign
    canvas.drawLine(
      Offset(body.right - 8, body.top + body.height * 0.45),
      Offset(s.width * 0.86, s.height * 0.34),
      Paint()
        ..color = const Color(0xFF7C6CE0)
        ..strokeWidth = 16
        ..strokeCap = StrokeCap.round,
    );
    // eyes look at the plates below
    for (final dx in [0.34, 0.66]) {
      final c = Offset(body.left + body.width * dx, body.top + body.height * 0.32);
      canvas.drawCircle(c, body.width * 0.12, Paint()..color = Colors.white);
      canvas.drawCircle(c.translate(0, body.width * 0.04), body.width * 0.06, Paint()..color = LarkColors.ink);
      canvas.drawCircle(c.translate(-body.width * 0.02, body.width * 0.02), body.width * 0.02, Paint()..color = Colors.white);
    }
    // mouth: a smile that opens wide to eat
    final mouth = Rect.fromCenter(
      center: Offset(body.center.dx, body.top + body.height * 0.62),
      width: body.width * (0.42 + 0.12 * open),
      height: body.height * (0.1 + 0.22 * open),
    );
    canvas.drawRRect(RRect.fromRectAndRadius(mouth, Radius.circular(mouth.height / 2)), Paint()..color = const Color(0xFF3A1F4F));
    canvas.drawOval(
      Rect.fromCenter(center: Offset(mouth.center.dx, mouth.bottom - mouth.height * 0.22), width: mouth.width * 0.5, height: mouth.height * 0.3),
      Paint()..color = const Color(0xFFF27A9B),
    );
    // two teeth
    final tooth = Paint()..color = Colors.white;
    canvas.drawRect(Rect.fromLTWH(mouth.center.dx - mouth.width * 0.2, mouth.top, mouth.width * 0.12, mouth.height * 0.25), tooth);
    canvas.drawRect(Rect.fromLTWH(mouth.center.dx + mouth.width * 0.08, mouth.top, mouth.width * 0.12, mouth.height * 0.25), tooth);
    // cheeks
    final blush = Paint()..color = const Color(0xFFF7A1C4).withValues(alpha: 0.7);
    canvas.drawOval(Rect.fromCenter(center: Offset(body.left + body.width * 0.16, body.top + body.height * 0.5), width: 26, height: 14), blush);
    canvas.drawOval(Rect.fromCenter(center: Offset(body.right - body.width * 0.16, body.top + body.height * 0.5), width: 26, height: 14), blush);
  }

  @override
  bool shouldRepaint(covariant _MonsterPainter old) => old.open != open;
}

class _Plate extends StatelessWidget {
  const _Plate({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      shape: BoxShape.circle,
      border: Border.all(color: const Color(0xFFBFE3F5), width: 8),
      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.14), blurRadius: 8, offset: const Offset(0, 5))],
    ),
    alignment: Alignment.center,
    padding: const EdgeInsets.all(10),
    child: FittedBox(child: child),
  );
}

class _Photo extends StatelessWidget {
  const _Photo({required this.child, required this.golden});
  final Widget child;
  final bool golden;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) => Container(
      padding: EdgeInsets.fromLTRB(c.maxWidth * 0.07, c.maxWidth * 0.07, c.maxWidth * 0.07, c.maxWidth * 0.22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: golden ? Border.all(color: LarkColors.sunDeep, width: 6) : null,
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 10, offset: const Offset(2, 6))],
      ),
      child: Container(
        color: const Color(0xFFE8F4FB),
        alignment: Alignment.center,
        child: FittedBox(child: Padding(padding: const EdgeInsets.all(6), child: child)),
      ),
    ),
  );
}

class _PondPainter extends CustomPainter {
  const _PondPainter();
  @override
  void paint(Canvas canvas, Size s) {
    final r = RRect.fromRectAndRadius(Offset.zero & s, Radius.circular(min(s.width, s.height) * 0.3));
    canvas.drawRRect(r, Paint()..color = const Color(0xFF4FB3D9));
    canvas.drawRRect(
      r.deflate(10),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    final ripple = Paint()
      ..color = Colors.white.withValues(alpha: 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final rnd = Random(3);
    for (var i = 0; i < 7; i++) {
      final c = Offset(rnd.nextDouble() * s.width, rnd.nextDouble() * s.height);
      canvas.drawArc(Rect.fromCenter(center: c, width: 40, height: 14), pi * 0.1, pi * 0.8, false, ripple);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class _LilyPad extends StatelessWidget {
  const _LilyPad({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: const _LilyPadPainter(),
    child: Center(child: FractionallySizedBox(widthFactor: 0.62, heightFactor: 0.7, child: FittedBox(child: child))),
  );
}

class _LilyPadPainter extends CustomPainter {
  const _LilyPadPainter();
  @override
  void paint(Canvas canvas, Size s) {
    final r = Rect.fromLTWH(0, s.height * 0.08, s.width, s.height * 0.88);
    canvas.drawOval(r.shift(const Offset(0, 5)), Paint()..color = Colors.black.withValues(alpha: 0.12));
    final pad = Path()
      ..addOval(r)
      ..close();
    // the notch of a lily pad
    final notch = Path()
      ..moveTo(r.center.dx, r.center.dy)
      ..lineTo(r.right, r.top + r.height * 0.25)
      ..lineTo(r.right, r.top + r.height * 0.45)
      ..close();
    canvas.drawPath(Path.combine(PathOperation.difference, pad, notch), Paint()..color = const Color(0xFF55B867));
    canvas.drawOval(r.deflate(r.shortestSide * 0.12), Paint()..color = const Color(0xFF6CC97C));
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// The frog: waits on the bank, then hops in an arc onto the chosen pad.
class _Frog extends StatelessWidget {
  const _Frog({required this.rect, required this.hop});
  final Rect rect;
  final int hop;
  @override
  Widget build(BuildContext context) => AnimatedPositioned(
    duration: const Duration(milliseconds: 700),
    curve: Curves.easeInOut,
    left: rect.left,
    top: rect.top,
    width: rect.width,
    height: rect.height,
    child: TweenAnimationBuilder<double>(
      key: ValueKey('hop-$hop'),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 700),
      builder: (context, t, child) => Transform.translate(offset: Offset(0, hop < 0 ? 0 : -sin(pi * t) * rect.height), child: child),
      child: IgnorePointer(child: Picture('🐸', size: rect.width, label: 'frog')),
    ),
  );
}

/// A key on the ring: a round bow holding the letter, a shaft and teeth.
class _Key extends StatelessWidget {
  const _Key({required this.choice, required this.height});
  final Choice choice;
  final double height;
  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _KeyPainter(choice.color),
    child: Align(
      alignment: const Alignment(0, -0.42),
      child: FractionallySizedBox(widthFactor: 0.8, heightFactor: 0.48, child: FittedBox(child: choice.build(height))),
    ),
  );
}

class _KeyPainter extends CustomPainter {
  _KeyPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()..color = color;
    final bowR = s.width * 0.48;
    final bow = Offset(s.width / 2, bowR + 2);
    canvas.drawCircle(bow.translate(0, 4), bowR, Paint()..color = Colors.black.withValues(alpha: 0.12));
    final shaftW = s.width * 0.18;
    final shaft = Rect.fromLTWH(s.width / 2 - shaftW / 2, bow.dy + bowR * 0.8, shaftW, s.height - bow.dy - bowR * 0.8 - 4);
    canvas.drawRRect(RRect.fromRectAndRadius(shaft, Radius.circular(shaftW / 2)), p);
    for (final f in [0.55, 0.8]) {
      canvas.drawRect(Rect.fromLTWH(shaft.right - 2, shaft.top + shaft.height * f, shaftW * 1.1, shaftW * 0.7), p);
    }
    canvas.drawCircle(bow, bowR, p);
    // the hole to hang it on the ring
    canvas.drawCircle(Offset(bow.dx, bow.dy - bowR * 0.78), bowR * 0.1, Paint()..color = Colors.white.withValues(alpha: 0.7));
  }

  @override
  bool shouldRepaint(covariant _KeyPainter old) => old.color != color;
}

/// A tag on a string that carries the word or sentence to read.
class _Tag extends StatelessWidget {
  const _Tag({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(width: 3, height: 18, color: const Color(0xFF8A5A3B)),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF4DC),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE2B866), width: 3),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 8, offset: const Offset(0, 4))],
        ),
        child: child,
      ),
    ],
  );
}

/// A wrapped present with the picture on its front. The lid pops off when opened.
class _Gift extends StatelessWidget {
  const _Gift({required this.index, required this.open, required this.child});
  final int index;
  final bool open;
  final Widget child;
  static const _colors = [Color(0xFFEF6F8E), Color(0xFF5DADE2), Color(0xFF9B7FE3), Color(0xFF4CBF8A), Color(0xFFF5A742)];
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final color = _colors[index % _colors.length];
      final lidH = c.maxHeight * 0.2;
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: c.maxWidth * 0.04,
            right: c.maxWidth * 0.04,
            top: lidH * 0.8,
            bottom: 0,
            child: Container(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.14), blurRadius: 8, offset: const Offset(0, 5))],
              ),
              child: Stack(
                children: [
                  Center(child: Container(width: c.maxWidth * 0.12, color: Colors.white.withValues(alpha: 0.75))),
                  Center(
                    child: AnimatedScale(
                      scale: open ? 1.25 : 1,
                      duration: const Duration(milliseconds: 400),
                      curve: Curves.easeOutBack,
                      child: Container(
                        width: c.maxWidth * 0.66,
                        height: c.maxWidth * 0.66,
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                        padding: const EdgeInsets.all(6),
                        child: FittedBox(child: child),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOutBack,
            left: 0,
            right: 0,
            top: open ? -lidH * 2.4 : 0,
            height: lidH,
            child: AnimatedRotation(
              turns: open ? -0.06 : 0,
              duration: const Duration(milliseconds: 450),
              child: Container(
                decoration: BoxDecoration(
                  color: Color.lerp(color, Colors.black, 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(child: Container(width: c.maxWidth * 0.12, color: Colors.white.withValues(alpha: 0.85))),
              ),
            ),
          ),
        ],
      );
    },
  );
}

class _FencePainter extends CustomPainter {
  const _FencePainter();
  @override
  void paint(Canvas canvas, Size s) {
    final ground = RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(26));
    canvas.drawRRect(ground, Paint()..color = const Color(0xFF8FD46F).withValues(alpha: 0.55));
    final wood = Paint()
      ..color = const Color(0xFFB07A4A)
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;
    final post = Paint()..color = const Color(0xFF8A5A3B);
    // two rails on each side, posts along them
    for (final inset in [6.0, 22.0]) {
      final r = Rect.fromLTRB(inset, inset, s.width - inset, s.height - inset);
      canvas.drawLine(r.topLeft, r.topRight, wood);
      canvas.drawLine(r.bottomLeft, r.bottomRight, wood);
      canvas.drawLine(r.topLeft, r.bottomLeft, wood);
      canvas.drawLine(r.topRight, r.bottomRight, wood);
    }
    const step = 70.0;
    for (var x = 4.0; x <= s.width; x += step) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 10, 30), post);
      canvas.drawRect(Rect.fromLTWH(x, s.height - 30, 10, 30), post);
    }
    for (var y = 4.0; y <= s.height; y += step) {
      canvas.drawRect(Rect.fromLTWH(0, y, 30, 10), post);
      canvas.drawRect(Rect.fromLTWH(s.width - 30, y, 30, 10), post);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// A round patch of straw for a picture to stand on inside the pen.
class _Patch extends StatelessWidget {
  const _Patch({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: const Color(0xFFFFF1C9),
      shape: BoxShape.circle,
      border: Border.all(color: const Color(0xFFE8C86A), width: 6),
      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 6, offset: const Offset(0, 4))],
    ),
    alignment: Alignment.center,
    padding: const EdgeInsets.all(12),
    child: FittedBox(child: child),
  );
}
