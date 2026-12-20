import '../content/models.dart';

/// Clip ids for the sound of each grapheme of a word, for Sound Train.
/// Uses the word's pattern and dictionary pronunciation to pick the right sound
/// (silent e, long vowels in magic e words, soft c and g, voiced s).
List<String?> graphemeClips(Word w) {
  final g = w.graphemes;
  final out = List<String?>.filled(g.length, null);
  final magicE = w.patterns.any((p) => p.startsWith('magic')) && g.isNotEmpty && g.last == 'e';
  final phon = w.phonemes;
  for (var i = 0; i < g.length; i++) {
    final x = g[i];
    if (magicE && i == g.length - 1) {
      out[i] = null; // silent
      continue;
    }
    if (magicE && 'aeiou'.contains(x) && x.length == 1 && i == _lastVowelIndex(g, g.length - 1)) {
      out[i] = 'ln_$x'; // long vowel says its name
      continue;
    }
    if (x.length > 1) {
      if (x == 'ow' && w.patterns.contains('ow_cow')) {
        out[i] = 'gs_ow_cow';
      } else if (x == 'oo' && w.patterns.contains('oo_short')) {
        out[i] = 'gs_oo_short';
      } else {
        out[i] = 'gs_$x';
      }
      continue;
    }
    if (x == 'y' && i == g.length - 1 && i > 0) {
      out[i] = w.patterns.contains('team_y_long_i') ? 'gs_y_long_i' : 'gs_ee';
      continue;
    }
    if (x == 'c' && i + 1 < g.length && 'eiy'.contains(g[i + 1][0])) {
      out[i] = 'ls_s';
      continue;
    }
    if (x == 'g' && phon.contains('JH')) {
      out[i] = 'ls_j';
      continue;
    }
    if (x == 's' && i == g.length - 1 && phon.isNotEmpty && phon.last == 'Z') {
      out[i] = 'ls_z';
      continue;
    }
    if ('abcdefghijklmnopqrstuvwxyz'.contains(x)) out[i] = 'ls_$x';
  }
  return out;
}

int _lastVowelIndex(List<String> g, int before) {
  for (var i = before - 1; i >= 0; i--) {
    if (g[i].length == 1 && 'aeiou'.contains(g[i])) return i;
  }
  return -1;
}

/// Clip for the first sound of a word.
String firstSoundClip(Word w) {
  final clips = graphemeClips(w);
  return clips.firstWhere((c) => c != null, orElse: () => 'ls_${w.word[0]}')!;
}

/// Whether Sound Train can play every sound of this word.
bool trainable(Word w) {
  if (!w.decodable || w.graphemes.length > 5 || w.syllables > 1) return false;
  final clips = graphemeClips(w);
  return clips.where((c) => c != null).length >= 2;
}
