import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';

import '../audio/audio_service.dart';
import '../content/models.dart';
import '../ui/theme.dart';
import '../ui/widgets/common.dart';
import 'game_base.dart';

// ---------------------------------------------------------------- Balloon Pop
class BalloonPopGame extends GameWidget {
  const BalloonPopGame({super.key, required super.spec, required super.onDone, super.onFeedback});
  @override
  State<BalloonPopGame> createState() => _BalloonPopState();
}

class _Balloon {
  _Balloon(this.letter, this.x, this.y, this.speed, this.color, this.phase);
  final Letter letter;
  double x; // 0..1
  double y; // 0..1.2 (fraction of height, from top)
  final double speed;
  final Color color;
  final double phase;
  bool popped = false;
  double popT = 0;
}

class _BalloonPopState extends GameState<BalloonPopGame> with SingleTickerProviderStateMixin {
  late final Letter target = widget.spec.letters.first;
  final List<_Balloon> balloons = [];
  late final Ticker ticker;
  Duration last = Duration.zero;
  double time = 0;
  int needed = 0;
  int popped = 0;
  int wobbleKey = 0;

  @override
  int get stepCount => 1;

  @override
  void initState() {
    super.initState();
    final count = widget.spec.younger ? 6 : 9;
    needed = widget.spec.younger ? 3 : 4;
    final others = services.content.letterDistractors(
      target,
      4,
      rng,
      pool: widget.spec.letterPool,
      allowLookAlikes: !widget.spec.younger,
    );
    for (var i = 0; i < count; i++) {
      final l = i < needed ? target : others[i % others.length];
      balloons.add(
        _Balloon(
          l,
          0.08 + (i / count) * 0.84 + (rng.nextDouble() - 0.5) * 0.05,
          0.2 + rng.nextDouble() * 0.9,
          0.05 + rng.nextDouble() * 0.05,
          LarkColors.tiles[i % LarkColors.tiles.length],
          rng.nextDouble() * 6,
        ),
      );
    }
    balloons.shuffle(rng);
    ticker = createTicker(_tick)..start();
  }

  @override
  void dispose() {
    ticker.dispose();
    super.dispose();
  }

  void _tick(Duration now) {
    final dt = ((now - last).inMicroseconds / 1e6).clamp(0.0, 0.05);
    last = now;
    time += dt;
    for (final b in balloons) {
      if (b.popped) {
        b.popT += dt;
        continue;
      }
      b.y -= b.speed * dt;
      if (b.y < -0.2) b.y = 1.1;
    }
    setState(() {});
  }

  @override
  void onStepStart() => say(['p_balloon_pop', target.soundAudio, target.nameAudio]);

  @override
  void debugAct(bool correct) {
    final pick = balloons.where((b) => !b.popped && (b.letter == target) == correct);
    if (pick.isEmpty) return miss() ? null : null;
    _tap(pick.first);
  }

