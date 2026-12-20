import '../content/content_repository.dart';
import '../content/models.dart';

/// What a lesson teaches.
enum LessonKind { letters, letterReview, pattern, sight, sentences }

/// A world on the map.
class World {
  const World(this.index, this.name, this.minStage, this.maxStage, this.theme);
  final int index;
  final String name;
  final int minStage;
  final int maxStage;

  /// Scene theme key used by the map and backgrounds.
  final String theme;
}

const List<World> kWorlds = [
  World(0, 'Meadow', 1, 2, 'meadow'),
  World(1, 'Pond', 3, 4, 'pond'),
  World(2, 'Forest', 5, 6, 'forest'),
  World(3, 'Hills', 7, 8, 'hills'),
  World(4, 'Beach', 9, 10, 'beach'),
  World(5, 'Sky', 11, 12, 'sky'),
];

World worldForStage(int stage) => kWorlds.firstWhere((w) => stage >= w.minStage && stage <= w.maxStage);

/// One lesson stone on the map.
class Lesson {
  const Lesson({
    required this.id,
    required this.index,
    required this.world,
    required this.stage,
    required this.kind,
    required this.title,
    this.letters = const [],
    this.words = const [],
    this.sentences = const [],
    this.pattern,
  });

  final String id;

  /// Position in the whole curriculum (0-based).
  final int index;
  final int world;
  final int stage;
  final LessonKind kind;

  /// Short label shown on the lesson stone (letters or a sample word).
  final String title;
  final List<Letter> letters;
  final List<Word> words;
  final List<Sentence> sentences;
  final String? pattern;

  bool get isLetterLesson => kind == LessonKind.letters || kind == LessonKind.letterReview;
}

const List<List<String>> _letterGroups = [
  ['s', 'a', 't'],
  ['p', 'i', 'n'],
  ['*'],
  ['m', 'd'],
  ['g', 'o'],
  ['c', 'k'],
  ['*'],
  ['e', 'u'],
  ['r', 'h'],
  ['b', 'f'],
  ['*'],
  ['l', 'j'],
  ['v', 'w'],
  ['x', 'y'],
  ['z', 'q'],
  ['*'],
];

/// Pattern order within each stage.
const Map<int, List<String>> kStagePatterns = {
  3: ['cvc_a', 'cvc_i'],
  4: ['cvc_o', 'cvc_u', 'cvc_e', 'cvc_extra'],
  5: ['digraph_sh', 'digraph_ch', 'digraph_th', 'digraph_wh', 'digraph_ck', 'digraph_ng', 'double'],
  6: ['blend_l', 'blend_r', 'blend_s', 'blend_tw', 'blend_more'],
  7: ['final_blend', 'suffix_s'],
  8: ['magic_a', 'magic_i', 'magic_o', 'magic_u', 'magic_e', 'magic_more'],
  9: ['team_ai', 'team_ay', 'team_ee', 'team_ea', 'team_oa', 'team_ow_long', 'team_igh', 'team_y_long_i', 'team_more'],
  10: ['r_ar', 'r_or', 'r_er', 'r_ir', 'r_ur', 'r_more'],
  11: ['oo_long', 'oo_short', 'ou', 'ow_cow', 'oi', 'oy', 'aw', 'au', 'other_more', 'ing'],
  12: ['two_syllable', 'compound', 'ed_suffix'],
};

const Map<String, String> kSightForStage = {
  'pre_primer': '3',
  'primer': '5',
  'nouns': '6',
  'first': '7',
  'second': '9',
  'third': '11',
};

/// Builds the full ordered curriculum from content. Deterministic for a given content set.
class Curriculum {
  Curriculum(this.content) {
    _build();
  }

  final ContentRepository content;
  final List<Lesson> lessons = [];

  static const int wordsPerLesson = 8;
  static const int sightPerLesson = 6;
  static const int sentencesPerLesson = 6;

  List<Lesson> lessonsInWorld(int world) => lessons.where((l) => l.world == world).toList();

  Lesson? byId(String id) {
    for (final l in lessons) {
      if (l.id == id) return l;
    }
    return null;
  }

  void _add(
    LessonKind kind,
    int stage,
    String id,
    String title, {
    List<Letter> letters = const [],
    List<Word> words = const [],
    List<Sentence> sentences = const [],
    String? pattern,
  }) {
    lessons.add(
      Lesson(
        id: id,
        index: lessons.length,
        world: worldForStage(stage).index,
        stage: stage,
        kind: kind,
        title: title,
        letters: letters,
        words: words,
        sentences: sentences,
        pattern: pattern,
      ),
    );
  }

