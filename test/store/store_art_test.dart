// Renders Play Store screenshots, the feature graphic and the app icon from the real UI.
// Run: flutter test --update-goldens --tags store test/store
@Tags(['store'])
library;

import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:letterlark/app_services.dart';
import 'package:letterlark/content/models.dart';
import 'package:letterlark/data/profile.dart';
import 'package:letterlark/games/game_base.dart';
import 'package:letterlark/games/game_types.dart';
import 'package:letterlark/games/round_spec.dart';
import 'package:letterlark/learning/curriculum.dart';
import 'package:letterlark/learning/mastery.dart';
import 'package:letterlark/learning/progress.dart';
import 'package:letterlark/ui/screens/lesson_complete.dart';
import 'package:letterlark/ui/screens/lesson_screen.dart';
import 'package:letterlark/ui/screens/map_screen.dart';
import 'package:letterlark/ui/screens/parent_area.dart';
import 'package:letterlark/ui/screens/sticker_book.dart';
import 'package:letterlark/ui/theme.dart';
import 'package:letterlark/ui/widgets/bun.dart';
import 'package:letterlark/ui/widgets/scene.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

Future<void> loadFonts() async {
  Future<void> load(String family, List<String> files) async {
    final l = FontLoader(family);
    for (final f in files) {
      l.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
    }
    await l.load();
  }

  await load('Andika', ['assets/fonts/Andika-Regular.ttf', 'assets/fonts/Andika-Bold.ttf']);
  await load('Baloo2', ['assets/fonts/Baloo2.ttf']);
  final flutterRoot = Platform.environment['FLUTTER_ROOT'] ?? '/opt/sdk/flutter';
  await load('MaterialIcons', ['$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']);
}

Future<void> precacheAll(WidgetTester t) async {
  await t.runAsync(() async {
    for (final e in find.byType(Image).evaluate()) {
      final img = e.widget as Image;
      await precacheImage(img.image, e);
    }
  });
  await t.pump(const Duration(milliseconds: 50));
}

Future<void> shoot(WidgetTester t, String name, {int ms = 1200}) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
  await precacheAll(t);
  await t.pump(const Duration(milliseconds: 100));
  await expectLater(find.byKey(const Key('shot')), matchesGoldenFile('out/$name.png'));
}

int _frameN = 0;
Widget frame(AppServices s, Widget child) => AppScope(
  services: s,
  child: MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildTheme(),
    home: RepaintBoundary(
      key: const Key('shot'),
      child: KeyedSubtree(key: ValueKey(_frameN++), child: child),
    ),
  ),
);

ChildProfile demoProfile(AppServices s) {
  final p = ChildProfile(id: 'demo', name: 'Mia', avatar: '🦊', ageBand: AgeBand.older);
  p.bunColor = 0;
  p.hat = 'party';
  final r = Random(4);
  for (final l in s.curriculum.lessons.take(23)) {
    p.lessonStars[l.id] = 2 + r.nextInt(2);
  }
  p.stickers.addAll(s.progress.stickerPool.take(30));
  for (var i = 0; i < 14; i++) {
    p.placed.add(PlacedSticker(p.stickers[i], 0, 0.12 + (i % 5) * 0.19, 0.2 + (i ~/ 5) * 0.28));
  }
  for (final w in s.content.words.take(300)) {
    p.mastery.record(w.id, Outcome.firstTry, 1);
    p.mastery.record(w.id, Outcome.firstTry, 2);
    p.mastery.record(w.id, Outcome.firstTry, 3);
    p.mastery.record(w.id, Outcome.firstTry, 4);
  }
  for (final l in s.content.letters) {
    for (var d = 0; d < 4; d++) {
      p.mastery.record(l.id, Outcome.firstTry, d);
    }
  }
  p.addMinutes(epochDay(DateTime.now()), 18);
  return p;
}

RoundSpec spec(AppServices s, GameType type, {String? lessonId, bool younger = false, int seed = 3}) {
  final lessons = lessonId != null ? [s.curriculum.byId(lessonId)!] : s.curriculum.lessons;
  for (final l in lessons) {
    for (var k = 0; k < 20; k++) {
      final rounds = s.builder.build(
        l,
        mastery: MasteryBook(),
        younger: younger,
        upperFirst: false,
        today: 1,
        rng: Random(seed + k),
      );
      for (final r in rounds) {
        if (r.type == type) return r;
      }
    }
  }
  throw StateError('no $type');
}

