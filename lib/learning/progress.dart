import 'dart:math';

import '../content/content_repository.dart';
import '../content/models.dart';
import '../data/profile.dart';
import '../games/game_base.dart';
import 'curriculum.dart';
import 'mastery.dart';

/// Outcome of finishing a lesson.
class LessonReward {
  const LessonReward({required this.stars, required this.previousBest, this.sticker, this.stickerWord, this.newWorld});
  final int stars;
  final int previousBest;
  final String? sticker;

  /// The lesson word the sticker shows (e.g. "sun" for the S lesson), said aloud with it.
  final String? stickerWord;

  /// Index of a world this lesson opened, if any.
  final int? newWorld;
}

/// Unlocking and reward rules.
class Progress {
  Progress(this.curriculum, this.content);
  final Curriculum curriculum;
  final ContentRepository content;

  /// Finishing a lesson opens the next one. A world opens when every lesson before it is finished.
  bool isUnlocked(ChildProfile p, Lesson l) {
    if (p.unlockAll || l.index == 0) return true;
    return p.completed(curriculum.lessons[l.index - 1].id);
  }

  bool isWorldUnlocked(ChildProfile p, int world) {
    final first = curriculum.lessons.firstWhere((l) => l.world == world);
    return isUnlocked(p, first);
  }

  /// The lesson the map points to: the first unlocked lesson not yet finished.
  Lesson nextLesson(ChildProfile p) {
    for (final l in curriculum.lessons) {
      if (!p.completed(l.id) && isUnlocked(p, l)) return l;
    }
    // Everything is done: suggest the weakest finished lesson for review.
    final sorted = [...curriculum.lessons]..sort((a, b) => (p.lessonStars[a.id] ?? 0).compareTo(p.lessonStars[b.id] ?? 0));
    return sorted.first;
  }

  /// All stickers, in the order they are given out.
  late final List<String> stickerPool = () {
    final seen = <String>{};
    final out = <String>[];
    for (final w in content.pictureWords) {
      if (w.category == 'colors' || w.category == 'numbers' || w.category == 'shapes') continue;
      if (seen.add(w.emoji!)) out.add(w.emoji!);
    }
    return out;
  }();

  /// Pictures that belong to [l]: its own words, and for a letter lesson the words that start
  /// with its letters' sounds (the S lesson gives sun, sock, snake).
  List<Word> lessonStickers(Lesson l) {
    final out = <Word>[
      for (final w in l.words)
        if (w.hasPicture) w,
      for (final s in l.sentences) ?content.word(s.picture),
    ];
    for (final letter in l.letters) {
      out.addAll(
        content.pictureWords.where(
          (w) => w.word.startsWith(letter.letter) && w.firstSound == letter.sound && w.stage <= 6 && w.isConcrete,
        ),
      );
    }
    final seen = <String>{};
    return [for (final w in out) if (w.hasPicture && seen.add(w.emoji!)) w];
  }

  LessonReward finish(ChildProfile p, Lesson l, List<ItemResult> results, {required int today, Random? rng}) {
    for (final r in results) {
      p.mastery.record(r.itemId, r.outcome, today);
    }
    final stars = starsFor([for (final r in results) r.outcome]);
    final before = p.lessonStars[l.id] ?? 0;
    final wasLastInWorld = l.index + 1 < curriculum.lessons.length && curriculum.lessons[l.index + 1].world != l.world;
    final worldOpened = before == 0 && wasLastInWorld && !p.unlockAll ? curriculum.lessons[l.index + 1].world : null;
    p.lessonStars[l.id] = max(before, stars);
    p.playCounts[l.id] = (p.playCounts[l.id] ?? 0) + 1;
    // The sticker is always a picture from this lesson, so the reward matches what was just learned.
    // When this lesson's pictures are all collected (or it has none, like a sight-word lesson),
    // the sticker comes from the nearest earlier lesson: still a word the child has learned.
    final pool = {for (final s in stickerPool) s};
    var fresh = <Word>[];
    for (var i = l.index; i >= 0 && fresh.isEmpty; i--) {
      fresh = lessonStickers(curriculum.lessons[i]).where((w) => pool.contains(w.emoji) && !p.stickers.contains(w.emoji)).toList();
    }
    Word? sticker;
    if (fresh.isNotEmpty) {
      sticker = fresh[(rng ?? Random()).nextInt(fresh.length)];
      p.stickers.add(sticker.emoji!);
    }
    return LessonReward(
      stars: stars,
      previousBest: before,
      sticker: sticker?.emoji,
      stickerWord: sticker?.audioId,
      newWorld: worldOpened,
    );
  }
}
