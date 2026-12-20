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

  /// Number of choices for tap-the-answer games.
  int get choices => younger ? 3 : 4;

  /// Item ids this round covers.
  List<String> get itemIds => [
        for (final l in letters) l.id,
        for (final w in words) w.id,
        for (final s in sentences) s.id,
      ];

  @override
  String toString() => 'RoundSpec(${type.name}, L=${letters.map((l) => l.letter)}, W=${words.map((w) => w.word)}, S=${sentences.length})';
}
