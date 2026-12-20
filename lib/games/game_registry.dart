import 'package:flutter/widgets.dart';

import 'game_base.dart';
import 'game_types.dart';
import 'letter_games.dart';
import 'pick_games.dart';
import 'round_spec.dart';
import 'trace_game.dart';
import 'word_games.dart';

/// Creates the widget for a round.
Widget buildGame(RoundSpec spec, {required RoundDone onDone, void Function(GameFeedback f)? onFeedback, Key? key}) {
  switch (spec.type) {
    case GameType.traceIt:
      return TraceGame(key: key, spec: spec, onDone: onDone, onFeedback: onFeedback);
    case GameType.letterSounds:
      return LetterSoundsGame(key: key, spec: spec, onDone: onDone, onFeedback: onFeedback);
    case GameType.balloonPop:
      return BalloonPopGame(key: key, spec: spec, onDone: onDone, onFeedback: onFeedback);
    case GameType.bigAndSmall:
      return BigAndSmallGame(key: key, spec: spec, onDone: onDone, onFeedback: onFeedback);
    case GameType.firstSound:
      return FirstSoundGame(key: key, spec: spec, onDone: onDone, onFeedback: onFeedback);
    case GameType.abcPath:
      return AbcPathGame(key: key, spec: spec, onDone: onDone, onFeedback: onFeedback);
    case GameType.pictureMatch:
      return PictureMatchGame(key: key, spec: spec, onDone: onDone, onFeedback: onFeedback);
    case GameType.memoryFlip:
      return MemoryFlipGame(key: key, spec: spec, onDone: onDone, onFeedback: onFeedback);
    case GameType.soundTrain:
      return SoundTrainGame(key: key, spec: spec, onDone: onDone, onFeedback: onFeedback);
    case GameType.buildWord:
      return BuildWordGame(key: key, spec: spec, onDone: onDone, onFeedback: onFeedback);
    case GameType.spellIt:
      return BuildWordGame(key: key, spec: spec, onDone: onDone, onFeedback: onFeedback, keyboard: true);
    case GameType.missingLetter:
      return MissingLetterGame(key: key, spec: spec, onDone: onDone, onFeedback: onFeedback);
    case GameType.rhymeTime:
      return RhymeTimeGame(key: key, spec: spec, onDone: onDone, onFeedback: onFeedback);
    case GameType.wordFishing:
      return WordFishingGame(key: key, spec: spec, onDone: onDone, onFeedback: onFeedback);
    case GameType.readAndPick:
      return ReadAndPickGame(key: key, spec: spec, onDone: onDone, onFeedback: onFeedback);
    case GameType.oddOneOut:
      return OddOneOutGame(key: key, spec: spec, onDone: onDone, onFeedback: onFeedback);
    case GameType.syllableDrum:
      return SyllableDrumGame(key: key, spec: spec, onDone: onDone, onFeedback: onFeedback);
    case GameType.sentenceBuilder:
      return SentenceBuilderGame(key: key, spec: spec, onDone: onDone, onFeedback: onFeedback);
  }
}
