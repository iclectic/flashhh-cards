import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/pressable.dart';
import '../../domain/interval_preview.dart';
import '../../domain/study_models.dart';

/// Again / Hard / Good / Easy. Each grade has its own hue and glyph so the
/// choice reads without relying on colour alone, and shows the next review
/// interval the real scheduler would set. In cram mode the schedule is not
/// touched, so no interval is shown.
///
/// Grading happens tens of times a session: press feedback is instant and
/// small, and nothing waits on an animation.
class GradeBar extends StatelessWidget {
  const GradeBar({
    required this.onGrade,
    this.intervals,
    this.showShortcuts = false,
    super.key,
  });

  final ValueChanged<RecallGrade> onGrade;

  /// Days until next review per grade; null in cram mode.
  final Map<RecallGrade, int>? intervals;
  final bool showShortcuts;

  static const labels = {
    RecallGrade.again: 'Again',
    RecallGrade.hard: 'Hard',
    RecallGrade.good: 'Good',
    RecallGrade.easy: 'Easy',
  };

  static const _icons = {
    RecallGrade.again: Icons.replay_rounded,
    RecallGrade.hard: Icons.trending_flat_rounded,
    RecallGrade.good: Icons.check_rounded,
    RecallGrade.easy: Icons.bolt_rounded,
  };

  @override
  Widget build(BuildContext context) {
    Widget button(RecallGrade grade) => _GradeButton(
      grade: grade,
      label: labels[grade]!,
      icon: _icons[grade]!,
      interval: intervals?[grade],
      shortcut: showShortcuts ? '${grade.index + 1}' : null,
      onPressed: () => onGrade(grade),
    );

    Widget row(List<RecallGrade> grades) => Row(
      children: [
        for (var i = 0; i < grades.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.sm),
          Expanded(child: button(grades[i])),
        ],
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        // Four across until large text would crowd the labels; then a 2x2
        // grid in the same left-to-right order (Again, Hard / Good, Easy).
        final scale = MediaQuery.textScalerOf(context).scale(1);
        final perButton = (constraints.maxWidth - AppSpacing.sm * 3) / 4;
        if (perButton >= 76 * scale) {
          return row(RecallGrade.values);
        }
        return Column(
          children: [
            row(const [RecallGrade.again, RecallGrade.hard]),
            const SizedBox(height: AppSpacing.sm),
            row(const [RecallGrade.good, RecallGrade.easy]),
          ],
        );
      },
    );
  }
}

class _GradeButton extends StatelessWidget {
  const _GradeButton({
    required this.grade,
    required this.label,
    required this.icon,
    required this.interval,
    required this.shortcut,
    required this.onPressed,
  });

  final RecallGrade grade;
  final String label;
  final IconData icon;
  final int? interval;
  final String? shortcut;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = FlashhhColors.of(context);
    final dark = theme.brightness == Brightness.dark;
    final hue = colors.grade(grade);
    final fill = Color.alphaBlend(
      hue.withValues(alpha: dark ? 0.16 : 0.10),
      colors.surface,
    );
    final spoken = interval == null
        ? label
        : '$label, next review ${IntervalPreview.spokenLabel(interval!)}';
    const radius = BorderRadius.all(Radius.circular(16));
    return Pressable(
      onPressed: onPressed,
      semanticLabel: spoken,
      excludeChildSemantics: true,
      pressedScale: 0.95,
      borderRadius: radius,
      focusColor: hue,
      child: Container(
        constraints: const BoxConstraints(minHeight: 68),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.smd),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: radius,
          border: Border.all(color: hue.withValues(alpha: dark ? 0.45 : 0.35)),
        ),
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 16, color: hue),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (interval != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      IntervalPreview.shortLabel(interval!),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: hue,
                        fontFeatures: AppTypography.tabular,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (shortcut != null)
              Positioned(
                top: 0,
                right: 8,
                child: Text(
                  shortcut!,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.textMuted.withValues(alpha: 0.7),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
