import 'package:flutter_test/flutter_test.dart';
import 'package:letterlark/app_services.dart';
import 'package:letterlark/data/profile.dart';
import 'package:letterlark/games/game_types.dart';
import 'package:letterlark/learning/progress.dart';
import 'package:letterlark/ui/screens/home.dart';
import 'package:letterlark/ui/screens/lesson_complete.dart';
import 'package:letterlark/ui/screens/lesson_screen.dart';
import 'package:letterlark/ui/screens/map_screen.dart';
import 'package:letterlark/ui/screens/nest_screen.dart';
import 'package:letterlark/ui/screens/onboarding.dart';
import 'package:letterlark/ui/screens/parent_area.dart';
import 'package:letterlark/ui/screens/sticker_book.dart';
import 'package:letterlark/ui/theme.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

Widget app(AppServices s, Widget child) => AppScope(
  services: s,
  child: MaterialApp(theme: buildTheme(), home: child),
);

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 12; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> checkGuidelines(WidgetTester t, {bool contrast = true}) async {
  final handle = t.ensureSemantics();
  await expectLater(t, meetsGuideline(androidTapTargetGuideline));
  await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
  if (contrast) await expectLater(t, meetsGuideline(textContrastGuideline));
  handle.dispose();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppServices s;
  late ChildProfile p;

  Future<void> setup(WidgetTester t) async {
    t.view.physicalSize = const Size(1080, 1920);
    t.view.devicePixelRatio = 2.6;
    addTearDown(t.view.resetPhysicalSize);
    s = (await t.runAsync(makeServices))!;
    p = await s.store.addProfile(name: 'Ana', avatar: '🦊', ageBand: AgeBand.older);
    p.stickers.addAll(s.progress.stickerPool.take(5));
  }

  testWidgets('setup screen', (t) async {
    await setup(t);
    await t.pumpWidget(app(s, CreateProfileScreen(onCreated: (_) {})));
    await settle(t);
    await checkGuidelines(t);
  });

  testWidgets('reader picker', (t) async {
    await setup(t);
    await t.pumpWidget(app(s, const HomeScreen()));
    await settle(t);
    await checkGuidelines(t);
  });

  testWidgets('map', (t) async {
    await setup(t);
    await t.pumpWidget(app(s, MapScreen(profile: p)));
    await settle(t);
    // Lesson stone labels sit on illustrated scenes; their contrast is checked by eye in screenshots.
    await checkGuidelines(t, contrast: false);
  });

  for (final type in [GameType.letterSounds, GameType.pictureMatch, GameType.buildWord, GameType.syllableDrum]) {
    testWidgets('lesson: ${type.title}', (t) async {
      await setup(t);
      final spec = specsForEveryGame(s)[type]!;
      final lesson = s.curriculum.lessons.first;
      await t.pumpWidget(app(s, LessonScreen(profile: p, lesson: lesson, rounds: [spec])));
      await settle(t);
      await checkGuidelines(t, contrast: false);
    });
  }

  testWidgets('lesson complete', (t) async {
    await setup(t);
    await t.pumpWidget(
      app(
        s,
        LessonCompleteScreen(
          profile: p,
          lesson: s.curriculum.lessons.first,
          reward: LessonReward(stars: 2, previousBest: 0, sticker: p.stickers.first),
        ),
      ),
    );
    await settle(t);
    await checkGuidelines(t, contrast: false);
  });

  testWidgets('sticker book, nest and grown-up area', (t) async {
    await setup(t);
    for (final w in [StickerBookScreen(profile: p), NestScreen(profile: p), const ParentArea(), ChildDetail(profile: p)]) {
      await t.pumpWidget(app(s, w));
      await settle(t);
      await checkGuidelines(t, contrast: w is ParentArea || w is ChildDetail);
      await t.pumpWidget(const SizedBox());
    }
  });
}
