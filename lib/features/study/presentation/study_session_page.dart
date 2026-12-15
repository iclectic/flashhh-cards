import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/dependencies.dart';
import '../../../app/router/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_motion.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/utilities/haptics.dart';
import '../../../core/widgets/celebration.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/error_state_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../core/widgets/motion.dart';
import '../../home/presentation/dashboard_controller.dart';
import '../domain/interval_preview.dart';
import '../domain/study_models.dart';
import 'study_session_controller.dart';
import 'widgets/grade_bar.dart';
import 'widgets/study_card_stage.dart';

class StudySessionPage extends ConsumerWidget {
  const StudySessionPage({required this.args, super.key});

  final StudySessionArgs args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(studySessionControllerProvider(args));
    final title = args.mode == StudySessionMode.cram ? 'Cram' : 'Study';
    return switch (session) {
      AsyncLoading() => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: const LoadingView(label: 'Preparing your session'),
      ),
      AsyncError(:final error) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: ErrorStateView(
          message: failureFor(error).message,
          onRetry: () => ref.invalidate(studySessionControllerProvider(args)),
        ),
      ),
      AsyncData(:final value) when value.finished => _StudySummaryView(
        state: value,
      ),
      AsyncData(:final value) => _StudyActiveView(state: value),
    };
  }
}

class _StudyActiveView extends ConsumerStatefulWidget {
  const _StudyActiveView({required this.state});

  final StudySessionState state;

  @override
  ConsumerState<_StudyActiveView> createState() => _StudyActiveViewState();
}

class _StudyActiveViewState extends ConsumerState<_StudyActiveView> {
  final _stageKey = GlobalKey<StudyCardStageState>();
  final _focusNode = FocusNode(debugLabel: 'study-shortcuts');

  StudySessionState get state => widget.state;

  StudySessionController get _controller =>
      ref.read(studySessionControllerProvider(state.args).notifier);

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _reveal() {
    _controller.reveal();
  }

