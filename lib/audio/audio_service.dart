import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Short sound effects, synthesized for this app (see tools/audio/make_sfx.py).
enum Sfx {
  correct, wrong, pop, tap, whoosh, sparkle, star, fanfare, drum, flip, splash, choo, snap, ding, boing, page, unlock,
}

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
    _voice.setReleaseMode(ReleaseMode.stop);
    _music.setReleaseMode(ReleaseMode.loop);
    for (var i = 0; i < _fxPool.length; i++) {
      _fxPool[i].setPlayerMode(PlayerMode.lowLatency);
      _fxPool[i].setReleaseMode(ReleaseMode.stop);
    }
    _voice.onPlayerComplete.listen((_) => _finishVoice());
  }

  final AudioPlayer _voice = AudioPlayer(playerId: 'voice');
  final AudioPlayer _music = AudioPlayer(playerId: 'music');
  final List<AudioPlayer> _fxPool = List.generate(4, (i) => AudioPlayer(playerId: 'fx$i'));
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
    try {
      await _voice.stop();
    } catch (_) {}
  }

  @override
  void sfx(Sfx s) {
    if (effectsVolume <= 0) return;
    final p = _fxPool[_fxNext];
    _fxNext = (_fxNext + 1) % _fxPool.length;
    p.play(AssetSource('audio/sfx/${s.name}.ogg'), volume: effectsVolume).catchError((Object e) {
      debugPrint('sfx ${s.name} failed: $e');
    });
  }

  @override
  Future<void> startMusic() async {
    if (!musicOn || musicVolume <= 0) return stopMusic();
    if (_musicPlaying) {
      await _music.setVolume(musicVolume);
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
    try {
      await _music.stop();
    } catch (_) {}
  }

  @override
  Future<void> pauseAll() async {
    await stopVoice();
    try {
      await _music.pause();
    } catch (_) {}
  }

  @override
  Future<void> resumeMusic() async {
    if (_musicPlaying && musicOn) {
      try {
        await _music.resume();
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _voice.dispose();
    _music.dispose();
    for (final p in _fxPool) {
      p.dispose();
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
