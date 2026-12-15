import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/dependencies.dart';
import '../../../app/router/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_radius.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/deck_stack.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/error_state_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/responsive_content.dart';
import '../../flashcards/domain/flashcard.dart';
import '../../flashcards/presentation/deck_cards_controller.dart';
import '../../study/domain/cloze_parser.dart';
import '../../study/domain/interval_preview.dart';
import '../../study/domain/study_models.dart';
import '../domain/deck.dart';
import 'deck_list_controller.dart';

class DeckDetailPage extends ConsumerWidget {
  const DeckDetailPage({required this.deckId, super.key});

  final String deckId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(deckDetailControllerProvider(deckId));
    return switch (detail) {
      AsyncLoading() => Scaffold(
        appBar: AppBar(title: const Text('Deck')),
        body: const LoadingView(label: 'Loading deck'),
      ),
      AsyncError(:final error) => Scaffold(
        appBar: AppBar(title: const Text('Deck')),
        body: ErrorStateView(
          message: failureFor(error).message,
          onRetry: () => ref.invalidate(deckDetailControllerProvider(deckId)),
        ),
      ),
      AsyncData(:final value) => _DeckDetailBody(deck: value),
    };
  }
}

class _DeckDetailBody extends ConsumerStatefulWidget {
  const _DeckDetailBody({required this.deck});

  final Deck deck;

  @override
  ConsumerState<_DeckDetailBody> createState() => _DeckDetailBodyState();
}

class _DeckDetailBodyState extends ConsumerState<_DeckDetailBody> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Deck get deck => widget.deck;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = FlashhhColors.of(context);
    final cardsAsync = ref.watch(deckCardsControllerProvider(deck.id));
    final now = ref.watch(clockProvider).now();
    final cardLabel = deck.cardCount == 1
        ? '1 card'
        : '${deck.cardCount} cards';
    final searching = _searchController.text.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Edit deck',
            onPressed: () => context.push(AppRoutes.deckEdit(deck.id)),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Delete deck',
            onPressed: () => _deleteDeck(context),
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: ResponsiveContent(
        child: RefreshIndicator(
          onRefresh: () async {
            await ref
                .read(deckDetailControllerProvider(deck.id).notifier)
                .refresh();
            await ref
                .read(deckCardsControllerProvider(deck.id).notifier)
                .refresh();
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  0,
                  AppSpacing.md,
                  0,
                ),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 10, left: 4),
                          child: DeckStack(
                            deckId: deck.id,
                            cardCount: deck.cardCount,
                            width: 84,
                            heroTag: 'deck-stack-${deck.id}',
                          ),
                        ),
                        const SizedBox(width: AppSpacing.mdl),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Semantics(
                                header: true,
                                child: Text(
                                  deck.name,
                                  style: theme.textTheme.headlineMedium,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                cardLabel,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: colors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (deck.description.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.md),
                      Text(deck.description, style: theme.textTheme.bodyLarge),
                    ],
                    if (deck.cardCount > 0) ...[
                      const SizedBox(height: AppSpacing.mdl),
                      _StudyActions(deckId: deck.id),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    SectionHeader(
                      title: 'Cards',
                      subtitle: deck.cardCount == 0
                          ? null
                          : 'Tap a card to edit it',
                      trailing: TextButton.icon(
                        onPressed: () =>
                            context.push(AppRoutes.cardNew(deck.id)),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Add card'),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.smd),
                    if (deck.cardCount > 0) ...[
                      TextField(
                        controller: _searchController,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          labelText: 'Search cards',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: _searchController.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Clear search',
                                  onPressed: () {
                                    _searchController.clear();
                                    ref
                                        .read(
                                          deckCardsControllerProvider(deck.id)
                                              .notifier,
                                        )
                                        .setSearchText('');
                                    setState(() {});
                                  },
                                  icon: const Icon(Icons.close_rounded),
                                ),
                        ),
                        onChanged: (_) => setState(() {}),
                        onSubmitted: (value) {
                          ref
                              .read(
                                deckCardsControllerProvider(deck.id).notifier,
                              )
                              .setSearchText(value);
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                  ]),
                ),
              ),
              ...switch (cardsAsync) {
                AsyncLoading() => [
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: LoadingView(label: 'Loading cards'),
                  ),
                ],
                AsyncError(:final error) => [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: ErrorStateView(
                      message: failureFor(error).message,
                      onRetry: () =>
                          ref.invalidate(deckCardsControllerProvider(deck.id)),
                    ),
                  ),
                ],
                AsyncData(:final value) when value.cards.isEmpty => [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyStateView(
                      title: searching ? 'No matching cards' : 'No cards yet',
                      message: searching
                          ? 'Try a different search, or clear the filter.'
                          : 'Add a question and answer to start this deck.',
                      icon: Icons.style_outlined,
                      actionLabel: searching ? null : 'Add card',
                      onAction: searching
                          ? null
                          : () => context.push(AppRoutes.cardNew(deck.id)),
                    ),
                  ),
                ],
                AsyncData(:final value) => [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      0,
                      AppSpacing.md,
                      AppSpacing.xl,
                    ),
                    sliver: SliverList.separated(
                      itemCount: value.cards.length + (value.hasMore ? 1 : 0),
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (context, index) {
                        if (index >= value.cards.length) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.sm,
                            ),
                            child: OutlinedButton(
                              onPressed: value.loadingMore
                                  ? null
                                  : () => ref
                                        .read(
                                          deckCardsControllerProvider(deck.id)
                                              .notifier,
                                        )
                                        .loadMore(),
                              child: Text(
                                value.loadingMore
                                    ? 'Loading more…'
                                    : 'Show more cards',
                              ),
                            ),
                          );
                        }
                        return _CardTile(
                          key: ValueKey(value.cards[index].id),
                          deckId: deck.id,
                          card: value.cards[index],
                          now: now,
                        );
                      },
                    ),
                  ),
                ],
              },
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _deleteDeck(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Delete this deck?',
      message:
          '“${deck.name}” and its cards will be removed from this device. You can create a new deck anytime.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed) {
      return;
    }
    try {
      await ref.read(deckListControllerProvider.notifier).deleteDeck(deck.id);
      if (!context.mounted) {
        return;
      }
      context.go(AppRoutes.home);
    } on AppException catch (error) {
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(failureFor(error).message)));
    }
  }
}

