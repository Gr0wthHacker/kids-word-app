/// Content models loaded from assets/content/*.json.
library;

/// One word in the word bank.
class Word {
  const Word({
    required this.word,
    required this.stage,
    required this.graphemes,
    required this.phonemes,
    required this.syllables,
    required this.category,
    this.patterns = const [],
    this.sight,
    this.rhyme,
    this.rime,
    this.firstSound,
    this.lastSound,
    this.vowel,
    this.emoji,
    this.synonymGroup,
    this.decodable = false,
    this.listenOnly = false,
    this.pluralOf,
  });

  factory Word.fromJson(Map<String, dynamic> j) => Word(
    word: j['word'] as String,
    stage: j['stage'] as int,
    graphemes: List<String>.from(j['graphemes'] as List? ?? const []),
    phonemes: List<String>.from(j['phonemes'] as List? ?? const []),
    syllables: j['syllables'] as int? ?? 1,
    category: j['category'] as String? ?? 'words',
    patterns: List<String>.from(j['patterns'] as List? ?? const []),
    sight: j['sight'] as String?,
    rhyme: j['rhyme'] as String?,
    rime: j['rime'] as String?,
    firstSound: j['first_sound'] as String?,
    lastSound: j['last_sound'] as String?,
    vowel: j['vowel'] as String?,
    emoji: j['emoji'] as String?,
    synonymGroup: j['syn'] as int?,
    decodable: j['decodable'] as bool? ?? false,
    listenOnly: j['listen_only'] as bool? ?? false,
    pluralOf: j['plural_of'] as String?,
  );

  final String word;
  final int stage;
  final List<String> graphemes;

  /// A picture of a thing a child can name on sight. Number keys, color swatches and shapes
  /// are abstract, so first-sound games never ask "what does this start with?" about them.
  bool get isConcrete => category != 'colors' && category != 'numbers' && category != 'shapes';
  final List<String> phonemes;
  final int syllables;
  final String category;
  final List<String> patterns;
  final String? sight;
  final String? rhyme;
  final String? rime;
  final String? firstSound;
  final String? lastSound;
  final String? vowel;
  final String? emoji;
  final int? synonymGroup;
  final bool decodable;
  final bool listenOnly;
  final String? pluralOf;

  bool get hasPicture => emoji != null;
  bool get isSight => sight != null;
  String get id => 'W:$word';

  /// How the word is written on screen (the pronoun I is always a capital).
  String get display => word == 'i' ? 'I' : word;
  String get audioId => 'w_${word.replaceAll("'", '')}';

  /// Letters, for tile games (apostrophes dropped).
  List<String> get letters => word.replaceAll("'", '').split('');

  /// True when two words should never be offered as competing choices.
  bool clashesWith(Word other) {
    if (other.word == word) return true;
    if (synonymGroup != null && synonymGroup == other.synonymGroup) return true;
    if (emoji != null && emoji == other.emoji) return true;
    if (pluralOf == other.word || other.pluralOf == word) return true;
    return false;
  }

  @override
  String toString() => 'Word($word)';
}

/// One letter of the alphabet with its teaching data.
class Letter {
  const Letter({
    required this.letter,
    required this.order,
    required this.stage,
    required this.sound,
    required this.keyword,
    this.keywordEmoji,
  });

  factory Letter.fromJson(Map<String, dynamic> j) => Letter(
    letter: j['letter'] as String,
    order: j['order'] as int,
    stage: j['stage'] as int,
    sound: j['sound'] as String,
    keyword: j['keyword'] as String,
    keywordEmoji: j['keyword_emoji'] as String?,
  );

  final String letter;

  /// Teaching order (s a t p i n ...).
  final int order;
  final int stage;

  /// Main sound as ARPAbet (matches Word.firstSound).
  final String sound;
  final String keyword;
  final String? keywordEmoji;

  String get upper => letter.toUpperCase();
  String get id => 'L:$letter';
  String get nameAudio => 'ln_$letter';
  String get soundAudio => 'ls_$letter';

  /// Whole sentences that name this letter ("Find the letter G!").
  String get findAudio => 'fl_$letter';
  String get balloonAudio => 'bp_$letter';
  String get firstLetterAudio => 'fs_$letter';
  String get startsWithAudio => 'sw_$letter';
  String get traceBigAudio => 'tb_$letter';
  String get traceLittleAudio => 'tl_$letter';

  /// The keyword's clip, for "as in apple".
  String get keywordAudio => 'w_$keyword';

  /// Alphabet position 0..25.
  int get alphabetIndex => letter.codeUnitAt(0) - 97;
}

/// A short decodable sentence with a picture.
class Sentence {
  const Sentence({
    required this.index,
    required this.text,
    required this.words,
    required this.picture,
    required this.emoji,
    required this.stage,
    required this.audio,
    this.templated = false,
  });

  factory Sentence.fromJson(int index, Map<String, dynamic> j) => Sentence(
    index: index,
    text: j['text'] as String,
    words: List<String>.from(j['words'] as List),
    picture: j['picture'] as String,
    emoji: j['emoji'] as String,
    stage: j['stage'] as int,
    audio: j['audio'] as String,
    templated: j['templated'] as bool? ?? false,
  );

  final int index;
  final String text;
  final List<String> words;
  final String picture;
  final String emoji;
  final int stage;
  final String audio;
  final bool templated;

  String get id => 'S:$index';
}

/// Converts an emoji string to its picture asset path.
String pictureAsset(String emoji) {
  final codes = emoji.runes.where((r) => r != 0xFE0F).map((r) => r.toRadixString(16).padLeft(4, '0')).join('_');
  return 'assets/pictures/$codes.webp';
}
