import 'package:material_ui/material_ui.dart';

import '../content/models.dart';
import '../ui/theme.dart';
import '../ui/widgets/common.dart';
import 'game_base.dart';
import 'phonics_audio.dart';
import 'pick_game.dart';

// ---------------------------------------------------------------- Letter Sounds
class LetterSoundsGame extends GameWidget {
  const LetterSoundsGame({super.key, required super.spec, required super.onDone, super.onFeedback});
  @override
  State<LetterSoundsGame> createState() => _LetterSoundsState();
}

class _LetterSoundsState extends PickGameState<LetterSoundsGame> {
  @override
  PickStage get stage => PickStage.mailbox;
  Letter get target => widget.spec.letters[step];
  @override
  int get stepCount => widget.spec.letters.length;
  @override
  List<String> stepItems() => [target.id];
  @override
  // Younger children look for the letter by its name; older ones match the sound.
  List<String> promptClips() =>
      widget.spec.younger ? [target.findAudio] : [if (sayInstruction) 'p_letter_sounds', target.soundAudio];
  @override
  List<String> afterCorrect() => [target.nameAudio, 'p_this_letter_says', target.soundAudio, 'p_as_in', target.keywordAudio];
  @override
  List<Choice> makeChoices() {
    final ds = services.content.letterDistractors(
      target,
      widget.spec.choices - 1,
      rng,
      pool: widget.spec.letterPool,
      allowLookAlikes: !widget.spec.younger,
    );
    return [
      for (final l in [target, ...ds])
        Choice(
          key: l.letter,
          label: 'Letter ${l.upper}',
          correct: l == target,
          color: LarkColors.tiles[l.alphabetIndex % LarkColors.tiles.length],
          build: (s) => letterFace(caseOf(l.letter, widget.spec.upperFirst), s, color: Colors.white),
        ),
    ];
  }
}

// ---------------------------------------------------------------- First Sound
class FirstSoundGame extends GameWidget {
  const FirstSoundGame({super.key, required super.spec, required super.onDone, super.onFeedback});
  @override
  State<FirstSoundGame> createState() => _FirstSoundState();
}

class _FirstSoundState extends PickGameState<FirstSoundGame> {
  @override
  PickStage get stage => PickStage.monster;
  Word get target => widget.spec.words[step];
  @override
  int get stepCount => widget.spec.words.length;
  @override
  List<String> stepItems() => [target.id, if (widget.spec.letters.length > step) widget.spec.letters[step].id];
  /// The letter the word starts with, when its first sound is one letter (not "sh" or "ch").
  Letter? get firstLetter {
    final g = target.graphemes.isEmpty ? target.word[0] : target.graphemes.first;
    if (g.length != 1) return null;
    for (final l in services.content.alphabet) {
      if (l.letter == g.toLowerCase()) return l;
    }
    return null;
  }

  @override
  List<String> promptClips() {
    final l = firstLetter;
    if (l != null) return [l.firstLetterAudio];
    return [if (sayInstruction) 'p_first_sound', firstSoundClip(target)];
  }

  @override
  List<String> afterCorrect() {
    final l = firstLetter;
    if (l != null) return [target.audioId, l.startsWithAudio];
    return [target.audioId, 'p_starts_with', firstSoundClip(target)];
  }
  @override
  Widget? header(BoxConstraints c) {
    final g = target.graphemes.isEmpty ? target.word[0] : target.graphemes.first;
    return LetterTile(
      caseOf(g, widget.spec.upperFirst),
      size: (c.maxHeight * 0.18).clamp(56, 110),
      color: LarkColors.berry,
    );
  }

  @override
  List<Choice> makeChoices() {
    final ds = services.content.pictureDistractors(
      target,
      widget.spec.choices - 1,
      rng,
      differentFirstSound: true,
      maxStage: 6,
    );
    return [
      for (final w in [target, ...ds])
        Choice(
          key: w.word,
          label: w.word,
          correct: w == target,
          tapClip: w.audioId,
          build: (s) => Picture(w.emoji!, size: s * 0.72, label: w.word),
        ),
    ];
  }
}

// ---------------------------------------------------------------- Picture Match
class PictureMatchGame extends GameWidget {
  const PictureMatchGame({super.key, required super.spec, required super.onDone, super.onFeedback});
  @override
  State<PictureMatchGame> createState() => _PictureMatchState();
}

class _PictureMatchState extends PickGameState<PictureMatchGame> {
  @override
  PickStage get stage => PickStage.photos;
  Word get target => widget.spec.words[step];
  @override
  int get stepCount => widget.spec.words.length;
  @override
  List<String> stepItems() => [target.id];
  @override
  List<String> promptClips() =>
      widget.spec.younger ? ['p_find_the', target.audioId] : [if (step == 0) 'p_picture_match', target.audioId];
  @override
  Widget? header(BoxConstraints c) =>
      widget.spec.younger ? null : WordText(target.display, size: (c.maxHeight * 0.1).clamp(36, 72));
  @override
  List<Choice> makeChoices() {
    final ds = services.content.pictureDistractors(target, widget.spec.choices - 1, rng, maxStage: 12);
    return [
      for (final w in [target, ...ds])
        Choice(
          key: w.word,
          label: w.word,
          correct: w == target,
          tapClip: w.audioId,
          build: (s) => Picture(w.emoji!, size: s * 0.72, label: w.word),
        ),
    ];
  }
}

