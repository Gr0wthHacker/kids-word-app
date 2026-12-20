import 'package:material_ui/material_ui.dart';

import '../../app_services.dart';
import '../../data/profile.dart';
import '../../data/profile_store.dart';
import '../../learning/mastery.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'onboarding.dart';

const kPrivacyText = '''Letterlark collects nothing.

It has no ads, no accounts, no analytics, no tracking and no in-app purchases. It never connects to the internet: the app does not even ask for network permission.

The only information stored is what you enter here (a first name or nickname, an animal picture and an age band) and your child's progress. It is kept in this app's private storage on this device, is not backed up to the cloud, and is removed when you uninstall the app or reset a profile.''';

const kCredits = '''Pictures: Noto Emoji by Google, Apache License 2.0.
Voice: generated with the Kokoro text to speech model, Apache License 2.0.
Fonts: Andika by SIL International and Baloo 2 by Ek Type, SIL Open Font License 1.1.
Sound effects and music were made for Letterlark.
Word lists include the Dolch sight words (public domain).''';

class ParentArea extends StatefulWidget {
  const ParentArea({super.key});
  @override
  State<ParentArea> createState() => _ParentAreaState();
}

class _ParentAreaState extends State<ParentArea> {
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final store = s.store;
    final set = store.settings;
    Future<void> save() async {
      s.applyAudioSettings();
      await store.save();
      if (set.music) {
        await s.audio.startMusic();
      } else {
        await s.audio.stopMusic();
      }
      setState(() {});
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Grown-ups'), backgroundColor: LarkColors.paper),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _Section('Readers', [
            for (final p in store.profiles)
              ListTile(
                key: Key('parent-profile-${p.id}'),
                leading: Picture(p.avatar, size: 40),
                title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                  '${p.ageBand == AgeBand.younger ? 'Ages 3 to 4' : 'Ages 5 to 6'} · ${p.lessonStars.length} lessons played',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () async {
                  await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ChildDetail(profile: p)));
                  setState(() {});
                },
              ),
            if (store.profiles.length < ProfileStore.maxProfiles)
              ListTile(
                key: const Key('add-reader'),
                leading: const Icon(Icons.person_add_alt_1_rounded),
                title: const Text('Add a reader'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (ctx) => CreateProfileScreen(
                      onCreated: (_) {
                        Navigator.of(ctx).pop();
                        setState(() {});
                      },
                    ),
                  ),
                ),
              ),
          ]),
          _Section('Sound', [
            _Slider('Voice', set.voiceVolume, (v) => set.voiceVolume = v, save),
            _Slider('Sound effects', set.effectsVolume, (v) => set.effectsVolume = v, save),
            SwitchListTile(
              title: const Text('Music'),
              value: set.music,
              onChanged: (v) {
                set.music = v;
                save();
              },
            ),
            if (set.music) _Slider('Music volume', set.musicVolume, (v) => set.musicVolume = v, save),
          ]),
          _Section('Comfort', [
            SwitchListTile(
              key: const Key('reduce-motion'),
              title: const Text('Reduce motion'),
              subtitle: const Text('Gentle fades instead of big animations'),
              value: set.reduceMotion,
              onChanged: (v) {
                set.reduceMotion = v;
                save();
              },
            ),
            SwitchListTile(
              title: const Text('Left-handed layout'),
              subtitle: const Text('Moves Lark to the left side during games'),
              value: set.leftHanded,
              onChanged: (v) {
                set.leftHanded = v;
                save();
              },
            ),
          ]),
          _Section('Privacy', [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(kPrivacyText, style: TextStyle(fontSize: 16, height: 1.4)),
            ),
          ]),
          _Section('About', [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(kCredits, style: TextStyle(fontSize: 15, height: 1.4)),
            ),
            ListTile(
              title: const Text('Open source licenses'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => showLicensePage(context: context, applicationName: 'Letterlark', applicationVersion: '1.0.0'),
            ),
          ]),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.children);
  final String title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Card(
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Text(title, style: Theme.of(context).textTheme.titleLarge),
          ),
          ...children,
        ],
      ),
    ),
  );
}

class _Slider extends StatelessWidget {
  const _Slider(this.label, this.value, this.set, this.save);
  final String label;
  final double value;
  final void Function(double) set;
  final Future<void> Function() save;
  @override
  Widget build(BuildContext context) => ListTile(
    title: Text(label),
    subtitle: Slider(
      value: value,
      onChanged: (v) {
        set(v);
        save();
      },
    ),
  );
}

/// Progress and settings for one child.
class ChildDetail extends StatefulWidget {
  const ChildDetail({super.key, required this.profile});
  final ChildProfile profile;
  @override
  State<ChildDetail> createState() => _ChildDetailState();
}

