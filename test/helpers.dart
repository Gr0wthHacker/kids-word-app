import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:letterlark/app_services.dart';
import 'package:letterlark/audio/audio_service.dart';
import 'package:letterlark/content/content_repository.dart';
import 'package:letterlark/data/profile_store.dart';
import 'package:letterlark/games/game_base.dart';
import 'package:letterlark/games/game_registry.dart';
import 'package:letterlark/games/game_types.dart';
import 'package:letterlark/games/round_spec.dart';
import 'package:letterlark/learning/mastery.dart';
import 'package:letterlark/ui/theme.dart';
import 'package:material_ui/material_ui.dart';

ContentRepository? _content;

Future<ContentRepository> loadContent() async => _content ??= await ContentRepository.load(rootBundle);

Future<AppServices> makeServices({MemoryStore? kv, DateTime Function()? clock, int seed = 1}) async {
  final content = await loadContent();
  final store = ProfileStore(kv ?? MemoryStore());
  await store.load();
  var n = seed;
  return AppServices(
    content: content,
    store: store,
    audio: FakeAudioService(),
    clock: clock,
    randomFactory: () => Random(n++),
  );
}

Widget harness(AppServices s, Widget child) => AppScope(
  services: s,
  child: MaterialApp(
    theme: buildTheme(),
    home: Scaffold(body: child),
  ),
);

/// Finds a round of every game type across the curriculum.
Map<GameType, RoundSpec> specsForEveryGame(AppServices s) {
  final out = <GameType, RoundSpec>{};
  for (var seed = 0; seed < 6 && out.length < GameType.values.length; seed++) {
    for (final l in s.curriculum.lessons) {
      for (final younger in [false, true]) {
        final rounds = s.builder.build(
          l,
          mastery: MasteryBook(),
          younger: younger,
          upperFirst: false,
          today: 100,
          rng: Random(seed * 1000 + l.index),
        );
        for (final r in rounds) {
          out.putIfAbsent(r.type, () => r);
        }
      }
    }
  }
  return out;
}

/// Plays a round to the end: [wrongFirst] wrong answers, then right answers.
/// Returns the results, or null if the round never finished.
Future<List<ItemResult>?> playRound(
  WidgetTester tester,
  AppServices s,
  RoundSpec spec, {
  int wrongFirst = 0,
  Size? size,
  void Function()? eachFrame,
}) async {
  if (size != null) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
  }
  List<ItemResult>? done;
  final key = GlobalKey<GameState>();
  await tester.pumpWidget(harness(s, buildGame(spec, key: key, onDone: (r) => done = r)));
  await tester.pump(const Duration(milliseconds: 50));
  for (var i = 0; i < wrongFirst && done == null; i++) {
    key.currentState!.debugAct(false);
    await _settle(tester);
  }
  for (var i = 0; i < 80 && done == null; i++) {
    final st = key.currentState;
    if (st == null) break;
    if (!st.busy) st.debugAct(true);
    await _settle(tester, eachFrame);
  }
  await tester.pumpWidget(const SizedBox());
  return done;
}

Future<void> _settle(WidgetTester tester, [void Function()? eachFrame]) async {
  for (var i = 0; i < 25; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    eachFrame?.call();
  }
}