  /// [fromPointer] grades animate the card away; keyboard grades swap
  /// instantly, because keyboard users grade fast and often.
  Future<void> _grade(RecallGrade grade, {bool fromPointer = true}) async {
    if (!state.revealed || _controller.isGrading) {
      return;
    }
    if (fromPointer) {
      _stageKey.currentState?.prepareExit(grade);
    }
    Haptics.light();
    try {
      await _controller.grade(grade);
    } on AppException catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(failureFor(error).message)));
    }
  }

  Future<void> _end() async {
    try {
      await _controller.abandon();
      if (!mounted) {
        return;
      }
      final deckId = state.args.deckId;
      context.go(deckId != null ? AppRoutes.deck(deckId) : AppRoutes.home);
    } on AppException catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(failureFor(error).message)));
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    // While typing an answer, the keyboard belongs to the text field.
    if (state.args.typedAnswer && !state.revealed) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (!state.revealed &&
        (key == LogicalKeyboardKey.space || key == LogicalKeyboardKey.enter)) {
      _reveal();
      return KeyEventResult.handled;
    }
    if (state.revealed) {
      final grade = switch (key) {
        LogicalKeyboardKey.digit1 ||
        LogicalKeyboardKey.numpad1 => RecallGrade.again,
        LogicalKeyboardKey.digit2 ||
        LogicalKeyboardKey.numpad2 => RecallGrade.hard,
        LogicalKeyboardKey.digit3 ||
        LogicalKeyboardKey.numpad3 => RecallGrade.good,
        LogicalKeyboardKey.digit4 ||
        LogicalKeyboardKey.numpad4 => RecallGrade.easy,
        _ => null,
      };
      if (grade != null) {
        _grade(grade, fromPointer: false);
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final args = state.args;
    final card = state.currentCard;
    final cram = args.mode == StudySessionMode.cram;
    final title = cram ? 'Cram' : 'Study';
    if (card == null) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: Center(
          child: EmptyStateView(
            title: cram ? 'Nothing to cram' : 'Nothing to study',
            message: cram
                ? 'Add cards to this deck first.'
                : 'There are no due cards right now.',
            icon: Icons.school_outlined,
          ),
        ),
      );
    }
    final theme = Theme.of(context);
    final colors = FlashhhColors.of(context);
    final total = state.queue.length;
    final position = state.index + 1;
    final wide = MediaQuery.sizeOf(context).width >= 600;
    final intervals = cram
        ? null
        : IntervalPreview.forCard(card, ref.read(clockProvider).now());

    final modeNote = cram
        ? 'Cram mode — schedule stays unchanged'
        : args.typedAnswer
        ? 'Typed answers'
        : null;

    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _onKey,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppSpacing.readingMaxWidth,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.sm,
                  AppSpacing.xs,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'End session',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: _end,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: SmoothProgressBar(
                            value: total == 0 ? 0 : state.index / total,
                            semanticsLabel:
                                'Progress: card $position of $total',
                          ),
                        ),
                        const SizedBox(width: AppSpacing.smd),
                        Text(
                          '$position of $total',
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontFeatures: AppTypography.tabular,
                            color: colors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    if (modeNote != null)
                      Padding(
                        padding: const EdgeInsets.only(
                          left: AppSpacing.sm,
                          top: AppSpacing.xs,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              cram
                                  ? Icons.bolt_rounded
                                  : Icons.keyboard_alt_outlined,
                              size: 16,
                              color: cram ? colors.hard : colors.textMuted,
                            ),
                            const SizedBox(width: 6),
                            Text(modeNote, style: theme.textTheme.bodySmall),
                          ],
                        ),
                      ),
                    const SizedBox(height: AppSpacing.mdl),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(
                          left: AppSpacing.sm,
                          bottom: 28,
                        ),
                        child: StudyCardStage(
                          key: _stageKey,
                          card: card,
                          index: state.index,
                          remaining: state.remaining,
                          revealed: state.revealed,
                          typedMatch: state.typedMatch,
                          typedDraft: state.typedDraft,
                          onReveal: _reveal,
                          onGrade: (grade) => _grade(grade),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: AppSpacing.sm),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (args.typedAnswer && !state.revealed) ...[
                            TextField(
                              key: ValueKey('typed-${card.id}-${state.index}'),
                              textCapitalization: TextCapitalization.sentences,
                              textInputAction: TextInputAction.done,
                              decoration: const InputDecoration(
                                labelText: 'Type your answer',
                                hintText: 'Optional — check before revealing',
                              ),
                              onChanged: _controller.setTypedDraft,
                              onSubmitted: (_) =>
                                  _controller.checkTypedAnswer(),
                            ),
                            const SizedBox(height: AppSpacing.smd),
                          ],
                          AnimatedSwitcher(
                            duration: AppMotion.of(context, AppMotion.micro),
                            switchInCurve: AppMotion.easeOut,
                            switchOutCurve: AppMotion.easeOut,
                            transitionBuilder: (child, animation) =>
                                FadeTransition(
                                  opacity: animation,
                                  child: ScaleTransition(
                                    scale: Tween<double>(
                                      begin: 0.97,
                                      end: 1,
                                    ).animate(animation),
                                    child: child,
                                  ),
                                ),
                            child: state.revealed
                                ? GradeBar(
                                    key: const ValueKey('grades'),
                                    intervals: intervals,
                                    showShortcuts: wide,
                                    onGrade: (grade) => _grade(grade),
                                  )
                                : _RevealRow(
                                    key: const ValueKey('reveal'),
                                    typed: args.typedAnswer,
                                    onCheck: _controller.checkTypedAnswer,
                                    onReveal: _reveal,
                                    shortcutHint: wide && !args.typedAnswer,
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RevealRow extends StatelessWidget {
  const _RevealRow({
    required this.typed,
    required this.onCheck,
    required this.onReveal,
    required this.shortcutHint,
    super.key,
  });

  final bool typed;
  final VoidCallback onCheck;
  final VoidCallback onReveal;
  final bool shortcutHint;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 68,
      child: Row(
        children: [
          if (typed) ...[
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(68),
                ),
                onPressed: onCheck,
                child: const Text('Check'),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
          Expanded(
            flex: typed ? 2 : 1,
            child: FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(68),
              ),
              onPressed: onReveal,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Flexible(
                    child: Text(
                      'Show answer',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (shortcutHint) ...[
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'Space',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onPrimary
                            .withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StudySummaryView extends ConsumerStatefulWidget {
  const _StudySummaryView({required this.state});

  final StudySessionState state;

  @override
  ConsumerState<_StudySummaryView> createState() => _StudySummaryViewState();
}

class _StudySummaryViewState extends ConsumerState<_StudySummaryView> {
  @override
  void initState() {
    super.initState();
    if (widget.state.session.cardsReviewed > 0) {
      Haptics.success();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final session = state.session;
    final deckId = state.args.deckId;
    final theme = Theme.of(context);
    final colors = FlashhhColors.of(context);
    final isCram = state.args.mode == StudySessionMode.cram;
    final reviewed = session.cardsReviewed;
    final recalled = session.goodCount + session.easyCount;
    final cleared = !isCram && reviewed > 0 && reviewed >= state.queue.length;
    final elapsed = session.completedAt?.difference(session.startedAt);

    final headline = reviewed == 0
        ? (isCram ? 'Nothing to cram' : 'Nothing due right now')
        : 'Nice work';
    final detail = reviewed == 0
        ? (isCram
              ? 'Add cards to this deck, then come back.'
              : 'Come back when cards are due, or add more to this deck.')
        : 'You reviewed $reviewed ${reviewed == 1 ? 'card' : 'cards'}'
              '${isCram ? ' (schedule unchanged)' : ''}.';

    void done() {
      ref.invalidate(dashboardControllerProvider);
      context.go(deckId != null ? AppRoutes.deck(deckId) : AppRoutes.home);
    }

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(isCram ? 'Cram complete' : 'Session complete'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      0,
                      AppSpacing.lg,
                      AppSpacing.lg,
                    ),
                    children: [
                      Center(
                        child: CompletionBadge(
                          size: 104,
                          celebrate: reviewed > 0,
                          icon: reviewed == 0
                              ? Icons.self_improvement_rounded
                              : null,
                        ),
                      ),
                      Entrance(
                        delay: const Duration(milliseconds: 220),
                        child: Column(
                          children: [
                            Text(
                              headline,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.headlineMedium,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              detail,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: colors.textMuted,
                              ),
                            ),
                            if (cleared) ...[
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                deckId == null
                                    ? 'That clears everything that was due.'
                                    : 'That clears what was due in this deck.',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colors.success,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (reviewed > 0) ...[
                        const SizedBox(height: AppSpacing.xl),
                        Entrance(
                          delay: const Duration(milliseconds: 300),
                          child: Row(
                            children: [
                              _Metric(value: reviewed, label: 'Cards reviewed'),
                              _Metric(
                                value: (recalled / reviewed * 100).round(),
                                suffix: '%',
                                label: 'Recall rate',
                                semantics:
                                    '$recalled of $reviewed graded Good or Easy',
                              ),
                              _Metric(
                                text: _formatDuration(elapsed),
                                label: 'Study time',
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        Entrance(
                          delay: const Duration(milliseconds: 360),
                          child: _GradeDistribution(session: session),
                        ),
                      ],
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    AppSpacing.md,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: done,
                      child: const Text('Done'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _formatDuration(Duration? duration) {
    if (duration == null || duration.isNegative) {
      return '—';
    }
    final minutes = duration.inMinutes;
    if (minutes < 1) {
      return '<1m';
    }
    if (minutes < 60) {
      return '${minutes}m';
    }
    return '${duration.inHours}h ${minutes % 60}m';
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    this.value,
    this.text,
    this.suffix = '',
    this.semantics,
  });

  final String label;
  final int? value;
  final String? text;
  final String suffix;
  final String? semantics;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = FlashhhColors.of(context);
    final style = theme.textTheme.headlineMedium?.copyWith(
      color: colors.success,
      fontFeatures: AppTypography.tabular,
    );
    return Expanded(
      child: Semantics(
        container: true,
        label: '$label: ${semantics ?? text ?? '$value$suffix'}',
        excludeSemantics: true,
        child: Column(
          children: [
            if (value != null)
              AnimatedNumber(
                value: value!,
                suffix: suffix,
                style: style,
                animateFromZero: true,
              )
            else
              Text(text!, style: style),
            const SizedBox(height: 2),
            Text(label, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// Stacked bar of the four grades with a legend that carries the numbers,
/// so the split is readable without colour.
class _GradeDistribution extends StatelessWidget {
  const _GradeDistribution({required this.session});

  final StudySession session;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = FlashhhColors.of(context);
    final counts = {
      RecallGrade.again: session.againCount,
      RecallGrade.hard: session.hardCount,
      RecallGrade.good: session.goodCount,
      RecallGrade.easy: session.easyCount,
    };
    final total = counts.values.fold<int>(0, (a, b) => a + b);
    if (total == 0) {
      return const SizedBox.shrink();
    }
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('How it went', style: theme.textTheme.titleSmall),
          const SizedBox(height: AppSpacing.smd),
          ExcludeSemantics(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                height: 12,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: AppMotion.of(context, AppMotion.chart),
                  curve: AppMotion.easeOut,
                  builder: (context, t, _) => Row(
                    children: [
                      for (final entry in counts.entries)
                        if (entry.value > 0)
                          Expanded(
                            flex: (entry.value * 1000 * t).round().clamp(
                              1,
                              1 << 30,
                            ),
                            child: Container(
                              margin: const EdgeInsets.only(right: 2),
                              color: colors.grade(entry.key),
                            ),
                          ),
                      Expanded(
                        flex: (total * 1000 * (1 - t)).round().clamp(
                          0,
                          1 << 30,
                        ),
                        child: const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.smd),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            children: [
              for (final entry in counts.entries)
                Semantics(
                  label: '${GradeBar.labels[entry.key]}: ${entry.value}',
                  excludeSemantics: true,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: colors.grade(entry.key),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${GradeBar.labels[entry.key]} ${entry.value}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.textPrimary,
                          fontFeatures: AppTypography.tabular,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
