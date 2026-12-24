import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:letterlark/games/game_base.dart';
import 'package:letterlark/games/game_registry.dart';
import 'package:letterlark/games/game_types.dart';
import 'package:letterlark/games/pick_stages.dart';
import 'package:letterlark/games/round_spec.dart';
import 'package:letterlark/ui/widgets/common.dart';
import 'package:letterlark/learning/mastery.dart';

import 'helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a round exists for every one of the 18 game types', (tester) async {
    final s = await tester.runAsync(makeServices);
    final specs = specsForEveryGame(s!);
    expect(specs.keys.toSet(), GameType.values.toSet());
  });

  for (final type in GameType.values) {
    testWidgets('${type.title}: plays to a win, with misses and the hint', (tester) async {
      final s = (await tester.runAsync(makeServices))!;
      final spec = specsForEveryGame(s)[type]!;
      final audio = s.audio as dynamic;
      final misses = type == GameType.traceIt || type == GameType.memoryFlip ? 0 : 2;
      final r = await playRound(tester, s, spec, wrongFirst: misses);
      expect(r, isNotNull, reason: 'round did not finish: $spec');
      expect(r, isNotEmpty);
      expect(spec.itemIds.toSet(), containsAll(r!.map((x) => x.itemId).toSet()));
      if (misses == 2 && type != GameType.soundTrain) {
        expect(r.first.outcome, Outcome.hinted, reason: 'two misses should mean the hint was shown');
        expect((audio.played as List<String>), contains('p_look_here'));
      }
      final played = audio.played as List<String>;
      // Letter games name the letter in one whole sentence ("Pop the balloons with the letter G!").
      final sentence = switch (type) {
        GameType.traceIt => 'tb_${spec.letters.first.letter}',
        GameType.balloonPop => 'bp_${spec.letters.first.letter}',
        GameType.firstSound => 'fs_',
        // Younger children hear "Find the" and the word.
        GameType.pictureMatch when spec.younger => 'p_find_the',
        _ => 'p_${type.prompt}',
      };
      expect(played, contains(predicate<String>((c) => type == GameType.firstSound ? c.startsWith(sentence) : c == sentence)));
      if (type == GameType.firstSound) {
        // The letter's name, never a bare sound like "guh".
        expect(played.where((c) => c.startsWith('ls_')), isEmpty);
        expect(played, contains(predicate<String>((c) => c.startsWith('sw_'))));
      }
    });

    testWidgets('${type.title}: lays out on a small phone, a tablet and in landscape', (tester) async {
      final s = (await tester.runAsync(makeServices))!;
      final spec = specsForEveryGame(s)[type]!;
      for (final size in const [Size(720, 1280), Size(1600, 2560), Size(1280, 720), Size(1080, 2400), Size(360, 640), Size(740, 360)]) {
        final r = await playRound(tester, s, spec, size: size);
        expect(r, isNotNull, reason: '$type at $size');
        expect(tester.takeException(), isNull, reason: '$type at $size');
      }
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  const hand = ValueKey('pointing-hand');
  for (final type in GameType.values.where((t) => t != GameType.traceIt)) {
    testWidgets('${type.title}: a first-time demo points at the answer, then steps back', (tester) async {
      final s = (await tester.runAsync(makeServices))!;
      final spec = specsForEveryGame(s)[type]!.withDemo(true);
      final key = GlobalKey<GameState>();
      await tester.pumpWidget(harness(s, buildGame(spec, key: key, onDone: (_) {})));
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      // Sound Train shows the hand on the first car; the rest on the right answer.
      expect(find.byKey(hand), findsOneWidget, reason: '$type should show one pointing hand');
      expect((s.audio as dynamic).played as List<String>, contains('p_show_me'));
      key.currentState!.debugAct(true);
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(hand), findsNothing, reason: '$type: the demo guides only the first move');
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('no hand and no demo voice without the demo', (tester) async {
    final s = (await tester.runAsync(makeServices))!;
    final spec = specsForEveryGame(s)[GameType.letterSounds]!;
    await tester.pumpWidget(harness(s, buildGame(spec, onDone: (_) {})));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(hand), findsNothing);
    expect((s.audio as dynamic).played as List<String>, isNot(contains('p_show_me')));
    await tester.pumpWidget(const SizedBox());
  });

  for (final type in const [
    GameType.traceIt,
    GameType.letterSounds,
    GameType.balloonPop,
    GameType.bigAndSmall,
    GameType.abcPath,
  ]) {
    testWidgets('${type.title}: a letter game never shows an unrelated picture', (tester) async {
      final s = (await tester.runAsync(makeServices))!;
      final spec = specsForEveryGame(s)[type]!;
      var pictures = 0;
      final r = await playRound(tester, s, spec, eachFrame: () => pictures += find.byType(Picture).evaluate().length);
      expect(r, isNotNull);
      expect(pictures, 0);
    });
  }

  testWidgets('ABC order: the strip fills in order and the run is read out', (tester) async {
    final s = (await tester.runAsync(makeServices))!;
    final spec = specsForEveryGame(s)[GameType.abcPath]!;
    final r = await playRound(tester, s, spec);
    expect(r, isNotNull);
    final played = (s.audio as dynamic).played as List<String>;
    expect(played, containsAllInOrder(['p_abc_path', 'p_abc_start', spec.letters.first.nameAudio]));
    // After the last tap the whole run is said again in order.
    final names = [for (final l in spec.letters) l.nameAudio];
    final last = played.lastIndexOf(names.first);
    expect(played.sublist(last).take(names.length).toList(), names);
  });

  testWidgets('Balloon Pop shows the letter to find', (tester) async {
    final s = (await tester.runAsync(makeServices))!;
    final spec = specsForEveryGame(s)[GameType.balloonPop]!;
    await tester.pumpWidget(harness(s, buildGame(spec, onDone: (_) {})));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byKey(const ValueKey('balloon-target')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('younger readers hear the instruction on every step', (tester) async {
    final s = (await tester.runAsync(makeServices))!;
    final base = specsForEveryGame(s)[GameType.letterSounds]!;
    final spec = RoundSpec(
      type: base.type,
      seed: base.seed,
      younger: true,
      letters: base.letters,
      letterPool: base.letterPool,
    );
    await playRound(tester, s, spec);
    final played = (s.audio as dynamic).played as List<String>;
    // Younger children hear "Find the letter G!" on every step, by name.
    expect(played.where((c) => c.startsWith('fl_')).length, spec.letters.length);
    expect(played.where((c) => c == 'p_letter_sounds'), isEmpty);
  });

  testWidgets('every tap-the-answer game plays in its own scene', (tester) async {
    final s = (await tester.runAsync(makeServices))!;
    final seen = <PickStage, GameType>{};
    for (final type in GameType.values) {
      final spec = specsForEveryGame(s)[type]!;
      PickStage? stage;
      await playRound(
        tester,
        s,
        spec,
        eachFrame: () {
          final b = find.byType(PickBoard);
          if (b.evaluate().isNotEmpty) stage ??= tester.widget<PickBoard>(b.first).stage;
        },
      );
      if (stage == null) continue;
      expect(stage, isNot(PickStage.cards), reason: '$type still uses plain cards');
      expect(seen[stage], isNull, reason: '$type shares ${stage!.name} with ${seen[stage]}');
      seen[stage!] = type;
    }
    expect(seen.length, 7);
  });

  testWidgets('a letter dragged into the mailbox counts as the answer', (tester) async {
    final s = (await tester.runAsync(makeServices))!;
    final base = specsForEveryGame(s)[GameType.letterSounds]!;
    final spec = RoundSpec(type: base.type, seed: base.seed, younger: false, letters: base.letters, letterPool: base.letterPool);
    await tester.pumpWidget(harness(s, buildGame(spec, onDone: (_) {})));
    await tester.pump(const Duration(seconds: 3));
    final target = spec.letters.first.letter;
    final from = tester.getCenter(find.byKey(ValueKey('choice-$target')));
    final to = tester.getCenter(find.byWidgetPredicate((w) => w is DragTarget).first);
    final g = await tester.startGesture(from);
    await g.moveBy(const Offset(0, 20));
    await tester.pump();
    await g.moveTo(to);
    await tester.pump();
    await g.up();
    await tester.pump(const Duration(milliseconds: 800));
    final played = (s.audio as dynamic).played as List<String>;
    expect(played, contains('p_this_letter_says'));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  for (final type in GameType.values) {
    testWidgets('${type.title}: every button is big enough for small fingers on a small phone', (tester) async {
      final s = (await tester.runAsync(makeServices))!;
      final spec = specsForEveryGame(s)[type]!;
      final handle = tester.ensureSemantics();
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(harness(s, buildGame(spec, onDone: (_) {})));
      await tester.pump(const Duration(milliseconds: 1500));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      handle.dispose();
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
    });
  }

  // Help after mistakes covers only the letter or word the child is stuck on.
  for (final type in [
    GameType.buildWord,
    GameType.spellIt,
    GameType.sentenceBuilder,
    GameType.balloonPop,
    GameType.bigAndSmall,
    GameType.abcPath,
    GameType.wordFishing,
  ]) {
    testWidgets('${type.title}: help after mistakes lasts for one part only, then the child goes on alone', (tester) async {
      final s = (await tester.runAsync(makeServices))!;
      final base = specsForEveryGame(s)[type]!;
      // No first-time demo, so only mistakes can bring help.
      final spec = base.withDemo(false);
      await tester.pumpWidget(harness(s, buildGame(spec, onDone: (_) {})));
      await tester.pump(const Duration(milliseconds: 1500));
      final st = tester.state<GameState>(find.byWidgetPredicate((w) => w is GameWidget));
      final step = st.step;
      expect(st.showHint, isFalse);

      // One mistake: no help yet. Two on the same part: help points at that part.
      st.debugAct(false);
      await tester.pump(const Duration(milliseconds: 300));
      expect(st.showHint, isFalse, reason: 'one mistake should not show the answer');
      st.debugAct(false);
      await tester.pump(const Duration(milliseconds: 300));
      expect(st.showHint, isTrue);

      // The child gets that part right: help is gone for the next part.
      st.debugAct(true);
      await tester.pump(const Duration(milliseconds: 300));
      if (st.step == step && !st.finished && !st.busy) {
        expect(st.showHint, isFalse, reason: 'help carried on past the part it was for');
        // A new mistake on the next part starts the count again.
        st.debugAct(false);
        await tester.pump(const Duration(milliseconds: 300));
        expect(st.showHint, isFalse);
        st.debugAct(false);
        await tester.pump(const Duration(milliseconds: 300));
        expect(st.showHint, isTrue);
        st.debugAct(true);
        await tester.pump(const Duration(milliseconds: 300));
        if (st.step == step && !st.finished && !st.busy) expect(st.showHint, isFalse);
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });
  }

  testWidgets('Build the Word: help never places letters for the child', (tester) async {
    final s = (await tester.runAsync(makeServices))!;
    final spec = specsForEveryGame(s)[GameType.buildWord]!.withDemo(false);
    await tester.pumpWidget(harness(s, buildGame(spec, onDone: (_) {})));
    await tester.pump(const Duration(milliseconds: 1500));
    final st = tester.state<GameState>(find.byWidgetPredicate((w) => w is GameWidget));
    final effects = (s.audio as dynamic).effects as List;
    final before = effects.where((e) => e.toString().endsWith('snap')).length;
    for (var i = 0; i < 6; i++) {
      st.debugAct(false);
      await tester.pump(const Duration(milliseconds: 400));
    }
    // Six mistakes in a row: still nothing placed, and the step is not over.
    expect(st.step, 0);
    expect(st.finished, isFalse);
    expect(effects.where((e) => e.toString().endsWith('snap')).length, before);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });
}
