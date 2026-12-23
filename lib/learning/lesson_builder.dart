import 'dart:math';

import '../content/content_repository.dart';
import '../content/models.dart';
import '../games/game_types.dart';
import '../games/phonics_audio.dart';
import '../games/round_spec.dart';
import 'curriculum.dart';
import 'mastery.dart';

/// Builds the rounds for one play of a lesson.
class LessonBuilder {
  LessonBuilder({required this.content, required this.curriculum});

  final ContentRepository content;
  final Curriculum curriculum;

  /// Letters taught up to and including [lesson].
  List<Letter> lettersKnownAt(Lesson lesson) {
    final set = <String, Letter>{};
    for (final l in curriculum.lessons) {
      if (l.index > lesson.index && lesson.isLetterLesson) break;
      if (l.isLetterLesson) {
        for (final x in l.letters) {
          set[x.letter] = x;
        }
      }
    }
    if (!lesson.isLetterLesson) return content.letters;
    return set.values.toList();
  }

  List<RoundSpec> build(
    Lesson lesson, {
    required MasteryBook mastery,
    required bool younger,
    required bool upperFirst,
    required int today,
    Random? rng,
  }) {
    final r = rng ?? Random();
    final roundsWanted = younger ? 5 : 6;
    // Sentence lessons carry no word list of their own; their words come from the sentences,
    // so word games can run there too.
    if (lesson.kind == LessonKind.sentences && lesson.words.isEmpty) {
      final seen = <String>{};
      final ws = <Word>[
        for (final sen in lesson.sentences)
          for (final raw in sen.words)
            if (content.word(raw.toLowerCase()) case final w? when w.word.length >= 2 && seen.add(w.word)) w,
      ];
      lesson = Lesson(
        id: lesson.id,
        index: lesson.index,
        world: lesson.world,
        stage: lesson.stage,
        kind: lesson.kind,
        title: lesson.title,
        letters: lesson.letters,
        words: ws,
        sentences: lesson.sentences,
        pattern: lesson.pattern,
      );
    }
    // A later lesson of a pattern often has no picture words left, which rules out every
    // picture game. Bring back a few picture words of the same pattern from earlier lessons.
    if (lesson.kind == LessonKind.pattern && lesson.pattern != null && lesson.words.where((w) => w.hasPicture).length < 3) {
      final extra = content.pictureWords
          .where((w) => w.patterns.contains(lesson.pattern) && w.stage <= lesson.stage && w.isConcrete && !lesson.words.contains(w))
          .take(4)
          .toList();
      if (extra.isNotEmpty) {
        lesson = Lesson(
          id: lesson.id,
          index: lesson.index,
          world: lesson.world,
          stage: lesson.stage,
          kind: lesson.kind,
          title: lesson.title,
          letters: lesson.letters,
          words: [...lesson.words, ...extra],
          sentences: lesson.sentences,
          pattern: lesson.pattern,
        );
      }
    }
    final known = lettersKnownAt(lesson);

    // Review items of the same kind, due today.
    final isLetters = lesson.isLetterLesson;
    final reviewIds = mastery.dueForReview(today, where: (id) => isLetters ? id.startsWith('L:') : id.startsWith('W:'));
    final reviewWords = <Word>[];
    final reviewLetters = <Letter>[];
    for (final id in reviewIds) {
      if (id.startsWith('W:')) {
        final w = content.word(id.substring(2));
        if (w != null && w.stage <= lesson.stage && !lesson.words.contains(w)) reviewWords.add(w);
      } else if (id.startsWith('L:')) {
        final l = content.letter(id.substring(2));
        if (!lesson.letters.contains(l) && known.contains(l)) reviewLetters.add(l);
      }
    }

    final candidates = _eligible(lesson, younger, known);
    if (candidates.isEmpty) {
      // Fallback that always works.
      candidates.add(lesson.isLetterLesson ? GameType.letterSounds : GameType.wordFishing);
    }

    // Pick games so a lesson feels varied: every usable game once before any repeats,
    // never the same game twice in a row, and a game that has nothing to practise here is skipped.
    final rounds = <RoundSpec>[];
    final used = <GameType, int>{};
    final dead = <GameType>{};
    var focusCursor = 0;
    void add(GameType g, RoundSpec spec) {
      rounds.add(spec);
      used[g] = (used[g] ?? 0) + 1;
      focusCursor++;
    }

    // Letter lessons always open with tracing the first new letter.
    if (lesson.kind == LessonKind.letters) {
      add(GameType.traceIt, _spec(GameType.traceIt, lesson, r.nextInt(1 << 31), younger, upperFirst, known, reviewWords, reviewLetters, r, focusCursor));
    }
    final pool = candidates.toSet().toList();
    var guard = 0;
    while (rounds.length < roundsWanted && guard++ < 60) {
      final live = pool.where((g) => !dead.contains(g)).toList();
      if (live.isEmpty) break;
      final fewest = live.map((g) => used[g] ?? 0).reduce(min);
      final last = rounds.isEmpty ? null : rounds.last.type;
      var options = live.where((g) => (used[g] ?? 0) == fewest && g != last).toList();
      if (options.isEmpty) options = live.where((g) => g != last).toList();
      if (options.isEmpty) options = live;
      // Tracing at most once per new letter.
      options = options
          .where((g) => g != GameType.traceIt || (used[g] ?? 0) < lesson.letters.length.clamp(1, 2))
          .toList();
      if (options.isEmpty) break;
      final g = options[r.nextInt(options.length)];
      final spec = _spec(g, lesson, r.nextInt(1 << 31), younger, upperFirst, known, reviewWords, reviewLetters, r, focusCursor);
      if (spec.itemIds.isEmpty) {
        dead.add(g);
        continue;
      }
      add(g, spec);
    }
    while (rounds.length < roundsWanted) {
      rounds.add(_fallback(lesson, r.nextInt(1 << 31), younger, upperFirst, known));
    }
    // A round with nothing to practise is swapped for one that always works.
    return [
      for (final s in rounds)
        if (s.itemIds.isNotEmpty) s else _fallback(lesson, s.seed, younger, upperFirst, known),
    ];
  }

