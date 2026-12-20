import 'dart:math';

import 'package:flutter/widgets.dart';

import 'audio/audio_service.dart';
import 'content/content_repository.dart';
import 'data/profile_store.dart';
import 'learning/curriculum.dart';
import 'learning/lesson_builder.dart';
import 'learning/progress.dart';

/// Everything screens and games need, provided through [AppScope].
class AppServices {
  AppServices({
    required this.content,
    required this.store,
    required this.audio,
    DateTime Function()? clock,
    Random Function()? randomFactory,
  })  : curriculum = Curriculum(content),
        clock = clock ?? DateTime.now,
        _randomFactory = randomFactory ?? Random.new {
    builder = LessonBuilder(content: content, curriculum: curriculum);
    progress = Progress(curriculum, content);
  }

  final ContentRepository content;
  final ProfileStore store;
  final AudioService audio;
  final Curriculum curriculum;
  late final LessonBuilder builder;
  late final Progress progress;
  final DateTime Function() clock;
  final Random Function() _randomFactory;

  Random random() => _randomFactory();

  /// Pushes the saved volume settings to the audio service.
  void applyAudioSettings() {
    final s = store.settings;
    audio
      ..voiceVolume = s.voiceVolume
      ..effectsVolume = s.effectsVolume
      ..musicVolume = s.musicVolume
      ..musicOn = s.music;
  }
}

class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.services, required super.child});

  final AppServices services;

  static AppServices of(BuildContext context) {
    final s = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(s != null, 'No AppScope above this widget');
    return s!.services;
  }

  /// Reads services without listening (for callbacks).
  static AppServices read(BuildContext context) =>
      (context.getElementForInheritedWidgetOfExactType<AppScope>()!.widget as AppScope).services;

  @override
  bool updateShouldNotify(AppScope oldWidget) => services != oldWidget.services;
}
