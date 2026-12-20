import 'dart:math' as math;
import 'dart:ui';

/// Letter shapes for tracing, as ordered strokes on a 100 x 120 grid.
/// Cap height 10, x-height 45, baseline 95, descender 118. Stroke order follows
/// common ball-and-stick handwriting teaching. A stroke with one point is a dot (tap).
class Strokes {
  static const double width = 100;
  static const double height = 120;

  static List<Offset> line(double x1, double y1, double x2, double y2) => _densify([Offset(x1, y1), Offset(x2, y2)]);

  static List<Offset> poly(List<List<double>> pts) => _densify([for (final p in pts) Offset(p[0], p[1])]);

  /// Arc around (cx, cy). Angles in degrees, screen coordinates (0 = right, 90 = down).
  static List<Offset> arc(double cx, double cy, double r, double start, double sweep) {
    final n = math.max(8, (sweep.abs() / 8).round());
    return [
      for (var i = 0; i <= n; i++)
        Offset(
          cx + r * math.cos((start + sweep * i / n) * math.pi / 180),
          cy + r * math.sin((start + sweep * i / n) * math.pi / 180),
        ),
    ];
  }

  static List<Offset> join(List<List<Offset>> parts) => _densify([for (final p in parts) ...p]);

  static List<Offset> dot(double x, double y) => [Offset(x, y)];

  static List<Offset> _densify(List<Offset> pts, {double step = 3}) {
    if (pts.length < 2) return pts;
    final out = <Offset>[pts.first];
    for (var i = 1; i < pts.length; i++) {
      final a = pts[i - 1], b = pts[i];
      final d = (b - a).distance;
      final n = math.max(1, (d / step).ceil());
      for (var k = 1; k <= n; k++) {
        out.add(Offset.lerp(a, b, k / n)!);
      }
    }
    return out;
  }

  static final Map<String, List<List<Offset>>> upper = {
    'A': [line(50, 10, 15, 95), line(50, 10, 85, 95), line(28, 62, 72, 62)],
    'B': [
      line(22, 10, 22, 95),
      join([line(22, 10, 55, 10), arc(55, 31, 21, -90, 180), line(55, 52, 22, 52)]),
      join([line(22, 52, 58, 52), arc(58, 73.5, 21.5, -90, 180), line(58, 95, 22, 95)]),
    ],
    'C': [arc(55, 52, 40, -45, -270)],
    'D': [
      line(22, 10, 22, 95),
      join([line(22, 10, 42, 10), arc(42, 52.5, 42.5, -90, 180), line(42, 95, 22, 95)]),
    ],
    'E': [line(25, 10, 25, 95), line(25, 10, 75, 10), line(25, 52, 65, 52), line(25, 95, 75, 95)],
    'F': [line(25, 10, 25, 95), line(25, 10, 75, 10), line(25, 52, 65, 52)],
    'G': [
      arc(52, 52, 40, -40, -280),
      poly([
        [56, 58],
        [84, 58],
        [84, 94],
      ]),
    ],
    'H': [line(20, 10, 20, 95), line(80, 10, 80, 95), line(20, 52, 80, 52)],
    'I': [line(50, 10, 50, 95), line(30, 10, 70, 10), line(30, 95, 70, 95)],
    'J': [
      join([line(70, 10, 70, 72), arc(48, 72, 22, 0, 170)]),
      line(48, 10, 88, 10),
    ],
    'K': [
      line(22, 10, 22, 95),
      poly([
        [78, 10],
        [22, 58],
        [80, 95],
      ]),
    ],
    'L': [
      poly([
        [25, 10],
        [25, 95],
        [78, 95],
      ]),
    ],
    'M': [
      poly([
        [15, 95],
        [15, 10],
        [50, 70],
        [85, 10],
        [85, 95],
      ]),
    ],
    'N': [
      poly([
        [20, 95],
        [20, 10],
        [80, 95],
        [80, 10],
      ]),
    ],
    'O': [arc(50, 52, 42, -90, -360)],
    'P': [
      line(22, 10, 22, 95),
      join([line(22, 10, 55, 10), arc(55, 32, 22, -90, 180), line(55, 54, 22, 54)]),
    ],
    'Q': [arc(50, 52, 42, -90, -360), line(58, 72, 86, 100)],
    'R': [
      line(22, 10, 22, 95),
      join([line(22, 10, 55, 10), arc(55, 32, 22, -90, 180), line(55, 54, 22, 54)]),
      line(45, 54, 80, 95),
    ],
    'S': [
      join([arc(50, 31, 21, -30, -240), arc(50, 73.5, 21.5, -90, 240)]),
    ],
    'T': [line(50, 10, 50, 95), line(15, 10, 85, 10)],
    'U': [
      join([line(20, 10, 20, 65), arc(50, 65, 30, 180, -180), line(80, 65, 80, 10)]),
    ],
    'V': [
      poly([
        [15, 10],
        [50, 95],
        [85, 10],
      ]),
    ],
    'W': [
      poly([
        [10, 10],
        [30, 95],
        [50, 35],
        [70, 95],
        [90, 10],
      ]),
    ],
    'X': [line(18, 10, 82, 95), line(82, 10, 18, 95)],
    'Y': [
      line(18, 10, 50, 52),
      poly([
        [82, 10],
        [50, 52],
        [50, 95],
      ]),
    ],
    'Z': [
      poly([
        [18, 10],
        [82, 10],
        [18, 95],
        [82, 95],
      ]),
    ],
  };

