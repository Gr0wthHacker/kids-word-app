import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart' show AssetBundle;

import 'models.dart';

/// All learning content, loaded once at start and indexed for fast queries.
class ContentRepository {
  ContentRepository({required List<Word> words, required List<Letter> letters, required List<Sentence> sentences})
    : words = List.unmodifiable(words),
      letters = List.unmodifiable(letters..sort((a, b) => a.order.compareTo(b.order))),
      sentences = List.unmodifiable(sentences) {
    for (final w in this.words) {
      _byWord[w.word] = w;
      for (final p in w.patterns) {
        (_byPattern[p] ??= []).add(w);
      }
      if (w.rhyme != null) (_byRhyme[w.rhyme!] ??= []).add(w);
      if (w.firstSound != null) (_byFirstSound[w.firstSound!] ??= []).add(w);
    }
    for (final l in this.letters) {
      _byLetter[l.letter] = l;
    }
  }

  /// Loads content from the asset bundle.
  static Future<ContentRepository> load(AssetBundle bundle) async {
    final wordsJson = jsonDecode(await bundle.loadString('assets/content/words.json')) as List;
    final lettersJson = jsonDecode(await bundle.loadString('assets/content/letters.json')) as List;
    final sentJson = jsonDecode(await bundle.loadString('assets/content/sentences.json')) as List;
    return ContentRepository(
      words: [for (final j in wordsJson) Word.fromJson(j as Map<String, dynamic>)],
      letters: [for (final j in lettersJson) Letter.fromJson(j as Map<String, dynamic>)],
      sentences: [for (var i = 0; i < sentJson.length; i++) Sentence.fromJson(i, sentJson[i] as Map<String, dynamic>)],
    );
  }

  final List<Word> words;
  final List<Letter> letters;
  final List<Sentence> sentences;

  final Map<String, Word> _byWord = {};
  final Map<String, Letter> _byLetter = {};
  final Map<String, List<Word>> _byPattern = {};
  final Map<String, List<Word>> _byRhyme = {};
  final Map<String, List<Word>> _byFirstSound = {};

  Word? word(String w) => _byWord[w];
  Letter letter(String l) => _byLetter[l]!;
  List<Word> byPattern(String p) => _byPattern[p] ?? const [];
  List<Word> rhymesOf(Word w) => (w.rhyme == null ? const <Word>[] : _byRhyme[w.rhyme!]!).where((x) => x.word != w.word).toList();
  List<Word> startingWith(String sound) => _byFirstSound[sound] ?? const [];

  /// Letters in teaching order up to and including [count].
  List<Letter> lettersTaught(int count) => letters.take(count).toList();

  /// Alphabetical letters.
  List<Letter> get alphabet => [...letters]..sort((a, b) => a.letter.compareTo(b.letter));

  Iterable<Word> get pictureWords => words.where((w) => w.hasPicture);

  /// Picks [n] words from [pool] that do not clash with each other or with [avoid].
  /// Returns fewer when the pool runs out.
  List<Word> pickDistinct(Iterable<Word> pool, int n, Random rng, {List<Word> avoid = const []}) {
    final list = pool.toList()..shuffle(rng);
    final out = <Word>[];
    for (final w in list) {
      if (out.length >= n) break;
      if (avoid.any(w.clashesWith) || out.any(w.clashesWith)) continue;
      out.add(w);
    }
    return out;
  }

  /// Picture words to use as wrong choices against [target].
  /// Prefers words of a similar stage and a different first sound and rhyme.
  List<Word> pictureDistractors(
    Word target,
    int n,
    Random rng, {
    bool differentFirstSound = false,
    bool differentRhyme = false,
    int maxStage = 12,
  }) {
    final pool = pictureWords.where((w) {
      if (w.clashesWith(target)) return false;
      if (w.stage > max(maxStage, target.stage)) return false;
      if (differentFirstSound && w.firstSound == target.firstSound) return false;
      if (differentRhyme && w.rhyme != null && w.rhyme == target.rhyme) return false;
      if (w.category == 'colors' || w.category == 'numbers' || w.category == 'shapes') {
        return target.category == w.category;
      }
      return true;
    });
    return pickDistinct(pool, n, rng, avoid: [target]);
  }

  /// Letters (other than [target]) to use as wrong choices. Avoids look-alike pairs
  /// for younger children (b/d, p/q, m/w, n/u) unless [allowLookAlikes].
  List<Letter> letterDistractors(Letter target, int n, Random rng, {Iterable<Letter>? pool, bool allowLookAlikes = false}) {
    const lookAlikes = {
      'b': 'dpq', 'd': 'bpq', 'p': 'bdq', 'q': 'bdp', 'm': 'w', 'w': 'm', 'n': 'u', 'u': 'n',
      'c': 'k', 'k': 'c', // same sound
    };
    final candidates = (pool ?? letters).where((l) {
      if (l.letter == target.letter) return false;
      if (l.sound == target.sound) return false;
      if (!allowLookAlikes && (lookAlikes[target.letter]?.contains(l.letter) ?? false)) return false;
      return true;
    }).toList()..shuffle(rng);
    if (candidates.length < n) {
      final extra = letters.where((l) => l.letter != target.letter && l.sound != target.sound && !candidates.contains(l)).toList()
        ..shuffle(rng);
      candidates.addAll(extra);
    }
    return candidates.take(n).toList();
  }

  /// A short picture word to trace after [l]. The letter's own keyword comes first (sun for s,
  /// fox for x); otherwise the easiest decodable picture word that starts with its sound, or for
  /// a letter with none (u), one that has it inside (cup).
  Word? traceWordFor(Letter l) {
    bool plain(Word w, int maxLen) =>
        w.hasPicture && w.isConcrete && w.word.length >= 3 && w.word.length <= maxLen && RegExp(r'^[a-z]+$').hasMatch(w.word);
    int rank(Word a, Word b) {
      if (a.decodable != b.decodable) return a.decodable ? -1 : 1;
      if (a.word.length != b.word.length) return a.word.length.compareTo(b.word.length);
      return a.stage.compareTo(b.stage);
    }

    final key = word(l.keyword);
    if (key != null && plain(key, 6)) return key;
    final starts = pictureWords.where((w) => plain(w, 5) && w.word.startsWith(l.letter) && w.firstSound == l.sound).toList()
      ..sort(rank);
    if (starts.isNotEmpty) return starts.first;
    final has = pictureWords.where((w) => plain(w, 5) && w.word.contains(l.letter)).toList()..sort(rank);
    return has.firstOrNull;
  }

  /// Sentences at or below a stage whose words are all in the bank.
  List<Sentence> sentencesUpTo(int stage) => sentences.where((s) => s.stage <= stage).toList();
}
