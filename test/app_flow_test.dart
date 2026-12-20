import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:letterlark/data/profile.dart';
import 'package:letterlark/data/profile_store.dart';
import 'package:letterlark/games/game_base.dart';
import 'package:letterlark/main.dart';
import 'package:letterlark/ui/screens/lesson_complete.dart';
import 'package:letterlark/ui/screens/lesson_screen.dart';
import 'package:letterlark/ui/screens/map_screen.dart';
import 'package:letterlark/ui/screens/parent_area.dart';
import 'package:letterlark/ui/screens/time_up.dart';
import 'package:letterlark/ui/screens/tracing_screen.dart';
import 'package:letterlark/ui/widgets/parent_gate.dart';

import 'helpers.dart';

Future<void> settle(WidgetTester t, [int ms = 1500]) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> passGate(WidgetTester t) async {
  final text = (t.widget<Text>(find.byKey(const Key('gate-instruction')))).data!;
  const words = ['zero', 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine'];
  final digits = RegExp(r'[a-z]+').allMatches(text).map((m) => words.indexOf(m.group(0)!)).where((i) => i > 0);
  for (final d in digits) {
    await t.tap(find.byKey(Key('gate-$d')));
    await t.pump();
  }
  await settle(t, 600);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final size in const [Size(720, 1280), Size(1280, 800), Size(1600, 2560)]) {
    testWidgets('first run to a finished lesson at $size, with text scaled', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(() {
        t.view.resetPhysicalSize();
        t.view.resetDevicePixelRatio();
        t.platformDispatcher.clearTextScaleFactorTestValue();
      });
      final kv = MemoryStore();
      final s = (await t.runAsync(() => makeServices(kv: kv)))!;
      await t.pumpWidget(LetterlarkApp(services: s));
      await settle(t);
      expect(t.takeException(), isNull);

      await t.enterText(find.byKey(const Key('name-field')), 'Sam');
      await t.tap(find.byKey(const Key('age-younger')));
      await t.pump();
      await t.ensureVisible(find.byKey(const Key('create-profile')));
      await t.tap(find.byKey(const Key('create-profile')));
      await settle(t, 2000);
      expect(find.byType(MapScreen), findsOneWidget);
      expect(t.takeException(), isNull);

      final first = s.curriculum.lessons.first;
      await t.tap(find.byKey(Key('stone-${first.id}')));
      await settle(t);
      expect(find.byType(LessonScreen), findsOneWidget);
      for (var guard = 0; guard < 300 && find.byType(LessonCompleteScreen).evaluate().isEmpty; guard++) {
        final g = find.byWidgetPredicate((w) => w is GameWidget);
        if (g.evaluate().isNotEmpty) {
          final st = t.state<GameState>(g.first);
          if (!st.busy) st.debugAct(true);
        }
        await settle(t, 400);
      }
      expect(find.byType(LessonCompleteScreen), findsOneWidget);
      expect(t.takeException(), isNull);
      final p = s.store.profiles.single;
      expect(p.lessonStars[first.id], 3);
      expect(kv.data.keys, containsAll(['profiles.v1', 'profiles.v1.bak']));
      await settle(t, 3000);
    });
  }

  testWidgets('parent gate blocks wrong codes, locks after three, and opens the grown-up area', (t) async {
    final s = (await t.runAsync(makeServices))!;
    await s.store.addProfile(name: 'Ana', avatar: '🐼', ageBand: AgeBand.older);
    await t.pumpWidget(LetterlarkApp(services: s));
    await settle(t);
    for (var attempt = 0; attempt < 3; attempt++) {
      await t.tap(find.byKey(const Key('parent-button')));
      await settle(t, 500);
      // wrong code: tap 1 three times unless that is the answer
      final text = (t.widget<Text>(find.byKey(const Key('gate-instruction')))).data!;
      final d = text.contains('Tap one, then one') ? 2 : 1;
      for (var i = 0; i < 3; i++) {
        await t.tap(find.byKey(Key('gate-$d')));
        await t.pump();
      }
      await t.pump();
      expect(find.byType(ParentArea), findsNothing);
      // The gate stays open after a wrong code; close it.
      if (find.byType(ParentGate).evaluate().isNotEmpty) {
        await t.tapAt(const Offset(5, 5));
        await settle(t, 500);
      }
    }
    await t.tap(find.byKey(const Key('parent-button')));
    await settle(t, 500);
    expect(find.text('Too many tries. Please wait 30 seconds.'), findsOneWidget);
    ParentGate.lockedUntil = null;
    await t.tapAt(const Offset(5, 5));
    await settle(t, 500);
    await t.tap(find.byKey(const Key('parent-button')));
    await settle(t, 500);
    await passGate(t);
    expect(find.byType(ParentArea), findsOneWidget);
    await t.tap(find.byKey(Key('parent-profile-${s.store.profiles.single.id}')));
    await settle(t, 800);
    expect(find.text('Letters known'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('daily limit sends the child to the break screen', (t) async {
    final s = (await t.runAsync(makeServices))!;
    final p = await s.store.addProfile(name: 'Lee', avatar: '🐸', ageBand: AgeBand.older);
    p.settings.dailyLimitMinutes = 10;
    p.addMinutes(epochToday(s), 12);
    await t.pumpWidget(LetterlarkApp(services: s));
    await settle(t);
    await t.tap(find.byKey(Key('profile-${p.id}')));
    await settle(t, 1500);
    await t.tap(find.byKey(Key('stone-${s.curriculum.lessons.first.id}')));
    await settle(t, 1000);
    expect(find.byType(TimeUpScreen), findsOneWidget);
  });

  testWidgets('the map opens the Tracing corner, and the daily limit covers it too', (t) async {
    final s = (await t.runAsync(makeServices))!;
    final p = await s.store.addProfile(name: 'Lee', avatar: '🐸', ageBand: AgeBand.younger);
    await t.pumpWidget(LetterlarkApp(services: s));
    await settle(t);
    await t.tap(find.byKey(Key('profile-${p.id}')));
    await settle(t, 1500);
    await t.tap(find.byKey(const Key('tracing-button')));
    await settle(t, 1000);
    expect(find.byType(TracingScreen), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.tap(find.byKey(const Key('tracing-back')));
    await settle(t, 800);
    p.settings.dailyLimitMinutes = 10;
    p.addMinutes(epochToday(s), 12);
    await t.tap(find.byKey(const Key('tracing-button')));
    await settle(t, 1000);
    expect(find.byType(TimeUpScreen), findsOneWidget);
    expect(find.byType(TracingScreen), findsNothing);
  });

  testWidgets('corrupted saved data falls back to the backup copy', (t) async {
    final kv = MemoryStore();
    final s = (await t.runAsync(() => makeServices(kv: kv)))!;
    await s.store.addProfile(name: 'Kai', avatar: '🦁', ageBand: AgeBand.younger);
    kv.data['profiles.v1'] = '{not json';
    final again = ProfileStore(kv);
    await again.load();
    expect(again.profiles.single.name, 'Kai');
    kv.data['profiles.v1.bak'] = 'also broken';
    final third = ProfileStore(kv);
    await third.load();
    expect(third.profiles, isEmpty);
  });
}

int epochToday(dynamic s) {
  final t = s.clock() as DateTime;
  return DateTime.utc(t.year, t.month, t.day).millisecondsSinceEpoch ~/ 86400000;
}