  static final Map<String, List<List<Offset>>> lower = {
    'a': [arc(50, 70, 25, -30, -360), line(75, 45, 75, 95)],
    'b': [line(25, 10, 25, 95), arc(50, 70, 25, 180, 360)],
    'c': [arc(52, 70, 25, -45, -270)],
    'd': [arc(48, 70, 25, -30, -360), line(75, 10, 75, 95)],
    'e': [
      join([line(26, 70, 76, 70), arc(51, 70, 25, 0, -300)]),
    ],
    'f': [
      join([arc(62, 25, 15, -10, -170), line(47, 25, 47, 95)]),
      line(30, 47, 68, 47),
    ],
    'g': [
      arc(50, 70, 25, -30, -360),
      join([line(75, 45, 75, 104), arc(53, 104, 22, 0, 160)]),
    ],
    'h': [
      line(25, 10, 25, 95),
      join([arc(50, 70, 25, 180, 180), line(75, 70, 75, 95)]),
    ],
    'i': [line(50, 45, 50, 95), dot(50, 27)],
    'j': [
      join([line(55, 45, 55, 106), arc(37, 106, 18, 0, 150)]),
      dot(55, 27),
    ],
    'k': [
      line(25, 10, 25, 95),
      poly([
        [70, 45],
        [25, 76],
        [72, 95],
      ]),
    ],
    'l': [line(50, 10, 50, 95)],
    'm': [
      line(18, 45, 18, 95),
      join([arc(34, 62, 16, 180, 180), line(50, 62, 50, 95)]),
      join([arc(66, 62, 16, 180, 180), line(82, 62, 82, 95)]),
    ],
    'n': [
      line(25, 45, 25, 95),
      join([arc(50, 68, 25, 180, 180), line(75, 68, 75, 95)]),
    ],
    'o': [arc(50, 70, 25, -90, -360)],
    'p': [line(25, 45, 25, 118), arc(50, 70, 25, 180, 360)],
    'q': [arc(48, 70, 25, -30, -360), line(75, 45, 75, 118)],
    'r': [line(30, 45, 30, 95), arc(52, 67, 22, 180, 120)],
    's': [
      join([arc(50, 57.5, 12.5, -30, -240), arc(50, 82.5, 12.5, -90, 240)]),
    ],
    't': [
      join([line(45, 15, 45, 85), arc(57, 85, 12, 180, -120)]),
      line(28, 45, 66, 45),
    ],
    'u': [
      join([line(25, 45, 25, 72), arc(50, 72, 25, 180, -180), line(75, 72, 75, 45)]),
      line(75, 45, 75, 95),
    ],
    'v': [
      poly([
        [20, 45],
        [50, 95],
        [80, 45],
      ]),
    ],
    'w': [
      poly([
        [12, 45],
        [30, 95],
        [50, 55],
        [70, 95],
        [88, 45],
      ]),
    ],
    'x': [line(22, 45, 78, 95), line(78, 45, 22, 95)],
    'y': [line(20, 45, 50, 95), line(80, 45, 40, 118)],
    'z': [
      poly([
        [22, 45],
        [78, 45],
        [22, 95],
        [78, 95],
      ]),
    ],
  };

  static List<List<Offset>> of(String ch) => (ch.toUpperCase() == ch ? upper[ch] : lower[ch]) ?? const [];
}

/// Follows a finger along one letter's strokes.
class TraceTracker {
  TraceTracker(this.strokes, {this.tolerance = 14});

  final List<List<Offset>> strokes;

  /// Allowed distance from the path, in grid units.
  final double tolerance;

  int stroke = 0;
  int index = 0;
  int slips = 0;
  bool _tracking = false;

  /// Finished strokes and the current partial trail, for drawing.
  final List<List<Offset>> trails = [];

  bool get done => stroke >= strokes.length;
  List<Offset> get current => done ? const [] : strokes[stroke];
  Offset? get nextPoint => done ? null : (current.length == 1 ? current.first : current[math.min(index, current.length - 1)]);
  double get progress {
    final total = strokes.fold<int>(0, (a, s) => a + s.length);
    var got = 0;
    for (var i = 0; i < stroke; i++) {
      got += strokes[i].length;
    }
    return total == 0 ? 1 : (got + (done ? 0 : index)) / total;
  }

  /// Finger down. Returns true when it starts on the path.
  bool start(Offset p) {
    if (done) return false;
    final pts = current;
    if (pts.length == 1) {
      if ((p - pts.first).distance <= tolerance * 1.4) {
        trails.add([pts.first]);
        _advanceStroke();
        return true;
      }
      slips++;
      return false;
    }
    if ((p - pts[index]).distance <= tolerance * 1.4) {
      _tracking = true;
      if (trails.length <= stroke) trails.add([pts[index]]);
      return true;
    }
    slips++;
    return false;
  }

  /// Finger moves. Returns true if the stroke or letter was completed by this move.
  bool move(Offset p) {
    if (!_tracking || done) return false;
    final pts = current;
    final ahead = math.min(pts.length - 1, index + 8);
    var best = -1;
    for (var k = index + 1; k <= ahead; k++) {
      if ((p - pts[k]).distance <= tolerance) best = k;
    }
    if (best > index) {
      for (var k = index + 1; k <= best; k++) {
        trails[stroke].add(pts[k]);
      }
      index = best;
      if (index >= pts.length - 1) {
        _tracking = false;
        _advanceStroke();
        return true;
      }
    } else {
      var near = double.infinity;
      for (var k = index; k <= ahead; k++) {
        near = math.min(near, (p - pts[k]).distance);
      }
      if (near > tolerance * 2.4) {
        _tracking = false;
        slips++;
      }
    }
    return false;
  }

  void end() => _tracking = false;

  void _advanceStroke() {
    stroke++;
    index = 0;
  }
}
