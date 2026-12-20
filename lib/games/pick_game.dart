import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../ui/theme.dart';
import '../ui/widgets/common.dart';
import 'game_base.dart';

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

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final head = header(c);
        final n = max(1, choices.length);
        final wide = c.maxWidth > c.maxHeight;
        final perRow = max(1, wide ? n : (n <= 3 ? n : 2));
        final rows = (n / perRow).ceil();
        final availH = c.maxHeight * (head == null ? 0.78 : 0.5);
        final size = min(min((c.maxWidth - 24.0 * (perRow + 1)) / perRow, (availH - 24.0 * rows) / rows), 220.0);
        return Column(
          children: [
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [SpeakerButton(onTap: replay)],
            ),
            if (head != null) Expanded(flex: 4, child: Center(child: head)),
            Expanded(
              flex: 5,
              child: Center(
                child: Wobble(
                  trigger: wobble,
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 20,
                    runSpacing: 20,
                    children: [
                      for (final ch in choices)
                        ChoiceCard(
                          key: ValueKey('choice-${ch.key}'),
                          size: Size.square(size),
                          color: ch.color,
                          state: stateOf(ch),
                          semanticLabel: ch.label,
                          speaking: speakingKey == ch.key,
                          onTap: () => onTap(ch),
                          child: ch.build(size),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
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
