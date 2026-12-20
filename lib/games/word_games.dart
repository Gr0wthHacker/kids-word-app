import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';

import '../audio/audio_service.dart';
import '../content/models.dart';
import '../learning/mastery.dart';
import '../ui/theme.dart';
import '../ui/widgets/common.dart';
import 'game_base.dart';
import 'phonics_audio.dart';

// ---------------------------------------------------------------- Memory Flip
class MemoryFlipGame extends GameWidget {
  const MemoryFlipGame({super.key, required super.spec, required super.onDone, super.onFeedback});
  @override
  State<MemoryFlipGame> createState() => _MemoryFlipState();
}

class _Card {
  _Card(this.word, this.isPicture);
  final Word word;
  final bool isPicture;
  bool up = false;
  bool done = false;
}

class _MemoryFlipState extends GameState<MemoryFlipGame> {
  late final List<Word> words = widget.spec.words;
  late final bool pictures = words.every((w) => w.hasPicture);
  late final List<_Card> cards = [
    for (final w in words) ...[_Card(w, pictures), _Card(w, false)],
  ]..shuffle(rng);
  _Card? first;
  bool locked = false;
  int mismatches = 0;

  @override
  int get stepCount => 1;

  @override
  void onStepStart() => say(['p_memory_flip']);

  @override
  void debugAct(bool correct) {
    final open = cards.where((c) => !c.done && !c.up).toList();
    if (open.isEmpty || locked) return;
    final a = open.first;
    final b = correct
        ? open.firstWhere((c) => c != a && c.word == a.word)
        : open.firstWhere((c) => c.word != a.word, orElse: () => open.last);
    _flip(a).then((_) => _flip(b));
  }