// ---------------------------------------------------------------- Rhyme Time
class RhymeTimeGame extends GameWidget {
  const RhymeTimeGame({super.key, required super.spec, required super.onDone, super.onFeedback});
  @override
  State<RhymeTimeGame> createState() => _RhymeTimeState();
}

class _RhymeTimeState extends PickGameState<RhymeTimeGame> {
  @override
  PickStage get stage => PickStage.pond;
  Word get target => widget.spec.words[step];
  late Word rhyme;
  @override
  int get stepCount => widget.spec.words.length;
  @override
  List<String> stepItems() => [target.id];
  @override
  List<String> promptClips() => [if (sayInstruction) 'p_rhyme_time', target.audioId];
  @override
  List<String> afterCorrect() => [rhyme.audioId, 'p_rhymes_with', target.audioId];
  @override
  Widget? header(BoxConstraints c) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Picture(target.emoji!, size: (c.maxHeight * 0.2).clamp(72, 160), label: target.word),
      if (!widget.spec.younger) WordText(target.display, size: (c.maxHeight * 0.06).clamp(28, 48)),
    ],
  );
  @override
  List<Choice> makeChoices() {
    final rhymes = services.content.rhymesOf(target).where((w) => w.hasPicture && w.isConcrete && !w.clashesWith(target)).toList()
      ..shuffle(rng);
    rhyme = rhymes.first;
    final ds = services.content
        .pictureDistractors(target, widget.spec.choices - 1, rng, differentRhyme: true, maxStage: 12)
        .where((w) => !w.clashesWith(rhyme) && w.rhyme != rhyme.rhyme)
        .toList();
    return [
      for (final w in [rhyme, ...ds])
        Choice(
          key: w.word,
          label: w.word,
          correct: w == rhyme,
          tapClip: w.audioId,
          build: (s) => Picture(w.emoji!, size: s * 0.72, label: w.word),
        ),
    ];
  }
}

// ---------------------------------------------------------------- Read and Pick
class ReadAndPickGame extends GameWidget {
  const ReadAndPickGame({super.key, required super.spec, required super.onDone, super.onFeedback});
  @override
  State<ReadAndPickGame> createState() => _ReadAndPickState();
}

class _ReadAndPickState extends PickGameState<ReadAndPickGame> {
  @override
  PickStage get stage => PickStage.gifts;
  bool get sentences => widget.spec.sentences.isNotEmpty;
  @override
  int get stepCount => sentences ? widget.spec.sentences.length : widget.spec.words.length;
  @override
  List<String> stepItems() => [sentences ? widget.spec.sentences[step].id : widget.spec.words[step].id];
  @override
  List<String> promptClips() => [if (sayInstruction) 'p_read_pick'];
  @override
  List<String> afterCorrect() => [sentences ? widget.spec.sentences[step].audio : widget.spec.words[step].audioId];
  @override
  void replay() {
    // After two misses the speaker reads it aloud as help.
    if (showHint) {
      audio.voice(afterCorrect().first);
    } else {
      say(['p_read_pick']);
    }
  }

  @override
  Widget? header(BoxConstraints c) {
    if (!sentences) return WordText(widget.spec.words[step].display, size: (c.maxHeight * 0.12).clamp(40, 96));
    final s = widget.spec.sentences[step];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 10,
        runSpacing: 6,
        children: [
          for (var i = 0; i < s.words.length; i++)
            GestureDetector(
              onTap: () {
                final word = services.content.word(s.words[i].toLowerCase());
                if (word != null) audio.voice(word.audioId);
              },
              // The last word carries the end mark so it never wraps onto a line alone.
              child: WordText(
                i == s.words.length - 1 ? '${s.words[i]}${s.text.substring(s.text.length - 1)}' : s.words[i],
                size: (c.maxHeight * 0.075).clamp(28, 56),
              ),
            ),
        ],
      ),
    );
  }

  @override
  List<Choice> makeChoices() {
    if (!sentences) {
      final target = widget.spec.words[step];
      final ds = services.content.pictureDistractors(target, widget.spec.choices - 1, rng, maxStage: 12);
      return [
        for (final w in [target, ...ds])
          Choice(
            key: w.word,
            label: 'Picture ${w == target ? 1 : ds.indexOf(w) + 2}',
            correct: w == target,
            build: (s) => Picture(w.emoji!, size: s * 0.72),
          ),
      ];
    }
    final s = widget.spec.sentences[step];
    final target = services.content.word(s.picture);
    final pool = target != null
        ? services.content.pictureDistractors(target, 6, rng, maxStage: 12)
        : services.content.pictureWords.take(6).toList();
    final ds = pool
        .where((w) => w.emoji != s.emoji && !s.words.map((x) => x.toLowerCase()).contains(w.word))
        .take(widget.spec.choices - 1);
    return [
      Choice(
        key: 'target',
        label: 'Picture 1',
        correct: true,
        build: (sz) => Picture(s.emoji, size: sz * 0.72),
      ),
      for (final w in ds)
        Choice(
          key: w.word,
          label: 'Picture',
          correct: false,
          build: (sz) => Picture(w.emoji!, size: sz * 0.72),
        ),
    ];
  }
}

