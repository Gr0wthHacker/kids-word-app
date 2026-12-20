import '../learning/mastery.dart';

/// Age band chosen by the parent. Drives game difficulty.
enum AgeBand { younger, older }

/// Per-child settings the parent can change.
class ChildSettings {
  ChildSettings({this.upperFirst = false, this.dailyLimitMinutes = 0});

  factory ChildSettings.fromJson(Map<String, dynamic> j) => ChildSettings(
    upperFirst: j['upperFirst'] as bool? ?? false,
    dailyLimitMinutes: (j['limit'] as num?)?.toInt() ?? 0,
  );

  bool upperFirst;

  /// 0 means no limit.
  int dailyLimitMinutes;

  Map<String, dynamic> toJson() => {'upperFirst': upperFirst, 'limit': dailyLimitMinutes};
}

/// A placed sticker on a sticker book page.
class PlacedSticker {
  PlacedSticker(this.emoji, this.page, this.x, this.y, {this.scale = 1});
  factory PlacedSticker.fromJson(Map<String, dynamic> j) => PlacedSticker(
    j['e'] as String,
    (j['p'] as num).toInt(),
    (j['x'] as num).toDouble(),
    (j['y'] as num).toDouble(),
    scale: (j['s'] as num?)?.toDouble() ?? 1,
  );
  final String emoji;
  final int page;

  /// Position as a fraction of the page (0..1).
  double x;
  double y;
  double scale;
  Map<String, dynamic> toJson() => {'e': emoji, 'p': page, 'x': x, 'y': y, 's': scale};
}

/// One child's profile and progress. Stored only on this device.
class ChildProfile {
  ChildProfile({
    required this.id,
    required this.name,
    required this.avatar,
    required this.ageBand,
    ChildSettings? settings,
    MasteryBook? mastery,
    Map<String, int>? lessonStars,
    Map<String, int>? playCounts,
    List<String>? stickers,
    List<PlacedSticker>? placed,
    this.spentStars = 0,
    List<String>? hats,
    this.hat,
    this.bunColor = 0,
    Map<String, int>? minutesByDay,
    this.unlockAll = false,
    this.introSeen = false,
    Set<String>? seenGames,
    Set<String>? tracedLetters,
  }) : seenGames = seenGames ?? {},
       tracedLetters = tracedLetters ?? {},
       settings = settings ?? ChildSettings(),
       mastery = mastery ?? MasteryBook(),
       lessonStars = lessonStars ?? {},
       playCounts = playCounts ?? {},
       stickers = stickers ?? [],
       placed = placed ?? [],
       hats = hats ?? [],
       minutesByDay = minutesByDay ?? {};

  factory ChildProfile.fromJson(Map<String, dynamic> j) => ChildProfile(
    id: j['id'] as String,
    name: j['name'] as String? ?? 'Reader',
    avatar: j['avatar'] as String? ?? '🦊',
    ageBand: (j['age'] as String?) == 'older' ? AgeBand.older : AgeBand.younger,
    settings: ChildSettings.fromJson((j['settings'] as Map?)?.cast<String, dynamic>() ?? const {}),
    mastery: MasteryBook.fromJson((j['mastery'] as Map?)?.cast<String, dynamic>() ?? const {}),
    lessonStars: ((j['stars'] as Map?) ?? const {}).map((k, v) => MapEntry(k as String, (v as num).toInt())),
    playCounts: ((j['plays'] as Map?) ?? const {}).map((k, v) => MapEntry(k as String, (v as num).toInt())),
    stickers: List<String>.from(j['stickers'] as List? ?? const []),
    placed: [
      for (final p in (j['placed'] as List? ?? const [])) PlacedSticker.fromJson((p as Map).cast<String, dynamic>()),
    ],
    spentStars: (j['spent'] as num?)?.toInt() ?? 0,
    hats: List<String>.from(j['hats'] as List? ?? const []),
    hat: j['hat'] as String?,
    bunColor: (j['larkColor'] as num?)?.toInt() ?? 0,
    minutesByDay: ((j['minutes'] as Map?) ?? const {}).map((k, v) => MapEntry(k as String, (v as num).toInt())),
    unlockAll: j['unlockAll'] as bool? ?? false,
    introSeen: j['introSeen'] as bool? ?? false,
    seenGames: {...List<String>.from(j['seenGames'] as List? ?? const [])},
    tracedLetters: {...List<String>.from(j['traced'] as List? ?? const [])},
  );

  final String id;
  String name;
  String avatar;
  AgeBand ageBand;
  final ChildSettings settings;
  final MasteryBook mastery;

  /// Best stars per lesson id.
  final Map<String, int> lessonStars;
  final Map<String, int> playCounts;

  /// Stickers earned (emoji), in order.
  final List<String> stickers;
  final List<PlacedSticker> placed;
  int spentStars;
  final List<String> hats;
  String? hat;
  int bunColor;

  /// Minutes played per epoch day (as string key).
  final Map<String, int> minutesByDay;
  bool unlockAll;
  bool introSeen;

  /// Game types this child has played; the first round of a new one starts with a demo.
  final Set<String> seenGames;

  /// Letters finished in the Tracing corner (big, small and a word).
  final Set<String> tracedLetters;

  bool get younger => ageBand == AgeBand.younger;
  int get totalStars => lessonStars.values.fold(0, (a, b) => a + b);
  int get availableStars => totalStars - spentStars;
  bool completed(String lessonId) => (lessonStars[lessonId] ?? 0) > 0;

  int minutesOn(int day) => minutesByDay['$day'] ?? 0;
  void addMinutes(int day, int minutes) {
    minutesByDay['$day'] = minutesOn(day) + minutes;
    // keep 60 days
    final keys = minutesByDay.keys.map(int.parse).toList()..sort();
    while (keys.length > 60) {
      minutesByDay.remove('${keys.removeAt(0)}');
    }
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'avatar': avatar,
    'age': ageBand.name,
    'settings': settings.toJson(),
    'mastery': mastery.toJson(),
    'stars': lessonStars,
    'plays': playCounts,
    'stickers': stickers,
    'placed': [for (final p in placed) p.toJson()],
    'spent': spentStars,
    'hats': hats,
    'hat': hat,
    'larkColor': bunColor,
    'minutes': minutesByDay,
    'unlockAll': unlockAll,
    'introSeen': introSeen,
    'seenGames': seenGames.toList()..sort(),
    'traced': tracedLetters.toList()..sort(),
  };
}

/// Device-wide settings (shared by all children).
class AppSettings {
  AppSettings({
    this.voiceVolume = 1.0,
    this.effectsVolume = 0.8,
    this.music = true,
    this.musicVolume = 0.35,
    this.reduceMotion = false,
    this.leftHanded = false,
  });

  factory AppSettings.fromJson(Map<String, dynamic> j) => AppSettings(
    voiceVolume: (j['voice'] as num?)?.toDouble() ?? 1.0,
    effectsVolume: (j['fx'] as num?)?.toDouble() ?? 0.8,
    music: j['music'] as bool? ?? true,
    musicVolume: (j['musicVol'] as num?)?.toDouble() ?? 0.35,
    reduceMotion: j['reduceMotion'] as bool? ?? false,
    leftHanded: j['leftHanded'] as bool? ?? false,
  );

  double voiceVolume;
  double effectsVolume;
  bool music;
  double musicVolume;
  bool reduceMotion;
  bool leftHanded;

  Map<String, dynamic> toJson() => {
    'voice': voiceVolume,
    'fx': effectsVolume,
    'music': music,
    'musicVol': musicVolume,
    'reduceMotion': reduceMotion,
    'leftHanded': leftHanded,
  };
}
