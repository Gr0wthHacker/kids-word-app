import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app_services.dart';
import '../../audio/audio_service.dart';
import '../../content/models.dart';
import '../../data/profile.dart';
import '../../learning/mastery.dart';
import '../../tracing/letter_strokes.dart';
import '../../tracing/letter_tracer.dart';
import '../theme.dart';
import '../widgets/bun.dart';
import '../widgets/common.dart';
import '../widgets/effects.dart';
import '../widgets/scene.dart';

/// The Tracing corner: all 26 letters, free to pick in any order. Each letter is traced big,
/// then small, then inside a short word with its picture.
class TracingScreen extends StatefulWidget {
  const TracingScreen({super.key, required this.profile});
  final ChildProfile profile;
  @override
  State<TracingScreen> createState() => _TracingScreenState();
}

class _TracingScreenState extends State<TracingScreen> {
  late final AppServices s = AppScope.read(context);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => s.audio.voice('p_trace_pick'));
  }

  Future<void> _open(Letter l) async {
    s.audio.sfx(Sfx.tap);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => TracePracticeScreen(profile: widget.profile, letter: l)),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final letters = s.content.alphabet;
    final p = widget.profile;
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: SceneBackground(theme: 'meadow')),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, c) {
                final cols = c.maxWidth > c.maxHeight ? 9 : (c.maxWidth > 600 ? 6 : 4);
                final tile = min((c.maxWidth - 24 - 12.0 * cols) / cols, 120.0);
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                      child: Row(
                        children: [
                          IconButton.filled(
                            key: const Key('tracing-back'),
                            tooltip: 'Back',
                            style: IconButton.styleFrom(backgroundColor: LarkColors.inkSoft, minimumSize: const Size(52, 52)),
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.arrow_back_rounded, size: 30),
                          ),
                          const SizedBox(width: 8),
                          Bun(size: 56, color: p.bunColor, hat: _hat(p), mood: BunMood.wave),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Tracing',
                              style: TextStyle(fontFamily: LarkText.display, fontSize: 32, fontWeight: FontWeight.w800),
                            ),
                          ),
                          Icon(Icons.star_rounded, color: LarkColors.sunDeep, size: 30),
                          Text(
                            '${p.tracedLetters.length} of 26',
                            key: const Key('traced-count'),
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(12),
                        child: Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          alignment: WrapAlignment.center,
                          children: [
                            for (final l in letters)
                              Semantics(
                                button: true,
                                label: 'Trace ${l.upper}${p.tracedLetters.contains(l.letter) ? ', done' : ''}',
                                child: GestureDetector(
                                  key: Key('trace-${l.letter}'),
                                  onTap: () => _open(l),
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      Container(
                                        width: tile,
                                        height: tile,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: LarkColors.tiles[l.alphabetIndex % LarkColors.tiles.length],
                                          borderRadius: BorderRadius.circular(tile * 0.24),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withValues(alpha: 0.12),
                                              blurRadius: 6,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: Text(
                                          '${l.upper}${l.letter}',
                                          style: TextStyle(
                                            fontFamily: LarkText.body,
                                            fontWeight: FontWeight.w700,
                                            fontSize: tile * 0.42,
                                            color: Colors.white,
                                            height: 1,
                                          ),
                                        ),
                                      ),
                                      if (p.tracedLetters.contains(l.letter))
                                        Positioned(
                                          right: -6,
                                          top: -6,
                                          child: Container(
                                            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                                            padding: const EdgeInsets.all(2),
                                            child: const Icon(Icons.star_rounded, color: LarkColors.sunDeep, size: 26),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

BunHat _hat(ChildProfile p) => BunHat.values.firstWhere((h) => h.name == p.hat, orElse: () => BunHat.none);

/// One letter: trace the big letter, the small letter, then a word that uses it.
class TracePracticeScreen extends StatefulWidget {
  const TracePracticeScreen({super.key, required this.profile, required this.letter});
  final ChildProfile profile;
  final Letter letter;
  @override
  State<TracePracticeScreen> createState() => TracePracticeScreenState();
}

class TracePracticeScreenState extends State<TracePracticeScreen> {
  late final AppServices s = AppScope.read(context);
  late Letter letter = widget.letter;
  late Word? word = s.content.traceWordFor(letter);

  /// 0: big letter, 1: small letter, 2: the word, 3: finished.
  int stage = 0;

  /// In the word, the letter being traced now.
  int wordIndex = 0;
  Celebration? effect;
  int effectSeed = 0;
  BunMood mood = BunMood.wave;
  // A fresh key for each letter on the board, so the same letter twice in a row
  // (the small s, then the s in "sun") starts clean instead of reusing a finished tracer.
  final Map<String, GlobalKey<LetterTracerState>> _keys = {};
  GlobalKey<LetterTracerState> get tracerKey =>
      _keys.putIfAbsent('${letter.letter}-$stage-$wordIndex', GlobalKey<LetterTracerState>.new);

  late final DateTime started;

  @override
  void initState() {
    super.initState();
    started = s.clock();
    WidgetsBinding.instance.addPostFrameCallback((_) => _intro());
  }

  void _intro() {
    if (!mounted) return;
    final clips = switch (stage) {
      0 => ['p_trace', letter.nameAudio, letter.soundAudio],
      1 => ['p_trace_lower', letter.nameAudio],
      2 => ['p_trace_word', word!.audioId],
      _ => <String>[],
    };
    s.audio.voices(clips);
  }

  @override
  void dispose() {
    // Tracing time counts toward the daily limit, like lessons do.
    final secs = s.clock().difference(started).inSeconds;
    if (secs >= 20) {
      widget.profile.addMinutes(epochDay(s.clock()), max(1, (secs + 30) ~/ 60));
      s.store.save();
    }
    s.audio.stopVoice();
    super.dispose();
  }

  void _cheer() {
    setState(() {
      effect = Celebration.values[effectSeed % Celebration.values.length];
      effectSeed++;
      mood = BunMood.cheer;
    });
  }

  Future<void> _letterDone(int slips) async {
    s.audio.sfx(Sfx.star);
    if (stage < 2) {
      _cheer();
      await Future<void>.delayed(const Duration(milliseconds: 900));
      if (!mounted) return;
      setState(() {
        stage = word == null && stage == 1 ? 3 : stage + 1;
        mood = BunMood.idle;
      });
      if (stage == 3) return _finish();
      _intro();
      return;
    }
    // In the word: say the letter, then move to the next one.
    final w = word!;
    s.audio.voice('ln_${w.word[wordIndex]}');
    if (wordIndex + 1 < w.word.length) {
      setState(() => wordIndex++);
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    _finish();
  }

  Future<void> _finish() async {
    _cheer();
    setState(() => stage = 3);
    widget.profile.tracedLetters.add(letter.letter);
    s.store.save();
    s.audio.sfx(Sfx.fanfare);
    await s.audio.voices([?word?.audioId, 'p_trace_done']);
  }

  void _goTo(Letter l) {
    s.audio.stopVoice();
    setState(() {
      letter = l;
      word = s.content.traceWordFor(l);
      stage = 0;
      wordIndex = 0;
      mood = BunMood.wave;
      _keys.clear();
    });
    _intro();
  }

  /// Test hook: traces whatever is on screen now.
  @visibleForTesting
  void debugTraceCurrent() => tracerKey.currentState?.debugTraceAll();

  @override
  Widget build(BuildContext context) {
    final alphabet = s.content.alphabet;
    final next = alphabet[(letter.alphabetIndex + 1) % alphabet.length];
    final tolerance = widget.profile.younger ? 18.0 : 15.0;
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: SceneBackground(theme: 'meadow')),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, c) {
                final wide = c.maxWidth > c.maxHeight;
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                      child: Row(
                        children: [
                          IconButton.filled(
                            key: const Key('practice-back'),
                            tooltip: 'All letters',
                            style: IconButton.styleFrom(backgroundColor: LarkColors.inkSoft, minimumSize: const Size(52, 52)),
                            onPressed: () {
                              s.audio.stopVoice();
                              Navigator.of(context).pop();
                            },
                            icon: const Icon(Icons.grid_view_rounded, size: 28),
                          ),
                          const SizedBox(width: 10),
                          SpeakerButton(onTap: _intro),
                          const Spacer(),
                          // Three steps: big letter, small letter, word.
                          for (var i = 0; i < 3; i++)
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 3),
                              child: Icon(
                                i < stage ? Icons.star_rounded : Icons.star_outline_rounded,
                                color: LarkColors.sunDeep,
                                size: 32,
                              ),
                            ),
                          const SizedBox(width: 8),
                        ],
                      ),
                    ),
                    Expanded(child: LayoutBuilder(builder: (context, bc) => _board(bc, wide, tolerance))),
                    if (stage == 3)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _RoundButton(
                              key: const Key('trace-again'),
                              icon: Icons.replay_rounded,
                              label: 'Trace ${letter.upper} again',
                              color: LarkColors.sky,
                              onTap: () => _goTo(letter),
                            ),
                            const SizedBox(width: 24),
                            _RoundButton(
                              key: const Key('trace-next'),
                              icon: Icons.arrow_forward_rounded,
                              label: 'Next letter, ${next.upper}',
                              color: LarkColors.berry,
                              onTap: () => _goTo(next),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          Positioned(
            right: 8,
            bottom: 8,
            child: Bun(size: 84, mood: mood, color: widget.profile.bunColor, hat: _hat(widget.profile)),
          ),
          if (effect != null)
            Positioned.fill(
              child: IgnorePointer(
                child: CelebrationLayer(
                  key: ValueKey(effectSeed),
                  effect: effect!,
                  seed: effectSeed,
                  reduceMotion: s.store.settings.reduceMotion,
                  onDone: () {
                    if (mounted) setState(() => effect = null);
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _board(BoxConstraints c, bool wide, double tolerance) {
    if (stage < 2) {
      final glyph = stage == 0 ? letter.upper : letter.letter;
      return Padding(
        // Bun sits in the corner: leave room under the letter on a tall screen only.
        padding: EdgeInsets.fromLTRB(wide ? 100 : 16, 8, wide ? 100 : 16, wide ? 8 : 90),
        child: LetterTracer(
          key: tracerKey,
          glyph: glyph,
          audio: s.audio,
          tolerance: tolerance,
          onDone: _letterDone,
        ),
      );
    }
    final w = word!;
    final n = w.word.length;
    // Letters sit side by side like handwriting; only the current one takes a finger.
    final pic = wide ? 90.0 : 120.0;
    final cell = min((c.maxWidth - (wide ? 200 : 12)) / n, (c.maxHeight - pic - (wide ? 60 : stage == 3 ? 24 : 110)) * Strokes.width / Strokes.height);
    return Column(
      children: [
        const Spacer(),
        Picture(w.emoji!, size: pic, label: w.word),
        const SizedBox(height: 8),
        Center(
            child: SizedBox(
              height: cell * Strokes.height / Strokes.width,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < n; i++)
                    SizedBox(
                      width: cell,
                      child: stage == 3 || i < wordIndex
                          ? _Done(glyph: w.word[i])
                          : LetterTracer(
                              key: i == wordIndex ? tracerKey : ValueKey('wait-$i'),
                              glyph: w.word[i],
                              audio: s.audio,
                              tolerance: tolerance + 2,
                              active: i == wordIndex,
                              onDone: _letterDone,
                            ),
                    ),
                ],
              ),
            ),
          ),
        const Spacer(),
        SizedBox(height: stage == 3 || wide ? 8 : 90),
      ],
    );
  }
}

/// A traced letter in the word, shown as finished ink.
class _Done extends StatelessWidget {
  const _Done({required this.glyph});
  final String glyph;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      // Same box as the tracer beside it, so finished letters sit on the same line.
      final k = min(c.maxHeight / Strokes.height, c.maxWidth / Strokes.width);
      return Center(
        child: CustomPaint(size: Size(Strokes.width * k, Strokes.height * k), painter: _InkPainter(Strokes.of(glyph))),
      );
    },
  );
}

/// A finished letter drawn along its own strokes, in berry ink.
class _InkPainter extends CustomPainter {
  _InkPainter(this.strokes);
  final List<List<Offset>> strokes;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.height / Strokes.height);
    final ink = Paint()
      ..color = LarkColors.berry
      ..style = PaintingStyle.stroke
      ..strokeWidth = 13
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final st in strokes) {
      if (st.length == 1) {
        canvas.drawCircle(st.first, 7.5, Paint()..color = LarkColors.berry);
        continue;
      }
      final path = Path()..moveTo(st.first.dx, st.first.dy);
      for (final q in st.skip(1)) {
        path.lineTo(q.dx, q.dy);
      }
      canvas.drawPath(path, ink);
    }
  }

  @override
  bool shouldRepaint(covariant _InkPainter old) => old.strokes != strokes;
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({super.key, required this.icon, required this.label, required this.color, required this.onTap});
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: Material(
      color: color,
      shape: const CircleBorder(),
      elevation: 3,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(width: 84, height: 84, child: Icon(icon, color: Colors.white, size: 44)),
      ),
    ),
  );
}
