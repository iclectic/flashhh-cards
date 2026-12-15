import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/dependencies.dart';
import '../../../app/configuration/app_info.dart';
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
import '../../insights/domain/insight_models.dart';
import '../../insights/presentation/insights_controller.dart';
import '../../insights/presentation/widgets/activity_heatmap.dart';
import '../../decks/presentation/widgets/deck_tile.dart';
import '../../study/domain/study_models.dart';
import 'dashboard_controller.dart';

/// Home: answers four questions in order. What should I study today (the
/// focus card and its one primary action)? How am I progressing (streak,
/// today's count, recent activity)? What needs work (the top insight)?
/// What next (decks and tools)? Every figure comes from local data.
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboard = ref.watch(dashboardControllerProvider);
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.deckNew),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New deck'),
      ),
      body: SafeArea(
        bottom: false,
        child: switch (dashboard) {
          AsyncLoading() => const LoadingView(
            label: 'Loading your study summary',
          ),
          AsyncError(:final error) => ErrorStateView(
            message: failureFor(error).message,
            onRetry: () => ref.invalidate(dashboardControllerProvider),
          ),
          AsyncData(:final value) => _DashboardBody(snapshot: value),
        },
      ),
    );
  }
}

class _DashboardBody extends ConsumerWidget {
  const _DashboardBody({required this.snapshot});

  final DashboardSnapshot snapshot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final insights = ref.watch(insightsControllerProvider).asData?.value;
    final hasDecks = snapshot.decks.isNotEmpty;
    final attention = insights?.nextActions
        .where(
          (action) =>
              action.kind == StudyNextKind.reviewWeakTag ||
              action.kind == StudyNextKind.takeQuiz,
        )
        .firstOrNull;

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(insightsControllerProvider);
        await ref.read(dashboardControllerProvider.notifier).refresh();
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 104),
        children: [
          ResponsiveContent(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _Header(),
                  const SizedBox(height: AppSpacing.mdl),
                  if (!hasDecks) ...[
                    _Vitals(snapshot: snapshot),
                    const SizedBox(height: AppSpacing.lg),
                    _FirstRun(onCreate: () => context.push(AppRoutes.deckNew)),
                  ] else ...[
                    Entrance(child: _TodayBlock(snapshot: snapshot)),
                    const SizedBox(height: AppSpacing.xl),
                    SectionHeader(
                      title: 'Your decks',
                      trailing: TextButton(
                        onPressed: () => context.push(AppRoutes.decks),
                        child: const Tooltip(
                          message: 'All decks',
                          child: Text('See all'),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (hasDecks) ...[
            const SizedBox(height: AppSpacing.smd),
            _DeckCarousel(decks: snapshot.decks),
            if ((insights != null && insights.calendar.isNotEmpty) ||
                attention != null)
              ResponsiveContent(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.lg,
                    AppSpacing.md,
                    0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (insights != null && insights.calendar.isNotEmpty)
                        _ActivityCard(insights: insights),
                      if (insights != null &&
                          insights.calendar.isNotEmpty &&
                          attention != null)
                        const SizedBox(height: AppSpacing.smd),
                      if (attention != null) _AttentionCard(action: attention),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.xl),
            const ResponsiveContent(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: _Tools(),
              ),
            ),
          ] else
            const ResponsiveContent(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.md,
                  0,
                ),
                child: _Tools(),
              ),
            ),
        ],
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header();

  static const _days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final now = ref.watch(clockProvider).now().toLocal();
    final greeting = now.hour < 5
        ? 'Late night'
        : now.hour < 12
        ? 'Good morning'
        : now.hour < 18
        ? 'Good afternoon'
        : 'Good evening';
    return Row(
      children: [
        const FlashMark(size: 34),
        const SizedBox(width: AppSpacing.smd),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppInfo.name,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontFamily: AppTypography.display,
                  color: theme.colorScheme.primary,
                  letterSpacing: 0.2,
                ),
              ),
              Semantics(
                header: true,
                label:
                    '$greeting. ${_days[now.weekday - 1]} ${now.day} ${_months[now.month - 1]}',
                excludeSemantics: true,
                child: Text(greeting, style: theme.textTheme.headlineSmall),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Import PDF',
          onPressed: () => context.push(AppRoutes.importPdf),
          icon: const Icon(Icons.upload_file_rounded),
        ),
        IconButton(
          tooltip: 'Insights',
          onPressed: () => context.push(AppRoutes.insights),
          icon: const Icon(Icons.insights_rounded),
        ),
        IconButton(
          tooltip: 'Settings',
          onPressed: () => context.push(AppRoutes.settings),
          icon: const Icon(Icons.tune_rounded),
        ),
      ],
    );
  }
}

