import 'package:material_ui/material_ui.dart';

import '../../app_services.dart';
import '../theme.dart';
import '../widgets/lark.dart';
import '../widgets/parent_gate.dart';
import '../widgets/scene.dart';

/// Shown when today's play limit is reached. A grown-up can allow more.
class TimeUpScreen extends StatefulWidget {
  const TimeUpScreen({super.key});
  @override
  State<TimeUpScreen> createState() => _TimeUpScreenState();
}

class _TimeUpScreenState extends State<TimeUpScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => AppScope.read(context).audio.voice('p_time_up'));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      body: SceneBackground(
        theme: 'sky',
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Lark(size: 160, mood: LarkMood.sleep),
                const SizedBox(height: 12),
                Text('Time for a break!', style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 24),
                IconButton.filled(
                  key: const Key('timeup-back'),
                  tooltip: 'Back',
                  iconSize: 44,
                  style: IconButton.styleFrom(backgroundColor: LarkColors.leaf, minimumSize: const Size(88, 88)),
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.home_rounded, color: Colors.white),
                ),
                const SizedBox(height: 24),
                TextButton.icon(
                  onPressed: () async {
                    if (await showParentGate(context, random: s.random(), clock: s.clock) && context.mounted) {
                      final p = s.store.active;
                      if (p != null) {
                        p.settings.dailyLimitMinutes = 0;
                        await s.store.save();
                      }
                      if (context.mounted) Navigator.of(context).pop();
                    }
                  },
                  icon: const Icon(Icons.lock_rounded, color: LarkColors.inkSoft),
                  label: const Text('Grown-ups: turn off the limit', style: TextStyle(color: LarkColors.inkSoft, fontSize: 16)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
