import 'dart:math';

import '../content/content_repository.dart';
import '../data/profile.dart';
import '../games/game_base.dart';
import 'curriculum.dart';
import 'mastery.dart';

/// Outcome of finishing a lesson.
class LessonReward {
  const LessonReward({required this.stars, required this.previousBest, this.sticker, this.newWorld});
  final int stars;
  final int previousBest;
  final String? sticker;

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
    final remaining = stickerPool.where((s) => !p.stickers.contains(s)).toList();
    String? sticker;
    if (remaining.isNotEmpty) {
      sticker = remaining[(rng ?? Random()).nextInt(remaining.length)];
      p.stickers.add(sticker);
    }
    return LessonReward(stars: stars, previousBest: before, sticker: sticker, newWorld: worldOpened);
  }
}