Widget lessonWith(AppServices s, ChildProfile p, Lesson l, RoundSpec r) =>
    LessonScreen(profile: p, lesson: l, rounds: [r, r, r, r, r, r]);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  final sizes = {'phone': const Size(1080, 1920), 'tablet': const Size(2560, 1600)};

  for (final entry in sizes.entries) {
    testWidgets('store screenshots: ${entry.key}', (t) async {
      t.view.physicalSize = entry.value;
      t.view.devicePixelRatio = entry.key == 'phone' ? 2.6 : 2.0;
      addTearDown(t.view.resetPhysicalSize);
      final s = (await t.runAsync(makeServices))!;
      final p = demoProfile(s);
      s.store.profiles.add(p);
      final k = entry.key;

      await t.pumpWidget(frame(s, MapScreen(profile: p)));
      await shoot(t, '${k}_1_map');

      final traceLesson = s.curriculum.lessons.first;
      await t.pumpWidget(
        frame(
          s,
          lessonWith(
            s,
            p,
            traceLesson,
            RoundSpec(type: GameType.traceIt, seed: 1, younger: false, letters: [s.content.letter('s')]),
          ),
        ),
      );
      await t.pump(const Duration(milliseconds: 100));
      await shoot(t, '${k}_2_trace', ms: 2200);

      final cvc = s.curriculum.lessons.firstWhere((l) => l.pattern == 'cvc_a');
      final train = RoundSpec(
        type: GameType.soundTrain,
        seed: 2,
        younger: false,
        words: [s.content.word('cat')!],
        wordPool: cvc.words,
      );
      await t.pumpWidget(frame(s, lessonWith(s, p, cvc, train)));
      await shoot(t, '${k}_3_sound_train', ms: 1600);

      final pop = RoundSpec(
        type: GameType.balloonPop,
        seed: 5,
        younger: false,
        letters: [s.content.letter('m')],
        letterPool: s.content.letters,
      );
      await t.pumpWidget(frame(s, lessonWith(s, p, s.curriculum.lessons[3], pop)));
      await shoot(t, '${k}_4_balloons', ms: 3500);

      final build = RoundSpec(
        type: GameType.buildWord,
        seed: 2,
        younger: false,
        words: [s.content.word('fish')!],
        wordPool: cvc.words,
      );
      await t.pumpWidget(frame(s, lessonWith(s, p, cvc, build)));
      await shoot(t, '${k}_5_build_word');

      final sight = s.curriculum.lessons.firstWhere((l) => l.kind == LessonKind.sight);
      final fish = RoundSpec(type: GameType.wordFishing, seed: 4, younger: false, words: [sight.words[1]], wordPool: sight.words);
      await t.pumpWidget(frame(s, lessonWith(s, p, sight, fish)));
      await shoot(t, '${k}_6_word_fishing', ms: 2000);

      final memory = RoundSpec(
        type: GameType.memoryFlip,
        seed: 4,
        younger: false,
        words: [
          for (final w in ['dog', 'sun', 'hat', 'pig']) s.content.word(w)!,
        ],
        wordPool: cvc.words,
      );
      await t.pumpWidget(frame(s, lessonWith(s, p, cvc, memory)));
      await t.pump(const Duration(milliseconds: 600));
      final mem = t.state<GameState>(find.byWidgetPredicate((w) => w is GameWidget));
      mem.debugAct(true);
      await t.pump(const Duration(milliseconds: 400));
      await shoot(t, '${k}_7_memory');

      final sentences = s.curriculum.lessons.firstWhere((l) => l.kind == LessonKind.sentences);
      final read = RoundSpec(
        type: GameType.readAndPick,
        seed: 4,
        younger: false,
        sentences: [s.content.sentences.firstWhere((x) => x.text == 'The frog is on a log.')],
      );
      await t.pumpWidget(frame(s, lessonWith(s, p, sentences, read)));
      await shoot(t, '${k}_8_read_sentence');

      await t.pumpWidget(
        frame(
          s,
          LessonCompleteScreen(
            profile: p,
            lesson: cvc,
            reward: LessonReward(stars: 3, previousBest: 0, sticker: s.content.word('cat')!.emoji, stickerWord: 'w_cat'),
          ),
        ),
      );
      await shoot(t, '${k}_9_reward', ms: 2600);

      await t.pumpWidget(frame(s, StickerBookScreen(profile: p)));
      await shoot(t, '${k}_10_stickers');

      s.store.profiles
        ..clear()
        ..add(p);
      await t.pumpWidget(frame(s, ChildDetail(profile: p)));
      await shoot(t, '${k}_11_parent');
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('feature graphic 1024x500', (t) async {
    t.view.physicalSize = const Size(1024, 500);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    final s = (await t.runAsync(makeServices))!;
    final pics = ['🐈', '🐕', '☀', '🚌', '🐟', '🍎'];
    await t.pumpWidget(
      frame(
        s,
        Stack(
          children: [
            const Positioned.fill(child: SceneBackground(theme: 'meadow')),
            const Positioned(
              left: 40,
              top: 70,
              child: Bun(size: 300, mood: BunMood.cheer, reduceMotion: true, hat: BunHat.party),
            ),
            Positioned(
              left: 390,
              top: 90,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Letterlark',
                    style: TextStyle(
                      fontFamily: 'Baloo2',
                      fontSize: 108,
                      fontWeight: FontWeight.w800,
                      color: LarkColors.skyDeep,
                      height: 1,
                    ),
                  ),
                  const Text(
                    'Learn to read, one sound at a time',
                    style: TextStyle(fontFamily: 'Andika', fontSize: 34, fontWeight: FontWeight.w700, color: LarkColors.ink),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      for (final e in pics)
                        Padding(
                          padding: const EdgeInsets.only(right: 18),
                          child: Image.asset(pictureAsset(e), width: 74, height: 74),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    await shoot(t, 'feature_graphic');
  });

  testWidgets('app icon 512', (t) async {
    t.view.physicalSize = const Size(512, 512);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    final s = (await t.runAsync(makeServices))!;
    await t.pumpWidget(
      frame(
        s,
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF8FD3FF), Color(0xFF4FB3F0)],
            ),
          ),
          alignment: Alignment.center,
          child: const Bun(size: 360, mood: BunMood.idle, reduceMotion: true),
        ),
      ),
    );
    await shoot(t, 'icon_512', ms: 300);
  });

  testWidgets('adaptive icon foreground 432', (t) async {
    t.view.physicalSize = const Size(432, 432);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    final s = (await t.runAsync(makeServices))!;
    await t.pumpWidget(frame(s, const Center(child: Bun(size: 230, mood: BunMood.idle, reduceMotion: true))));
    await shoot(t, 'icon_foreground_432', ms: 300);
  });
}