class _CardTile extends ConsumerWidget {
  const _CardTile({
    required this.deckId,
    required this.card,
    required this.now,
    super.key,
  });

  final String deckId;
  final Flashcard card;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = FlashhhColors.of(context);
    final status = _status(colors);
    final typeLabel = switch (card.cardType) {
      FlashcardCardType.basic => null,
      FlashcardCardType.cloze => 'Cloze',
      FlashcardCardType.reverse => 'Reverse',
    };
    final question = card.cardType == FlashcardCardType.cloze
        ? ClozeParser.prompt(card.question)
        : card.question;
    final answer = card.cardType == FlashcardCardType.cloze
        ? ClozeParser.expectedAnswer(card.question)
        : card.answer;
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.borderLg,
        side: BorderSide(color: colors.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(AppRoutes.cardEdit(deckId, card.id)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.smd,
            AppSpacing.xs,
            AppSpacing.smd,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      question,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      answer,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: [
                        _Badge(label: status.$1, color: status.$2),
                        if (typeLabel != null)
                          _Badge(label: typeLabel, color: colors.textMuted),
                        if (card.difficulty != null)
                          _Badge(
                            label: card.difficulty!.name,
                            color: colors.textMuted,
                          ),
                        for (final tag in card.tags.take(3))
                          _Badge(label: tag, color: colors.textMuted),
                      ],
                    ),
                  ],
                ),
              ),
              PopupMenuButton<_CardAction>(
                tooltip: 'Card actions',
                icon: Icon(Icons.more_vert_rounded, color: colors.textMuted),
                onSelected: (action) => _handle(context, ref, action),
                itemBuilder: (context) => const [
                  PopupMenuItem(value: _CardAction.edit, child: Text('Edit')),
                  PopupMenuItem(
                    value: _CardAction.duplicate,
                    child: Text('Duplicate'),
                  ),
                  PopupMenuItem(
                    value: _CardAction.delete,
                    child: Text('Delete'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Schedule state straight from the card's own fields.
  (String, Color) _status(FlashhhColors colors) {
    final next = card.nextReviewAt;
    if (card.reviewCount == 0 && card.lastReviewedAt == null) {
      return ('New', colors.easy);
    }
    if (next == null || !next.isAfter(now)) {
      return ('Due', colors.good);
    }
    final days = (next.difference(now).inHours / 24).ceil();
    return (
      days <= 1 ? 'Due tomorrow' : 'Due in ${IntervalPreview.shortLabel(days)}',
      colors.textMuted,
    );
  }

  Future<void> _handle(
    BuildContext context,
    WidgetRef ref,
    _CardAction action,
  ) async {
    final cards = ref.read(deckCardsControllerProvider(deckId).notifier);
    switch (action) {
      case _CardAction.edit:
        unawaited(context.push(AppRoutes.cardEdit(deckId, card.id)));
      case _CardAction.duplicate:
        try {
          await cards.duplicateCard(card.id);
          if (!context.mounted) {
            return;
          }
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Card duplicated.')));
        } on AppException catch (error) {
          if (!context.mounted) {
            return;
          }
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(failureFor(error).message)));
        }
      case _CardAction.delete:
        final confirmed = await showConfirmDialog(
          context: context,
          title: 'Delete this card?',
          message: 'This question will be removed from the deck.',
          confirmLabel: 'Delete',
          destructive: true,
        );
        if (!confirmed) {
          return;
        }
        try {
          await cards.deleteCard(card.id);
        } on AppException catch (error) {
          if (!context.mounted) {
            return;
          }
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(failureFor(error).message)));
        }
    }
  }
}

