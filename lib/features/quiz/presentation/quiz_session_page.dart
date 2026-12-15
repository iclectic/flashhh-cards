import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_motion.dart';
import '../../../app/theme/app_radius.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/utilities/haptics.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/error_state_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/responsive_content.dart';
import '../domain/quiz_models.dart';
import 'quiz_session_controller.dart';

class QuizSessionPage extends ConsumerWidget {
  const QuizSessionPage({required this.attemptId, super.key});

  final String attemptId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(quizSessionControllerProvider(attemptId));
    return switch (session) {
      AsyncLoading() => Scaffold(
        appBar: AppBar(title: const Text('Quiz')),
        body: const LoadingView(label: 'Preparing your quiz'),
      ),
      AsyncError(:final error) => Scaffold(
        appBar: AppBar(title: const Text('Quiz')),
        body: ErrorStateView(
          message: failureFor(error).message,
          onRetry: () =>
              ref.invalidate(quizSessionControllerProvider(attemptId)),
        ),
      ),
      AsyncData(:final value) when value.finished => _QuizSummaryView(
        state: value,
      ),
      AsyncData(:final value) => _QuizActiveView(
        attemptId: attemptId,
        state: value,
      ),
    };
  }
}

/// Exam mode. Answers are recorded without feedback: correctness is only
/// shown on the results screen, so earlier questions never leak hints.
class _QuizActiveView extends ConsumerStatefulWidget {
  const _QuizActiveView({required this.attemptId, required this.state});

  final String attemptId;
  final QuizSessionState state;

  @override
  ConsumerState<_QuizActiveView> createState() => _QuizActiveViewState();
}

class _QuizActiveViewState extends ConsumerState<_QuizActiveView> {
  final _focusNode = FocusNode(debugLabel: 'quiz-session');

  QuizSessionState get state => widget.state;

