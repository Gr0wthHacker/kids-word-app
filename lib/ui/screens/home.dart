import 'package:material_ui/material_ui.dart';

import '../../app_services.dart';
import '../../data/profile.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/lark.dart';
import '../widgets/parent_gate.dart';
import '../widgets/scene.dart';
import 'map_screen.dart';
import 'onboarding.dart';
import 'parent_area.dart';

/// Decides where the app starts: first setup, profile picker or the map.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return ListenableBuilder(
      listenable: s.store,
      builder: (context, _) {
        if (s.store.profiles.isEmpty) {
          return CreateProfileScreen(firstRun: true, onCreated: (p) => _open(p));
        }
        return ProfilePicker(onPick: _open);
      },
    );
  }

  Future<void> _open(ChildProfile p) async {
    final s = AppScope.read(context);
    await s.store.select(p);
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => MapScreen(profile: p)));
    if (mounted) setState(() {});
  }
}

class ProfilePicker extends StatefulWidget {
  const ProfilePicker({super.key, required this.onPick});
  final void Function(ChildProfile p) onPick;
  @override
  State<ProfilePicker> createState() => _ProfilePickerState();
}

class _ProfilePickerState extends State<ProfilePicker> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final s = AppScope.read(context);
      s.applyAudioSettings();
      s.audio.startMusic();
      s.audio.voice('p_pick_profile');
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final profiles = s.store.profiles;
    return Scaffold(
      body: SceneBackground(
        theme: 'meadow',
        child: SafeArea(
          child: Stack(
            children: [
              Positioned(
                right: 12,
                top: 8,
                child: IconButton.filledTonal(
                  key: const Key('parent-button'),
                  tooltip: 'Grown-ups',
                  iconSize: 30,
                  onPressed: () async {
                    if (await showParentGate(context, random: s.random(), clock: s.clock) && context.mounted) {
                      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ParentArea()));
                      if (mounted) setState(() {});
                    }
                  },
                  icon: const Icon(Icons.settings_rounded),
                ),
              ),
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Lark(
                        size: 130,
                        mood: LarkMood.wave,
                        reduceMotion: s.store.settings.reduceMotion,
                        onTap: () => s.audio.voice('p_pick_profile'),
                      ),
                      Text(
                        'Letterlark',
                        style: Theme.of(context).textTheme.displayLarge?.copyWith(fontSize: 52, color: LarkColors.skyDeep),
                      ),
                      const SizedBox(height: 18),
                      Wrap(
                        spacing: 18,
                        runSpacing: 18,
                        alignment: WrapAlignment.center,
                        children: [
                          for (final p in profiles)
                            Semantics(
                              button: true,
                              label: 'Play as ${p.name}',
                              child: GestureDetector(
                                key: Key('profile-${p.id}'),
                                onTap: () => widget.onPick(p),
                                child: Container(
                                  width: 150,
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(28),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.1),
                                        blurRadius: 10,
                                        offset: const Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    children: [
                                      Picture(p.avatar, size: 80),
                                      Text(
                                        p.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                                      ),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          const Icon(Icons.star_rounded, color: LarkColors.sunDeep),
                                          Text(
                                            '${p.totalStars}',
                                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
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