enum _CardAction { edit, duplicate, delete }

/// Study entry points. One primary action, three secondary modes; on wide
/// layouts they share a row so the card list starts higher.
class _StudyActions extends StatelessWidget {
  const _StudyActions({required this.deckId});

  final String deckId;

  @override
  Widget build(BuildContext context) {
    final colors = FlashhhColors.of(context);
    final study = FilledButton.icon(
      onPressed: () => context.push(AppRoutes.studyDeck(deckId)),
      icon: const Icon(Icons.play_arrow_rounded),
      label: const Text('Study deck'),
    );
    final modes = [
      _ModeTile(
        icon: Icons.bolt_rounded,
        color: colors.hard,
        label: 'Cram deck',
        hint: 'Every card, schedule unchanged',
        onPressed: () => context.push(
          AppRoutes.studyPath(deckId: deckId, mode: StudySessionMode.cram),
        ),
      ),
      _ModeTile(
        icon: Icons.keyboard_alt_outlined,
        color: colors.good,
        label: 'Typed study',
        hint: 'Type your answer before you reveal',
        onPressed: () => context.push(
          AppRoutes.studyPath(deckId: deckId, typedAnswer: true),
        ),
      ),
      _ModeTile(
        icon: Icons.timer_outlined,
        color: colors.easy,
        label: 'Quiz this deck',
        hint: 'Practice test, kept separate from review',
        onPressed: () => context.push(AppRoutes.quizDeck(deckId)),
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final modeRow = <Widget>[
          for (var i = 0; i < modes.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpacing.sm),
            Expanded(child: modes[i]),
          ],
        ];
        if (constraints.maxWidth >= 640) {
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: study),
                const SizedBox(width: AppSpacing.sm),
                ...modeRow,
              ],
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            study,
            const SizedBox(height: AppSpacing.sm),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: modeRow,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.hint,
    required this.onPressed,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String hint;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = FlashhhColors.of(context);
    return Tooltip(
      message: hint,
      excludeFromSemantics: true,
      child: Pressable(
        onPressed: onPressed,
        semanticLabel: '$label. $hint',
        excludeChildSemantics: true,
        borderRadius: AppRadius.borderMd,
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.smd,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: AppRadius.borderMd,
            border: Border.all(color: colors.hairline),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colors.textPrimary,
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

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: AppRadius.borderPill,
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}