  Future<void> _flip(_Card c) async {
    if (locked || c.up || c.done || finished) return;
    audio.sfx(Sfx.flip);
    setState(() => c.up = true);
    audio.voice(c.word.audioId);
    if (first == null) {
      setState(() => first = c);
      return;
    }
    final a = first!;
    first = null;
    if (a.word == c.word) {
      audio.sfx(Sfx.snap);
      progressed();
      setState(() {
        a.done = true;
        c.done = true;
      });
      widget.onFeedback?.call(GameFeedback.correct);
      if (cards.every((x) => x.done)) {
        for (final w in words) {
          results.add(ItemResult(w.id, mismatches <= words.length ? Outcome.firstTry : Outcome.retry));
        }
        busy = false;
        misses = 0;
        await audio.voices(['p_${GameState.praise[rng.nextInt(GameState.praise.length)]}']);
        if (mounted) await nextStep();
      }
    } else {
      locked = true;
      mismatches++;
      await Future<void>.delayed(const Duration(milliseconds: 900));
      if (!mounted) return;
      setState(() {
        a.up = false;
        c.up = false;
        locked = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final n = cards.length;
        // Landscape: two even rows. Portrait: two or three columns.
        final colsFinal = c.maxWidth > c.maxHeight ? (n / 2).ceil() : (n <= 6 ? 2 : (c.maxWidth > 600 ? 4 : 2));
        final rows = (n / colsFinal).ceil();
        // Demo: the hand shows one card, then the card that matches it.
        final f = first;
        final hintCard = !demoing
            ? null
            : f == null
            ? cards.where((x) => !x.done && !x.up).firstOrNull
            : cards.where((x) => x != f && !x.done && x.word == f.word).firstOrNull;
        final size = min(
          (c.maxWidth - 16.0 * (colsFinal + 1)) / colsFinal,
          (c.maxHeight - 90 - 16.0 * (rows + 1)) / rows,
        ).clamp(60.0, 200.0);
        return Column(
          children: [
            const SizedBox(height: 8),
            SpeakerButton(onTap: onStepStart),
            Expanded(
              child: Center(
                child: SizedBox(
                  width: colsFinal * (size + 16),
                  child: Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    alignment: WrapAlignment.center,
                    children: [
                      for (final card in cards)
                        GestureDetector(
                          onTap: () => _flip(card),
                          child: Semantics(
                            button: true,
                            label: card.up ? card.word.word : 'Hidden card',
                            child: Pointed(
                              active: card == hintCard && !locked,
                              size: size,
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 250),
                                transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
                                child: Container(
                                  key: ValueKey(card.up),
                                  width: size,
                                  height: size,
                                  decoration: BoxDecoration(
                                    color: card.up ? Colors.white : LarkColors.plum,
                                    borderRadius: BorderRadius.circular(22),
                                    border: card.done ? Border.all(color: LarkColors.good, width: 5) : null,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.12),
                                        blurRadius: 8,
                                        offset: const Offset(0, 5),
                                      ),
                                    ],
                                  ),
                                  alignment: Alignment.center,
                                  child: !card.up
                                      ? Icon(
                                          Icons.star_rounded,
                                          color: Colors.white.withValues(alpha: 0.8),
                                          size: size * 0.4,
                                        )
                                      : card.isPicture
                                      ? Picture(card.word.emoji!, size: size * 0.7)
                                      : FittedBox(
                                          child: Padding(
                                            padding: const EdgeInsets.all(8),
                                            child: WordText(card.word.display, size: size * 0.3),
                                          ),
                                        ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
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

// ---------------------------------------------------------------- Sound Train
class SoundTrainGame extends GameWidget {
  const SoundTrainGame({super.key, required super.spec, required super.onDone, super.onFeedback});
  @override
  State<SoundTrainGame> createState() => _SoundTrainState();
}

class _SoundTrainState extends GameState<SoundTrainGame> with SingleTickerProviderStateMixin {
  Word get target => widget.spec.words[step];
  late List<String?> clips;
  final Set<int> tapped = {};
  bool picking = false;
  List<Word> options = [];
  final Set<String> wrong = {};
  String? right;
  late final AnimationController roll = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  int get stepCount => widget.spec.words.length;

  @override
  void dispose() {
    roll.dispose();
    super.dispose();
  }

  @override
  void setupStep() {
    clips = graphemeClips(target);
    tapped.clear();
    picking = false;
    wrong.clear();
    right = null;
  }

  @override
  void onStepStart() {
    roll.forward(from: 0);
    audio.sfx(Sfx.choo);
    if (sayInstruction) say(['p_sound_train']);
  }

  @override
  void debugAct(bool correct) {
    if (!picking) {
      if (!correct) return miss() ? null : null;
      for (var i = 0; i < clips.length; i++) {
        if (!tapped.contains(i)) _tapCar(i);
      }
      return;
    }
    if (correct) return _pick(target);
    final w = options.where((o) => o != target && !wrong.contains(o.word));
    w.isEmpty ? miss() : _pick(w.first);
  }

  /// The first car not yet tapped (cars are read left to right).
  int get _nextCar =>
      [for (var i = 0; i < clips.length; i++) i].firstWhere((i) => !tapped.contains(i), orElse: () => -1);

  void _tapCar(int i) {
    if (picking || busy) return;
    final clip = clips[i];
    if (clip == null) {
      audio.sfx(Sfx.ding);
    } else {
      audio.voice(clip);
    }
    progressed();
    setState(() => tapped.add(i));
    if (tapped.length == clips.length) {
      Future<void>.delayed(const Duration(milliseconds: 650), _blend);
    }
  }

  Future<void> _blend() async {
    if (!mounted || picking) return;
    final soundClips = [for (final c in clips) ?c];
    await audio.voices(soundClips, gap: const Duration(milliseconds: 60));
    if (!mounted) return;
    await audio.voices([target.audioId, 'p_sound_train_pick']);
    if (!mounted) return;
    setState(() {
      picking = true;
      options = [target, ...services.content.pictureDistractors(target, widget.spec.choices - 1, rng, maxStage: 12)]
        ..shuffle(rng);
    });
  }

  void _pick(Word w) {
    if (right != null) return;
    if (w == target) {
      setState(() => right = w.word);
      hit([target.id], sayAfter: [target.audioId]);
    } else {
      setState(() => wrong.add(w.word));
      miss(said: w.audioId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final g = target.graphemes;
        final car = min((c.maxWidth - 24 - 8.0 * g.length) / (g.length + 1.2), c.maxHeight * 0.2).clamp(50.0, 130.0);
        final pick = min((c.maxWidth - 24.0 * 5) / options.length.clamp(1, 4), c.maxHeight * 0.3).clamp(70.0, 180.0);
        return Column(
          children: [
            const SizedBox(height: 8),
            SpeakerButton(onTap: () => picking ? audio.voice(target.audioId) : say(['p_sound_train'])),
            const Spacer(),
            AnimatedBuilder(
              animation: roll,
              builder: (context, child) => Transform.translate(
                offset: Offset((1 - Curves.easeOutBack.transform(roll.value)) * c.maxWidth, 0),
                child: child,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < g.length; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: GestureDetector(
                        onTap: () => _tapCar(i),
                        child: Semantics(
                          button: true,
                          label: 'Sound ${g[i]}',
                          child: Pointed(
                            active: showHint && !picking && !tapped.contains(i) && _nextCar == i,
                            size: car,
                            child: Pulse(
                              active: !tapped.contains(i) && _nextCar == i && !picking,
                              scale: 0.05,
                              child: _Car(
                                letters: g[i],
                                size: car,
                                color: LarkColors.tiles[i % LarkColors.tiles.length],
                                silent: clips[i] == null,
                                lit: tapped.contains(i),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  _Engine(size: car * 1.2),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Container(
              height: 6,
              margin: const EdgeInsets.symmetric(horizontal: 24),
              color: LarkColors.inkSoft.withValues(alpha: 0.4),
            ),
            const Spacer(),
            SizedBox(
              height: pick + 20,
              child: !picking
                  ? const SizedBox()
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (final w in options)
                          Padding(
                            padding: const EdgeInsets.all(10),
                            child: ChoiceCard(
                              size: Size.square(pick),
                              state: right == w.word
                                  ? ChoiceState.correct
                                  : wrong.contains(w.word)
                                  ? ChoiceState.disabled
                                  : (showHint && w == target ? ChoiceState.hint : ChoiceState.idle),
                              onTap: () => _pick(w),
                              semanticLabel: w.word,
                              child: Picture(w.emoji!, size: pick * 0.7),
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

class _Car extends StatelessWidget {
  const _Car({required this.letters, required this.size, required this.color, required this.silent, required this.lit});
  final String letters;
  final double size;
  final Color color;
  final bool silent;
  final bool lit;
  @override
  Widget build(BuildContext context) {
    final w = size * (letters.length > 1 ? 1.3 : 1);
    return SizedBox(
      width: w,
      height: size * 1.25,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: size,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                color: silent ? color.withValues(alpha: 0.4) : color,
                borderRadius: BorderRadius.circular(size * 0.18),
                border: lit ? Border.all(color: LarkColors.sun, width: 5) : null,
              ),
              alignment: Alignment.center,
              child: Text(
                letters,
                style: TextStyle(
                  fontFamily: LarkText.body,
                  fontWeight: FontWeight.w700,
                  fontSize: size * 0.55,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          for (final x in [0.22, 0.78])
            Positioned(
              left: w * x - size * 0.13,
              bottom: 0,
              child: Container(
                width: size * 0.26,
                height: size * 0.26,
                decoration: const BoxDecoration(color: LarkColors.ink, shape: BoxShape.circle),
              ),
            ),
        ],
      ),
    );
  }
}

class _Engine extends StatelessWidget {
  const _Engine({required this.size});
  final double size;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size * 1.05,
    child: Stack(
      children: [
        Positioned(
          left: size * 0.1,
          right: 0,
          bottom: size * 0.2,
          height: size * 0.55,
          child: Container(
            decoration: BoxDecoration(color: LarkColors.berry, borderRadius: BorderRadius.circular(size * 0.12)),
          ),
        ),
        Positioned(
          left: size * 0.5,
          right: size * 0.05,
          bottom: size * 0.6,
          height: size * 0.4,
          child: Container(
            decoration: BoxDecoration(color: LarkColors.skyDeep, borderRadius: BorderRadius.circular(size * 0.08)),
          ),
        ),
        Positioned(
          left: size * 0.2,
          bottom: size * 0.65,
          width: size * 0.16,
          height: size * 0.3,
          child: Container(color: LarkColors.ink),
        ),
        for (final x in [0.25, 0.72])
          Positioned(
            left: size * x - size * 0.12,
            bottom: 0,
            child: Container(
              width: size * 0.24,
              height: size * 0.24,
              decoration: const BoxDecoration(color: LarkColors.ink, shape: BoxShape.circle),
            ),
          ),
      ],
    ),
  );
}

// ---------------------------------------------------------------- Build the Word and Spell It
class BuildWordGame extends GameWidget {
  const BuildWordGame({super.key, required super.spec, required super.onDone, super.onFeedback, this.keyboard = false});

  /// Spell It mode: no picture, more letters, keyboard layout.
  final bool keyboard;
  @override
  State<BuildWordGame> createState() => _BuildWordState();
}

class _Tile {
  _Tile(this.letter, this.id);
  final String letter;
  final int id;
  bool used = false;
}

class _BuildWordState extends GameState<BuildWordGame> {
  Word get target => widget.spec.words[step];
  List<_Tile> tiles = [];
  List<String?> slots = [];
  int wobbleKey = 0;
  int? wobbleTile;

  @override
  int get stepCount => widget.spec.words.length;

  @override
  void setupStep() {
    final letters = target.letters;
    final extraN = widget.keyboard ? (widget.spec.younger ? 3 : 5) : (widget.spec.younger ? 0 : 2);
    final pool = 'abcdefghijklmnopqrstuvwxyz'.split('').where((x) => !letters.contains(x)).toList()..shuffle(rng);
    final all = [...letters, ...pool.take(extraN)];
    if (widget.keyboard) {
      all.sort();
    } else {
      all.shuffle(rng);
      // never start in the right order
      if (all.join() == letters.join() && all.length > 1) {
        all.insert(0, all.removeLast());
      }
    }
    tiles = [for (var i = 0; i < all.length; i++) _Tile(all[i], i)];
    slots = List.filled(letters.length, null);
  }

  @override
  void onStepStart() => say([if (sayInstruction) (widget.keyboard ? 'p_spell_it' : 'p_build_word'), target.audioId]);

  int get _nextSlot => slots.indexWhere((s) => s == null);

  /// The sound to play once slot [at] is filled: a phonics word says each sound unit
  /// (sh, ee, a-e) as it is completed; a sight word spells out letter names.
  String? _clipWhenFilled(int at) {
    final w = target;
    final g = w.graphemes;
    if (!w.decodable || g.join() != w.word) return 'ln_${w.letters[at]}';
    final clips = graphemeClips(w);
    var start = 0;
    for (var i = 0; i < g.length; i++) {
      final end = start + g[i].length;
      if (at >= start && at < end) {
        final complete = [for (var k = start; k < end; k++) slots[k]].every((x) => x != null);
        return complete ? clips[i] : null;
      }
      start = end;
    }
    return null;
  }

  @override
  void debugAct(bool correct) {
    final want = target.letters[_nextSlot];
    final t = tiles.where((t) => !t.used && (t.letter == want) == correct);
    if (t.isEmpty) return miss() ? null : null;
    _place(t.first);
  }

  void _place(_Tile t, [int? slot]) {
    if (t.used || busy || finished) return;
    final at = slot ?? _nextSlot;
    if (at < 0) return;
    if (slots[at] != null) return;
    final want = target.letters[at];
    if (t.letter == want) {
      audio.sfx(Sfx.snap);
      progressed();
      setState(() {
        slots[at] = t.letter;
        t.used = true;
      });
      final clip = _clipWhenFilled(at);
      if (clip != null) audio.voice(clip);
      if (!slots.contains(null)) {
        hit([target.id], sayAfter: [target.audioId]);
      }
    } else {
      setState(() {
        wobbleKey++;
        wobbleTile = t.id;
      });
      miss();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final n = target.letters.length;
        final slot = min((c.maxWidth - 40) / n - 10, c.maxHeight * 0.16).clamp(48.0, 100.0);
        final perRow = widget.keyboard ? min(tiles.length, c.maxWidth > c.maxHeight ? 10 : 5) : tiles.length;
        final tile = min((c.maxWidth - 24) / perRow - 12, c.maxHeight * 0.15).clamp(48.0, 96.0);
        final nextLetter = _nextSlot >= 0 ? target.letters[_nextSlot] : null;
        final hintTile = tiles.where((t) => !t.used && t.letter == nextLetter).firstOrNull?.id;
        return Column(
          children: [
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SpeakerButton(onTap: () => audio.voice(target.audioId)),
                if (!widget.keyboard && target.hasPicture) ...[
                  const SizedBox(width: 20),
                  Picture(target.emoji!, size: (c.maxHeight * 0.2).clamp(64, 150), label: target.word),
                ],
              ],
            ),
            const Spacer(),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < n; i++)
                  DragTarget<_Tile>(
                    onWillAcceptWithDetails: (_) => slots[i] == null,
                    onAcceptWithDetails: (d) => _place(d.data, i),
                    builder: (context, cand, rej) => Container(
                      margin: const EdgeInsets.all(5),
                      width: slot,
                      height: slot,
                      decoration: BoxDecoration(
                        color: cand.isNotEmpty ? LarkColors.sun.withValues(alpha: 0.35) : Colors.white,
                        borderRadius: BorderRadius.circular(slot * 0.22),
                        border: Border.all(
                          color: i == _nextSlot ? LarkColors.berry : LarkColors.inkSoft.withValues(alpha: 0.3),
                          width: 3,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: slots[i] == null
                          ? null
                          : Text(
                              slots[i]!,
                              style: TextStyle(
                                fontFamily: LarkText.body,
                                fontWeight: FontWeight.w700,
                                fontSize: slot * 0.6,
                                color: LarkColors.ink,
                              ),
                            ),
                    ),
                  ),
              ],
            ),
            const Spacer(),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final t in tiles)
                  t.used
                      ? SizedBox(width: tile, height: tile)
                      : Wobble(
                          trigger: wobbleTile == t.id ? wobbleKey : 0,
                          child: Draggable<_Tile>(
                            data: t,
                            feedback: Material(
                              color: Colors.transparent,
                              child: LetterTile(
                                t.letter,
                                size: tile,
                                color: LarkColors.tiles[t.id % LarkColors.tiles.length],
                              ),
                            ),
                            childWhenDragging: LetterTile(
                              t.letter,
                              size: tile,
                              dim: true,
                              color: LarkColors.tiles[t.id % LarkColors.tiles.length],
                            ),
                            child: GestureDetector(
                              onTap: () => _place(t),
                              child: Semantics(
                                button: true,
                                label: 'Letter ${t.letter}',
                                child: Pointed(
                                  active: showHint && t.id == hintTile,
                                  size: tile,
                                  child: Pulse(
                                    active: showHint && t.letter == nextLetter,
                                    child: LetterTile(
                                      t.letter,
                                      size: tile,
                                      color: widget.keyboard
                                          ? LarkColors.skyDeep
                                          : LarkColors.tiles[t.id % LarkColors.tiles.length],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
              ],
            ),
            const Spacer(),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------- Word Fishing
class WordFishingGame extends GameWidget {
  const WordFishingGame({super.key, required super.spec, required super.onDone, super.onFeedback});
  @override
  State<WordFishingGame> createState() => _WordFishingState();
}

class _Fish {
  _Fish(this.word, this.y, this.speed, this.color, this.x, this.dir);
  final Word word;
  final double y;
  final double speed;
  final Color color;
  double x;
  final int dir;
  bool caught = false;
  double caughtT = 0;
}

class _WordFishingState extends GameState<WordFishingGame> with SingleTickerProviderStateMixin {
  Word get target => widget.spec.words[step];
  List<_Fish> fish = [];
  late final Ticker ticker;
  Duration last = Duration.zero;
  double time = 0;
  int caught = 0;
  int needed = 2;
  int wobbleKey = 0;

  @override
  int get stepCount => widget.spec.words.length;

  @override
  void initState() {
    super.initState();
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
    for (final f in fish) {
      if (f.caught) {
        f.caughtT += dt;
        continue;
      }
      f.x += f.speed * f.dir * dt;
      if (f.x > 1.15) f.x = -0.15;
      if (f.x < -0.15) f.x = 1.15;
    }
    if (mounted) setState(() {});
  }

  @override
  void setupStep() {
    final pool = <Word>[
      ...widget.spec.wordPool.where((w) => !w.clashesWith(target) && w.word != target.word),
      ...services.content.words.where(
        (w) => w.isSight && w.word != target.word && w.word.length <= target.word.length + 2,
      ),
    ];
    final others = services.content.pickDistinct(pool, widget.spec.younger ? 2 : 4, rng, avoid: [target]);
    final list = <Word>[for (var i = 0; i < needed; i++) target, ...others]..shuffle(rng);
    caught = 0;
    fish = [
      for (var i = 0; i < list.length; i++)
        _Fish(
          list[i],
          0.25 + i * (0.65 / list.length),
          0.05 + rng.nextDouble() * 0.06,
          LarkColors.tiles[i % LarkColors.tiles.length],
          rng.nextDouble(),
          i.isEven ? 1 : -1,
        ),
    ];
  }

  @override
  void onStepStart() => say([if (sayInstruction) 'p_word_fishing', target.audioId]);

  @override
  void debugAct(bool correct) {
    final f = fish.where((f) => !f.caught && (f.word.word == target.word) == correct);
    if (f.isEmpty) return miss() ? null : null;
    _tap(f.first);
  }

  void _tap(_Fish f) {
    if (f.caught || busy || finished) return;
    if (f.word.word == target.word) {
      audio.sfx(Sfx.splash);
      progressed();
      setState(() {
        f.caught = true;
        caught++;
      });
      if (caught >= needed) {
        hit([target.id], sayAfter: [target.audioId]);
      } else {
        audio.voice(target.audioId);
      }
    } else {
      setState(() => wobbleKey++);
      miss(said: f.word.audioId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final fw = (c.maxWidth * 0.26).clamp(120.0, 220.0);
        final hintFish = fish.where((f) => !f.caught && f.word.word == target.word).firstOrNull;
        return Stack(
          children: [
            Positioned.fill(
              top: c.maxHeight * 0.18,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF7FD3F7), Color(0xFF2C8FD1)],
                  ),
                  borderRadius: BorderRadius.circular(32),
                ),
              ),
            ),
            Positioned(
              top: 8,
              left: 0,
              right: 0,
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SpeakerButton(onTap: () => audio.voice(target.audioId)),
                    const SizedBox(width: 14),
                    for (var i = 0; i < needed; i++)
                      Icon(
                        i < caught ? Icons.set_meal_rounded : Icons.set_meal_outlined,
                        color: LarkColors.skyDeep,
                        size: 30,
                      ),
                  ],
                ),
              ),
            ),
            for (final f in fish)
              if (!f.caught || f.caughtT < 0.6)
                Positioned(
                  left: f.x * c.maxWidth - fw / 2,
                  top: f.y * c.maxHeight + sin(time * 2 + f.y * 10) * 8 - (f.caught ? f.caughtT * 300 : 0),
                  child: GestureDetector(
                    onTap: () => _tap(f),
                    child: Semantics(
                      button: true,
                      label: 'Fish with the word ${f.word.word}',
                      child: Opacity(
                        opacity: f.caught ? (1 - f.caughtT / 0.6).clamp(0, 1) : 1,
                        child: Pointed(
                          active: showHint && f == hintFish,
                          size: fw * 0.6,
                          child: _FishView(
                            word: f.word.display,
                            color: f.color,
                            width: fw,
                            flip: f.dir < 0,
                            glow: showHint && f.word.word == target.word,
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

class _FishView extends StatelessWidget {
  const _FishView({
    required this.word,
    required this.color,
    required this.width,
    required this.flip,
    required this.glow,
  });
  final String word;
  final Color color;
  final double width;
  final bool flip;
  final bool glow;
  @override
  Widget build(BuildContext context) {
    final h = width * 0.5;
    return SizedBox(
      width: width,
      height: h,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Transform(
            alignment: Alignment.center,
            transform: Matrix4.diagonal3Values(flip ? -1 : 1, 1, 1),
            child: CustomPaint(size: Size(width, h), painter: _FishPainter(color, glow)),
          ),
          Padding(
            padding: EdgeInsets.only(left: flip ? width * 0.18 : 0, right: flip ? 0 : width * 0.18),
            child: SizedBox(
              width: width * 0.56,
              height: h * 0.56,
              child: FittedBox(
                child: Text(
                  word,
                  style: TextStyle(
                    fontFamily: LarkText.body,
                    fontSize: h * 0.42,
                    fontWeight: FontWeight.w700,
                    color: LarkColors.ink,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FishPainter extends CustomPainter {
  _FishPainter(this.color, this.glow);
  final Color color;
  final bool glow;
  @override
  void paint(Canvas canvas, Size s) {
    if (glow) {
      canvas.drawOval(
        Rect.fromLTWH(-8, -8, s.width * 0.82 + 16, s.height + 16),
        Paint()
          ..color = LarkColors.hint
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
      );
    }
    final body = Paint()..color = color;
    final tail = Path()
      ..moveTo(s.width * 0.78, s.height * 0.5)
      ..lineTo(s.width, s.height * 0.12)
      ..lineTo(s.width, s.height * 0.88)
      ..close();
    canvas.drawPath(tail, body);
    canvas.drawOval(Rect.fromLTWH(0, 0, s.width * 0.82, s.height), body);
    canvas.drawOval(
      Rect.fromLTWH(s.width * 0.08, s.height * 0.18, s.width * 0.62, s.height * 0.64),
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );
    canvas.drawCircle(Offset(s.width * 0.08, s.height * 0.4), s.height * 0.07, Paint()..color = LarkColors.ink);
  }

  @override
  bool shouldRepaint(covariant _FishPainter old) => old.glow != glow || old.color != color;
}

// ---------------------------------------------------------------- Syllable Drum
class SyllableDrumGame extends GameWidget {
  const SyllableDrumGame({super.key, required super.spec, required super.onDone, super.onFeedback});
  @override
  State<SyllableDrumGame> createState() => _SyllableDrumState();
}

class _SyllableDrumState extends GameState<SyllableDrumGame> with SingleTickerProviderStateMixin {
  Word get target => widget.spec.words[step];
  int taps = 0;
  Timer? judge;
  late final AnimationController hitAnim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 160),
  );

  @override
  int get stepCount => widget.spec.words.length;

  @override
  void dispose() {
    judge?.cancel();
    hitAnim.dispose();
    super.dispose();
  }

  @override
  void setupStep() => taps = 0;

  @override
  void onStepStart() => say([if (sayInstruction) 'p_syllable_drum', target.audioId]);

  @override
  void debugAct(bool correct) {
    judge?.cancel();
    setState(() => taps = correct ? target.syllables : target.syllables + 1);
    _judge();
  }

  void _drum() {
    if (busy || finished) return;
    audio.sfx(Sfx.drum);
    hitAnim.forward(from: 0);
    setState(() => taps++);
    judge?.cancel();
    judge = Timer(const Duration(milliseconds: 1400), _judge);
  }

  void _judge() {
    if (!mounted || busy) return;
    if (taps == target.syllables) {
      hit([target.id], sayAfter: [target.audioId]);
    } else {
      miss();
      setState(() => taps = 0);
      Future<void>.delayed(const Duration(milliseconds: 900), () {
        if (mounted) audio.voice(target.audioId);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final drum = (min(c.maxWidth, c.maxHeight) * 0.38).clamp(120.0, 280.0);
        return Column(
          children: [
            const SizedBox(height: 8),
            SpeakerButton(onTap: () => audio.voice(target.audioId)),
            const Spacer(),
            if (target.hasPicture) Picture(target.emoji!, size: (c.maxHeight * 0.2).clamp(64, 150), label: target.word),
            WordText(target.display, size: (c.maxHeight * 0.07).clamp(28, 56)),
            const SizedBox(height: 12),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < max(taps, showHint ? target.syllables : 0); i++)
                  Padding(
                    padding: const EdgeInsets.all(6),
                    child: Icon(Icons.circle, size: 26, color: i < taps ? LarkColors.berry : LarkColors.hint),
                  ),
              ],
            ),
            const Spacer(),
            GestureDetector(
              onTapDown: (_) => _drum(),
              child: Semantics(
                button: true,
                label: 'Drum',
                child: AnimatedBuilder(
                  animation: hitAnim,
                  builder: (context, _) => Transform.scale(
                    scale: 1 - 0.08 * sin(hitAnim.value * pi),
                    child: Pointed(
                      active: showHint && taps == 0,
                      size: drum * 0.6,
                      child: CustomPaint(size: Size(drum, drum * 0.8), painter: _DrumPainter()),
                    ),
                  ),
                ),
              ),
            ),
            const Spacer(),
          ],
        );
      },
    );
  }
}

class _DrumPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final side = Paint()..color = LarkColors.berry;
    final rim = Paint()..color = LarkColors.sun;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, s.height * 0.2, s.width, s.height * 0.7),
        Radius.circular(s.width * 0.1),
      ),
      side,
    );
    final zig = Paint()
      ..color = Colors.white
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;
    final p = Path()..moveTo(0, s.height * 0.35);
    for (var i = 1; i <= 8; i++) {
      p.lineTo(s.width * i / 8, i.isOdd ? s.height * 0.8 : s.height * 0.35);
    }
    canvas.drawPath(p, zig);
    canvas.drawOval(Rect.fromLTWH(0, 0, s.width, s.height * 0.4), rim);
    canvas.drawOval(
      Rect.fromLTWH(s.width * 0.05, s.height * 0.03, s.width * 0.9, s.height * 0.32),
      Paint()..color = const Color(0xFFFFF3D6),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ---------------------------------------------------------------- Sentence Builder
class SentenceBuilderGame extends GameWidget {
  const SentenceBuilderGame({super.key, required super.spec, required super.onDone, super.onFeedback});
  @override
  State<SentenceBuilderGame> createState() => _SentenceBuilderState();
}

class _SentenceBuilderState extends GameState<SentenceBuilderGame> {
  Sentence get target => widget.spec.sentences[step];
  List<int> order = [];
  final List<int> placed = [];
  int wobbleKey = 0;
  int? wobbleIdx;

  @override
  int get stepCount => widget.spec.sentences.length;

  @override
  void setupStep() {
    final n = target.words.length;
    var o = List.generate(n, (i) => i)..shuffle(rng);
    if (n > 1 && o.join() == List.generate(n, (i) => i).join()) o = [...o.skip(1), o.first];
    order = o;
    placed.clear();
  }

  @override
  void onStepStart() => say([if (sayInstruction) 'p_sentence_builder', target.audio]);

  @override
  void debugAct(bool correct) {
    final next = placed.length;
    if (correct) return _tap(next);
    final wrong = [
      for (var i = 0; i < target.words.length; i++)
        if (!placed.contains(i) && target.words[i] != target.words[next]) i,
    ];
    wrong.isEmpty ? miss() : _tap(wrong.first);
  }

  void _tap(int wordIndex) {
    if (busy || finished || placed.contains(wordIndex)) return;
    final w = services.content.word(target.words[wordIndex].toLowerCase());
    if (wordIndex == placed.length || target.words[wordIndex] == target.words[placed.length]) {
      if (w != null) audio.voice(w.audioId);
      audio.sfx(Sfx.snap);
      progressed();
      setState(() => placed.add(wordIndex));
      if (placed.length == target.words.length) {
        hit([target.id], sayAfter: [target.audio]);
      }
    } else {
      setState(() {
        wobbleKey++;
        wobbleIdx = wordIndex;
      });
      miss();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final fs = (c.maxHeight * 0.06).clamp(24.0, 44.0);
        Widget block(String text, Color color, {bool dim = false}) => Container(
          padding: EdgeInsets.symmetric(horizontal: fs * 0.5, vertical: fs * 0.25),
          decoration: BoxDecoration(
            color: dim ? color.withValues(alpha: 0.3) : color,
            borderRadius: BorderRadius.circular(fs * 0.5),
          ),
          child: Text(
            text,
            style: TextStyle(fontFamily: LarkText.body, fontSize: fs, fontWeight: FontWeight.w700, color: Colors.white),
          ),
        );
        final nextIdx = placed.length < target.words.length ? placed.length : -1;
        final hintIdx = nextIdx < 0
            ? -1
            : order.firstWhere(
                (i) => !placed.contains(i) && target.words[i] == target.words[nextIdx],
                orElse: () => -1,
              );
        return Column(
          children: [
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SpeakerButton(onTap: () => audio.voice(target.audio)),
                const SizedBox(width: 20),
                Picture(target.emoji, size: (c.maxHeight * 0.22).clamp(64, 160)),
              ],
            ),
            const Spacer(),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(14),
              width: double.infinity,
              constraints: BoxConstraints(minHeight: fs * 2.4),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  for (final i in placed) block(target.words[i], LarkColors.leafDeep),
                  if (placed.length == target.words.length)
                    Text(
                      target.text.substring(target.text.length - 1),
                      style: TextStyle(fontSize: fs, fontWeight: FontWeight.w700),
                    ),
                ],
              ),
            ),
            const Spacer(),
            Wrap(
              spacing: 14,
              runSpacing: 14,
              alignment: WrapAlignment.center,
              children: [
                for (final i in order)
                  placed.contains(i)
                      ? Opacity(opacity: 0.25, child: block(target.words[i], LarkColors.inkSoft))
                      : Wobble(
                          trigger: wobbleIdx == i ? wobbleKey : 0,
                          child: GestureDetector(
                            onTap: () => _tap(i),
                            child: Semantics(
                              button: true,
                              label: target.words[i],
                              child: Pointed(
                                active: showHint && i == hintIdx,
                                size: fs * 2.4,
                                child: Pulse(
                                  active:
                                      showHint &&
                                      (i == nextIdx ||
                                          target.words[i] == (nextIdx >= 0 ? target.words[nextIdx] : null)),
                                  child: block(target.words[i], LarkColors.tiles[i % LarkColors.tiles.length]),
                                ),
                              ),
                            ),
                          ),
                        ),
              ],
            ),
            const Spacer(),
          ],
        );
      },
    );
  }
}
