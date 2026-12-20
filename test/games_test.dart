import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:letterlark/games/game_types.dart';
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
      expect((audio.played as List<String>), contains('p_${type.prompt}'));
    });

    testWidgets('${type.title}: lays out on a small phone, a tablet and in landscape', (tester) async {
      final s = (await tester.runAsync(makeServices))!;
      final spec = specsForEveryGame(s)[type]!;
      for (final size in const [Size(720, 1280), Size(1600, 2560), Size(1280, 720), Size(1080, 2400)]) {
        final r = await playRound(tester, s, spec, size: size);
        expect(r, isNotNull, reason: '$type at $size');
        expect(tester.takeException(), isNull, reason: '$type at $size');
      }
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }
}
