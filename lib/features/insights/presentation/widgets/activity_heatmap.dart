import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_motion.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../domain/insight_models.dart';

/// Activity heatmap: weeks as columns, weekdays as rows, like a calendar
/// page. Intensity is relative to the busiest day in the window and the
/// legend says so; cells are tappable (and focusable) to read the exact
/// counts, so colour is never the only carrier of information.
class ActivityHeatmap extends StatefulWidget {
  const ActivityHeatmap({required this.days, this.compact = false, super.key});

  /// Days in ascending order, as produced by the insights reader.
  final List<StudyDayActivity> days;

  /// Compact mode drops the weekday labels and the detail line.
  final bool compact;

  @override
  State<ActivityHeatmap> createState() => _ActivityHeatmapState();
}

class _ActivityHeatmapState extends State<ActivityHeatmap> {
  int? _selected;

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  int _total(StudyDayActivity day) => day.reviewCount + day.quizAnswerCount;

  String _dateLabel(DateTime day) =>
      '${_weekdays[day.weekday - 1]} ${day.day} ${_months[day.month - 1]}';

  String _countLabel(StudyDayActivity day) {
    final reviews = day.reviewCount;
    final quiz = day.quizAnswerCount;
    if (reviews == 0 && quiz == 0) {
      return 'No study';
    }
    final parts = [
      if (reviews > 0) '$reviews ${reviews == 1 ? 'review' : 'reviews'}',
      if (quiz > 0) '$quiz quiz ${quiz == 1 ? 'answer' : 'answers'}',
    ];
    return parts.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final days = widget.days;
    if (days.isEmpty) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final colors = FlashhhColors.of(context);
    final peak = days.fold<int>(
      0,
      (max, d) => _total(d) > max ? _total(d) : max,
    );

    int level(StudyDayActivity day) {
      final total = _total(day);
      if (total <= 0 || peak <= 0) {
        return 0;
      }
      final ratio = total / peak;
      return ratio > 0.75
          ? 4
          : ratio > 0.5
          ? 3
          : ratio > 0.25
          ? 2
          : 1;
    }

    // Grid: column per week, starting on the Monday of the first day.
    final first = days.first.day;
    final lead = first.weekday - 1;
    final slots = lead + days.length;
    final weeks = (slots / 7).ceil();
    final selected = _selected == null ? null : days[_selected!];

    return LayoutBuilder(
      builder: (context, constraints) {
        final labelWidth = widget.compact ? 0.0 : 34.0;
        const gap = 4.0;
        final available = constraints.maxWidth - labelWidth;
        final cell = ((available - gap * (weeks - 1)) / weeks).clamp(
          10.0,
          widget.compact ? 30.0 : 40.0,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: widget.compact
                  ? MainAxisAlignment.start
                  : MainAxisAlignment.center,
              children: [
                if (!widget.compact)
                  SizedBox(
                    width: labelWidth,
                    child: Column(
                      children: [
                        for (var r = 0; r < 7; r++)
                          SizedBox(
                            height: cell + (r == 6 ? 0 : gap),
                            child: Align(
                              alignment: Alignment.topLeft,
                              child: r.isEven
                                  ? Text(
                                      _weekdays[r],
                                      style: theme.textTheme.labelSmall,
                                    )
                                  : null,
                            ),
                          ),
                      ],
                    ),
                  ),
                for (var w = 0; w < weeks; w++) ...[
                  Column(
                    children: [
                      for (var r = 0; r < 7; r++) ...[
                        _cellFor(
                          context,
                          index: w * 7 + r - lead,
                          size: cell,
                          level: level,
                          colors: colors,
                        ),
                        if (r < 6) const SizedBox(height: gap),
                      ],
                    ],
                  ),
                  if (w < weeks - 1) const SizedBox(width: gap),
                ],
              ],
            ),
            if (!widget.compact) ...[
              const SizedBox(height: AppSpacing.smd),
              Row(
                children: [
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: AppMotion.micro,
                      child: Text(
                        selected == null
                            ? 'Tap a day for details'
                            : '${_dateLabel(selected.day)} · ${_countLabel(selected)}',
                        key: ValueKey(_selected),
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ),
                  ExcludeSemantics(
                    child: Row(
                      children: [
                        Text('Less', style: theme.textTheme.labelSmall),
                        const SizedBox(width: 4),
                        for (final c in colors.heatmap) ...[
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: c,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          const SizedBox(width: 3),
                        ],
                        const SizedBox(width: 1),
                        Text('More', style: theme.textTheme.labelSmall),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _cellFor(
    BuildContext context, {
    required int index,
    required double size,
    required int Function(StudyDayActivity) level,
    required FlashhhColors colors,
  }) {
    if (index < 0 || index >= widget.days.length) {
      return SizedBox.square(dimension: size);
    }
    final day = widget.days[index];
    final isSelected = _selected == index;
    final fill = colors.heatmap[level(day)];
    final label = '${_dateLabel(day.day)}: ${_countLabel(day)}';
    final box = AnimatedContainer(
      duration: AppMotion.micro,
      curve: AppMotion.easeOut,
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(size * 0.24),
        border: isSelected
            ? Border.all(
                color: Theme.of(context).colorScheme.onSurface,
                width: 1.5,
              )
            : null,
      ),
    );
    if (widget.compact) {
      return Semantics(label: label, child: box);
    }
    return Semantics(
      label: label,
      selected: isSelected,
      button: true,
      child: InkWell(
        borderRadius: AppRadius.borderXs,
        onTap: () => setState(() => _selected = isSelected ? null : index),
        child: box,
      ),
    );
  }
}
