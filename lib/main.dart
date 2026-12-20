import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_services.dart';
import 'audio/audio_service.dart';
import 'content/content_repository.dart';
import 'data/profile_store.dart';
import 'ui/screens/home.dart';
import 'ui/theme.dart';

/// Adds the licenses of bundled art, voice and fonts to the app's license page.
void registerAssetLicenses() {
  LicenseRegistry.addLicense(() async* {
    final apache = await rootBundle.loadString('assets/licenses/Apache-2.0.txt');
    yield LicenseEntryWithLineBreaks(['Noto Emoji (pictures)'], 'Copyright Google LLC.\n\n$apache');
    yield LicenseEntryWithLineBreaks(['Kokoro-82M (voice)'], 'Voice clips generated with the Kokoro-82M model by hexgrad.\n\n$apache');
    yield LicenseEntryWithLineBreaks(['Andika (font)'], await rootBundle.loadString('assets/licenses/OFL-Andika.txt'));
    yield LicenseEntryWithLineBreaks(['Baloo 2 (font)'], await rootBundle.loadString('assets/licenses/OFL-Baloo2.txt'));
  });
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerAssetLicenses();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  final content = await ContentRepository.load(rootBundle);
  final store = ProfileStore(await PrefsStore.open());
  await store.load();
  final audio = PlayersAudioService();
  final services = AppServices(content: content, store: store, audio: audio)..applyAudioSettings();
  runApp(LetterlarkApp(services: services));
}

class LetterlarkApp extends StatefulWidget {
  const LetterlarkApp({super.key, required this.services});
  final AppServices services;
  @override
  State<LetterlarkApp> createState() => _LetterlarkAppState();
}

class _LetterlarkAppState extends State<LetterlarkApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.services.audio.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final a = widget.services.audio;
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      a.pauseAll();
    } else if (state == AppLifecycleState.resumed) {
      a.resumeMusic();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      services: widget.services,
      child: MaterialApp(
        title: 'Letterlark',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        builder: (context, child) {
          // Respect the device text size, within limits the layouts are tested at.
          final mq = MediaQuery.of(context);
          return MediaQuery(
            data: mq.copyWith(textScaler: mq.textScaler.clamp(minScaleFactor: 1, maxScaleFactor: 1.3)),
            child: child!,
          );
        },
        home: const HomeScreen(),
      ),
    );
  }
}
