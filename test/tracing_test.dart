import 'package:flutter_test/flutter_test.dart';
import 'package:letterlark/data/profile.dart';
import 'package:letterlark/tracing/letter_strokes.dart';
import 'package:letterlark/ui/screens/tracing_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every letter has a short picture word to trace, written with plain letters', () async {
    final s = await makeServices();
    for (final l in s.content.alphabet) {
      final w = s.content.traceWordFor(l);
      expect(w, isNotNull, reason: l.letter);
      expect(w!.hasPicture, isTrue);
      expect(w.word.length, inInclusiveRange(3, 6), reason: w.word);
      expect(w.word, contains(l.letter));
      for (final ch in w.word.split('')) {
        expect(Strokes.lower.containsKey(ch), isTrue, reason: '${w.word}: no strokes for $ch');
      }
    }
    // The letter's own keyword comes first when it is short.
    expect(s.content.traceWordFor(s.content.letter('s'))!.word, 'sun');
    expect(s.content.traceWordFor(s.content.letter('x'))!.word, 'fox');
  });

  Future<void> frames(WidgetTester t, [int n = 12]) async {
    for (var i = 0; i < n; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  for (final size in const [Size(720, 1280), Size(1280, 720), Size(1600, 2560)]) {
    testWidgets('tracing a letter: big, small, then its word, at $size', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = size.width > 1500 ? 2 : 1.6;
      addTearDown(t.view.resetPhysicalSize);
      final s = (await t.runAsync(makeServices))!;
      final p = ChildProfile(id: 'k', name: 'Kai', avatar: '🦊', ageBand: AgeBand.younger);
      s.store.profiles.add(p);
      await t.pumpWidget(harness(s, TracingScreen(profile: p)));
      await frames(t, 5);
      expect(find.text('0 of 26'), findsOneWidget);
      await t.tap(find.byKey(const Key('trace-s')));
      await frames(t, 8);
      final st = t.state<TracePracticeScreenState>(find.byType(TracePracticeScreen));
      final word = st.word!.word;
      // big S, small s, then each letter of the word
      for (var i = 0; i < 2 + word.length; i++) {
        st.debugTraceCurrent();
        await frames(t);
        expect(t.takeException(), isNull);
      }
      await frames(t, 20);
      expect(p.tracedLetters, {'s'});
      final played = (s.audio as dynamic).played as List<String>;
      expect(played, containsAllInOrder(['p_trace', 'p_trace_lower', 'p_trace_word', 'w_$word', 'p_trace_done']));
      expect(find.byKey(const Key('trace-next')), findsOneWidget);
      // Next letter starts over at the big letter.
      await t.tap(find.byKey(const Key('trace-next')));
      await frames(t, 5);
      expect(st.letter.letter, 't');
      expect(st.stage, 0);
      await t.tap(find.byKey(const Key('practice-back')));
      await frames(t, 8);
      expect(find.text('1 of 26'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await frames(t, 5);
    });
  }

  test('traced letters are saved with the profile', () {
    final p = ChildProfile(id: 'k', name: 'Kai', avatar: '🦊', ageBand: AgeBand.younger)..tracedLetters.addAll(['a', 'b']);
    final back = ChildProfile.fromJson(p.toJson());
    expect(back.tracedLetters, {'a', 'b'});
  });

  testWidgets('every letter can be traced through to the end, one after another', (t) async {
    t.view.physicalSize = const Size(720, 1280);
    t.view.devicePixelRatio = 1.6;
    addTearDown(t.view.resetPhysicalSize);
    final s = (await t.runAsync(makeServices))!;
    final p = ChildProfile(id: 'k', name: 'Kai', avatar: '🦊', ageBand: AgeBand.older);
    s.store.profiles.add(p);
    await t.pumpWidget(harness(s, TracingScreen(profile: p)));
    await frames(t, 5);
    await t.tap(find.byKey(const Key('trace-a')));
    await frames(t, 8);
    final st = t.state<TracePracticeScreenState>(find.byType(TracePracticeScreen));
    for (var n = 0; n < 26; n++) {
      final l = st.letter.letter;
      var guard = 0;
      while (st.stage != 3) {
        expect(guard++, lessThan(12), reason: 'stuck on $l at stage ${st.stage}');
        st.debugTraceCurrent();
        await frames(t, 10);
      }
      expect(t.takeException(), isNull, reason: l);
      await frames(t, 15);
      if (n < 25) {
        await t.tap(find.byKey(const Key('trace-next')));
        await frames(t, 5);
      }
    }
    expect(p.tracedLetters.length, 26);
    await t.pumpWidget(const SizedBox());
    await frames(t, 5);
  });
}
