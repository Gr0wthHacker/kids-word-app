import 'package:material_ui/material_ui.dart';

import '../../content/models.dart';
import '../theme.dart';

/// A picture for a word. Uses the bundled image; falls back to the emoji glyph.
class Picture extends StatelessWidget {
  const Picture(this.emoji, {super.key, this.size = 96, this.label});
  final String emoji;
  final double size;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      image: true,
      child: Image.asset(
        pictureAsset(emoji),
        width: size,
        height: size,
        filterQuality: FilterQuality.medium,
        cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round().clamp(32, 256),
        errorBuilder: (context, error, stack) => SizedBox(
          width: size,
          height: size,
          child: FittedBox(child: Text(emoji, style: const TextStyle(fontFamily: null))),
        ),
      ),
    );
  }
}

enum ChoiceState { idle, correct, wrong, hint, disabled }

/// A big tappable card used for answer choices.
class ChoiceCard extends StatelessWidget {
  const ChoiceCard({
    super.key,
    required this.child,
    required this.onTap,
    this.state = ChoiceState.idle,
    this.color = Colors.white,
    this.size = const Size(140, 140),
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final ChoiceState state;
  final Color color;
  final Size size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final border = switch (state) {
      ChoiceState.correct => LarkColors.good,
      ChoiceState.wrong => LarkColors.coral,
      ChoiceState.hint => LarkColors.sunDeep,
      _ => Colors.transparent,
    };
    final card = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: size.width,
      height: size.height,
      decoration: BoxDecoration(
        color: state == ChoiceState.disabled ? color.withValues(alpha: 0.5) : color,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: border, width: state == ChoiceState.idle ? 0 : 6),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.10), blurRadius: 10, offset: const Offset(0, 6)),
          if (state == ChoiceState.hint)
            BoxShadow(color: LarkColors.hint.withValues(alpha: 0.9), blurRadius: 24, spreadRadius: 4),
        ],
      ),
      alignment: Alignment.center,
      child: child,
    );
    return Semantics(
      button: true,
      label: semanticLabel,
      child: GestureDetector(
        onTap: state == ChoiceState.disabled ? null : onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedScale(
          scale: state == ChoiceState.correct ? 1.08 : 1,
          duration: const Duration(milliseconds: 200),
          child: card,
        ),
      ),
    );
  }
}

/// A letter on a rounded tile.
class LetterTile extends StatelessWidget {
  const LetterTile(this.text, {super.key, this.color = LarkColors.sky, this.size = 72, this.dim = false, this.fontScale = 0.62});
  final String text;
  final Color color;
  final double size;
  final bool dim;
  final double fontScale;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size * (text.length > 1 ? 1.35 : 1),
      height: size,
      decoration: BoxDecoration(
        color: dim ? color.withValues(alpha: 0.35) : color,
        borderRadius: BorderRadius.circular(size * 0.24),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 6, offset: const Offset(0, 4))],
      ),
      alignment: Alignment.center,
      child: Text(
        text,
        style: TextStyle(
          fontFamily: LarkText.body,
          fontWeight: FontWeight.w700,
          fontSize: size * fontScale,
          color: Colors.white,
          height: 1.1,
        ),
      ),
    );
  }
}

/// Round speaker button that replays the prompt.
class SpeakerButton extends StatelessWidget {
  const SpeakerButton({super.key, required this.onTap, this.size = 64, this.label = 'Hear it again'});
  final VoidCallback onTap;
  final double size;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: LarkColors.sun,
        shape: const CircleBorder(),
        elevation: 4,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(Icons.volume_up_rounded, size: size * 0.56, color: LarkColors.ink),
          ),
        ),
      ),
    );
  }
}

/// A word written in the reading font.
class WordText extends StatelessWidget {
  const WordText(this.text, {super.key, this.size = 48, this.color = LarkColors.ink, this.highlight = const {}});
  final String text;
  final double size;
  final Color color;

  /// Indexes of letters to color as highlighted.
  final Set<int> highlight;

  @override
  Widget build(BuildContext context) {
    if (highlight.isEmpty) {
      return Text(
        text,
        style: TextStyle(fontFamily: LarkText.body, fontSize: size, fontWeight: FontWeight.w700, color: color),
      );
    }
    return RichText(
      text: TextSpan(
        children: [
          for (var i = 0; i < text.length; i++)
            TextSpan(
              text: text[i],
              style: TextStyle(
                fontFamily: LarkText.body,
                fontSize: size,
                fontWeight: FontWeight.w700,
                color: highlight.contains(i) ? LarkColors.berry : color,
              ),
            ),
        ],
      ),
    );
  }
}

/// Row of 1-3 stars.
class StarRow extends StatelessWidget {
  const StarRow(this.stars, {super.key, this.size = 28, this.max = 3});
  final int stars;
  final double size;
  final int max;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < max; i++)
        Icon(
          i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
          size: size,
          color: i < stars ? LarkColors.sunDeep : LarkColors.inkSoft.withValues(alpha: 0.4),
        ),
    ],
  );
}

/// Shows letters in the case the profile prefers.
String caseOf(String letter, bool upperFirst) => upperFirst ? letter.toUpperCase() : letter;
