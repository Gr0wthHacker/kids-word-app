import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:letterlark/content/models.dart';
import 'package:letterlark/games/phonics_audio.dart';

import 'helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('word bank is large and fully tagged', () async {
    final c = await loadContent();
    expect(c.words.length, greaterThanOrEqualTo(2000));
    expect(c.letters.length, 26);
    expect(c.sentences.length, greaterThan(300));
    expect(c.pictureWords.length, greaterThan(400));
    for (final w in c.words) {
      expect(w.word, matches(RegExp(r"^[a-z']+$")), reason: w.word);
      expect(w.stage, inInclusiveRange(1, 12), reason: w.word);
      expect(w.syllables, greaterThan(0), reason: w.word);
    }
  });

  test('every picture and voice clip the content needs is bundled', () async {
    final c = await loadContent();
    for (final w in c.pictureWords) {
      expect(File(pictureAsset(w.emoji!)).existsSync(), isTrue, reason: '${w.word} picture');
    }
    for (final w in c.words) {
      expect(File('assets/audio/voice/${w.audioId}.ogg').existsSync(), isTrue, reason: '${w.word} voice');
    }
    for (final l in c.letters) {
      expect(File('assets/audio/voice/${l.nameAudio}.ogg').existsSync(), isTrue);
      expect(File('assets/audio/voice/${l.soundAudio}.ogg').existsSync(), isTrue);
      expect(l.keywordEmoji, isNotNull);
      if (l.letter != 'x') {
        expect(
          c.word(l.keyword)?.firstSound,
          anyOf(l.sound, l.sound.split('-').first),
          reason: 'keyword ${l.keyword} for ${l.letter}',
        );
      }
    }
    for (final s in c.sentences) {
      expect(File('assets/audio/voice/${s.audio}.ogg').existsSync(), isTrue, reason: s.text);
      expect(File(pictureAsset(s.emoji)).existsSync(), isTrue, reason: s.text);
    }
  });

  test('every sound train word has a clip for each sound', () async {
    final c = await loadContent();
    var count = 0;
    for (final w in c.words.where(trainable)) {
      count++;
      for (final clip in graphemeClips(w)) {
        if (clip == null) continue;
        expect(File('assets/audio/voice/$clip.ogg').existsSync(), isTrue, reason: '${w.word}: $clip');
      }
    }
    expect(count, greaterThan(500));
  });

  test('magic e words use the long vowel and a silent e', () async {
    final c = await loadContent();
    expect(graphemeClips(c.word('cake')!), ['ls_c', 'ln_a', 'ls_k', null]);
    expect(graphemeClips(c.word('kite')!), ['ls_k', 'ln_i', 'ls_t', null]);
    expect(graphemeClips(c.word('ship')!), ['gs_sh', 'ls_i', 'ls_p']);
    expect(graphemeClips(c.word('cow')!), ['ls_c', 'gs_ow_cow']);
    expect(graphemeClips(c.word('snow')!), ['ls_s', 'ls_n', 'gs_ow']);
    expect(graphemeClips(c.word('book')!), ['ls_b', 'gs_oo_short', 'ls_k']);
  });

  test('picture distractors never clash with the target', () async {
    final c = await loadContent();
    final r = Random(3);
    for (final w in c.pictureWords) {
      final ds = c.pictureDistractors(w, 3, r);
      expect(ds.length, 3, reason: w.word);
      for (final d in ds) {
        expect(d.clashesWith(w), isFalse, reason: '${w.word} vs ${d.word}');
        expect(d.emoji, isNot(w.emoji));
      }
      final fs = c.pictureDistractors(w, 3, r, differentFirstSound: true, maxStage: 6);
      for (final d in fs) {
        expect(d.firstSound, isNot(w.firstSound), reason: '${w.word} vs ${d.word}');
      }
    }
  });

  test('no two different picture words share a picture unless they are synonyms', () async {
    final c = await loadContent();
    final byEmoji = <String, List<Word>>{};
    for (final w in c.pictureWords) {
      (byEmoji[w.emoji!] ??= []).add(w);
    }
    for (final e in byEmoji.entries.where((e) => e.value.length > 1)) {
      final g = e.value.map((w) => w.synonymGroup).toSet();
      expect(g.length == 1 && g.first != null, isTrue, reason: '${e.key}: ${e.value}');
    }
  });

  test('letter distractors never share the target sound', () async {
    final c = await loadContent();
    final r = Random(1);
    for (final l in c.letters) {
      for (var i = 0; i < 20; i++) {
        final ds = c.letterDistractors(l, 3, r);
        expect(ds.length, 3);
        expect(ds.any((d) => d.sound == l.sound || d.letter == l.letter), isFalse, reason: l.letter);
      }
    }
    // c and k make the same sound, so they are never offered against each other.
    expect(c.letterDistractors(c.letter('c'), 20, r).map((l) => l.letter), isNot(contains('k')));
  });

  test('rhymes come from pronunciation, not spelling', () async {
    final c = await loadContent();
    final cat = c.word('cat')!;
    expect(c.rhymesOf(cat).map((w) => w.word), containsAll(['hat', 'bat', 'mat']));
    expect(c.rhymesOf(cat).map((w) => w.word), isNot(contains('cut')));
  });
}