// ---------------------------------------------------------------- Missing Letter
class MissingLetterGame extends GameWidget {
  const MissingLetterGame({super.key, required super.spec, required super.onDone, super.onFeedback});
  @override
  State<MissingLetterGame> createState() => _MissingLetterState();
}

class _MissingLetterState extends PickGameState<MissingLetterGame> {
  @override
  PickStage get stage => PickStage.keys;
  Word get target => widget.spec.words[step];
  late int gap;
  @override
  int get stepCount => widget.spec.words.length;
  @override
  List<String> stepItems() => [target.id];
  @override
  List<String> promptClips() => [if (sayInstruction) 'p_missing_letter', target.audioId];
  @override
  List<String> afterCorrect() => [target.audioId];

  @override
  Widget? header(BoxConstraints c) {
    final letters = target.letters;
    final size = (c.maxHeight * 0.11).clamp(44, 84).toDouble();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (target.hasPicture) Picture(target.emoji!, size: size * 1.4, label: target.word),
        const SizedBox(height: 8),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < letters.length; i++)
              Padding(
                padding: const EdgeInsets.all(3),
                child: i == gap && correctKey == null
                    ? Container(
                        width: size * 0.8,
                        height: size,
                        decoration: BoxDecoration(
                          border: Border(bottom: BorderSide(color: LarkColors.berry, width: 5)),
                        ),
                      )
                    : Text(
                        letters[i],
                        style: TextStyle(
                          fontFamily: LarkText.body,
                          fontSize: size,
                          fontWeight: FontWeight.w700,
                          color: i == gap ? LarkColors.good : LarkColors.ink,
                        ),
                      ),
              ),
          ],
        ),
      ],
    );
  }

  @override
  List<Choice> makeChoices() {
    final letters = target.letters;
    // Prefer the vowel for CVC words; otherwise a random position.
    final vowels = [
      for (var i = 0; i < letters.length; i++)
        if ('aeiou'.contains(letters[i])) i,
    ];
    gap = (vowels.isNotEmpty && rng.nextDouble() < 0.6)
        ? vowels[rng.nextInt(vowels.length)]
        : rng.nextInt(letters.length);
    final right = letters[gap];
    final pool = 'aeiou'.contains(right) ? 'aeiou'.split('') : 'bcdfghjklmnprstvwz'.split('');
    final wrong = pool.where((x) => x != right && !_makesWord(letters, gap, x)).toList()..shuffle(rng);
    return [
      for (final l in [right, ...wrong.take(widget.spec.choices - 1)])
        Choice(
          key: l,
          label: 'Letter $l',
          correct: l == right,
          color: LarkColors.tiles[(l.codeUnitAt(0) - 97) % LarkColors.tiles.length],
          build: (s) => letterFace(l, s, color: Colors.white),
        ),
    ];
  }

  /// A wrong letter must not also spell a real word (c_t: "cot" would also be right).
  bool _makesWord(List<String> letters, int at, String x) {
    final w = [...letters]..[at] = x;
    return services.content.word(w.join()) != null;
  }
}

// ---------------------------------------------------------------- Odd One Out
class OddOneOutGame extends GameWidget {
  const OddOneOutGame({super.key, required super.spec, required super.onDone, super.onFeedback});
  @override
  State<OddOneOutGame> createState() => _OddOneOutState();
}

class _OddOneOutState extends PickGameState<OddOneOutGame> {
  @override
  PickStage get stage => PickStage.pen;
  Word get target => widget.spec.words[step];
  late Word odd;
  late List<Word> group;
  @override
  int get stepCount => widget.spec.words.length;
  @override
  List<String> stepItems() => [target.id];
  @override
  List<String> promptClips() => [if (sayInstruction) 'p_odd_rhyme', for (final c in choices) c.tapClip!];

  // Name each picture while it lights up, so the child knows which word goes with which picture.
  @override
  void onStepStart() => nameChoices([if (sayInstruction) 'p_odd_rhyme']);
  @override
  void replay() => nameChoices(const []);
  @override
  List<String> afterCorrect() => [odd.audioId];
  @override
  List<Choice> makeChoices() {
    final rhymes = services.content.rhymesOf(target).where((w) => w.hasPicture && w.isConcrete && !w.clashesWith(target)).toList()
      ..shuffle(rng);
    group = [target];
    for (final r in rhymes) {
      if (group.length >= 3) break;
      if (!group.any(r.clashesWith)) group.add(r);
    }
    odd = services.content.pictureDistractors(target, 1, rng, differentRhyme: true, maxStage: 12).first;
    return [
      for (final w in [...group, odd])
        Choice(
          key: w.word,
          label: w.word,
          correct: w == odd,
          tapClip: w.audioId,
          build: (s) => Picture(w.emoji!, size: s * 0.72, label: w.word),
        ),
    ];
  }
}