/// The one primary action on home. With cards due it is a review; with
/// nothing due it says so plainly and offers optional practice instead.
class _FocusCard extends StatelessWidget {
  const _FocusCard({required this.snapshot});

  final DashboardSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = FlashhhColors.of(context);
    final scheme = theme.colorScheme;
    final due = snapshot.cardsDue;
    final done = snapshot.cardsStudiedToday;
    final queue = due + done;
    final fraction = queue == 0 ? 0.0 : done / queue;
    final dark = theme.brightness == Brightness.dark;

    final ringLabel = due > 0
        ? '$done reviewed today, $due still due'
        : '$done reviewed today, nothing due';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.mdl),
      decoration: BoxDecoration(
        color: dark
            ? Color.alphaBlend(
                scheme.primary.withValues(alpha: 0.08),
                colors.surface,
              )
            : colors.surface,
        borderRadius: AppRadius.borderXl,
        border: Border.all(
          color: dark
              ? scheme.primary.withValues(alpha: 0.22)
              : colors.hairline,
        ),
        boxShadow: dark ? null : AppShadows.level(context, 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ProgressRing(
                value: due == 0 && done > 0 ? 1 : fraction,
                color: colors.good,
                size: 92,
                stroke: 9,
                semanticsLabel: ringLabel,
                child: ExcludeSemantics(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedNumber(
                        value: due,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          height: 1,
                        ),
                      ),
                      Text('due', style: theme.textTheme.labelSmall),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.mdl),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      due > 0 ? "Today's review" : "You're all caught up",
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      due > 0
                          ? done == 0
                                ? '$due ${due == 1 ? 'card is' : 'cards are'} ready for recall.'
                                : '$done done, $due to go.'
                          : done > 0
                          ? '$done ${done == 1 ? 'card' : 'cards'} reviewed today. Nothing else is due.'
                          : 'Nothing is due right now. Practice is optional.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.mdl),
          if (due > 0)
            FilledButton.icon(
              onPressed: () => context.push(AppRoutes.study),
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(
                due == 1 ? 'Study 1 due card' : 'Study $due due cards',
              ),
            ),
          if (due > 0) const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => context.push(
                    AppRoutes.studyPath(mode: StudySessionMode.cram),
                  ),
                  icon: Icon(Icons.bolt_rounded, color: colors.hard),
                  label: const Text('Cram all cards'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => context.push(AppRoutes.quiz),
                  icon: Icon(Icons.timer_outlined, color: colors.easy),
                  label: const Text('Take a quiz'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Focus card plus vitals. Side by side when there is room, so the deck
/// library stays within the first screen on tablets and desktops.
class _TodayBlock extends StatelessWidget {
  const _TodayBlock({required this.snapshot});

  final DashboardSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 640) {
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(flex: 3, child: _FocusCard(snapshot: snapshot)),
                const SizedBox(width: AppSpacing.smd),
                Expanded(
                  flex: 2,
                  child: _Vitals(snapshot: snapshot, vertical: true),
                ),
              ],
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _FocusCard(snapshot: snapshot),
            const SizedBox(height: AppSpacing.smd),
            _Vitals(snapshot: snapshot),
          ],
        );
      },
    );
  }
}

class _Vitals extends StatelessWidget {
  const _Vitals({required this.snapshot, this.vertical = false});

  final DashboardSnapshot snapshot;
  final bool vertical;

  @override
  Widget build(BuildContext context) {
    final colors = FlashhhColors.of(context);
    final items = [
      _Vital(
        icon: Icons.local_fire_department_rounded,
        color: colors.spark,
        value: snapshot.streak,
        label: 'Day streak',
        inline: vertical,
      ),
      _Vital(
        icon: Icons.check_circle_rounded,
        color: colors.good,
        value: snapshot.cardsStudiedToday,
        label: 'Studied today',
        inline: vertical,
      ),
      _Vital(
        icon: Icons.event_available_rounded,
        color: colors.easy,
        value: snapshot.cardsDue,
        label: 'Due today',
        inline: vertical,
      ),
    ];
    if (vertical) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.sm),
            Expanded(child: items[i]),
          ],
        ],
      );
    }
    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.sm),
          Expanded(child: items[i]),
        ],
      ],
    );
  }
}

class _Vital extends StatelessWidget {
  const _Vital({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
    this.inline = false,
  });

  final IconData icon;
  final Color color;
  final int value;
  final String label;

