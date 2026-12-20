import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_services.dart';
import '../../audio/audio_service.dart';
import '../../data/profile.dart';
import '../../games/game_base.dart';
import '../../games/game_registry.dart';
import '../../games/round_spec.dart';
import '../../learning/curriculum.dart';
import '../../learning/mastery.dart';
import '../theme.dart';
import '../widgets/effects.dart';
import '../widgets/lark.dart';
import '../widgets/scene.dart';
import 'lesson_complete.dart';

/// Plays one lesson: a run of rounds, each a different game.
class LessonScreen extends StatefulWidget {
  const LessonScreen({super.key, required this.profile, required this.lesson, this.rounds});
  final ChildProfile profile;
  final Lesson lesson;

  /// For tests: fixed rounds instead of building them.
  final List<RoundSpec>? rounds;

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> with WidgetsBindingObserver {
  late final AppServices s = AppScope.read(context);
  late List<RoundSpec> rounds;
  late final DateTime started = s.clock();
  final List<ItemResult> results = [];
  int round = 0;
  LarkMood mood = LarkMood.idle;
  Celebration? effect;
  int effectSeed = 0;
  late final Random rng = s.random();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    rounds =
        widget.rounds ??
        s.builder.build(
          widget.lesson,
          mastery: widget.profile.mastery,
          younger: widget.profile.younger,
          upperFirst: widget.profile.settings.upperFirst,
          today: epochDay(s.clock()),
          rng: rng,
        );
    // The first round of a game this child has never played opens with a demo.
    final shown = <String>{};
    rounds = [
      for (final r in rounds) r.withDemo(!widget.profile.seenGames.contains(r.type.name) && shown.add(r.type.name)),
    ];
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      s.audio.pauseAll();
    } else if (state == AppLifecycleState.resumed) {
      s.audio.resumeMusic();
    }
  }

  void _feedback(GameFeedback f) {
    if (!mounted) return;
    setState(() {
      switch (f) {
        case GameFeedback.correct:
          mood = [LarkMood.cheer, LarkMood.dance, LarkMood.hop, LarkMood.spin][rng.nextInt(4)];
          effect = Celebration.values[rng.nextInt(Celebration.values.length)];
          effectSeed++;
        case GameFeedback.wrong:
          mood = LarkMood.think;
        case GameFeedback.hint:
          mood = LarkMood.point;
        case GameFeedback.stepDone:
          mood = LarkMood.cheer;
      }
    });
  }

  Future<void> _roundDone(List<ItemResult> r) async {
    results.addAll(r);
    widget.profile.seenGames.add(rounds[round].type.name);
    if (round + 1 < rounds.length) {
      s.audio.sfx(Sfx.whoosh);
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      setState(() {
        round++;
        mood = LarkMood.idle;
      });
      return;
    }
    await _finish();
  }

  Future<void> _finish() async {
    final p = widget.profile;
    final today = epochDay(s.clock());
    final reward = s.progress.finish(p, widget.lesson, results, today: today, rng: rng);
    final minutes = max(1, s.clock().difference(started).inSeconds ~/ 60);
    p.addMinutes(today, minutes);
    await s.store.save();
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => LessonCompleteScreen(profile: p, lesson: widget.lesson, reward: reward),
      ),
    );
  }

  Future<void> _quit() async {
    final leave = await showDialog<bool>(context: context, builder: (_) => const _QuitDialog());
    if (leave == true && mounted) {
      await s.audio.stopVoice();
      // Partial practice still counts toward mastery, without stars.
      final today = epochDay(s.clock());
      for (final r in results) {
        widget.profile.mastery.record(r.itemId, r.outcome, today);
      }
      widget.profile.addMinutes(today, max(1, s.clock().difference(started).inSeconds ~/ 60));
      await s.store.save();
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final spec = rounds[round];
    final rm = s.store.settings.reduceMotion;
    final left = s.store.settings.leftHanded;
    final lark = Lark(
      size: 84,
      mood: mood,
      color: widget.profile.larkColor,
      hat: LarkHat.values.firstWhere((h) => h.name == widget.profile.hat, orElse: () => LarkHat.none),
      reduceMotion: rm,
      onTap: () => s.audio.voice('p_${spec.type.prompt}'),
      semanticLabel: 'Lark. Tap to hear what to do.',
    );
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _quit();
      },
      child: Scaffold(
        body: SceneBackground(
          theme: kWorlds[widget.lesson.world].theme,
          child: SafeArea(
            child: Stack(
              children: [
                Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: Row(
                        children: [
                          IconButton.filled(
                            key: const Key('quit-lesson'),
                            tooltip: 'Stop',
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: LarkColors.ink,
                              minimumSize: const Size(52, 52),
                            ),
                            onPressed: _quit,
                            icon: const Icon(Icons.close_rounded, size: 28),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _RoundDots(count: rounds.length, current: round),
                          ),
                          const SizedBox(width: 64),
                        ],
                      ),
                    ),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: Duration(milliseconds: rm ? 150 : 400),
                        transitionBuilder: (child, anim) => rm
                            ? FadeTransition(opacity: anim, child: child)
                            : SlideTransition(
                                position: Tween(begin: const Offset(1, 0), end: Offset.zero).animate(anim),
                                child: child,
                              ),
                        child: KeyedSubtree(
                          key: ValueKey('round-$round'),
                          child: Padding(
                            // Keep the game clear of Lark: beside it in landscape, above it in portrait.
                            padding: MediaQuery.sizeOf(context).width > MediaQuery.sizeOf(context).height
                                ? EdgeInsets.only(left: left ? 90 : 8, right: left ? 8 : 90, bottom: 8)
                                : const EdgeInsets.fromLTRB(8, 0, 8, 96),
                            child: buildGame(spec, onDone: _roundDone, onFeedback: _feedback),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Positioned(bottom: 8, right: left ? null : 4, left: left ? 4 : null, child: lark),
                if (effect != null)
                  Positioned.fill(
                    child: CelebrationLayer(
                      key: ValueKey(effectSeed),
                      effect: effect!,
                      seed: effectSeed,
                      reduceMotion: rm,
                      onDone: () {
                        if (mounted) setState(() => effect = null);
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoundDots extends StatelessWidget {
  const _RoundDots({required this.count, required this.current});
  final int count;
  final int current;
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Round ${current + 1} of $count',
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: i == current ? 30 : 16,
            height: 16,
            decoration: BoxDecoration(
              color: i < current ? LarkColors.good : (i == current ? LarkColors.sunDeep : Colors.white),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
      ],
    ),
  );
}

class _QuitDialog extends StatelessWidget {
  const _QuitDialog();
  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Lark(size: 90, mood: LarkMood.surprised),
            const SizedBox(height: 8),
            const Text('Stop playing?', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Semantics(
                  button: true,
                  label: 'Keep playing',
                  child: IconButton.filled(
                    key: const Key('keep-playing'),
                    iconSize: 44,
                    style: IconButton.styleFrom(backgroundColor: LarkColors.leaf, minimumSize: const Size(84, 84)),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      Navigator.of(context).pop(false);
                    },
                    icon: const Icon(Icons.play_arrow_rounded, color: Colors.white),
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Stop and go to the map',
                  child: IconButton.filled(
                    key: const Key('confirm-quit'),
                    iconSize: 44,
                    style: IconButton.styleFrom(backgroundColor: LarkColors.coral, minimumSize: const Size(84, 84)),
                    onPressed: () => Navigator.of(context).pop(true),
                    icon: const Icon(Icons.map_rounded, color: Colors.white),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
