import 'package:material_ui/material_ui.dart';

import '../../app_services.dart';
import '../../audio/audio_service.dart';
import '../../data/profile.dart';
import '../theme.dart';
import '../widgets/lark.dart';
import '../widgets/scene.dart';

/// Hats cost stars. Colors are free.
const Map<LarkHat, int> kHatPrices = {
  LarkHat.party: 3,
  LarkHat.cap: 5,
  LarkHat.flower: 5,
  LarkHat.bow: 6,
  LarkHat.beanie: 8,
  LarkHat.headphones: 10,
  LarkHat.chef: 12,
  LarkHat.crown: 15,
  LarkHat.topHat: 18,
  LarkHat.wizard: 22,
  LarkHat.pirate: 25,
};

class NestScreen extends StatefulWidget {
  const NestScreen({super.key, required this.profile});
  final ChildProfile profile;
  @override
  State<NestScreen> createState() => _NestScreenState();
}

class _NestScreenState extends State<NestScreen> {
  late final AppServices s = AppScope.read(context);
  ChildProfile get p => widget.profile;
  LarkMood mood = LarkMood.wave;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => s.audio.voice('p_lark_nest'));
  }

  LarkHat get current => LarkHat.values.firstWhere((h) => h.name == p.hat, orElse: () => LarkHat.none);

  void _tapHat(LarkHat h) {
    final owned = h == LarkHat.none || p.hats.contains(h.name);
    if (owned) {
      setState(() {
        p.hat = h == LarkHat.none ? null : h.name;
        mood = LarkMood.spin;
      });
      s.audio.sfx(Sfx.sparkle);
      s.store.save();
      return;
    }
    final price = kHatPrices[h]!;
    if (p.availableStars >= price) {
      setState(() {
        p.spentStars += price;
        p.hats.add(h.name);
        p.hat = h.name;
        mood = LarkMood.cheer;
      });
      s.audio.sfx(Sfx.unlock);
      s.audio.voice('p_hooray');
      s.store.save();
    } else {
      s.audio.sfx(Sfx.boing);
      s.audio.voice('p_keep_going');
      setState(() => mood = LarkMood.think);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SceneBackground(
        theme: 'garden',
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  children: [
                    IconButton.filled(
                      key: const Key('nest-back'),
                      tooltip: 'Back',
                      iconSize: 30,
                      style: IconButton.styleFrom(backgroundColor: LarkColors.inkSoft, minimumSize: const Size(56, 56)),
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                    const Spacer(),
                    const Icon(Icons.star_rounded, color: LarkColors.sunDeep, size: 36),
                    Text('${p.availableStars}', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700)),
                    const SizedBox(width: 12),
                  ],
                ),
              ),
              Expanded(
                flex: 3,
                child: Center(
                  child: Lark(
                    size: 200,
                    mood: mood,
                    color: p.larkColor,
                    hat: current,
                    reduceMotion: s.store.settings.reduceMotion,
                  ),
                ),
              ),
              SizedBox(
                height: 70,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    for (var i = 0; i < LarkColors.larkBodies.length; i++)
                      Padding(
                        padding: const EdgeInsets.all(6),
                        child: Semantics(
                          button: true,
                          selected: p.larkColor == i,
                          label: 'Color ${i + 1}',
                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                p.larkColor = i;
                                mood = LarkMood.dance;
                              });
                              s.audio.sfx(Sfx.pop);
                              s.store.save();
                            },
                            child: Container(
                              width: 56,
                              decoration: BoxDecoration(
                                color: LarkColors.larkBodies[i],
                                shape: BoxShape.circle,
                                border: Border.all(color: p.larkColor == i ? LarkColors.ink : Colors.white, width: 4),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                flex: 2,
                child: GridView.extent(
                  maxCrossAxisExtent: 130,
                  padding: const EdgeInsets.all(12),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  children: [
                    for (final h in LarkHat.values)
                      Semantics(
                        button: true,
                        label: h == LarkHat.none
                            ? 'No hat'
                            : (p.hats.contains(h.name) ? 'Hat' : 'Hat for ${kHatPrices[h]} stars'),
                        child: GestureDetector(
                          key: Key('hat-${h.name}'),
                          onTap: () => _tapHat(h),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(color: current == h ? LarkColors.sunDeep : Colors.transparent, width: 4),
                            ),
                            child: Stack(
                              children: [
                                Center(
                                  child: IgnorePointer(
                                    child: Lark(size: 70, hat: h, color: p.larkColor, reduceMotion: true),
                                  ),
                                ),
                                if (h != LarkHat.none && !p.hats.contains(h.name))
                                  Positioned(
                                    right: 6,
                                    bottom: 6,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(color: LarkColors.sun, borderRadius: BorderRadius.circular(12)),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(Icons.star_rounded, size: 18, color: LarkColors.ink),
                                          Text('${kHatPrices[h]}', style: const TextStyle(fontWeight: FontWeight.w700)),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
