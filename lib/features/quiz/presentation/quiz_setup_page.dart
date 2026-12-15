import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/dependencies.dart';
import '../../../app/router/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_motion.dart';
import '../../../app/theme/app_radius.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/analytics/analytics_event.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/validation/field_limits.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/error_state_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/responsive_content.dart';
import '../../decks/domain/deck.dart';
import '../domain/pending_quiz_session.dart';
import '../domain/quiz_models.dart';
import '../domain/quiz_question_builder.dart';

final quizSetupDecksProvider = FutureProvider.autoDispose<List<Deck>>((
  ref,
) async {
  final account = await ref.watch(localAccountProvider.future);
  return ref.watch(deckRepositoryProvider).listDecks(ownerId: account.id);
});

final quizHistoryProvider = FutureProvider.autoDispose<List<QuizAttempt>>((
  ref,
) {
  return ref.watch(quizRepositoryProvider).listRecentAttempts();
});

class QuizSetupPage extends ConsumerStatefulWidget {
  const QuizSetupPage({this.deckId, super.key});

  final String? deckId;

  @override
  ConsumerState<QuizSetupPage> createState() => _QuizSetupPageState();
}

class _QuizSetupPageState extends ConsumerState<QuizSetupPage> {
  String? _deckId;
  var _count = FieldLimits.quizQuestionDefault;
  var _style = QuizQuestionStyle.mixed;
  var _timed = false;
  var _timedMinutes = 5;
  var _starting = false;

  @override
  void initState() {
    super.initState();
    _deckId = widget.deckId;
  }