  void _build() {
    // Meadow: letters
    final taught = <Letter>[];
    var reviewN = 0;
    for (final g in _letterGroups) {
      if (g.first == '*') {
        reviewN++;
        final recent = taught.length > 8 ? taught.sublist(taught.length - 8) : List<Letter>.of(taught);
        _add(LessonKind.letterReview, taught.length <= 6 ? 1 : 2, 'LR$reviewN', 'ABC', letters: recent);
        continue;
      }
      final ls = [for (final c in g) content.letter(c)];
      taught.addAll(ls);
      _add(LessonKind.letters, ls.first.stage, 'L${g.join()}', g.join(' '), letters: ls);
    }

    // Sight words by Dolch level, consumed in stage order.
    final sightQueues = <int, List<Word>>{};
    for (final w in content.words.where((w) => w.isSight)) {
      final s = int.parse(kSightForStage[w.sight] ?? '12');
      (sightQueues[s] ??= []).add(w);
    }
    for (final q in sightQueues.values) {
      q.sort((a, b) => a.word.compareTo(b.word));
    }
    final pendingSight = <Word>[];

    for (var stage = 3; stage <= 12; stage++) {
      pendingSight.addAll(sightQueues[stage] ?? const []);
      var sinceSight = 0;
      for (final p in kStagePatterns[stage] ?? const <String>[]) {
        final ws = content.byPattern(p).where((w) => w.stage == stage && w.decodable).toList()
          ..sort((a, b) {
            // picture words first, then shorter, then alphabetical: easier first
            final pa = a.hasPicture ? 0 : 1, pb = b.hasPicture ? 0 : 1;
            if (pa != pb) return pa.compareTo(pb);
            final la = a.word.length.compareTo(b.word.length);
            return la != 0 ? la : a.word.compareTo(b.word);
          });
        if (ws.length < 3) continue;
        final chunks = _chunk(ws, wordsPerLesson);
        for (var i = 0; i < chunks.length; i++) {
          final c = chunks[i];
          _add(LessonKind.pattern, stage, 'P$p-${i + 1}', _patternTitle(p, c), words: c, pattern: p);
          sinceSight++;
          if (sinceSight >= 3 && pendingSight.length >= sightPerLesson) {
            final s = pendingSight.take(sightPerLesson).toList();
            pendingSight.removeRange(0, sightPerLesson);
            _add(LessonKind.sight, stage, 'W${s.first.word}-$stage', s.first.word, words: s);
            sinceSight = 0;
          }
        }
      }
      // Leftover sight words for this stage
      while (pendingSight.length >= sightPerLesson ~/ 2 && (stage % 2 == 0 || stage == 12)) {
        final n = pendingSight.length < sightPerLesson ? pendingSight.length : sightPerLesson;
        final s = pendingSight.take(n).toList();
        pendingSight.removeRange(0, n);
        _add(LessonKind.sight, stage, 'W${s.first.word}-$stage', s.first.word, words: s);
      }
      // Sentence lessons at the end of each world from Forest on.
      if (stage >= 6 && stage.isEven) {
        final world = worldForStage(stage);
        final ss = content.sentences.where((s) => s.stage >= world.minStage && s.stage <= world.maxStage).toList();
        if (stage == 6) ss.addAll(content.sentences.where((s) => s.stage < 6));
        ss.sort((a, b) {
          final t = (a.templated ? 1 : 0).compareTo(b.templated ? 1 : 0);
          return t != 0 ? t : a.words.length.compareTo(b.words.length);
        });
        final chunks = _chunk(ss, sentencesPerLesson);
        for (var i = 0; i < chunks.length; i++) {
          _add(LessonKind.sentences, stage, 'S$stage-${i + 1}', chunks[i].first.words.first, sentences: chunks[i]);
        }
      }
    }
  }

  static List<List<T>> _chunk<T>(List<T> items, int size) {
    final out = <List<T>>[];
    for (var i = 0; i < items.length; i += size) {
      out.add(items.sublist(i, i + size > items.length ? items.length : i + size));
    }
    if (out.length > 1 && out.last.length < (size + 1) ~/ 2) {
      final last = out.removeLast();
      out.last = [...out.last, ...last];
    }
    return out;
  }

  static String _patternTitle(String pattern, List<Word> words) {
    final pic = words.firstWhere((w) => w.hasPicture, orElse: () => words.first);
    return pic.word;
  }
}