  RoundSpec _fallback(Lesson lesson, int seed, bool younger, bool upperFirst, List<Letter> known) {
    if (lesson.isLetterLesson) {
      return RoundSpec(
        type: GameType.letterSounds,
        seed: seed,
        younger: younger,
        letters: lesson.letters.take(2).toList(),
        letterPool: known,
        upperFirst: upperFirst,
      );
    }
    if (lesson.kind == LessonKind.sentences) {
      return RoundSpec(type: GameType.readAndPick, seed: seed, younger: younger, sentences: lesson.sentences.take(2).toList());
    }
    return RoundSpec(
      type: GameType.wordFishing,
      seed: seed,
      younger: younger,
      words: lesson.words.take(2).toList(),
      wordPool: lesson.words,
    );
  }

  List<GameType> _eligible(Lesson lesson, bool younger, List<Letter> known) {
    final out = <GameType>[];
    bool ok(GameType g) => (!younger || g.younger) && lesson.stage >= g.minStage;
    final pics = lesson.words.where((w) => w.hasPicture).length;
    switch (lesson.kind) {
      case LessonKind.letters:
      case LessonKind.letterReview:
        out.addAll([
          GameType.letterSounds,
          GameType.balloonPop,
          GameType.bigAndSmall,
          GameType.firstSound,
          GameType.pictureMatch,
          if (lesson.kind == LessonKind.letters) GameType.traceIt,
          if (!younger) GameType.abcPath,
          if (!younger && known.length >= 6) GameType.syllableDrum,
        ]);
      case LessonKind.pattern:
        out.addAll(
          [
            if (lesson.words.any((w) => w.hasPicture && trainable(w))) GameType.soundTrain,
            GameType.buildWord,
            if (pics >= 1) GameType.pictureMatch,
            if (pics >= 3) GameType.memoryFlip,
            if (_hasRhymes(lesson.words)) GameType.rhymeTime,
            if (lesson.stage <= 6 && pics >= 1) GameType.firstSound,
            GameType.missingLetter,
            if (pics >= 1) GameType.readAndPick,
            if (_hasOdd(lesson.words)) GameType.oddOneOut,
            GameType.syllableDrum,
            GameType.spellIt,
            GameType.wordFishing,
          ].where(ok),
        );
      case LessonKind.sight:
        out.addAll(
          [
            GameType.wordFishing,
            GameType.memoryFlip,
            GameType.spellIt,
            GameType.buildWord,
            GameType.missingLetter,
            if (pics >= 1) GameType.pictureMatch,
            GameType.syllableDrum,
          ].where(ok),
        );
      case LessonKind.sentences:
        out.addAll(
          [
            GameType.readAndPick,
            GameType.sentenceBuilder,
            GameType.wordFishing,
            GameType.buildWord,
            GameType.missingLetter,
            if (pics >= 1) GameType.pictureMatch,
            if (pics >= 3) GameType.memoryFlip,
            if (_hasRhymes(lesson.words)) GameType.rhymeTime,
          ].where((g) => !younger || g.younger || g == GameType.readAndPick),
        );
    }
    return out.where((g) => lesson.stage >= g.minStage || g == GameType.readAndPick || g == GameType.sentenceBuilder).toList();
  }

