import 'package:material_ui/material_ui.dart';

import '../../app_services.dart';
import '../../audio/audio_service.dart';
import '../../data/profile.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/scene.dart';

const kStickerPages = ['farm', 'ocean', 'space', 'garden', 'city', 'jungle', 'snow', 'party'];

/// Eight scenes where the child places stickers they earned. Drag from the tray to place,
/// drag a placed sticker to move it, drag it back to the tray to take it off.
class StickerBookScreen extends StatefulWidget {
  const StickerBookScreen({super.key, required this.profile});
  final ChildProfile profile;
  @override
  State<StickerBookScreen> createState() => _StickerBookScreenState();
}

class _StickerBookScreenState extends State<StickerBookScreen> {
  int page = 0;
  late final AppServices s = AppScope.read(context);
  final GlobalKey sceneKey = GlobalKey();

  ChildProfile get p => widget.profile;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => s.audio.voice('p_sticker_book'));
  }

  List<String> get trayStickers {
    final placedCounts = <String, int>{};
    for (final x in p.placed) {
      placedCounts[x.emoji] = (placedCounts[x.emoji] ?? 0) + 1;
    }
    return [
      for (final e in p.stickers)
        if ((placedCounts[e] ?? 0) == 0) e,
    ];
  }

  void _drop(String emoji, Offset global, {PlacedSticker? moving}) {
    final box = sceneKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final local = box.globalToLocal(global);
    final fx = (local.dx / box.size.width).clamp(0.05, 0.95);
    final fy = (local.dy / box.size.height).clamp(0.05, 0.95);
    setState(() {
      if (moving != null) {
        moving.x = fx;
        moving.y = fy;
      } else {
        p.placed.add(PlacedSticker(emoji, page, fx, fy));
      }
    });
    s.audio.sfx(Sfx.snap);
    s.store.save();
  }

  @override
  Widget build(BuildContext context) {
    final onPage = p.placed.where((x) => x.page == page).toList();
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  IconButton.filled(
                    key: const Key('stickers-back'),
                    tooltip: 'Back',
                    iconSize: 30,
                    style: IconButton.styleFrom(backgroundColor: LarkColors.inkSoft, minimumSize: const Size(56, 56)),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < kStickerPages.length; i++)
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 3),
                              child: GestureDetector(
                                onTap: () {
                                  s.audio.sfx(Sfx.page);
                                  setState(() => page = i);
                                },
                                child: Semantics(
                                  button: true,
                                  selected: i == page,
                                  label: 'Page ${i + 1}',
                                  child: Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(color: i == page ? LarkColors.sunDeep : Colors.white, width: 4),
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: SceneBackground(theme: kStickerPages[i]),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: DragTarget<Object>(
                onAcceptWithDetails: (d) {
                  final data = d.data;
                  if (data is String) _drop(data, d.offset + const Offset(40, 40));
                  if (data is PlacedSticker) _drop(data.emoji, d.offset + const Offset(40, 40), moving: data);
                },
                builder: (context, cand, rej) => Container(
                  key: sceneKey,
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(28)),
                  child: LayoutBuilder(
                    builder: (context, c) {
                      return Stack(
                        children: [
                          Positioned.fill(child: SceneBackground(theme: kStickerPages[page])),
                          for (final x in onPage)
                            Positioned(
                              left: x.x * c.maxWidth - 40,
                              top: x.y * c.maxHeight - 40,
                              child: Draggable<Object>(
                                data: x,
                                feedback: Picture(x.emoji, size: 80),
                                childWhenDragging: const SizedBox(width: 80, height: 80),
                                child: Picture(x.emoji, size: 80),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
            DragTarget<Object>(
              onWillAcceptWithDetails: (d) => d.data is PlacedSticker,
              onAcceptWithDetails: (d) {
                setState(() => p.placed.remove(d.data));
                s.audio.sfx(Sfx.pop);
                s.store.save();
              },
              builder: (context, cand, rej) => Container(
                height: 112,
                margin: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: cand.isNotEmpty ? LarkColors.hint : Colors.white,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: trayStickers.isEmpty
                    ? const Center(child: Icon(Icons.auto_awesome_rounded, size: 44, color: LarkColors.inkSoft))
                    : ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.all(12),
                        children: [
                          for (final e in trayStickers)
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6),
                              child: Draggable<Object>(
                                data: e,
                                feedback: Picture(e, size: 80),
                                childWhenDragging: Opacity(opacity: 0.3, child: Picture(e, size: 76)),
                                child: Picture(e, size: 76),
                              ),
                            ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
