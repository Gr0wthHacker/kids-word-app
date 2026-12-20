import 'package:material_ui/material_ui.dart';

import '../../app_services.dart';
import '../../data/profile.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/lark.dart';
import '../widgets/scene.dart';

/// Animal avatars. Shown as bundled pictures so they look the same on every phone.
const kAvatars = ['🦊', '🐻', '🐰', '🐼', '🐸', '🦁', '🐶', '🐨', '🐱', '🐧', '🦄', '🐙'];

/// Sets up a child profile: an optional name, an animal and an age band.
class CreateProfileScreen extends StatefulWidget {
  const CreateProfileScreen({super.key, required this.onCreated, this.firstRun = false});
  final void Function(ChildProfile p) onCreated;
  final bool firstRun;
  @override
  State<CreateProfileScreen> createState() => _CreateProfileScreenState();
}

class _CreateProfileScreenState extends State<CreateProfileScreen> {
  final name = TextEditingController();
  String avatar = kAvatars.first;
  AgeBand? band;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    if (widget.firstRun) {
      WidgetsBinding.instance.addPostFrameCallback((_) => AppScope.read(context).audio.voice('p_welcome'));
    }
  }

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (band == null || saving) return;
    setState(() => saving = true);
    final s = AppScope.read(context);
    final p = await s.store.addProfile(name: name.text, avatar: avatar, ageBand: band!);
    widget.onCreated(p);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SceneBackground(
        theme: 'meadow',
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  children: [
                    const Lark(size: 120, mood: LarkMood.wave),
                    Text(
                      widget.firstRun ? 'Welcome to Letterlark!' : 'Add a reader',
                      style: Theme.of(context).textTheme.headlineMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'A grown-up can set this up. Nothing here leaves this device.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, color: LarkColors.inkSoft),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(28),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'First name or nickname (optional)',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            key: const Key('name-field'),
                            controller: name,
                            maxLength: 16,
                            textCapitalization: TextCapitalization.words,
                            decoration: InputDecoration(
                              hintText: 'Reader',
                              filled: true,
                              fillColor: LarkColors.paper,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                          ),
                          const Text('Pick an animal', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final a in kAvatars)
                                Semantics(
                                  button: true,
                                  selected: a == avatar,
                                  label: 'Animal $a',
                                  child: GestureDetector(
                                    onTap: () => setState(() => avatar = a),
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 150),
                                      width: 60,
                                      height: 60,
                                      decoration: BoxDecoration(
                                        color: a == avatar ? LarkColors.sun : LarkColors.paper,
                                        borderRadius: BorderRadius.circular(18),
                                        border: Border.all(
                                          color: a == avatar ? LarkColors.sunDeep : Colors.transparent,
                                          width: 3,
                                        ),
                                      ),
                                      alignment: Alignment.center,
                                      child: Picture(a, size: 44),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          const Text('Age', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              for (final b in AgeBand.values)
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 4),
                                    child: ChoiceChip(
                                      key: Key('age-${b.name}'),
                                      label: Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 10),
                                        child: Text(
                                          b == AgeBand.younger ? '3 to 4' : '5 to 6',
                                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                                        ),
                                      ),
                                      selected: band == b,
                                      onSelected: (_) => setState(() => band = b),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'You can change this any time in the grown-up area.',
                            style: TextStyle(color: LarkColors.inkSoft),
                          ),
                          const SizedBox(height: 18),
                          ElevatedButton(
                            key: const Key('create-profile'),
                            onPressed: band == null || saving ? null : _save,
                            style: ElevatedButton.styleFrom(backgroundColor: LarkColors.leaf, foregroundColor: Colors.white),
                            child: const Text("Let's play!"),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
