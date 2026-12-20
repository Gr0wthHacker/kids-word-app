import 'package:material_ui/material_ui.dart';

import '../../app_services.dart';
import '../../audio/audio_service.dart';
import '../../data/profile.dart';
import '../../learning/curriculum.dart';
import '../../learning/progress.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/effects.dart';
import '../widgets/lark.dart';
import '../widgets/scene.dart';
import 'lesson_screen.dart';

class LessonCompleteScreen extends StatefulWidget {
  const LessonCompleteScreen({super.key, required this.profile, required this.lesson, required this.reward});
  final ChildProfile profile;
  final Lesson lesson;
  final LessonReward reward;
  @override
  State<LessonCompleteScreen> createState() => _LessonCompleteScreenState();
}

class _LessonCompleteScreenState extends State<LessonCompleteScreen> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..forward();
  late final AppServices s = AppScope.read(context);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      s.audio.sfx(Sfx.fanfare);
      final clips = [
        widget.reward.stars == 3 ? 'p_three_stars' : 'p_great_job',
        if (widget.reward.sticker != null) 'p_lesson_done',
        if (widget.reward.newWorld != null) 'p_new_world',
      ];
      for (var i = 0; i < widget.reward.stars; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 350));
        s.audio.sfx(Sfx.star);
      }
      await s.audio.voices(clips);
    });
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.reward;
    final nextIndex = widget.lesson.index + 1;
    final hasNext = nextIndex < s.curriculum.lessons.length;
    final rm = s.store.settings.reduceMotion;
    return Scaffold(
      body: SceneBackground(
        theme: 'party',
        child: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(
                child: CelebrationLayer(effect: r.stars == 3 ? Celebration.fireworks : Celebration.confetti, reduceMotion: rm),
              ),
              Center(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Lark(
                        size: 140,
                        mood: LarkMood.dance,
                        color: widget.profile.larkColor,
                        hat: LarkHat.values.firstWhere((h) => h.name == widget.profile.hat, orElse: () => LarkHat.none),
                        reduceMotion: rm,
                      ),
                      AnimatedBuilder(
                        animation: c,
                        builder: (context, _) => Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < 3; i++)
                              Transform.scale(
                                scale: Curves.elasticOut.transform(((c.value * 3) - i * 0.5).clamp(0.0, 1.0)),
                                child: Icon(
                                  i < r.stars ? Icons.star_rounded : Icons.star_outline_rounded,
                                  size: 80,
                                  color: i < r.stars ? LarkColors.sunDeep : LarkColors.inkSoft.withValues(alpha: 0.35),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Semantics(label: '${r.stars} stars', child: const SizedBox()),
                      if (r.sticker != null) ...[
                        const SizedBox(height: 10),
                        const Text('New sticker!', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
                        ScaleTransition(
                          scale: CurvedAnimation(
                            parent: c,
                            curve: const Interval(0.5, 1, curve: Curves.elasticOut),
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(color: LarkColors.sun.withValues(alpha: 0.6), blurRadius: 30, spreadRadius: 6),
                              ],
                            ),
                            child: Picture(r.sticker!, size: 110),
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _Big(
                            icon: Icons.replay_rounded,
                            label: 'Play again',
                            color: LarkColors.sky,
                            onTap: () {
                              Navigator.of(context).pushReplacement(
                                MaterialPageRoute<void>(
                                  builder: (_) => LessonScreen(profile: widget.profile, lesson: widget.lesson),
                                ),
                              );
                            },
                            k: 'again',
                          ),
                          const SizedBox(width: 18),
                          _Big(
                            icon: Icons.map_rounded,
                            label: 'Back to the map',
                            color: LarkColors.leaf,
                            onTap: () => Navigator.of(context).pop(),
                            k: 'to-map',
                          ),
                          if (hasNext) ...[
                            const SizedBox(width: 18),
                            _Big(
                              icon: Icons.arrow_forward_rounded,
                              label: 'Next lesson',
                              color: LarkColors.berry,
                              onTap: () {
                                Navigator.of(context).pushReplacement(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        LessonScreen(profile: widget.profile, lesson: s.curriculum.lessons[nextIndex]),
                                  ),
                                );
                              },
                              k: 'next',
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Big extends StatelessWidget {
  const _Big({required this.icon, required this.label, required this.color, required this.onTap, required this.k});
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final String k;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: IconButton.filled(
      key: Key('complete-$k'),
      tooltip: label,
      iconSize: 46,
      style: IconButton.styleFrom(backgroundColor: color, minimumSize: const Size(92, 92)),
      onPressed: onTap,
      icon: Icon(icon, color: Colors.white),
    ),
  );
}