  /// Icon, figure and label on one line (used in the side column).
  final bool inline;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = FlashhhColors.of(context);
    return Semantics(
      container: true,
      label: '$label: $value',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.smd,
          vertical: AppSpacing.smd,
        ),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: AppRadius.borderLg,
          border: Border.all(color: colors.hairline),
        ),
        child: inline
            ? Row(
                children: [
                  Icon(icon, color: color, size: 20),
                  const SizedBox(width: AppSpacing.smd),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  AnimatedNumber(
                    value: value,
                    style: theme.textTheme.headlineSmall?.copyWith(height: 1.1),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, color: color, size: 20),
                  const SizedBox(height: AppSpacing.sm),
                  AnimatedNumber(
                    value: value,
                    style: theme.textTheme.headlineSmall?.copyWith(height: 1.1),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
      ),
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({required this.insights});

  final InsightsSnapshot insights;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = FlashhhColors.of(context);
    final activeDays = insights.calendar
        .where((day) => day.reviewCount + day.quizAnswerCount > 0)
        .length;
    return Pressable(
      onPressed: () => context.push(AppRoutes.insights),
      semanticLabel:
          'Activity: $activeDays active days in the last '
          '${insights.calendar.length}. Open insights.',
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Last ${insights.calendar.length} days',
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                Flexible(
                  child: Text(
                    '$activeDays active ${activeDays == 1 ? 'day' : 'days'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                const SizedBox(width: 2),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: colors.textMuted,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.smd),
            ActivityHeatmap(days: insights.calendar, compact: true),
          ],
        ),
      ),
    );
  }
}

class _AttentionCard extends StatelessWidget {
  const _AttentionCard({required this.action});

  final StudyNextAction action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = FlashhhColors.of(context);
    final isTag = action.kind == StudyNextKind.reviewWeakTag;
    final color = isTag ? colors.hard : colors.easy;
    return Pressable(
      onPressed: () =>
          context.push(isTag ? AppRoutes.insights : AppRoutes.quiz),
      semanticLabel: '${action.title}. ${action.subtitle}',
      excludeChildSemantics: true,
      pressedScale: 0.985,
      borderRadius: AppRadius.borderLg,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: Color.alphaBlend(
            color.withValues(alpha: 0.08),
            colors.surface,
          ),
          borderRadius: AppRadius.borderLg,
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.16),
                borderRadius: AppRadius.borderMd,
              ),
              child: Icon(
                isTag ? Icons.adjust_rounded : Icons.timer_outlined,
                color: color,
                size: 22,
              ),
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
}

class _DeckCarousel extends StatelessWidget {
  const _DeckCarousel({required this.decks});

  final List<DeckProgress> decks;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
    return SizedBox(
      height: 222 + 30 * (scale - 1),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(
          horizontal:
              AppSpacing.md +
              ((MediaQuery.sizeOf(context).width - AppSpacing.contentMaxWidth) /
                      2)
                  .clamp(0, double.infinity),
        ),
        itemCount: decks.length,
        separatorBuilder: (context, index) =>
            const SizedBox(width: AppSpacing.smd),
        itemBuilder: (context, index) => DeckTile(
          deckId: decks[index].deckId,
          name: decks[index].deckName,
          totalCards: decks[index].totalCards,
          reviewedCards: decks[index].reviewedCards,
          heroTag: 'deck-stack-${decks[index].deckId}',
        ),
      ),
    );
  }
}

class _Tools extends StatelessWidget {
  const _Tools();

  @override
  Widget build(BuildContext context) {
    final colors = FlashhhColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Make cards from material'),
        const SizedBox(height: AppSpacing.smd),
        Row(
          children: [
            Expanded(
              child: _ToolTile(
                icon: Icons.picture_as_pdf_outlined,
                color: colors.again,
                title: 'Import a PDF',
                onPressed: () => context.push(AppRoutes.importPdf),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _ToolTile(
                icon: Icons.notes_rounded,
                color: colors.easy,
                title: 'Paste notes',
                onPressed: () => context.push(AppRoutes.importNotes),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ToolTile extends StatelessWidget {
  const _ToolTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.onPressed,
  });

  final IconData icon;
  final Color color;
  final String title;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = FlashhhColors.of(context);
    return Pressable(
      onPressed: onPressed,
      semanticLabel: title,
      excludeChildSemantics: true,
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
            Icon(icon, color: color, size: 22),
            const SizedBox(width: AppSpacing.smd),
            Expanded(
              child: Text(title, style: Theme.of(context).textTheme.titleSmall),
            ),
          ],
        ),
      ),
    );
  }
}

class _FirstRun extends StatelessWidget {
  const _FirstRun({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final colors = FlashhhColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.borderXl,
        border: Border.all(color: colors.hairline),
      ),
      child: EmptyStateView(
        title: 'No decks yet',
        message: 'Create a deck to start collecting flashcards. Progress will show up here.',
        icon: Icons.style_outlined,
        actionLabel: 'Create deck',
        onAction: onCreate,
      ),
    );
  }
}
