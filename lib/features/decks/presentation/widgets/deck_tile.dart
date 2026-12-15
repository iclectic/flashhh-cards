import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/deck_stack.dart';
import '../../../../core/widgets/pressable.dart';

/// A deck as a small physical stack. Hovering (pointer devices) fans the
/// stack; pressing scales it. Progress is "reviewed at least once".
class DeckTile extends StatefulWidget {
  const DeckTile({
    required this.deckId,
    required this.name,
    required this.totalCards,
    this.reviewedCards,
    this.subtitle,
    this.width = 148,
    this.heroTag,
    super.key,
  });

  final String deckId;
  final String name;
  final int totalCards;
  final int? reviewedCards;

  /// Optional description shown under the count.
  final String? subtitle;
  final double width;
  final Object? heroTag;

  @override
  State<DeckTile> createState() => _DeckTileState();
}

class _DeckTileState extends State<DeckTile> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = widget.totalCards;
    final reviewed = widget.reviewedCards;
    final summary = reviewed == null
        ? (total == 1 ? '1 card' : '$total cards')
        : total == 0
        ? 'No cards yet'
        : '$reviewed of $total reviewed';
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Pressable(
        onPressed: () => context.push(AppRoutes.deck(widget.deckId)),
        semanticLabel: '${widget.name}. $summary',
        excludeChildSemantics: true,
        borderRadius: AppRadius.borderLg,
        child: SizedBox(
          width: widget.width,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 14, left: 6),
                child: DeckStack(
                  deckId: widget.deckId,
                  cardCount: total,
                  progress: reviewed == null || total == 0
                      ? null
                      : reviewed / total,
                  width: widget.width - 30,
                  lifted: _hovered,
                  heroTag: widget.heroTag,
                ),
              ),
              const SizedBox(height: AppSpacing.smd),
              Text(
                widget.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall,
              ),
              Text(
                summary,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontFeatures: AppTypography.tabular,
                ),
              ),
              if (widget.subtitle != null && widget.subtitle!.isNotEmpty)
                Text(
                  widget.subtitle!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
