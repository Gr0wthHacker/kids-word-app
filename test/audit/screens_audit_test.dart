// Renders every game and screen for a visual review (not part of the normal test run).
// Run: flutter test --update-goldens --tags audit --run-skipped test/audit
@Tags(['audit'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:letterlark/data/profile.dart';
import 'package:letterlark/games/game_types.dart';
import 'package:letterlark/learning/progress.dart';
import 'package:letterlark/ui/screens/home.dart';
import 'package:letterlark/ui/screens/lesson_complete.dart';
import 'package:letterlark/ui/screens/nest_screen.dart';
import 'package:letterlark/ui/screens/onboarding.dart';
import 'package:letterlark/ui/screens/parent_area.dart';
import 'package:letterlark/ui/screens/sticker_book.dart';
import 'package:letterlark/ui/screens/time_up.dart';
import 'package:letterlark/ui/screens/tracing_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';
import '../store/store_art_test.dart' show demoProfile, frame, lessonWith, loadFonts, shoot, spec;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  for (final (younger, land) in [(false, false), (true, false), (false, true)]) {
    for (final type in GameType.values) {
      if (younger && !type.younger) continue;
      testWidgets('${type.name} ${younger ? 'younger' : 'older'}${land ? ' landscape' : ''}', (t) async {
        t.view.physicalSize = land ? const Size(1920, 1080) : const Size(1080, 1920);
        t.view.devicePixelRatio = 2.6;
        addTearDown(t.view.resetPhysicalSize);
        final s = (await t.runAsync(makeServices))!;
        final p = demoProfile(s);
        p.ageBand = younger ? AgeBand.younger : AgeBand.older;
        s.store.profiles.add(p);
        final r = spec(s, type, younger: younger).withDemo(!younger);
        final lesson = s.curriculum.lessons.firstWhere((l) => true);
        await t.pumpWidget(frame(s, lessonWith(s, p, lesson, r)));
        await shoot(t, '${type.index.toString().padLeft(2, '0')}_${type.name}_${younger ? 'y' : land ? 'L' : 'o'}', ms: 2500);
      });
    }
  }

  testWidgets('screens', (t) async {
    t.view.physicalSize = const Size(1080, 1920);
    t.view.devicePixelRatio = 2.6;
    addTearDown(t.view.resetPhysicalSize);
    final s = (await t.runAsync(makeServices))!;
    final p = demoProfile(s);
    s.store.profiles.add(p);
    await t.pumpWidget(frame(s, CreateProfileScreen(onCreated: (_) {}, firstRun: true)));
    await shoot(t, 's1_onboarding');
    await t.pumpWidget(frame(s, const HomeScreen()));
    await shoot(t, 's2_home');
    await t.pumpWidget(frame(s, NestScreen(profile: p)));
    await shoot(t, 's3_nest');
    await t.pumpWidget(frame(s, StickerBookScreen(profile: p)));
    await shoot(t, 's4_stickers');
    await t.pumpWidget(frame(s, const TimeUpScreen()));
    await shoot(t, 's5_time_up');
    await t.pumpWidget(frame(s, const ParentArea()));
    await shoot(t, 's6_parent');
    await t.pumpWidget(frame(s, ChildDetail(profile: p)));
    await shoot(t, 's7_child_detail');
    final l = s.curriculum.lessons[5];
    await t.pumpWidget(
      frame(
        s,
        LessonCompleteScreen(
          profile: p,
          lesson: l,
          reward: LessonReward(stars: 2, previousBest: 0, sticker: s.content.word('sun')!.emoji, stickerWord: 'w_sun'),
        ),
      ),
    );
    await shoot(t, 's8_complete');
  });

  for (final size in const [Size(1080, 1920), Size(1920, 1080), Size(1600, 2560)]) {
    testWidgets('tracing ${size.width.toInt()}x${size.height.toInt()}', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = size.width == 1600 ? 2 : 2.6;
      addTearDown(t.view.resetPhysicalSize);
      final s = (await t.runAsync(makeServices))!;
      final p = demoProfile(s)..tracedLetters.addAll(['a', 'b', 'c', 'm', 's']);
      s.store.profiles.add(p);
      final tag = '${size.width.toInt()}';
      await t.pumpWidget(frame(s, TracingScreen(profile: p)));
      await shoot(t, 't_${tag}_1_grid');
      await t.pumpWidget(frame(s, TracePracticeScreen(profile: p, letter: s.content.letter('g'))));
      await shoot(t, 't_${tag}_2_big', ms: 1500);
      final st = t.state<TracePracticeScreenState>(find.byType(TracePracticeScreen));
      st.debugTraceCurrent();
      await shoot(t, 't_${tag}_3_small', ms: 1500);
      st.debugTraceCurrent();
      await shoot(t, 't_${tag}_4_word', ms: 1500);
      st.debugTraceCurrent();
      await shoot(t, 't_${tag}_5_word_mid', ms: 1200);
      while (st.stage != 3) {
        st.debugTraceCurrent();
        await t.pump(const Duration(milliseconds: 800));
      }
      await shoot(t, 't_${tag}_6_done', ms: 1500);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 2));
    });
  }
}
