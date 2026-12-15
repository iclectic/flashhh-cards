import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/dependencies.dart';
import '../../../app/router/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_radius.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/error_state_view.dart';
import '../../../core/widgets/responsive_content.dart';
import '../../decks/domain/deck.dart';
import '../domain/ai_models.dart';
import '../domain/generation_pipeline.dart';
import 'draft_review_controller.dart';
import 'widgets/pipeline_steps.dart';

class DraftReviewPage extends ConsumerWidget {
  const DraftReviewPage({required this.args, super.key});

  final DraftReviewArgs args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final review = ref.watch(draftReviewControllerProvider(args));
    final decks = ref.watch(_decksProvider);

    return switch (review) {
      AsyncLoading() => Scaffold(
        appBar: AppBar(title: const Text('Drafting cards')),
        body: _GeneratingView(args: args),
      ),
      AsyncError(:final error) => Scaffold(
        appBar: AppBar(title: const Text('Drafts')),
        body: ErrorStateView(
          message: failureFor(error).message,
          onRetry: () => ref.invalidate(draftReviewControllerProvider(args)),
        ),
      ),
      AsyncData(:final value) => _DraftReviewBody(
        args: args,
        state: value,
        decks: decks.asData?.value ?? const [],
      ),
    };
  }
}

/// Live pipeline progress while drafts are being produced.
class _GeneratingView extends ConsumerWidget {
  const _GeneratingView({required this.args});

  final DraftReviewArgs args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final stages = ref.watch(generationProgressProvider(args.documentImportId));
    final onDevice = ref.watch(generationPipelineProvider).generatesOnDevice;
    return ResponsiveContent(
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Semantics(
            header: true,
            child: Text(
              'Turning your material into cards',
              style: theme.textTheme.headlineSmall,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'You will review every draft before anything is saved.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.lg),
          _Panel(
            child: PipelineSteps(
              stages: stages,
              isPdf: stages.contains(GenerationStage.extractingPdf),
              onDeviceOnly: onDevice,
            ),
          ),
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = FlashhhColors.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.borderLg,
        border: Border.all(color: colors.hairline),
      ),
      child: child,
    );
  }
}

final _decksProvider = FutureProvider<List<Deck>>((ref) async {
  final account = await ref.watch(localAccountProvider.future);
  return ref.watch(deckRepositoryProvider).listDecks(ownerId: account.id);
});

class _DraftReviewBody extends ConsumerStatefulWidget {
  const _DraftReviewBody({
    required this.args,
    required this.state,
    required this.decks,
  });

  final DraftReviewArgs args;
  final DraftReviewState state;
  final List<Deck> decks;

  @override
  ConsumerState<_DraftReviewBody> createState() => _DraftReviewBodyState();
}

class _DraftReviewBodyState extends ConsumerState<_DraftReviewBody> {
  var _saving = false;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Review drafts'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Saving…' : 'Save'),
          ),
        ],
      ),
      body: ResponsiveContent(
        child: state.drafts.isEmpty
            ? const Center(
                child: EmptyStateView(
                  title: 'No drafts kept',
                  message: 'Everything was filtered out. Try richer notes or generate again.',
                  icon: Icons.filter_alt_off_outlined,
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  Text(
                    '${state.drafts.length} draft'
                    '${state.drafts.length == 1 ? '' : 's'} from ${state.document.fileName}',
                    style: theme.textTheme.titleMedium,
                  ),
                  if (state.rejectedCount > 0) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '${state.rejectedCount} weak draft'
                      '${state.rejectedCount == 1 ? '' : 's'} dropped automatically.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  _Panel(
                    child: PipelineSteps(
                      stages: state.stages,
                      isPdf: state.document.fileName.toLowerCase().endsWith(
                        '.pdf',
                      ),
                      onDeviceOnly: state.onDeviceOnly,
                      kept: state.generatedCount ?? state.drafts.length,
                      rejected: state.rejectedCount,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  DropdownButtonFormField<String>(
                    key: ValueKey('deck-${state.selectedDeckId ?? 'none'}'),
                    initialValue: state.selectedDeckId,
                    decoration: const InputDecoration(
                      labelText: 'Save into deck',
                    ),
                    items: [
                      for (final deck in widget.decks)
                        DropdownMenuItem(
                          value: deck.id,
                          child: Text(deck.name),
                        ),
                    ],
                    onChanged: _saving
                        ? null
                        : (value) => ref
                              .read(
                                draftReviewControllerProvider(widget.args)
                                    .notifier,
                              )
                              .selectDeck(value),
                  ),
                  if (widget.decks.isEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Create a deck first, then come back to save these drafts.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  for (final (index, draft) in state.drafts.indexed) ...[
                    _DraftEditor(
                      index: index,
                      draft: draft,
                      origin: state.draftedOnDevice
                          ? 'On-device draft'
                          : 'AI draft',
                      enabled: !_saving,
                      onChanged: (next) => ref
                          .read(
                            draftReviewControllerProvider(widget.args).notifier,
                          )
                          .updateDraft(index, next),
                      onRemove: () => ref
                          .read(
                            draftReviewControllerProvider(widget.args).notifier,
                          )
                          .removeDraft(index),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: Text(_saving ? 'Saving…' : 'Save approved cards'),
                  ),
                ],
              ),
      ),
    );
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final saved = await ref
          .read(draftReviewControllerProvider(widget.args).notifier)
          .saveAccepted();
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(saved == 1 ? 'Saved 1 card.' : 'Saved $saved cards.'),
        ),
      );
      context.go(AppRoutes.home);
    } on AppException catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(failureFor(error).message)));
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }
}

class _DraftEditor extends StatelessWidget {
  const _DraftEditor({
    required this.index,
    required this.draft,
    required this.origin,
    required this.enabled,
    required this.onChanged,
    required this.onRemove,
  });

  final int index;
  final GeneratedFlashcardDraft draft;

  /// Who wrote the draft, shown so generated text is never mistaken for
  /// the person's own.
  final String origin;
  final bool enabled;
  final ValueChanged<GeneratedFlashcardDraft> onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = FlashhhColors.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.xs,
        AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.borderLg,
        border: Border.all(color: colors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text('Card ${index + 1}', style: theme.textTheme.titleSmall),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: colors.spark.withValues(alpha: 0.14),
                    borderRadius: AppRadius.borderPill,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        size: 12,
                        color: colors.textPrimary,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          origin,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Remove draft',
                onPressed: enabled ? onRemove : null,
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.smd),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  initialValue: draft.question,
                  enabled: enabled,
                  minLines: 1,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Question'),
                  onChanged: (value) => onChanged(
                    GeneratedFlashcardDraft(
                      question: value,
                      answer: draft.answer,
                      difficulty: draft.difficulty,
                      sourceReference: draft.sourceReference,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  initialValue: draft.answer,
                  enabled: enabled,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: 'Answer'),
                  onChanged: (value) => onChanged(
                    GeneratedFlashcardDraft(
                      question: draft.question,
                      answer: value,
                      difficulty: draft.difficulty,
                      sourceReference: draft.sourceReference,
                    ),
                  ),
                ),
                if (draft.sourceReference != null &&
                    draft.sourceReference!.trim().isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Source: ${draft.sourceReference}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
