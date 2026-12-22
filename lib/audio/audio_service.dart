import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Short sound effects, synthesized for this app (see tools/audio/make_sfx.py).
enum Sfx { correct, wrong, pop, tap, whoosh, sparkle, star, fanfare, drum, flip, splash, choo, snap, ding, boing, page, unlock, chomp }

/// Plays voice clips, effects and music. Implementations: [PlayersAudioService] on device,
/// [FakeAudioService] in tests.
abstract class AudioService {
  double voiceVolume = 1;
  double effectsVolume = 0.8;
  double musicVolume = 0.35;
  bool musicOn = true;

  /// Plays a voice clip by id (e.g. `w_cat`, `ls_m`, `p_great_job`). Completes when it ends,
  /// when it is interrupted by another voice clip, or when it fails.
  Future<void> voice(String id);

  /// Plays several voice clips one after another, with a short gap.
  Future<void> voices(List<String> ids, {Duration gap = const Duration(milliseconds: 180)}) async {
    final token = ++_sequence;
    for (final id in ids) {
      if (token != _sequence) return;
      await voice(id);
      if (token != _sequence) return;
      await Future<void>.delayed(gap);
    }
  }

  int _sequence = 0;

  /// Stops any voice clip and cancels sequences.
  Future<void> stopVoice() async {
    _sequence++;
    await stopVoiceImpl();
  }

  @protected
  Future<void> stopVoiceImpl();

  void sfx(Sfx s);

  Future<void> startMusic();
  Future<void> stopMusic();
  Future<void> pauseAll();
  Future<void> resumeMusic();
  void dispose();
}

class PlayersAudioService extends AudioService {
  PlayersAudioService() {
    AudioCache.instance.prefix = 'assets/';
    _quiet(_voice.setReleaseMode(ReleaseMode.stop));
    _quiet(_music.setReleaseMode(ReleaseMode.loop));
    // The app never reads playback position. The default updater asks for a new frame on
    // every frame while anything plays, which with looping music keeps the screen redrawing
    // and the battery draining.
    for (final p in [_voice, _music, ..._fxPool]) {
      p.positionUpdater = null;
    }
    for (final p in _fxPool) {
      _quiet(p.setPlayerMode(PlayerMode.lowLatency));
      _quiet(p.setReleaseMode(ReleaseMode.stop));
    }
    _voice.onPlayerComplete.listen((_) => _finishVoice());
  }

  // Each service gets its own players (default unique ids), so a second instance never
  // shares a native player with one that is being disposed.
  final AudioPlayer _voice = AudioPlayer();
  final AudioPlayer _music = AudioPlayer();
  final List<AudioPlayer> _fxPool = List.generate(4, (_) => AudioPlayer());
  bool _disposed = false;

  static void _quiet(Future<void> f) {
    f.catchError((Object e) => debugPrint('audio: $e'));
  }
  int _fxNext = 0;
  Completer<void>? _voiceDone;
  bool _musicPlaying = false;

  void _finishVoice() {
    final c = _voiceDone;
    _voiceDone = null;
    if (c != null && !c.isCompleted) c.complete();
  }

  @override
  Future<void> voice(String id) async {
    _finishVoice();
    if (_disposed) return;
    final done = Completer<void>();
    _voiceDone = done;
    try {
      await _voice.stop();
      await _voice.setVolume(voiceVolume);
      await _voice.play(AssetSource('audio/voice/$id.ogg'));
    } catch (e) {
      debugPrint('voice $id failed: $e');
      _finishVoice();
    }
    // Safety net so a lost completion event never blocks a game.
    return done.future.timeout(const Duration(seconds: 8), onTimeout: () {});
  }

  @override
  Future<void> stopVoiceImpl() async {
    _finishVoice();
    if (_disposed) return;
    try {
      await _voice.stop();
    } catch (_) {}
  }

  @override
  void sfx(Sfx s) {
    if (_disposed || effectsVolume <= 0) return;
    final p = _fxPool[_fxNext];
    _fxNext = (_fxNext + 1) % _fxPool.length;
    p.play(AssetSource('audio/sfx/${s.name}.ogg'), volume: effectsVolume).catchError((Object e) {
      debugPrint('sfx ${s.name} failed: $e');
    });
  }

  @override
  Future<void> startMusic() async {
    if (_disposed) return;
    if (!musicOn || musicVolume <= 0) return stopMusic();
    if (_musicPlaying) {
      try {
        await _music.setVolume(musicVolume);
      } catch (_) {}
      return;
    }
    _musicPlaying = true;
    try {
      await _music.play(AssetSource('audio/music/meadow_loop.ogg'), volume: musicVolume);
    } catch (e) {
      _musicPlaying = false;
    }
  }

  @override
  Future<void> stopMusic() async {
    _musicPlaying = false;
    if (_disposed) return;
    try {
      await _music.stop();
    } catch (_) {}
  }

  @override
  Future<void> pauseAll() async {
    await stopVoice();
    if (_disposed) return;
    try {
      await _music.pause();
    } catch (_) {}
  }

  @override
  Future<void> resumeMusic() async {
    if (!_disposed && _musicPlaying && musicOn) {
      try {
        await _music.resume();
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _finishVoice();
    _musicPlaying = false;
    for (final p in [_voice, _music, ..._fxPool]) {
      _quiet(p.dispose());
    }
  }
}

/// Records calls instead of playing; used by tests and as a silent fallback.
class FakeAudioService extends AudioService {
  final List<String> played = [];
  final List<Sfx> effects = [];
  bool musicPlaying = false;

  @override
  Future<void> voice(String id) async {
    played.add(id);
  }

  @override
  Future<void> stopVoiceImpl() async {}

  @override
  void sfx(Sfx s) => effects.add(s);

  @override
  Future<void> startMusic() async => musicPlaying = musicOn;
  @override
  Future<void> stopMusic() async => musicPlaying = false;
  @override
  Future<void> pauseAll() async {}
  @override
  Future<void> resumeMusic() async {}
  @override
  void dispose() {}
}