  QuizSessionController get _controller =>
      ref.read(quizSessionControllerProvider(widget.attemptId).notifier);

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = FlashhhColors.of(context);
    final question = state.currentQuestion;
    if (question == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Quiz')),
        body: const LoadingView(label: 'Finishing quiz'),
      );
    }
    final total = state.questions.length;
    final isLast = state.index + 1 >= total;
    final isMcq = question.type == QuizQuestionType.mcq;
    final reduced = AppMotion.reduced(context);

    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: (node, event) => _onKey(event, question),
      child: Scaffold(
        body: SafeArea(
          child: ResponsiveContent(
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
                        tooltip: 'End quiz',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: _confirmEnd,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Semantics(
                          label: 'Question ${state.index + 1} of $total',
                          excludeSemantics: true,
                          child: Wrap(
                            crossAxisAlignment: WrapCrossAlignment.end,
                            children: [
                              Text(
                                'Question ',
                                style: theme.textTheme.bodyMedium,
                              ),
                              Text(
                                '${state.index + 1} of $total',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontFeatures: AppTypography.tabular,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (state.deadline != null)
                        _TimerPill(seconds: state.remainingSeconds),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(
                      left: AppSpacing.sm,
                      top: AppSpacing.xs,
                    ),
                    child: _QuestionTrack(
                      total: total,
                      answered: state.answers.length,
                      current: state.index,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.mdl),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(left: AppSpacing.sm),
                      child: AnimatedSwitcher(
                        duration: AppMotion.of(context, AppMotion.base),
                        reverseDuration: AppMotion.of(context, AppMotion.exit),
                        switchInCurve: AppMotion.easeOut,
                        switchOutCurve: Curves.easeIn,
                        layoutBuilder: (current, previous) => Stack(
                          alignment: Alignment.topCenter,
                          children: [...previous, ?current],
                        ),
                        transitionBuilder: (child, animation) {
                          final incoming =
                              child.key == ValueKey('question-${state.index}');
                          if (reduced) {
                            return FadeTransition(
                              opacity: animation,
                              child: child,
                            );
                          }
                          return FadeTransition(
                            opacity: animation,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: Offset(incoming ? 0.06 : -0.04, 0),
                                end: Offset.zero,
                              ).animate(animation),
                              child: child,
                            ),
                          );
                        },
                        child: _QuestionBody(
                          key: ValueKey('question-${state.index}'),
                          question: question,
                          selected: state.selectedChoice,
                          onSelect: (choice) {
                            Haptics.selection();
                            _controller.selectChoice(choice);
                          },
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: AppSpacing.sm),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!isMcq) ...[
                          TextField(
                            key: ValueKey('short-${state.index}'),
                            autofocus: true,
                            decoration: const InputDecoration(
                              labelText: 'Your answer',
                              hintText: 'Type what you remember',
                            ),
                            textInputAction: TextInputAction.done,
                            onChanged: _controller.setShortAnswer,
                            onSubmitted: (_) => _submit(),
                          ),
                          const SizedBox(height: AppSpacing.smd),
                        ],
                        FilledButton(
                          onPressed: _submit,
                          child: Text(isLast ? 'Finish quiz' : 'Submit answer'),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          isMcq
                              ? 'Answers are checked at the end · keys A–D, Enter'
                              : 'Answers are checked at the end',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.textMuted,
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
    );
  }

  KeyEventResult _onKey(KeyEvent event, QuizQuestion question) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (question.type == QuizQuestionType.mcq) {
      const letters = [
        LogicalKeyboardKey.keyA,
        LogicalKeyboardKey.keyB,
        LogicalKeyboardKey.keyC,
        LogicalKeyboardKey.keyD,
        LogicalKeyboardKey.keyE,
        LogicalKeyboardKey.keyF,
      ];
      const digits = [
        LogicalKeyboardKey.digit1,
        LogicalKeyboardKey.digit2,
        LogicalKeyboardKey.digit3,
        LogicalKeyboardKey.digit4,
        LogicalKeyboardKey.digit5,
        LogicalKeyboardKey.digit6,
      ];
      var index = letters.indexOf(key);
      if (index < 0) {
        index = digits.indexOf(key);
      }
      if (index >= 0 && index < question.choices.length) {
        _controller.selectChoice(question.choices[index]);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.enter ||
          key == LogicalKeyboardKey.numpadEnter) {
        _submit();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  Future<void> _submit() async {
    try {
      await _controller.submitCurrent();
    } on AppException catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(failureFor(error).message)));
    }
  }

  Future<void> _confirmEnd() async {
    final remaining = state.questions.length - state.answers.length;
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'End this quiz?',
      message: remaining == 1
          ? 'The unanswered question will be marked blank.'
          : 'The $remaining unanswered questions will be marked blank.',
      confirmLabel: 'End quiz',
      cancelLabel: 'Keep going',
    );
    if (!confirmed) {
      return;
    }
    await _controller.finish();
  }
}

/// Segment per question: answered, current, upcoming. It records progress
/// only; correctness is never encoded here.
class _QuestionTrack extends StatelessWidget {
  const _QuestionTrack({
    required this.total,
    required this.answered,
    required this.current,
  });

  final int total;
  final int answered;
  final int current;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = FlashhhColors.of(context);
    if (total > 24) {
      return SmoothProgressBar(
        value: total == 0 ? 0 : answered / total,
        semanticsLabel: '$answered of $total answered',
      );
    }
    return Semantics(
      label: '$answered of $total answered',
      excludeSemantics: true,
      child: Row(
        children: [
          for (var i = 0; i < total; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              child: AnimatedContainer(
                duration: AppMotion.of(context, AppMotion.base),
                curve: AppMotion.easeOut,
                height: 6,
                decoration: BoxDecoration(
                  borderRadius: AppRadius.borderPill,
                  color: i < answered
                      ? scheme.primary
                      : i == current
                      ? scheme.primary.withValues(alpha: 0.38)
                      : colors.surfaceSunken,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Counts down with tabular figures. Shifts to amber in the last minute
/// and red in the last ten seconds. Screen readers hear minute steps and
/// the 30 and 10 second marks rather than a once-a-second stream.
class _TimerPill extends StatelessWidget {
  const _TimerPill({required this.seconds});

  final int seconds;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = FlashhhColors.of(context);
    final tone = seconds <= 10
        ? colors.again
        : seconds <= 60
        ? colors.hard
        : colors.textMuted;
    final minutes = seconds ~/ 60;
    final label =
        '${minutes.toString().padLeft(2, '0')}:'
        '${(seconds % 60).toString().padLeft(2, '0')}';
    final spoken = seconds > 60
        ? '${(seconds / 60).ceil()} minutes remaining'
        : seconds > 30
        ? 'About 1 minute remaining'
        : seconds > 10
        ? '30 seconds remaining'
        : '10 seconds remaining';
    return Semantics(
      liveRegion: true,
      label: spoken,
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: AppMotion.of(context, AppMotion.base),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: tone.withValues(alpha: 0.12),
          borderRadius: AppRadius.borderPill,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.timer_outlined, size: 16, color: tone),
            const SizedBox(width: 6),
            Text(
              label,
              style: theme.textTheme.titleSmall?.copyWith(
                color: seconds <= 60 ? tone : colors.textPrimary,
                fontFeatures: AppTypography.tabular,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuestionBody extends StatelessWidget {
  const _QuestionBody({
    required this.question,
    required this.selected,
    required this.onSelect,
    super.key,
  });

  final QuizQuestion question;
  final String? selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = FlashhhColors.of(context);
    final isMcq = question.type == QuizQuestionType.mcq;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isMcq ? 'Multiple choice' : 'Short answer',
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Semantics(
            header: true,
            child: Text(
              question.prompt,
              style: AppTypography.cardText(
                context,
                question.prompt.length,
                colors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (isMcq)
            for (var i = 0; i < question.choices.length; i++) ...[
              _ChoiceTile(
                letter: String.fromCharCode(65 + i),
                text: question.choices[i],
                selected: selected == question.choices[i],
                onPressed: () => onSelect(question.choices[i]),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
        ],
      ),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.letter,
    required this.text,
    required this.selected,
    required this.onPressed,
  });

  final String letter;
  final String text;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = FlashhhColors.of(context);
    final primary = theme.colorScheme.primary;
    final duration = AppMotion.of(context, AppMotion.micro);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      child: Pressable(
        onPressed: onPressed,
        semanticLabel: 'Option $letter: $text',
        selected: selected,
        excludeChildSemantics: true,
        pressedScale: 0.98,
        borderRadius: AppRadius.borderLg,
        child: AnimatedContainer(
          duration: duration,
          curve: AppMotion.easeOut,
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.smd,
            vertical: AppSpacing.smd,
          ),
          decoration: BoxDecoration(
            color: selected
                ? Color.alphaBlend(
                    primary.withValues(alpha: 0.08),
                    colors.surface,
                  )
                : colors.surface,
            borderRadius: AppRadius.borderLg,
            border: Border.all(
              color: selected ? primary : colors.hairline,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: duration,
                curve: AppMotion.easeOut,
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? primary : colors.surfaceSunken,
                  borderRadius: AppRadius.borderSm,
                ),
                child: Text(
                  letter,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: selected
                        ? theme.colorScheme.onPrimary
                        : colors.textMuted,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.smd),
              Expanded(
                child: Text(
                  text,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
              AnimatedScale(
                scale: selected ? 1 : 0.6,
                duration: duration,
                curve: AppMotion.easeOut,
                child: AnimatedOpacity(
                  opacity: selected ? 1 : 0,
                  duration: duration,
                  child: Icon(
                    Icons.check_circle_rounded,
                    color: primary,
                    size: 22,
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

class _QuizSummaryView extends StatelessWidget {
  const _QuizSummaryView({required this.state});

  final QuizSessionState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = FlashhhColors.of(context);
    final attempt = state.attempt;
    final total = attempt.questionCount;
    final correct = attempt.correctCount;
    final ratio = total == 0 ? 0.0 : correct / total;
    final blank = state.answers
        .where((a) => (a.givenAnswer ?? '').trim().isEmpty)
        .length;
    final completedAt = attempt.completedAt;
    final duration = completedAt?.difference(attempt.startedAt);
    final heading = total == 0
        ? 'Quiz ended'
        : ratio >= 0.9
        ? 'Excellent recall'
        : ratio >= 0.6
        ? 'Solid result'
        : 'Worth another pass';

    return Scaffold(
      appBar: AppBar(title: const Text('Quiz results')),
      body: ResponsiveContent(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.xl,
          ),
          children: [
            Center(
              child: ProgressRing(
                value: ratio,
                color: ratio >= 0.6 ? colors.good : colors.hard,
                size: 148,
                stroke: 12,
                animateFromZero: true,
                semanticsLabel: '$correct of $total correct',
                child: ExcludeSemantics(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedNumber(
                        value: (ratio * 100).round(),
                        suffix: '%',
                        animateFromZero: true,
                        style: theme.textTheme.displaySmall?.copyWith(
                          height: 1,
                        ),
                      ),
                      Text('score', style: theme.textTheme.labelSmall),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.mdl),
            Text(
              heading,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '$correct/$total correct',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                color: colors.textMuted,
                fontFeatures: AppTypography.tabular,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: _ResultMetric(
                    label: 'Correct',
                    value: '$correct',
                    color: colors.good,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _ResultMetric(
                    label: 'Missed',
                    value: '${total - correct - blank}',
                    color: colors.again,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _ResultMetric(
                    label: 'Blank',
                    value: '$blank',
                    color: colors.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              [
                attempt.timedSeconds == null
                    ? 'Untimed quiz'
                    : 'Timed quiz (${attempt.timedSeconds! ~/ 60} min)',
                if (duration != null) 'took ${_formatDuration(duration)}',
                'review schedule unchanged',
              ].join(' · '),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.xl),
            Text('Answers', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppSpacing.smd),
            for (var i = 0; i < state.answers.length; i++) ...[
              _AnswerReview(number: i + 1, answer: state.answers[i]),
              const SizedBox(height: AppSpacing.sm),
            ],
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              onPressed: () => context.go(AppRoutes.quiz),
              child: const Text('Back to quiz setup'),
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton(
              onPressed: () => context.go(AppRoutes.home),
              child: const Text('Home'),
            ),
          ],
        ),
      ),
    );
  }

  static String _formatDuration(Duration d) {
    if (d.inSeconds < 60) {
      return '${d.inSeconds}s';
    }
    if (d.inMinutes < 60) {
      final s = d.inSeconds % 60;
      return s == 0 ? '${d.inMinutes}m' : '${d.inMinutes}m ${s}s';
    }
    return '${d.inHours}h ${d.inMinutes % 60}m';
  }
}

class _ResultMetric extends StatelessWidget {
  const _ResultMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = FlashhhColors.of(context);
    return Semantics(
      label: '$label: $value',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.smd),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: AppRadius.borderLg,
          border: Border.all(color: colors.hairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontFeatures: AppTypography.tabular,
              ),
            ),
            Text(label, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _AnswerReview extends StatelessWidget {
  const _AnswerReview({required this.number, required this.answer});

  final int number;
  final QuizAnswer answer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = FlashhhColors.of(context);
    final tone = answer.isCorrect ? colors.good : colors.again;
    final given = (answer.givenAnswer ?? '').trim();
    return Semantics(
      container: true,
      label: answer.isCorrect ? 'Correct' : 'Incorrect',
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: AppRadius.borderLg,
          border: Border.all(color: colors.hairline),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: tone.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(
                answer.isCorrect ? Icons.check_rounded : Icons.close_rounded,
                size: 16,
                color: tone,
              ),
            ),
            const SizedBox(width: AppSpacing.smd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$number. ${answer.prompt}',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  if (answer.isCorrect)
                    Text(
                      'Your answer: ${given.isEmpty ? '—' : given}',
                      style: theme.textTheme.bodyMedium,
                    )
                  else ...[
                    Text(
                      'Yours: ${given.isEmpty ? '(blank)' : given}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        decoration: given.isEmpty
                            ? null
                            : TextDecoration.lineThrough,
                        decorationColor: colors.again,
                      ),
                    ),
                    Text(
                      'Correct: ${answer.correctAnswer}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
