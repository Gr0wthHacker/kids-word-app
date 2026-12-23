import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:letterlark/data/profile.dart';
import 'package:letterlark/games/game_base.dart';
import 'package:letterlark/games/game_types.dart';
import 'package:letterlark/games/phonics_audio.dart';
import 'package:letterlark/learning/curriculum.dart';
import 'package:letterlark/learning/mastery.dart';

import 'helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('mastery', () {
    test('first-try answers raise score and spacing; hints lower them', () {
      final s = ItemState();
      s.record(Outcome.firstTry, 10);
      expect(s.score, 1);
      expect(s.due, 10 + kBoxIntervals[1]);
      for (var i = 0; i < 4; i++) {
        s.record(Outcome.firstTry, 11 + i);
      }
      expect(s.mastered, isTrue);
      expect(s.box, 5);
      s.record(Outcome.hinted, 20);
      expect(s.score, 4);
      expect(s.box, 1);
      expect(s.due, 21);
      s.record(Outcome.retry, 21);
      expect(s.score, 4);
    });

    test('review list is due items, most overdue first', () {
      final b = MasteryBook();
      b.record('W:cat', Outcome.firstTry, 1); // due 2
      b.record('W:dog', Outcome.hinted, 1); // due 2, lower score
      b.record('W:pig', Outcome.firstTry, 5); // due 6
      expect(b.dueForReview(4), ['W:dog', 'W:cat']);
      expect(b.dueForReview(10), ['W:dog', 'W:cat', 'W:pig']);
    });

    test('stars', () {
      expect(starsFor([]), 1);
      expect(starsFor(List.filled(10, Outcome.firstTry)), 3);
      expect(starsFor([...List.filled(8, Outcome.firstTry), Outcome.retry, Outcome.hinted]), 3);
      expect(starsFor([...List.filled(5, Outcome.firstTry), ...List.filled(5, Outcome.hinted)]), 2);
      expect(starsFor(List.filled(5, Outcome.hinted)), 1);
    });

    test('round trips through JSON', () {
      final b = MasteryBook()..record('L:s', Outcome.firstTry, 3);
      final c = MasteryBook.fromJson(b.toJson());
      expect(c.peek('L:s')!.score, 1);
    });
  });

  group('curriculum', () {
    test('is large, ordered and covers every letter', () async {
      final s = await makeServices();
      final ls = s.curriculum.lessons;
      expect(ls.length, greaterThan(150));
      expect(ls.first.title, 's a t');
      expect({for (final l in ls) l.id}.length, ls.length, reason: 'unique ids');
      final letters = {for (final l in ls.where((l) => l.kind == LessonKind.letters)) ...l.letters.map((x) => x.letter)};
      expect(letters.length, 26);
      for (var w = 0; w < kWorlds.length; w++) {
        expect(s.curriculum.lessonsInWorld(w), isNotEmpty, reason: kWorlds[w].name);
      }
      var lastStage = 0;
      for (final l in ls) {
        expect(l.stage, greaterThanOrEqualTo(lastStage - 1), reason: l.id);
        lastStage = l.stage;
        if (l.kind == LessonKind.pattern) expect(l.words.length, greaterThanOrEqualTo(3), reason: l.id);
        if (l.kind == LessonKind.sentences) expect(l.sentences, isNotEmpty);
      }
      // Most of the decodable bank is taught somewhere.
      final taught = {for (final l in ls) ...l.words.map((w) => w.word)};
      expect(taught.length, greaterThan(1500));
    });

    test('every lesson builds valid rounds for both age groups', () async {
      final s = await makeServices();
      for (final l in s.curriculum.lessons) {
        for (final younger in [true, false]) {
          for (var seed = 0; seed < 3; seed++) {
            final rounds = s.builder.build(
              l,
              mastery: MasteryBook(),
              younger: younger,
              upperFirst: false,
              today: 50,
              rng: Random(seed),
            );
            expect(rounds.length, younger ? 5 : 6, reason: l.id);
            for (final r in rounds) {
              expect(r.itemIds, isNotEmpty, reason: '${l.id} ${r.type}');
              if (younger && l.kind != LessonKind.sentences) expect(r.type.younger, isTrue, reason: '${l.id} ${r.type}');
              if (r.type == GameType.soundTrain) expect(r.words.every(trainable), isTrue);
              if (r.type == GameType.rhymeTime || r.type == GameType.oddOneOut) {
                for (final w in r.words) {
                  expect(s.content.rhymesOf(w).any((x) => x.hasPicture && !x.clashesWith(w)), isTrue, reason: w.word);
                }
              }
              if ([
                    GameType.pictureMatch,
                    GameType.readAndPick,
                    GameType.firstSound,
                    GameType.memoryFlip,
                    GameType.rhymeTime,
                  ].contains(r.type) &&
                  l.kind != LessonKind.sight &&
                  r.sentences.isEmpty) {
                expect(r.words.every((w) => w.hasPicture), isTrue, reason: '${l.id} ${r.type}');
              }
            }
            for (var i = 1; i < rounds.length; i++) {
              if (rounds[i].type == rounds[i - 1].type) {
                // allowed only when a lesson has a single eligible game
                expect(
                  rounds[i].type,
                  anyOf(GameType.wordFishing, GameType.sentenceBuilder, GameType.readAndPick, GameType.traceIt),
                  reason: l.id,
                );
              }
            }
          }
        }
      }
    });

    test('letter lessons start with tracing', () async {
      final s = await makeServices();
      final l = s.curriculum.lessons.first;
      final rounds = s.builder.build(l, mastery: MasteryBook(), younger: true, upperFirst: false, today: 1, rng: Random(1));
      expect(rounds.first.type, GameType.traceIt);
    });

    test('review mixes in due words from earlier lessons', () async {
      final s = await makeServices();
      final m = MasteryBook();
      final early = s.curriculum.lessons.firstWhere((l) => l.kind == LessonKind.pattern);
      for (final w in early.words) {
        m.record(w.id, Outcome.hinted, 1);
      }
      final later = s.curriculum.lessons.where((l) => l.kind == LessonKind.pattern).elementAt(4);
      final rounds = s.builder.build(later, mastery: m, younger: false, upperFirst: false, today: 30, rng: Random(2));
      final used = {for (final r in rounds) ...r.words};
      expect(used.any(early.words.contains), isTrue);
    });
  });

  group('progress', () {
    test('finishing a lesson opens the next and gives a sticker', () async {
      final s = await makeServices();
      final p = ChildProfile(id: 'x', name: 'A', avatar: '🦊', ageBand: AgeBand.younger);
      final ls = s.curriculum.lessons;
      expect(s.progress.isUnlocked(p, ls[0]), isTrue);
      expect(s.progress.isUnlocked(p, ls[1]), isFalse);
      final r = s.progress.finish(p, ls[0], const [ItemResult('L:s', Outcome.firstTry)], today: 5, rng: Random(1));
      expect(r.stars, 3);
      expect(r.sticker, isNotNull);
      expect(p.stickers, [r.sticker]);
      expect(s.progress.isUnlocked(p, ls[1]), isTrue);
      expect(s.progress.nextLesson(p), ls[1]);
      // Replaying with fewer stars keeps the best.
      s.progress.finish(p, ls[0], const [ItemResult('L:s', Outcome.hinted)], today: 5);
      expect(p.lessonStars[ls[0].id], 3);
    });

    test('finishing a world opens the next one', () async {
      final s = await makeServices();
      final p = ChildProfile(id: 'x', name: 'A', avatar: '🦊', ageBand: AgeBand.older);
      final meadow = s.curriculum.lessonsInWorld(0);
      for (final l in meadow.take(meadow.length - 1)) {
        s.progress.finish(p, l, const [], today: 1);
      }
      expect(s.progress.isWorldUnlocked(p, 1), isFalse);
      final r = s.progress.finish(p, meadow.last, const [], today: 1);
      expect(r.newWorld, 1);
      expect(s.progress.isWorldUnlocked(p, 1), isTrue);
    });

    test('every lesson gives a sticker from its own words, and says the word', () async {
      final s = await makeServices();
      final p = ChildProfile(id: 'x', name: 'A', avatar: '🦊', ageBand: AgeBand.older);
      var given = 0;
      for (final l in s.curriculum.lessons) {
        final own = {
          for (final e in s.curriculum.lessons.take(l.index + 1))
            for (final w in s.progress.lessonStickers(e)) w.emoji,
        };
        final r = s.progress.finish(p, l, const [], today: 1, rng: Random(l.index));
        if (r.sticker == null) continue;
        given++;
        expect(own, contains(r.sticker), reason: '${l.id} gave an unrelated sticker');
        expect(r.stickerWord, isNotNull);
      }
      // Nearly every lesson has a learned picture to give.
      expect(given, greaterThan(s.curriculum.lessons.length * 0.9));
      // The S lesson's sticker starts with the s sound.
      final first = s.curriculum.lessons.first;
      final q = ChildProfile(id: 'y', name: 'B', avatar: '🦊', ageBand: AgeBand.younger);
      final r = s.progress.finish(q, first, const [], today: 1, rng: Random(3));
      final w = s.content.pictureWords.firstWhere((w) => w.emoji == r.sticker);
      expect(first.letters.map((l) => l.letter), contains(w.word[0]));
    });

    test('stickers run out gracefully', () async {
      final s = await makeServices();
      final p = ChildProfile(id: 'x', name: 'A', avatar: '🦊', ageBand: AgeBand.older);
      p.stickers.addAll(s.progress.stickerPool);
      final r = s.progress.finish(p, s.curriculum.lessons.first, const [], today: 1);
      expect(r.sticker, isNull);
      expect(s.progress.stickerPool.length, greaterThanOrEqualTo(200));
    });
  });

  test('lessons mix their games: few repeats, and no single game takes over', () async {
    final s = await makeServices();
    for (final younger in [true, false]) {
      final count = <GameType, int>{};
      var total = 0, repeats = 0;
      for (final l in s.curriculum.lessons) {
        final rounds = s.builder.build(l, mastery: MasteryBook(), younger: younger, upperFirst: false, today: 1, rng: Random(l.index));
        final types = rounds.map((r) => r.type).toList();
        if (types.toSet().length < types.length) repeats++;
        for (final t in types) {
          count[t] = (count[t] ?? 0) + 1;
          total++;
        }
        for (var i = 1; i < types.length; i++) {
          expect(types[i] == types[i - 1] && types.toSet().length > 2, isFalse, reason: '${l.id}: ${types[i].name} twice in a row');
        }
      }
      expect(repeats / s.curriculum.lessons.length, lessThan(0.25), reason: 'younger=$younger');
      final top = count.values.reduce(max);
      expect(top / total, lessThan(0.25), reason: 'younger=$younger: one game is $top of $total rounds');
    }
  });
}
