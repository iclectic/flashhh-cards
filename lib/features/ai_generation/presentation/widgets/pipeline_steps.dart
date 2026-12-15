import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_motion.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../domain/generation_pipeline.dart';

enum StepState { pending, active, done }

/// What the pipeline has observably done, as four steps. Only stages the
/// pipeline actually reported are marked; there are no percentages and no
/// invented activity. "Review and approve" is the person's step: nothing
/// is saved until they approve.
class PipelineSteps extends StatelessWidget {
  const PipelineSteps({
    required this.stages,
    required this.isPdf,
    required this.onDeviceOnly,
    this.kept,
    this.rejected,
    super.key,
  });

  /// Stages reported so far.
  final List<GenerationStage> stages;
  final bool isPdf;
  final bool onDeviceOnly;

  /// Set once the generator has returned validated drafts.
  final int? kept;
  final int? rejected;

  bool get _finished => kept != null;

  @override
  Widget build(BuildContext context) {
    final extracting =
        stages.contains(GenerationStage.readingNotes) ||
        stages.contains(GenerationStage.extractingPdf);
    final generating = stages.contains(GenerationStage.generating);
    final fellBack = stages.contains(GenerationStage.fallingBackOnDevice);
    final onDevice = onDeviceOnly || fellBack;
    final written = (kept ?? 0) + (rejected ?? 0);

    final steps = <(String, String, StepState)>[
      (
        'Extract content',
        isPdf
            ? (generating || _finished
                  ? 'Text extracted from the PDF'
                  : 'Sending the PDF for text extraction')
            : 'Reading your notes',
        generating || _finished
            ? StepState.done
            : extracting
            ? StepState.active
            : StepState.pending,
      ),
      (
        'Generate drafts',
        _finished
            ? '$written ${written == 1 ? 'draft' : 'drafts'} written '
                  '${onDevice ? 'on this device' : 'by the Flashhh API'}'
            : fellBack
            ? 'The Flashhh API was unavailable, so drafting on this device'
            : onDeviceOnly
            ? 'Drafting on this device'
            : 'Waiting for the Flashhh API',
        _finished
            ? StepState.done
            : generating
            ? StepState.active
            : StepState.pending,
      ),
      (
        'Validate',
        _finished
            ? '${kept!} kept'
                  '${rejected! > 0 ? ', ${rejected!} dropped by quality checks' : ''}'
            : 'Every draft is checked before you see it',
        _finished ? StepState.done : StepState.pending,
      ),
      (
        'Review and approve',
        'Nothing is saved until you approve',
        _finished ? StepState.active : StepState.pending,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < steps.length; i++)
          _StepRow(
            number: i + 1,
            total: steps.length,
            title: steps[i].$1,
            detail: steps[i].$2,
            state: steps[i].$3,
            last: i == steps.length - 1,
            // The person's step is waiting on them, not working.
            waitingOnPerson: i == steps.length - 1,
          ),
      ],
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.number,
    required this.total,
    required this.title,
    required this.detail,
    required this.state,
    required this.last,
    required this.waitingOnPerson,
  });

  final int number;
  final int total;
  final String title;
  final String detail;
  final StepState state;
  final bool last;
  final bool waitingOnPerson;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = FlashhhColors.of(context);
    final primary = theme.colorScheme.primary;
    final status = switch (state) {
      StepState.done => 'done',
      StepState.active => waitingOnPerson ? 'waiting for you' : 'in progress',
      StepState.pending => 'not started',
    };
    final indicator = switch (state) {
      StepState.done => Icon(
        Icons.check_circle_rounded,
        key: const ValueKey('done'),
        color: primary,
        size: 24,
      ),
      StepState.active when waitingOnPerson => Icon(
        Icons.radio_button_checked_rounded,
        key: const ValueKey('you'),
        color: primary,
        size: 24,
      ),
      StepState.active => SizedBox.square(
        key: const ValueKey('active'),
        dimension: 24,
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: CircularProgressIndicator(strokeWidth: 2.5, color: primary),
        ),
      ),
      StepState.pending => Icon(
        Icons.radio_button_unchecked_rounded,
        key: const ValueKey('pending'),
        color: colors.hairline,
        size: 24,
      ),
    };
    return Semantics(
      label: 'Step $number of $total, $title, $status. $detail',
      excludeSemantics: true,
      liveRegion: state == StepState.active,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Column(
              children: [
                AnimatedSwitcher(
                  duration: AppMotion.of(context, AppMotion.fast),
                  switchInCurve: AppMotion.easeOut,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: ScaleTransition(
                      scale: Tween(begin: 0.7, end: 1.0).animate(animation),
                      child: child,
                    ),
                  ),
                  child: indicator,
                ),
                if (!last)
                  Expanded(
                    child: AnimatedContainer(
                      duration: AppMotion.of(context, AppMotion.base),
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: state == StepState.done
                          ? primary.withValues(alpha: 0.5)
                          : colors.hairline,
                    ),
                  ),
              ],
            ),
            const SizedBox(width: AppSpacing.smd),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: last ? 0 : AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: state == StepState.pending
                            ? colors.textMuted
                            : colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(detail, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
