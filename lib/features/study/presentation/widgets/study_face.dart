import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../flashcards/domain/flashcard.dart';
import '../../domain/cloze_parser.dart';
import '../../domain/study_card_face.dart';

/// Radius of the study card; shared with the stage so layers line up.
const studyCardRadius = 28.0;

/// One face of a flashcard. The question face is a light "index card"; the
/// answer face is the deep brand teal, so the flip reads as the card
/// physically turning over rather than text swapping.
///
/// The answer face is only ever built after the learner reveals it, so no
/// frame of an animation can expose it early.
class StudyFace extends StatelessWidget {
  const StudyFace({
    required this.card,
    required this.answerSide,
    required this.accent,
    this.typedMatch,
    this.typedDraft = '',
    super.key,
  });

  final Flashcard card;
  final bool answerSide;
  final Color accent;
  final bool? typedMatch;
  final String typedDraft;

  @override
  Widget build(BuildContext context) {
    final colors = FlashhhColors.of(context);
    final theme = Theme.of(context);
    final background = answerSide ? colors.cardFaceRevealed : colors.cardFace;
    final ink = answerSide ? colors.onCardFaceRevealed : colors.textPrimary;
    final muted = answerSide
        ? colors.onCardFaceRevealed.withValues(alpha: 0.72)
        : colors.textMuted;
    final label = answerSide
        ? StudyCardFace.revealLabel(card)
        : StudyCardFace.promptLabel(card);
    final mainText = answerSide
        ? StudyCardFace.reveal(card)
        : StudyCardFace.prompt(card);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(studyCardRadius),
        border: Border.all(
          color: answerSide
              ? Colors.white.withValues(alpha: 0.10)
              : colors.hairline,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.mdl,
          AppSpacing.lg,
          AppSpacing.mdl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: answerSide ? colors.onCardFaceRevealed : accent,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(color: muted),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    card.tags.isEmpty ? '' : card.tags.first,
                    maxLines: 1,
                    textAlign: TextAlign.right,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(color: muted),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Expanded(
              child: _ScrollableContent(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (answerSide && _contextLine(card) != null) ...[
                      Text(
                        _contextLine(card)!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: muted,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.smd),
                      Container(
                        height: 1,
                        width: 40,
                        color: colors.onCardFaceRevealed.withValues(
                          alpha: 0.25,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.smd),
                    ],
                    _MainText(
                      card: card,
                      text: mainText,
                      answerSide: answerSide,
                      ink: ink,
                      accent: answerSide ? colors.spark : accent,
                    ),
                  ],
                ),
              ),
            ),
            if (answerSide && typedMatch != null) ...[
              const SizedBox(height: AppSpacing.smd),
              _TypedVerdict(
                match: typedMatch!,
                given: typedDraft,
                ink: colors.onCardFaceRevealed,
              ),
            ],
            const SizedBox(height: AppSpacing.smd),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  answerSide
                      ? Icons.psychology_alt_outlined
                      : Icons.touch_app_outlined,
                  size: 16,
                  color: muted,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    answerSide
                        ? 'How well did you recall it?'
                        : 'Tap to reveal',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(color: muted),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// The prompt, shown small above the answer so the pair reads together.
  static String? _contextLine(Flashcard card) => switch (card.cardType) {
    FlashcardCardType.basic => card.question,
    FlashcardCardType.reverse => card.answer,
    FlashcardCardType.cloze => null,
  };
}

class _MainText extends StatelessWidget {
  const _MainText({
    required this.card,
    required this.text,
    required this.answerSide,
    required this.ink,
    required this.accent,
  });

  final Flashcard card;
  final String text;
  final bool answerSide;
  final Color ink;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final style = AppTypography.cardText(context, text.length, ink);
    if (card.cardType == FlashcardCardType.cloze &&
        ClozeParser.hasMarkup(card.question)) {
      final segments = ClozeParser.segments(card.question);
      return Text.rich(
        TextSpan(
          style: style,
          children: [
            for (final segment in segments)
              if (!segment.isDeletion)
                TextSpan(text: segment.text)
              else if (answerSide)
                TextSpan(
                  text: segment.text,
                  style: TextStyle(
                    color: ink,
                    decoration: TextDecoration.underline,
                    decorationColor: accent,
                    decorationThickness: 2.5,
                  ),
                )
              else
                TextSpan(
                  text: ' ____ ',
                  semanticsLabel: 'blank',
                  style: TextStyle(
                    color: accent,
                    backgroundColor: accent.withValues(alpha: 0.12),
                  ),
                ),
          ],
        ),
      );
    }
    return Text(text, style: style);
  }
}

class _TypedVerdict extends StatelessWidget {
  const _TypedVerdict({
    required this.match,
    required this.given,
    required this.ink,
  });

  final bool match;
  final String given;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.smd,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              match ? Icons.check_circle_rounded : Icons.change_circle_outlined,
              color: ink,
              size: 20,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    match ? 'Looks right' : 'Not quite — check the answer',
                    style: theme.textTheme.titleSmall?.copyWith(color: ink),
                  ),
                  if (given.trim().isNotEmpty)
                    Text(
                      'You wrote: ${given.trim()}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: ink.withValues(alpha: 0.8),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Long technical answers scroll inside the card; short ones sit centred
/// vertically so a one-word answer does not float at the top.
class _ScrollableContent extends StatelessWidget {
  const _ScrollableContent({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Align(alignment: const Alignment(-1, -0.25), child: child),
        ),
      ),
    );
  }
}
