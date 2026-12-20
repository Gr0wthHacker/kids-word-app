import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_services.dart';
import 'audio/audio_service.dart';
import 'content/content_repository.dart';
import 'data/profile_store.dart';
import 'ui/screens/home.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