  void _tap(_Balloon b) {
    if (b.popped || finished) return;
    if (b.letter == target) {
      audio.sfx(Sfx.pop);
      setState(() {
        b.popped = true;
        popped++;
      });
      if (popped >= needed) {
        hit([target.id], sayAfter: [target.nameAudio, target.soundAudio]);
      } else {
        audio.voice(target.soundAudio);
      }
    } else {
      audio.voice(b.letter.nameAudio);
      setState(() => wobbleKey++);
      miss();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final size = (min(c.maxWidth, c.maxHeight) * 0.2).clamp(70.0, 130.0);
        return Stack(
          children: [
            Positioned(
              top: 8,
              left: 0,
              right: 0,
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SpeakerButton(onTap: onStepStart),
                    const SizedBox(width: 16),
                    for (var i = 0; i < needed; i++)
                      Icon(i < popped ? Icons.circle : Icons.circle_outlined, color: LarkColors.berry, size: 22),
                  ],
                ),
              ),
            ),
            for (final b in balloons)
              if (!b.popped || b.popT < 0.35)
                Positioned(
                  left: (b.x * c.maxWidth - size / 2 + sin(time * 1.3 + b.phase) * 12).clamp(0.0, max(0.0, c.maxWidth - size)),
                  top: b.y * c.maxHeight,
                  child: GestureDetector(
                    onTap: () => _tap(b),
                    child: Semantics(
                      button: true,
                      label: 'Balloon ${b.letter.upper}',
                      child: Opacity(
                        opacity: b.popped ? (1 - b.popT / 0.35).clamp(0, 1) : 1,
                        child: Transform.scale(
                          scale: b.popped ? 1 + b.popT * 2 : 1,
                          child: _BalloonView(
                            text: caseOf(b.letter.letter, widget.spec.upperFirst),
                            color: b.color,
                            size: size,
                            glow: showHint && b.letter == target,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
          ],
        );
      },
    );
  }
}

class _BalloonView extends StatelessWidget {
  const _BalloonView({required this.text, required this.color, required this.size, required this.glow});
  final String text;
  final Color color;
  final double size;
  final bool glow;
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * 1.5,
      child: Column(
        children: [
          Container(
            width: size,
            height: size * 1.15,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.all(Radius.elliptical(size / 2, size * 0.6)),
              gradient: RadialGradient(
                center: const Alignment(-0.4, -0.5),
                colors: [Color.lerp(color, Colors.white, 0.45)!, color],
              ),
              boxShadow: [if (glow) BoxShadow(color: LarkColors.hint, blurRadius: 24, spreadRadius: 6)],
            ),
            alignment: Alignment.center,
            child: Text(
              text,
              style: TextStyle(fontFamily: LarkText.body, fontSize: size * 0.5, fontWeight: FontWeight.w700, color: Colors.white),
            ),
          ),
          Container(width: 2, height: size * 0.3, color: LarkColors.inkSoft.withValues(alpha: 0.5)),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- Big and Small
class BigAndSmallGame extends GameWidget {
  const BigAndSmallGame({super.key, required super.spec, required super.onDone, super.onFeedback});
  @override
  State<BigAndSmallGame> createState() => _BigAndSmallState();
}

class _BigAndSmallState extends GameState<BigAndSmallGame> {
  late final List<Letter> letters = widget.spec.letters;
  late final List<Letter> bottom = [...letters]..shuffle(rng);
  final Set<String> matched = {};
  int wobbleKey = 0;
  String? selected;

  @override
  int get stepCount => 1;

  @override
  void onStepStart() => say(['p_big_small']);

  @override
  void debugAct(bool correct) {
    final open = letters.where((l) => !matched.contains(l.letter)).toList();
    if (correct) return _match(open.first, open.first);
    if (open.length < 2) return miss() ? null : null;
    _match(open[0], open[1]);
  }

  void _match(Letter small, Letter big) {
    if (matched.contains(small.letter) || finished) return;
    if (small == big) {
      audio.sfx(Sfx.snap);
      audio.voice(small.nameAudio);
      setState(() {
        matched.add(small.letter);
        selected = null;
      });
      if (matched.length == letters.length) {
        hit([for (final l in letters) l.id]);
      }
    } else {
      setState(() {
        wobbleKey++;
        selected = null;
      });
      miss();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final n = letters.length;
        final size = min((c.maxWidth - 24.0 * (n + 1)) / n, c.maxHeight * 0.26).clamp(56.0, 140.0);
        Widget tile(Letter l, {required bool upper, bool ghost = false}) => LetterTile(
          upper ? l.upper : l.letter,
          size: size,
          dim: ghost,
          color: LarkColors.tiles[l.alphabetIndex % LarkColors.tiles.length],
        );
        return Column(
          children: [
            const SizedBox(height: 8),
            SpeakerButton(onTap: onStepStart),
            const Spacer(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final l in letters)
                  DragTarget<Letter>(
                    onWillAcceptWithDetails: (_) => !matched.contains(l.letter),
                    onAcceptWithDetails: (d) => _match(d.data, l),
                    builder: (context, cand, rej) => GestureDetector(
                      onTap: () {
                        if (selected != null) _match(letters.firstWhere((x) => x.letter == selected), l);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: cand.isNotEmpty ? LarkColors.sun.withValues(alpha: 0.4) : Colors.transparent,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Column(
                          children: [
                            tile(l, upper: true),
                            const SizedBox(height: 6),
                            matched.contains(l.letter)
                                ? tile(l, upper: false)
                                : Container(
                                    width: size,
                                    height: size,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(size * 0.24),
                                      border: Border.all(color: LarkColors.inkSoft.withValues(alpha: 0.4), width: 3),
                                    ),
                                  ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const Spacer(),
            Wobble(
              trigger: wobbleKey,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  for (final l in bottom)
                    matched.contains(l.letter)
                        ? SizedBox(width: size, height: size)
                        : Draggable<Letter>(
                            data: l,
                            feedback: Material(color: Colors.transparent, child: tile(l, upper: false)),
                            childWhenDragging: tile(l, upper: false, ghost: true),
                            child: GestureDetector(
                              onTap: () {
                                audio.sfx(Sfx.tap);
                                setState(() => selected = l.letter);
                              },
                              child: Pulse(
                                active: showHint && !matched.contains(l.letter) || selected == l.letter,
                                child: Semantics(button: true, label: 'Little ${l.letter}', child: tile(l, upper: false)),
                              ),
                            ),
                          ),
                ],
              ),
            ),
            const Spacer(),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------- ABC Path
class AbcPathGame extends GameWidget {
  const AbcPathGame({super.key, required super.spec, required super.onDone, super.onFeedback});
  @override
  State<AbcPathGame> createState() => _AbcPathState();
}

class _AbcPathState extends GameState<AbcPathGame> {
  late final List<Letter> seq = widget.spec.letters;
  late final List<Offset> spots;
  int next = 0;
  int wobbleKey = 0;
  late final Word reward = (services.content.pictureWords.where((w) => w.category == 'animals').toList()..shuffle(rng)).first;

  @override
  int get stepCount => 1;

  @override
  void initState() {
    super.initState();
    // Place letters on a loose zig-zag so the path is easy to follow but not a straight line.
    final n = seq.length;
    final idx = List.generate(n, (i) => i)..shuffle(rng);
    spots = List.generate(n, (i) {
      final col = idx[i] % 4, row = idx[i] ~/ 4;
      return Offset(0.14 + col * 0.24 + (rng.nextDouble() - 0.5) * 0.06, 0.22 + row * 0.36 + (rng.nextDouble() - 0.5) * 0.08);
    });
  }

  @override
  void onStepStart() => say(['p_abc_path', seq.first.nameAudio]);

  @override
  void debugAct(bool correct) {
    if (correct) return _tap(next);
    if (next + 1 < seq.length) return _tap(next + 1);
    miss();
  }

  void _tap(int i) {
    if (finished || i < next) return;
    if (i == next) {
      audio.voice(seq[i].nameAudio);
      audio.sfx(Sfx.ding);
      setState(() => next++);
      if (next == seq.length) {
        hit([for (final l in seq) l.id], sayAfter: [reward.audioId]);
      }
    } else {
      setState(() => wobbleKey++);
      miss();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final size = (min(c.maxWidth, c.maxHeight) * 0.17).clamp(56.0, 110.0);
        Offset at(int i) => Offset(spots[i].dx * c.maxWidth, spots[i].dy * c.maxHeight);
        return Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _PathPainter([for (var i = 0; i < next; i++) at(i)]))),
            Positioned(
              top: 8,
              left: 0,
              right: 0,
              child: Center(child: SpeakerButton(onTap: onStepStart)),
            ),
            if (next == seq.length)
              Center(
                child: Picture(reward.emoji!, size: min(c.maxWidth, c.maxHeight) * 0.5, label: reward.word),
              ),
            for (var i = 0; i < seq.length; i++)
              Positioned(
                left: at(i).dx - size / 2,
                top: at(i).dy - size / 2,
                child: Wobble(
                  trigger: i == next ? wobbleKey : 0,
                  child: GestureDetector(
                    onTap: () => _tap(i),
                    child: Pulse(
                      active: showHint && i == next,
                      child: Semantics(
                        button: true,
                        label: 'Letter ${seq[i].upper}',
                        child: Opacity(
                          opacity: next == seq.length ? 0.35 : 1,
                          child: LetterTile(
                            caseOf(seq[i].letter, widget.spec.upperFirst),
                            size: size,
                            color: i < next ? LarkColors.good : LarkColors.tiles[i % LarkColors.tiles.length],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _PathPainter extends CustomPainter {
  _PathPainter(this.pts);
  final List<Offset> pts;
  @override
  void paint(Canvas canvas, Size size) {
    if (pts.length < 2) return;
    final p = Paint()
      ..color = LarkColors.good
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(Path()..addPolygon(pts, false), p);
  }

  @override
  bool shouldRepaint(covariant _PathPainter old) => old.pts.length != pts.length;
}
