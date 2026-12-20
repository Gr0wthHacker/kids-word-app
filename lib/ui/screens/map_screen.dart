import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app_services.dart';
import '../../data/profile.dart';
import '../../learning/curriculum.dart';
import '../../learning/mastery.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/bun.dart';
import '../widgets/parent_gate.dart';
import '../widgets/scene.dart';
import '../../games/game_base.dart' show Pulse;
import 'lesson_screen.dart';
import 'nest_screen.dart';
import 'parent_area.dart';
import 'sticker_book.dart';
import 'tracing_screen.dart';
import 'time_up.dart';

/// The world map: a winding path of lesson stones through six worlds.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key, required this.profile});
  final ChildProfile profile;
  @override
  State<MapScreen> createState() => _MapScreenState();
}

abstract class _Row {}

class _WorldRow extends _Row {
  _WorldRow(this.world);
  final World world;
}

class _LessonRow extends _Row {
  _LessonRow(this.lesson, this.indexInWorld);
  final Lesson lesson;
  final int indexInWorld;
}

class _MapScreenState extends State<MapScreen> {
  final scroll = ScrollController();
  late List<_Row> rows;
  static const double stoneRow = 118;
  static const double worldRow = 150;

  ChildProfile get p => widget.profile;

  @override
  void initState() {
    super.initState();
    final s = AppScope.read(context);
    rows = [];
    for (final w in kWorlds) {
      rows.add(_WorldRow(w));
      final ls = s.curriculum.lessonsInWorld(w.index);
      for (var i = 0; i < ls.length; i++) {
        rows.add(_LessonRow(ls[i], i));
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      s.audio.startMusic();
      _jumpToNext();
      if (!p.introSeen) {
        s.audio.voice('p_tap_to_start');
        p.introSeen = true;
        s.store.save();
      }
    });
  }

  double _offsetOf(int rowIndex) {
    var y = 0.0;
    for (var i = 0; i < rowIndex; i++) {
      y += rows[i] is _WorldRow ? worldRow : stoneRow;
    }
    return y;
  }

