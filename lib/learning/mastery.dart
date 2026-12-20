/// Per-item mastery with Leitner-box spaced review.
library;

/// Days between reviews for each Leitner box.
const List<int> kBoxIntervals = [0, 1, 2, 4, 8, 16];

/// Score at or above which an item counts as mastered.
const int kMasteredScore = 4;

/// Outcome of one item in one round.
enum Outcome {
  /// Correct on the first try with no hint.
  firstTry,

  /// Correct after a retry.
  retry,

  /// Needed the hint (answer shown).
  hinted,
}

/// Learning state of one letter, word or sentence for one child.
class ItemState {
  ItemState({this.score = 0, this.box = 0, this.due = 0, this.seen = 0, this.correct = 0, this.last = 0});

  factory ItemState.fromJson(Map<String, dynamic> j) => ItemState(
    score: (j['s'] as num?)?.toInt() ?? 0,
    box: (j['b'] as num?)?.toInt() ?? 0,
    due: (j['d'] as num?)?.toInt() ?? 0,
    seen: (j['n'] as num?)?.toInt() ?? 0,
    correct: (j['c'] as num?)?.toInt() ?? 0,
    last: (j['l'] as num?)?.toInt() ?? 0,
  );

  int score;
  int box;

  /// Epoch day on which the item is next due for review.
  int due;
  int seen;
  int correct;

  /// Epoch day last seen.
  int last;

  bool get mastered => score >= kMasteredScore;

  Map<String, dynamic> toJson() => {'s': score, 'b': box, 'd': due, 'n': seen, 'c': correct, 'l': last};

  /// Applies an outcome seen on [today] (epoch day).
  void record(Outcome o, int today) {
    seen++;
    last = today;
    switch (o) {
      case Outcome.firstTry:
        correct++;
        score = (score + 1).clamp(0, 5);
        box = (box + 1).clamp(0, kBoxIntervals.length - 1);
      case Outcome.retry:
        // no score change; stay in box
        break;
      case Outcome.hinted:
        score = (score - 1).clamp(0, 5);
        box = 1;
    }
    due = today + kBoxIntervals[box];
  }
}

/// Converts a DateTime to a whole day number, in local time.
int epochDay(DateTime t) => DateTime.utc(t.year, t.month, t.day).millisecondsSinceEpoch ~/ 86400000;

/// Mastery for a whole profile.
class MasteryBook {
  MasteryBook([Map<String, ItemState>? items]) : items = items ?? {};

  factory MasteryBook.fromJson(Map<String, dynamic> j) =>
      MasteryBook({for (final e in j.entries) e.key: ItemState.fromJson(e.value as Map<String, dynamic>)});

  final Map<String, ItemState> items;

  Map<String, dynamic> toJson() => {for (final e in items.entries) e.key: e.value.toJson()};

  ItemState stateOf(String id) => items[id] ??= ItemState();
  ItemState? peek(String id) => items[id];

  void record(String id, Outcome o, int today) => stateOf(id).record(o, today);

  bool isMastered(String id) => items[id]?.mastered ?? false;

  /// Items seen before and due on or before [today], most overdue first.
  List<String> dueForReview(int today, {bool Function(String id)? where}) {
    final due = items.entries.where((e) => e.value.seen > 0 && e.value.due <= today && (where == null || where(e.key))).toList()
      ..sort((a, b) {
        final c = a.value.due.compareTo(b.value.due);
        return c != 0 ? c : a.value.score.compareTo(b.value.score);
      });
    return [for (final e in due) e.key];
  }

  /// Weakest seen items (lowest score), for "needs practice" in the parent area.
  List<String> weakest(int n, {bool Function(String id)? where}) {
    final seen =
        items.entries
            .where((e) => e.value.seen >= 2 && e.value.correct / e.value.seen < 0.75 && (where == null || where(e.key)))
            .toList()
          ..sort((a, b) {
            final ra = a.value.correct / a.value.seen, rb = b.value.correct / b.value.seen;
            return ra.compareTo(rb);
          });
    return [for (final e in seen.take(n)) e.key];
  }

  int masteredCount(String prefix) => items.entries.where((e) => e.key.startsWith(prefix) && e.value.mastered).length;
}

/// Stars for a finished lesson from its outcomes.
int starsFor(List<Outcome> outcomes) {
  if (outcomes.isEmpty) return 1;
  final first = outcomes.where((o) => o == Outcome.firstTry).length / outcomes.length;
  if (first >= 0.8) return 3;
  if (first >= 0.5) return 2;
  return 1;
}