class _ChildDetailState extends State<ChildDetail> {
  ChildProfile get p => widget.profile;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final store = s.store;
    final m = p.mastery;
    final letters = m.masteredCount('L:');
    final words = m.items.entries.where((e) => e.key.startsWith('W:') && e.value.mastered).length;
    final sight = m.items.entries.where((e) {
      if (!e.key.startsWith('W:') || !e.value.mastered) return false;
      return s.content.word(e.key.substring(2))?.isSight ?? false;
    }).length;
    final today = epochDay(s.clock());
    var week = 0;
    for (var d = today - 6; d <= today; d++) {
      week += p.minutesOn(d);
    }
    final done = s.curriculum.lessons.where((l) => p.completed(l.id)).length;
    final weak = m.weakest(8).map((id) => id.substring(2)).toList();
    final next = s.progress.nextLesson(p);

    Future<void> save() async {
      await store.save();
      setState(() {});
    }

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Picture(p.avatar, size: 34),
            const SizedBox(width: 10),
            Flexible(child: Text(p.name)),
          ],
        ),
        backgroundColor: LarkColors.paper,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _Section('Progress', [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _Stat('Letters known', '$letters of 26'),
                  _Stat('Words mastered', '$words'),
                  _Stat('Sight words', '$sight'),
                  _Stat('Lessons finished', '$done of ${s.curriculum.lessons.length}'),
                  _Stat('Played this week', '$week min'),
                  _Stat('Stars', '${p.totalStars}'),
                ],
              ),
            ),
            ListTile(
              title: const Text('Next lesson'),
              subtitle: Text('${next.index + 1}. ${next.title} (${_kindName(next.kind.name)})'),
            ),
            if (weak.isNotEmpty) ListTile(title: const Text('Needs more practice'), subtitle: Text(weak.join(', '))),
          ]),
          _Section('Settings', [
            ListTile(
              title: const Text('Age'),
              trailing: SegmentedButton<AgeBand>(
                segments: const [
                  ButtonSegment(value: AgeBand.younger, label: Text('3 to 4')),
                  ButtonSegment(value: AgeBand.older, label: Text('5 to 6')),
                ],
                selected: {p.ageBand},
                onSelectionChanged: (v) {
                  p.ageBand = v.first;
                  save();
                },
              ),
            ),
            SwitchListTile(
              title: const Text('Show capital letters first'),
              value: p.settings.upperFirst,
              onChanged: (v) {
                p.settings.upperFirst = v;
                save();
              },
            ),
            ListTile(
              title: const Text('Daily play limit'),
              trailing: DropdownButton<int>(
                value: p.settings.dailyLimitMinutes,
                items: const [
                  DropdownMenuItem(value: 0, child: Text('No limit')),
                  DropdownMenuItem(value: 10, child: Text('10 minutes')),
                  DropdownMenuItem(value: 20, child: Text('20 minutes')),
                  DropdownMenuItem(value: 30, child: Text('30 minutes')),
                ],
                onChanged: (v) {
                  p.settings.dailyLimitMinutes = v ?? 0;
                  save();
                },
              ),
            ),
            SwitchListTile(
              key: const Key('unlock-all'),
              title: const Text('Open all lessons'),
              subtitle: const Text('For children who already know their letters'),
              value: p.unlockAll,
              onChanged: (v) {
                p.unlockAll = v;
                save();
              },
            ),
          ]),
          _Section('Manage', [
            ListTile(
              key: const Key('reset-progress'),
              leading: const Icon(Icons.restart_alt_rounded),
              title: const Text('Reset progress'),
              onTap: () async {
                if (await _confirm(
                  context,
                  'Reset ${p.name}\'s progress?',
                  'Stars, stickers and everything learned will be cleared.',
                )) {
                  await store.resetProgress(p);
                  if (context.mounted) Navigator.of(context).pop();
                }
              },
            ),
            ListTile(
              key: const Key('delete-profile'),
              leading: const Icon(Icons.delete_outline_rounded, color: Colors.red),
              title: const Text('Remove this reader', style: TextStyle(color: Colors.red)),
              onTap: () async {
                if (await _confirm(context, 'Remove ${p.name}?', 'This deletes the profile and its progress from this device.')) {
                  await store.deleteProfile(p);
                  if (context.mounted) Navigator.of(context).pop();
                }
              },
            ),
          ]),
        ],
      ),
    );
  }

  static String _kindName(String k) => switch (k) {
    'letters' => 'new letters',
    'letterReview' => 'letter review',
    'pattern' => 'phonics words',
    'sight' => 'sight words',
    _ => 'sentences',
  };
}

Future<bool> _confirm(BuildContext context, String title, String body) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
        FilledButton(key: const Key('confirm'), onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Yes')),
      ],
    ),
  );
  return r ?? false;
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Container(
    width: 150,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: LarkColors.paper, borderRadius: BorderRadius.circular(16)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
        Text(label, style: const TextStyle(color: LarkColors.inkSoft)),
      ],
    ),
  );
}
