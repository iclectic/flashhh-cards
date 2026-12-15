import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_radius.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/widgets/deck_stack.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/error_state_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/responsive_content.dart';
import '../domain/insight_models.dart';
import 'insights_controller.dart';
import 'widgets/activity_heatmap.dart';
import 'widgets/retention_chart.dart';

class InsightsPage extends ConsumerWidget {
  const InsightsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final insights = ref.watch(insightsControllerProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Insights')),
      body: switch (insights) {
        AsyncLoading() => const LoadingView(label: 'Loading insights'),
        AsyncError(:final error) => ErrorStateView(
          message: failureFor(error).message,
          onRetry: () => ref.invalidate(insightsControllerProvider),
        ),
        AsyncData(:final value) => _InsightsBody(snapshot: value),
      },
    );
  }
}

class _InsightsBody extends ConsumerWidget {
  const _InsightsBody({required this.snapshot});

  final InsightsSnapshot snapshot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = FlashhhColors.of(context);
    final activeDays = snapshot.calendar
        .where((day) => day.reviewCount + day.quizAnswerCount > 0)
        .length;
    return RefreshIndicator(
      onRefresh: () => ref.read(insightsControllerProvider.notifier).refresh(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.xxl,
        ),
        children: [
          ResponsiveContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionHeader(
                  title: 'What to study next',
                  subtitle:
                      'Based on due cards, recent misses, and quiz results on '
                      'this device.',
                ),
                const SizedBox(height: AppSpacing.smd),
                if (snapshot.nextActions.isEmpty)
                  const EmptyStateView(
                    title: 'Nothing queued',
                    message: 'Study or quiz to unlock recommendations.',
                    icon: Icons.insights_outlined,
                  )
                else
                  for (final action in snapshot.nextActions) ...[
                    _NextActionTile(action: action),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                const SizedBox(height: AppSpacing.lg),
                _Panel(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(
                              'Study calendar',
                              style: theme.textTheme.titleLarge,
                            ),
                          ),
                        ),
                        _StreakChip(streak: snapshot.streak),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Last ${snapshot.calendar.length} days · '
                      '$activeDays active',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ActivityHeatmap(days: snapshot.calendar),
                  ],
                ),
                const SizedBox(height: AppSpacing.smd),
                _Panel(
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        'Retention',
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Share of reviews graded Good or Easy, plus correct quiz '
                      'answers, per day.',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    RetentionChart(points: snapshot.retention),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                const SectionHeader(
                  title: 'Weak tags',
                  subtitle: 'Topics with the most misses, by accuracy.',
                ),
                const SizedBox(height: AppSpacing.smd),
                if (snapshot.weakTags.isEmpty)
                  Text(
                    'No tagged misses yet. Add tags on cards to see weak topics.',
                    style: theme.textTheme.bodyMedium,
                  )
                else
                  _Panel(
                    children: [
                      for (var i = 0; i < snapshot.weakTags.length; i++) ...[
                        if (i > 0) const SizedBox(height: AppSpacing.md),
                        _WeakTagRow(tag: snapshot.weakTags[i]),
                      ],
                    ],
                  ),
                const SizedBox(height: AppSpacing.xl),
                const SectionHeader(title: 'Weak cards'),
                const SizedBox(height: AppSpacing.smd),
                if (snapshot.weakCards.isEmpty)
                  Text(
                    'No recent misses. Keep studying to surface hard cards.',
                    style: theme.textTheme.bodyMedium,
                  )
                else
                  Material(
                    color: colors.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: AppRadius.borderLg,
                      side: BorderSide(color: colors.hairline),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        for (var i = 0; i < snapshot.weakCards.length; i++) ...[
                          if (i > 0) Divider(height: 1, color: colors.hairline),
                          _WeakCardTile(card: snapshot.weakCards[i]),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.children});

  final List<Widget> children;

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _StreakChip extends StatelessWidget {
  const _StreakChip({required this.streak});

  final int streak;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = FlashhhColors.of(context);
    final active = streak > 0;
    return Semantics(
      label: '$streak day streak',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: (active ? colors.spark : colors.textMuted).withValues(
            alpha: 0.12,
          ),
          borderRadius: AppRadius.borderPill,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.local_fire_department_rounded,
              size: 16,
              color: active ? colors.spark : colors.textMuted,
            ),
            const SizedBox(width: 4),
            Text(
              streak == 1 ? '1 day' : '$streak days',
              style: theme.textTheme.labelLarge?.copyWith(
                color: colors.textPrimary,
                fontFeatures: AppTypography.tabular,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Accuracy as a single-hue bar on a 0–100% track; the text says the same
/// thing so colour and length are never the only carriers.
class _WeakTagRow extends StatelessWidget {
  const _WeakTagRow({required this.tag});

  final WeakTagInsight tag;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = FlashhhColors.of(context);
    final percent = (tag.accuracy * 100).round();
    return Semantics(
      label:
          '${tag.tag}: $percent percent accuracy, ${tag.misses} misses in '
          '${tag.attempts} attempts',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(tag.tag, style: theme.textTheme.titleSmall)),
              Text(
                '$percent%',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontFeatures: AppTypography.tabular,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SmoothProgressBar(
            value: tag.accuracy,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 4),
          Text(
            '${tag.misses} misses · ${tag.attempts} attempts',
            style: theme.textTheme.bodySmall?.copyWith(color: colors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _WeakCardTile extends StatelessWidget {
  const _WeakCardTile({required this.card});

  final WeakCardInsight card;

  @override
  Widget build(BuildContext context) {
    final colors = FlashhhColors.of(context);
    final hue = DeckHue.forId(card.deckId)
        .resolve(Theme.of(context).brightness);
    return ListTile(
      leading: Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: hue, shape: BoxShape.circle),
      ),
      minLeadingWidth: 10,
      title: Text(card.prompt, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        '${card.deckName} · ${card.misses} of ${card.attempts} missed',
      ),
      trailing: Icon(Icons.chevron_right_rounded, color: colors.textMuted),
      onTap: () => context.push(AppRoutes.deck(card.deckId)),
    );
  }
}

class _NextActionTile extends StatelessWidget {
  const _NextActionTile({required this.action});

  final StudyNextAction action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = FlashhhColors.of(context);
    final (icon, tone) = switch (action.kind) {
      StudyNextKind.studyDue => (Icons.play_arrow_rounded, colors.good),
      StudyNextKind.reviewWeakTag => (
        Icons.label_important_outline,
        colors.hard,
      ),
      StudyNextKind.takeQuiz => (Icons.timer_outlined, colors.easy),
      StudyNextKind.addCards => (Icons.add_rounded, theme.colorScheme.primary),
    };
    return Pressable(
      onPressed: () => _open(context, action),
      semanticLabel: '${action.title}. ${action.subtitle}',
      excludeChildSemantics: true,
      pressedScale: 0.985,
      borderRadius: AppRadius.borderLg,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: AppRadius.borderLg,
          border: Border.all(color: colors.hairline),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: tone.withValues(alpha: 0.14),
                borderRadius: AppRadius.borderMd,
              ),
              child: Icon(icon, color: tone, size: 22),
            ),
            const SizedBox(width: AppSpacing.smd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(action.title, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 2),
                  Text(action.subtitle, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: colors.textMuted),
          ],
        ),
      ),
    );
  }

  void _open(BuildContext context, StudyNextAction action) {
    switch (action.kind) {
      case StudyNextKind.studyDue:
        context.push(AppRoutes.study);
      case StudyNextKind.reviewWeakTag:
        context.push(AppRoutes.study);
      case StudyNextKind.takeQuiz:
        context.push(AppRoutes.quiz);
      case StudyNextKind.addCards:
        context.push(AppRoutes.decks);
    }
  }
}
