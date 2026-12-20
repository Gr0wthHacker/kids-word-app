/// Every game type in Letterlark, with when it can be used.
library;

enum GameType {
  traceIt('Trace It', 'trace', minStage: 1, younger: true),
  letterSounds('Letter Sounds', 'letter_sounds', minStage: 1, younger: true),
  balloonPop('Balloon Pop', 'balloon_pop', minStage: 1, younger: true),
  bigAndSmall('Big and Small', 'big_small', minStage: 1, younger: true),
  firstSound('First Sound', 'first_sound', minStage: 1, younger: true),
  abcPath('ABC Path', 'abc_path', minStage: 1, younger: false),
  pictureMatch('Picture Match', 'picture_match', minStage: 1, younger: true),
  memoryFlip('Memory Flip', 'memory_flip', minStage: 3, younger: true),
  soundTrain('Sound Train', 'sound_train', minStage: 3, younger: true),
  buildWord('Build the Word', 'build_word', minStage: 3, younger: true),
  missingLetter('Missing Letter', 'missing_letter', minStage: 3, younger: false),
  rhymeTime('Rhyme Time', 'rhyme_time', minStage: 3, younger: true),
  wordFishing('Word Fishing', 'word_fishing', minStage: 3, younger: true),
  readAndPick('Read and Pick', 'read_pick', minStage: 4, younger: false),
  oddOneOut('Odd One Out', 'odd_rhyme', minStage: 4, younger: false),
  syllableDrum('Syllable Drum', 'syllable_drum', minStage: 4, younger: true),
  spellIt('Spell It', 'spell_it', minStage: 5, younger: false),
  sentenceBuilder('Sentence Builder', 'sentence_builder', minStage: 6, younger: false);

  const GameType(this.title, this.prompt, {required this.minStage, required this.younger});

  final String title;

  /// Prompt clip key, played as `p_` plus this key.
  final String prompt;
  final int minStage;

  /// Suitable for the younger (3-4) mode.
  final bool younger;
}
