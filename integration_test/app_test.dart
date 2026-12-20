import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:letterlark/app_services.dart';
import 'package:letterlark/audio/audio_service.dart';
import 'package:letterlark/content/content_repository.dart';
import 'package:letterlark/data/profile_store.dart';
import 'package:letterlark/games/game_base.dart';
import 'package:letterlark/main.dart';
import 'package:letterlark/ui/screens/lesson_complete.dart';
import 'package:letterlark/ui/screens/map_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppServices> realServices() async {
  final content = await ContentRepository.load(rootBundle);
  final store = ProfileStore(await PrefsStore.open());
  await store.load();
  return AppServices(content: content, store: store, audio: PlayersAudioService())..applyAudioSettings();
}

Future<void> settle(WidgetTester t, [int ms = 1500]) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> playLesson(WidgetTester t) async {
  for (var guard = 0; guard < 400; guard++) {
    if (find.byType(LessonCompleteScreen).evaluate().isNotEmpty) return;
    final games = find.byWidgetPredicate((w) => w is GameWidget);
    if (games.evaluate().isNotEmpty) {
      final st = t.state<GameState>(games.first);
      if (!st.busy && !st.finished) st.debugAct(true);
    }
    await settle(t, 600);
  }
  fail('lesson did not finish');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('first run, a full lesson with real audio, and progress kept after restart', (t) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    var s = await realServices();
    await t.pumpWidget(LetterlarkApp(services: s));
    await settle(t);

    // First run: create a reader.
    await t.enterText(find.byKey(const Key('name-field')), 'Mia');
    await t.testTextInput.receiveAction(TextInputAction.done);
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(t, 800);
    await t.ensureVisible(find.byKey(const Key('age-older')));
    await t.tap(find.byKey(const Key('age-older')));
    await t.pump();
    await t.ensureVisible(find.byKey(const Key('create-profile')));
    await settle(t, 300);
    await t.tap(find.byKey(const Key('create-profile')));
    await settle(t, 3000);
    expect(find.byType(MapScreen), findsOneWidget);

    // Play the first lesson to the end.
    final first = s.curriculum.lessons.first;
    await t.tap(find.byKey(Key('stone-${first.id}')));
    await settle(t, 2000);
    await playLesson(t);
    expect(find.byType(LessonCompleteScreen), findsOneWidget);
    await settle(t, 3000);
    await t.tap(find.byKey(const Key('complete-to-map')));
    await settle(t, 2000);
    expect(find.byType(MapScreen), findsOneWidget);
    expect(s.store.active!.completed(first.id), isTrue);
    expect(s.store.active!.stickers, isNotEmpty);

    // Start the second lesson and stop part way: the quit dialog works.
    await t.tap(find.byKey(Key('stone-${s.curriculum.lessons[1].id}')));
    await settle(t, 2000);
    await t.tap(find.byKey(const Key('quit-lesson')));
    await settle(t, 800);
    await t.tap(find.byKey(const Key('confirm-quit')));
    await settle(t, 1500);
    expect(find.byType(MapScreen), findsOneWidget);

    // "Restart": new services read the saved data from disk.
    // Unmounting the app disposes its audio, as closing the app does.
    await t.pumpWidget(const SizedBox());
    await settle(t, 500);
    s = await realServices();
    await t.pumpWidget(LetterlarkApp(services: s));
    await settle(t, 2000);
    expect(find.text('Mia'), findsOneWidget);
    expect(s.store.profiles.single.completed(first.id), isTrue);
  });
}