  @override
  Widget build(BuildContext context) {
    final decksAsync = ref.watch(quizSetupDecksProvider);
    final historyAsync = ref.watch(quizHistoryProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Quiz')),
      body: switch (decksAsync) {
        AsyncLoading() => const LoadingView(label: 'Loading decks'),
        AsyncError(:final error) => ErrorStateView(
          message: failureFor(error).message,
          onRetry: () => ref.invalidate(quizSetupDecksProvider),
        ),
        AsyncData(:final value) => ResponsiveContent(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Text(
                'Prove what you know',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.lock_clock_outlined,
                    size: 18,
                    color: FlashhhColors.of(context).textMuted,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Quizzes are separate from spaced review. Results are '
                      'stored on this device.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              if (value.isEmpty)
                EmptyStateView(
                  title: 'No decks to quiz',
                  message: 'Create a deck with cards first.',
                  icon: Icons.quiz_outlined,
                  actionLabel: 'Create deck',
                  onAction: () => context.push(AppRoutes.deckNew),
                )
              else ...[
                _SetupPanel(
                  children: [
                    DropdownMenu<String>(
                      initialSelection: _deckId ?? value.first.id,
                      label: const Text('Deck'),
                      expandedInsets: EdgeInsets.zero,
                      onSelected: (id) => setState(() => _deckId = id),
                      dropdownMenuEntries: [
                        for (final deck in value)
                          DropdownMenuEntry(
                            value: deck.id,
                            label: '${deck.name} (${deck.cardCount})',
                            enabled: deck.cardCount > 0,
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.mdl),
                    _LabelledValue(label: 'Questions', value: '$_count'),
                    Slider(
                      value: _count.toDouble(),
                      min: 1,
                      max: FieldLimits.quizQuestionMax.toDouble(),
                      divisions: FieldLimits.quizQuestionMax - 1,
                      label: '$_count',
                      semanticFormatterCallback: (value) =>
                          '${value.round()} questions',
                      onChanged: (value) =>
                          setState(() => _count = value.round()),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Question style',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        for (final style in QuizQuestionStyle.values)
                          ChoiceChip(
                            label: Text(_styleLabel(style)),
                            selected: _style == style,
                            onSelected: (_) => setState(() => _style = style),
                          ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.smd),
                _SetupPanel(
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: Icon(
                        Icons.timer_outlined,
                        color: _timed
                            ? FlashhhColors.of(context).hard
                            : FlashhhColors.of(context).textMuted,
                      ),
                      title: const Text('Timed exam'),
                      subtitle: Text(
                        _timed
                            ? '$_timedMinutes minute limit for the whole quiz'
                            : 'No countdown',
                      ),
                      value: _timed,
                      onChanged: (value) => setState(() => _timed = value),
                    ),
                    AnimatedSize(
                      duration: AppMotion.of(context, AppMotion.base),
                      curve: AppMotion.easeOut,
                      alignment: Alignment.topCenter,
                      child: _timed
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _LabelledValue(
                                  label: 'Minutes',
                                  value: '$_timedMinutes',
                                ),
                                Slider(
                                  value: _timedMinutes.toDouble(),
                                  min: 1,
                                  max: FieldLimits.quizTimedMinutesMax
                                      .toDouble(),
                                  divisions:
                                      FieldLimits.quizTimedMinutesMax - 1,
                                  label: '$_timedMinutes',
                                  semanticFormatterCallback: (value) =>
                                      '${value.round()} minutes',
                                  onChanged: (value) => setState(
                                    () => _timedMinutes = value.round(),
                                  ),
                                ),
                              ],
                            )
                          : const SizedBox(width: double.infinity),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                FilledButton.icon(
                  onPressed: _starting ? null : () => _start(value),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(_starting ? 'Starting…' : 'Start quiz'),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              Text(
                'Recent results',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              switch (historyAsync) {
                AsyncLoading() => const Text('Loading history…'),
                AsyncError(:final error) => Text(failureFor(error).message),
                AsyncData(:final value) when value.isEmpty => const Text(
                  'No quizzes yet.',
                ),
                AsyncData(:final value) => Column(
                  children: [
                    for (final attempt in value)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: attempt.completedAt == null
                            ? const Icon(Icons.hourglass_empty_rounded)
                            : ProgressRing(
                                value: attempt.questionCount == 0
                                    ? 0
                                    : attempt.correctCount /
                                          attempt.questionCount,
                                color: FlashhhColors.of(context).good,
                                size: 36,
                                stroke: 4,
                              ),
                        title: Text(
                          '${attempt.correctCount}/${attempt.questionCount} correct',
                          style: const TextStyle(
                            fontFeatures: AppTypography.tabular,
                          ),
                        ),
                        subtitle: Text(_historySubtitle(attempt)),
                        trailing: attempt.completedAt == null
                            ? null
                            : const Icon(Icons.chevron_right_rounded),
                        onTap: attempt.completedAt == null
                            ? null
                            : () => context.push(
                                AppRoutes.quizAttempt(attempt.id),
                              ),
                      ),
                  ],
                ),
              },
            ],
          ),
        ),
      },
    );
  }

  Future<void> _start(List<Deck> decks) async {
    final deckId = _deckId ?? decks.first.id;
    final deck = decks.where((item) => item.id == deckId).firstOrNull;
    if (deck == null || deck.cardCount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose a deck that has cards.')),
      );
      return;
    }
    setState(() => _starting = true);
    try {
      final quiz = ref.read(quizRepositoryProvider);
      final cards = await quiz.loadCardsForQuiz(deckId: deckId);
      final questions = QuizQuestionBuilder(
        random: ref.read(quizRandomProvider),
      ).build(cards: cards, count: _count, style: _style);
      if (questions.isEmpty) {
        throw const ValidationException(
          message: 'Could not build quiz questions from this deck.',
        );
      }
      final timedSeconds = _timed ? _timedMinutes * 60 : null;
      final attempt = await quiz.startAttempt(
        deckId: deckId,
        questionStyle: _style,
        questionCount: questions.length,
        timedSeconds: timedSeconds,
      );
      final now = ref.read(clockProvider).now();
      ref
          .read(pendingQuizSessionStoreProvider)
          .put(
            PendingQuizSession(
              attempt: attempt,
              questions: questions,
              deadline: timedSeconds == null
                  ? null
                  : now.add(Duration(seconds: timedSeconds)),
            ),
          );
      await ref
          .read(analyticsClientProvider)
          .track(
            AnalyticsEvent.quizStarted,
            properties: {
              'style': _style.name,
              'count': questions.length,
              'timed': timedSeconds != null,
            },
          );
      if (!mounted) {
        return;
      }
      await context.push(AppRoutes.quizAttempt(attempt.id));
      ref.invalidate(quizHistoryProvider);
    } on AppException catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(failureFor(error).message)));
    } finally {
      if (mounted) {
        setState(() => _starting = false);
      }
    }
  }

  String _styleLabel(QuizQuestionStyle style) {
    return switch (style) {
      QuizQuestionStyle.mcq => 'Multiple choice',
      QuizQuestionStyle.shortAnswer => 'Short answer',
      QuizQuestionStyle.mixed => 'Mixed',
    };
  }

  String _historySubtitle(QuizAttempt attempt) {
    final style = _styleLabel(attempt.questionStyle);
    final timed = attempt.timedSeconds == null ? 'untimed' : 'timed';
    return '$style · $timed';
  }
}

class _SetupPanel extends StatelessWidget {
  const _SetupPanel({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = FlashhhColors.of(context);
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.borderLg,
        side: BorderSide(color: colors.hairline),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}

class _LabelledValue extends StatelessWidget {
  const _LabelledValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ExcludeSemantics(
      child: Row(
        children: [
          Expanded(child: Text(label, style: theme.textTheme.titleSmall)),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.primary,
              fontFeatures: AppTypography.tabular,
            ),
          ),
        ],
      ),
    );
  }
}