  void _jumpToNext() {
    if (!scroll.hasClients) return;
    final s = AppScope.read(context);
    final next = s.progress.nextLesson(p);
    final i = rows.indexWhere((r) => r is _LessonRow && r.lesson.id == next.id);
    final target = (_offsetOf(i) - scroll.position.viewportDimension * 0.4).clamp(0.0, scroll.position.maxScrollExtent);
    scroll.jumpTo(target);
  }

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  Future<void> _play(Lesson l) async {
    final s = AppScope.read(context);
    final limit = p.settings.dailyLimitMinutes;
    final today = epochDay(s.clock());
    if (limit > 0 && p.minutesOn(today) >= limit) {
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const TimeUpScreen()));
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LessonScreen(profile: p, lesson: l),
      ),
    );
    if (mounted) {
      setState(() {});
      _jumpToNext();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final next = s.progress.nextLesson(p);
    final rm = s.store.settings.reduceMotion;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _TopBar(
              profile: p,
              onHome: () => Navigator.of(context).pop(),
              onStickers: () async {
                await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => StickerBookScreen(profile: p)));
                if (mounted) setState(() {});
              },
              onTracing: () async {
                final limit = p.settings.dailyLimitMinutes;
                if (limit > 0 && p.minutesOn(epochDay(s.clock())) >= limit) {
                  await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const TimeUpScreen()));
                  return;
                }
                await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => TracingScreen(profile: p)));
                if (mounted) setState(() {});
              },
              onNest: () async {
                await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => NestScreen(profile: p)));
                if (mounted) setState(() {});
              },
              onParent: () async {
                if (await showParentGate(context, random: s.random(), clock: s.clock) && context.mounted) {
                  await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ParentArea()));
                  if (mounted) setState(() {});
                }
              },
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, c) {
                  return ListView.builder(
                    key: const Key('map-list'),
                    controller: scroll,
                    itemCount: rows.length,
                    itemExtentBuilder: (i, _) => rows[i] is _WorldRow ? worldRow : stoneRow,
                    itemBuilder: (context, i) {
                      final r = rows[i];
                      if (r is _WorldRow) {
                        final open = s.progress.isWorldUnlocked(p, r.world.index);
                        return _WorldBanner(world: r.world, open: open);
                      }
                      final lr = r as _LessonRow;
                      final l = lr.lesson;
                      final unlocked = s.progress.isUnlocked(p, l);
                      final x = 0.5 + 0.3 * sin(l.index * 0.9);
                      return SceneBackground(
                        theme: kWorlds[l.world].theme,
                        child: Stack(
                          children: [
                            Positioned(
                              left: x * c.maxWidth - 46,
                              top: 10,
                              child: _Stone(
                                lesson: l,
                                stars: p.lessonStars[l.id] ?? 0,
                                unlocked: unlocked,
                                isNext: l.id == next.id,
                                upperFirst: p.settings.upperFirst,
                                onTap: unlocked ? () => _play(l) : () => s.audio.voice('p_tap_to_start'),
                              ),
                            ),
                            if (l.id == next.id)
                              Positioned(
                                left: (x < 0.5 ? x * c.maxWidth + 56 : x * c.maxWidth - 150),
                                top: 4,
                                child: Bun(
                                  size: 88,
                                  mood: BunMood.hop,
                                  color: p.bunColor,
                                  hat: BunHat.values.firstWhere((h) => h.name == p.hat, orElse: () => BunHat.none),
                                  reduceMotion: rm,
                                  onTap: () => _play(l),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.profile,
    required this.onHome,
    required this.onStickers,
    required this.onNest,
    required this.onParent,
    required this.onTracing,
  });
  final ChildProfile profile;
  final VoidCallback onHome, onStickers, onNest, onParent, onTracing;
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final compact = c.maxWidth < 520;
        final side = compact ? 44.0 : 56.0;
        Widget btn(IconData icon, String label, VoidCallback onTap, {Key? key, Color color = LarkColors.skyDeep}) => Padding(
          padding: EdgeInsets.symmetric(horizontal: compact ? 1 : 4),
          child: IconButton.filled(
            key: key,
            tooltip: label,
            iconSize: compact ? 26 : 30,
            style: IconButton.styleFrom(backgroundColor: color, minimumSize: Size(side, side)),
            onPressed: onTap,
            icon: Icon(icon),
          ),
        );
        return Container(
          color: LarkColors.paper,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          child: Row(
            children: [
              btn(Icons.home_rounded, 'Change reader', onHome, key: const Key('home-button'), color: LarkColors.inkSoft),
              const SizedBox(width: 4),
              Picture(profile.avatar, size: compact ? 34 : 42),
              if (!compact) ...[
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    profile.name,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
              const SizedBox(width: 8),
              Icon(Icons.star_rounded, color: LarkColors.sunDeep, size: compact ? 26 : 30),
              Text(
                '${profile.availableStars}',
                style: TextStyle(fontSize: compact ? 19 : 22, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              btn(Icons.draw_rounded, 'Tracing', onTracing, key: const Key('tracing-button'), color: LarkColors.leafDeep),
              btn(
                Icons.auto_awesome_rounded,
                'Sticker book',
                onStickers,
                key: const Key('stickers-button'),
                color: LarkColors.berry,
              ),
              btn(Icons.cottage_rounded, "Bun's home", onNest, key: const Key('nest-button'), color: LarkColors.sunDeep),
              btn(Icons.settings_rounded, 'Grown-ups', onParent, key: const Key('map-parent-button'), color: LarkColors.inkSoft),
            ],
          ),
        );
      },
    );
  }
}

class _WorldBanner extends StatelessWidget {
  const _WorldBanner({required this.world, required this.open});
  final World world;
  final bool open;
  @override
  Widget build(BuildContext context) {
    return SceneBackground(
      theme: world.theme,
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(30)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!open)
                const Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: Icon(Icons.lock_rounded, color: LarkColors.inkSoft),
                ),
              Text(world.name, style: Theme.of(context).textTheme.headlineMedium),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stone extends StatelessWidget {
  const _Stone({
    required this.lesson,
    required this.stars,
    required this.unlocked,
    required this.isNext,
    required this.onTap,
    required this.upperFirst,
  });
  final Lesson lesson;
  final int stars;
  final bool unlocked;
  final bool isNext;
  final bool upperFirst;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = switch (lesson.kind) {
      LessonKind.letters => LarkColors.sky,
      LessonKind.letterReview => LarkColors.plum,
      LessonKind.pattern => LarkColors.leaf,
      LessonKind.sight => LarkColors.berry,
      LessonKind.sentences => LarkColors.coral,
    };
    final title = lesson.isLetterLesson && lesson.kind == LessonKind.letters
        ? lesson.letters.map((l) => upperFirst ? l.upper : l.letter).join(' ')
        : lesson.title;
    final picture = lesson.words.where((w) => w.hasPicture).firstOrNull;
    return Semantics(
      button: true,
      enabled: unlocked,
      label: unlocked ? 'Lesson ${lesson.index + 1}, $title, $stars stars' : 'Locked lesson',
      child: GestureDetector(
        key: Key('stone-${lesson.id}'),
        onTap: onTap,
        child: Pulse(
          active: isNext,
          child: Column(
            children: [
              Container(
                width: 92,
                height: 78,
                decoration: BoxDecoration(
                  color: unlocked ? color : const Color(0xFFBFC6CF),
                  borderRadius: BorderRadius.circular(40),
                  border: Border.all(color: isNext ? LarkColors.sun : Colors.white, width: isNext ? 6 : 4),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 6, offset: const Offset(0, 5))],
                ),
                alignment: Alignment.center,
                child: !unlocked
                    ? const Icon(Icons.lock_rounded, color: Colors.white, size: 34)
                    : (picture != null && !lesson.isLetterLesson
                          ? Picture(picture.emoji!, size: 50)
                          : Padding(
                              padding: const EdgeInsets.all(6),
                              child: FittedBox(
                                child: Text(
                                  title,
                                  style: const TextStyle(
                                    fontFamily: LarkText.body,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 30,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            )),
              ),
              if (unlocked) StarRow(stars, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}
