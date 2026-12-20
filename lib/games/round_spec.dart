import '../content/models.dart';
import 'game_types.dart';

/// Everything a game needs for one round.
class RoundSpec {
  RoundSpec({
    required this.type,
    required this.seed,
    required this.younger,
    this.letters = const [],
    this.words = const [],
    this.sentences = const [],
    this.letterPool = const [],
    this.wordPool = const [],
    this.upperFirst = false,
    this.demo = false,
  });

  final GameType type;
  final int seed;

  /// Younger mode: fewer choices, more help.
  final bool younger;

  /// Target letters for letter games.
  final List<Letter> letters;

  /// Target words for word games.
  final List<Word> words;

  /// Target sentences for sentence games.
  final List<Sentence> sentences;

  /// Letters the child has met so far (for distractors).
  final List<Letter> letterPool;

  /// Words of the lesson and review (for distractors and memory).
  final List<Word> wordPool;

  /// Show uppercase letters first.
  final bool upperFirst;

  /// First time this child plays this game: the first step shows where to tap.
  final bool demo;

  RoundSpec withDemo(bool demo) => RoundSpec(
    type: type,
    seed: seed,
    younger: younger,
    letters: letters,
    words: words,
    sentences: sentences,
    letterPool: letterPool,
    wordPool: wordPool,
    upperFirst: upperFirst,
    demo: demo,
  );

  /// Number of choices for tap-the-answer games.
  int get choices => younger ? 3 : 4;

  /// Item ids this round covers.
  List<String> get itemIds => [
    for (final l in letters) l.id,
    for (final w in words) w.id,
    for (final s in sentences) s.id,
  ];

  @override
  String toString() =>
      'RoundSpec(${type.name}, L=${letters.map((l) => l.letter)}, W=${words.map((w) => w.word)}, S=${sentences.length})';
}