  bool _hasRhymes(List<Word> words) =>
      words.any((w) => w.hasPicture && w.isConcrete && _rhymeGroup(w).isNotEmpty);

  bool _hasOdd(List<Word> words) => words.any((w) => w.hasPicture && w.isConcrete && _rhymeGroup(w).length >= 2);

  List<Word> _rhymeGroup(Word w) =>
      content.rhymesOf(w).where((x) => x.hasPicture && x.isConcrete && !x.clashesWith(w)).toList();

  RoundSpec _spec(
    GameType g,
    Lesson lesson,
    int seed,
    bool younger,
    bool upperFirst,
    List<Letter> known,
    List<Word> reviewWords,
    List<Letter> reviewLetters,
    Random r,
    int cursor,
  ) {
    List<T> rotate<T>(List<T> xs, int by) => xs.isEmpty ? xs : [...xs.skip(by % xs.length), ...xs.take(by % xs.length)];

    // Letters: focus letters first (rotated), then review letters.
    final focusLetters = rotate(lesson.letters, cursor);
    final letterTargets = [...focusLetters, ...reviewLetters.take(2)];

    // Words: focus words rotated so each round leads with different ones; 30% review.
    final focusWords = rotate(lesson.words, cursor * 3);
    final mixWords = <Word>[...focusWords];
    final reviewN = (focusWords.length * 0.3).round().clamp(0, reviewWords.length);
    for (var i = 0; i < reviewN; i++) {
      mixWords.insert(min(mixWords.length, 2 + i * 3), reviewWords[i]);
    }

    List<Word> words(bool Function(Word) where, int n) {
      final out = <Word>[];
      for (final w in mixWords) {
        if (out.length >= n) break;
        if (where(w) && !out.any(w.clashesWith)) out.add(w);
      }
      return out;
    }

    final n = younger ? 2 : 3;
    switch (g) {
      case GameType.traceIt:
        return RoundSpec(
          type: g,
          seed: seed,
          younger: younger,
          letters: [focusLetters.first],
          letterPool: known,
          upperFirst: upperFirst,
        );
      case GameType.letterSounds:
      case GameType.balloonPop:
        return RoundSpec(
          type: g,
          seed: seed,
          younger: younger,
          letters: letterTargets.take(g == GameType.balloonPop ? 1 : n).toList(),
          letterPool: known,
          upperFirst: upperFirst,
        );
      case GameType.bigAndSmall:
        final pool = [...letterTargets, ...known.where((l) => !letterTargets.contains(l))];
        return RoundSpec(
          type: g,
          seed: seed,
          younger: younger,
          letters: pool.take(younger ? 3 : 4).toList(),
          letterPool: known,
          upperFirst: upperFirst,
        );
      case GameType.abcPath:
        final start = r.nextInt(26 - 6);
        final seq = content.alphabet.sublist(start, start + (younger ? 5 : 7));
        return RoundSpec(type: g, seed: seed, younger: younger, letters: seq, letterPool: known, upperFirst: upperFirst);
      case GameType.firstSound:
      case GameType.pictureMatch:
        if (lesson.isLetterLesson) {
          final targets = <Word>[];
          for (final l in letterTargets) {
            // Listening games don't need easy spellings, so a letter with few early picture
            // words (z, q) can use any clear picture that starts with its sound.
            final all = content.pictureWords
                .where((w) => w.word.startsWith(l.letter) && w.firstSound == l.sound && w.isConcrete)
                .toList();
            final early = all.where((w) => w.stage <= 6).toList();
            final cands = (early.isNotEmpty ? early : all)..shuffle(r);
            if (cands.isNotEmpty) targets.add(cands.first);
            if (targets.length >= n) break;
          }
          return RoundSpec(
            type: g,
            seed: seed,
            younger: younger,
            letters: letterTargets.take(targets.length).toList(),
            words: targets,
            letterPool: known,
            upperFirst: upperFirst,
          );
        }
        return RoundSpec(
          type: g,
          seed: seed,
          younger: younger,
          words: words((w) => w.hasPicture, n),
          wordPool: lesson.words,
          letterPool: known,
        );
      case GameType.memoryFlip:
        if (lesson.kind == LessonKind.sight) {
          return RoundSpec(
            type: g,
            seed: seed,
            younger: younger,
            words: words((w) => true, younger ? 3 : 4),
            wordPool: lesson.words,
          );
        }
        return RoundSpec(
          type: g,
          seed: seed,
          younger: younger,
          words: words((w) => w.hasPicture, younger ? 3 : 4),
          wordPool: lesson.words,
        );
      case GameType.soundTrain:
        return RoundSpec(
          type: g,
          seed: seed,
          younger: younger,
          words: words((w) => w.hasPicture && trainable(w), n),
          wordPool: lesson.words,
        );
      case GameType.buildWord:
        return RoundSpec(
          type: g,
          seed: seed,
          younger: younger,
          words: words((w) => w.letters.length <= (younger ? 4 : 6), n),
          wordPool: lesson.words,
          letterPool: known,
        );
      case GameType.missingLetter:
        return RoundSpec(
          type: g,
          seed: seed,
          younger: younger,
          words: words((w) => w.letters.length >= 3 && w.letters.length <= 6, n),
          wordPool: lesson.words,
          letterPool: known,
        );
      case GameType.spellIt:
        return RoundSpec(
          type: g,
          seed: seed,
          younger: younger,
          words: words((w) => w.letters.length <= 6, younger ? 1 : 2),
          wordPool: lesson.words,
          letterPool: known,
        );
      case GameType.rhymeTime:
        return RoundSpec(
          type: g,
          seed: seed,
          younger: younger,
          words: words((w) => w.hasPicture && w.isConcrete && _rhymeGroup(w).isNotEmpty, n),
          wordPool: lesson.words,
        );
      case GameType.oddOneOut:
        return RoundSpec(
          type: g,
          seed: seed,
          younger: younger,
          words: words((w) => w.hasPicture && w.isConcrete && _rhymeGroup(w).length >= 2, younger ? 1 : 2),
          wordPool: lesson.words,
        );
      case GameType.wordFishing:
        if (lesson.kind == LessonKind.sentences) {
          final ws = <Word>[];
          for (final s in lesson.sentences) {
            for (final t in s.words) {
              final w = content.word(t.toLowerCase());
              if (w != null && w.isSight && !ws.contains(w)) ws.add(w);
            }
          }
          ws.shuffle(r);
          return RoundSpec(type: g, seed: seed, younger: younger, words: ws.take(n).toList(), wordPool: ws);
        }
        return RoundSpec(type: g, seed: seed, younger: younger, words: words((w) => true, n), wordPool: lesson.words);
      case GameType.readAndPick:
        if (lesson.kind == LessonKind.sentences) {
          final ss = rotate(lesson.sentences, cursor).take(n).toList();
          return RoundSpec(type: g, seed: seed, younger: younger, sentences: ss);
        }
        return RoundSpec(type: g, seed: seed, younger: younger, words: words((w) => w.hasPicture, n), wordPool: lesson.words);
      case GameType.syllableDrum:
        final pool = <Word>[
          ...mixWords.where((w) => w.hasPicture),
          ...content.pictureWords.where((w) => w.syllables >= 2 && w.syllables <= 4 && w.stage <= max(lesson.stage, 2)),
        ];
        pool.shuffle(r);
        final picked = <Word>[];
        // Mix 1, 2 and 3 syllable words.
        for (final want in [1, 2, 3, 2]) {
          final w = pool.firstWhere((w) => w.syllables == want && !picked.any(w.clashesWith), orElse: () => pool.first);
          if (!picked.any(w.clashesWith)) picked.add(w);
          if (picked.length >= n) break;
        }
        return RoundSpec(type: g, seed: seed, younger: younger, words: picked, wordPool: lesson.words);
      case GameType.sentenceBuilder:
        final ss = rotate(lesson.sentences, cursor).where((s) => s.words.length <= 6).take(younger ? 1 : 2).toList();
        return RoundSpec(type: g, seed: seed, younger: younger, sentences: ss.isEmpty ? [lesson.sentences.first] : ss);
    }
  }
}
