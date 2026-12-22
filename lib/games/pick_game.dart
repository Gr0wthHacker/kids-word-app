import 'package:material_ui/material_ui.dart';

import '../ui/theme.dart';
import '../ui/widgets/common.dart';
import '../audio/audio_service.dart';
import 'game_base.dart';
import 'pick_stages.dart';

export 'pick_stages.dart' show PickStage;

/// One answer choice in a tap-the-answer game.
class Choice {
  Choice({
    required this.key,
    required this.label,
    required this.build,
    required this.correct,
    this.tapClip,
    this.color = Colors.white,
  });
  final String key;
  final String label;
  final Widget Function(double size) build;
  final bool correct;

  /// Clip played when the child taps this choice (e.g. the word on a picture).
  final String? tapClip;
  final Color color;
}

/// Base for games where the child taps one right answer among choices, once per step.
abstract class PickGameState<T extends GameWidget> extends GameState<T> {
  List<Choice> choices = [];
  final Set<String> wrongKeys = {};
  String? correctKey;
  int wobble = 0;

  /// The choice being named right now (see [nameChoices]).
  String? speakingKey;
  int _naming = 0;

  /// Plays [lead], then names each choice in screen order, lighting it up as it is said.
  Future<void> nameChoices(List<String> lead) async {
    final token = ++_naming;
    await audio.voices(lead);
    for (final ch in choices) {
      if (!mounted || token != _naming || correctKey != null) break;
      if (ch.tapClip == null) continue;
      setState(() => speakingKey = ch.key);
      await audio.voice(ch.tapClip!);
      await Future<void>.delayed(const Duration(milliseconds: 150));
    }
    if (mounted && token == _naming) {
      setState(() => speakingKey = null);
      if (demoing) audio.voice('p_show_me');
    }
  }

  /// Builds the choices for the current step (shuffled by the caller).
  List<Choice> makeChoices();

  /// Clips to play at step start: usually the instruction then the target.
  List<String> promptClips();

  /// Item ids this step practises.
  List<String> stepItems();

  /// Optional content shown above the choices.
  Widget? header(BoxConstraints c) => null;

  /// Clips played after a correct answer, before praise.
  List<String> afterCorrect() => const [];

  /// Whether to say the instruction (only on the first step).
  bool get instructionOnFirstStepOnly => true;

  @override
  void setupStep() {
    choices = makeChoices()..shuffle(rng);
    wrongKeys.clear();
    correctKey = null;
  }

  @override
  void onStepStart() => say(promptClips());

  void replay() => say(promptClips());

  @override
  List<String> retryClips() => promptClips().where((c) => !c.startsWith('p_')).toList();

  @override
  void debugAct(bool correct) {
    if (correct) {
      onTap(choices.firstWhere((c) => c.correct));
    } else {
      final w = choices.where((c) => !c.correct && !wrongKeys.contains(c.key));
      w.isEmpty ? miss() : onTap(w.first);
    }
  }

  void onTap(Choice c) {
    if (busy || correctKey != null) return;
    if (speakingKey != null) {
      _naming++;
      speakingKey = null;
    }
    if (c.correct) {
      // Each scene has its own sound as the answer moves: a chomp, a hop, a key turning.
      final scene = switch (stage) {
        PickStage.mailbox => Sfx.flip,
        PickStage.monster => Sfx.chomp,
        PickStage.photos => Sfx.snap,
        PickStage.pond => Sfx.boing,
        PickStage.keys => Sfx.unlock,
        PickStage.gifts => Sfx.pop,
        PickStage.pen => Sfx.whoosh,
        PickStage.cards => null,
      };
      if (scene != null) audio.sfx(scene);
      setState(() => correctKey = c.key);
      final after = afterCorrect();
      hit(stepItems(), sayAfter: [if (c.tapClip != null && !after.contains(c.tapClip)) c.tapClip!, ...after]);
    } else {
      setState(() {
        wrongKeys.add(c.key);
        wobble++;
      });
      miss(said: c.tapClip);
    }
  }

  ChoiceState stateOf(Choice c) {
    if (correctKey == c.key) return ChoiceState.correct;
    if (wrongKeys.contains(c.key)) return ChoiceState.disabled;
    if (showHint && c.correct) return ChoiceState.hint;
    return ChoiceState.idle;
  }

  /// The scene this game plays in; see [PickStage].
  PickStage get stage => PickStage.cards;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) => Column(
        children: [
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [SpeakerButton(onTap: replay)]),
          const SizedBox(height: 6),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: PickBoard(host: this, header: header(c)),
            ),
          ),
        ],
      ),
    );
  }
}

Widget letterFace(String text, double size, {Color color = LarkColors.ink}) => Text(
  text,
  style: TextStyle(
    fontFamily: LarkText.body,
    fontWeight: FontWeight.w700,
    fontSize: size * 0.55,
    color: color,
    height: 1,
  ),
);
