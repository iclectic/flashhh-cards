import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_motion.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../domain/insight_models.dart';

/// Daily recall accuracy as thin bars on one 0–100% axis.
///
/// It plots only the data there is: a day with no graded answers gets a
/// small baseline marker, never a 0% bar. Bars are tappable (and hover
/// on pointer devices) to read the exact "4 of 5", each bar carries its own
/// semantics label, and a list view gives the same numbers as text.
class RetentionChart extends StatefulWidget {
  const RetentionChart({required this.points, this.window = 14, super.key});

  final List<RetentionPoint> points;

  /// How many most-recent days to show.
  final int window;

  @override
  State<RetentionChart> createState() => _RetentionChartState();
}

class _RetentionChartState extends State<RetentionChart> {
  int? _selected;
  var _asList = false;

  static const _plotHeight = 132.0;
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

  List<RetentionPoint> get _recent => widget.points.length <= widget.window
      ? widget.points
      : widget.points.sublist(widget.points.length - widget.window);

  static String _date(DateTime day) => '${day.day} ${_months[day.month - 1]}';

  static String _detail(RetentionPoint point) => point.attempts == 0
      ? '${_date(point.day)} · no graded answers'
      : '${_date(point.day)} · ${(point.accuracy * 100).round()}% · '
            '${point.successes} of ${point.attempts}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = FlashhhColors.of(context);
    final recent = _recent;
    final attempts = recent.fold<int>(0, (sum, p) => sum + p.attempts);
    final successes = recent.fold<int>(0, (sum, p) => sum + p.successes);
    if (attempts == 0) {
      return Text(
        'No graded activity in the last ${recent.length} days yet.',
        style: theme.textTheme.bodyMedium,
      );
    }
    final overall = (successes / attempts * 100).round();
    final selected = _selected == null || _selected! >= recent.length
        ? null
        : recent[_selected!];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label:
              '$overall percent recalled over ${recent.length} days, '
              '$successes of $attempts graded answers',
          excludeSemantics: true,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '$overall%',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontFeatures: AppTypography.tabular,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Text(
                  'recalled · $successes of $attempts graded',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.smd),
        AnimatedSwitcher(
          duration: AppMotion.of(context, AppMotion.fast),
          child: _asList
              ? _ListView(key: const ValueKey('list'), points: recent)
              : _plot(context, colors, recent),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            Expanded(
              child: _asList
                  ? const SizedBox.shrink()
                  : AnimatedSwitcher(
                      duration: AppMotion.of(context, AppMotion.micro),
                      child: Text(
                        selected == null
                            ? 'Tap a bar for the exact count'
                            : _detail(selected),
                        key: ValueKey(_selected),
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
            ),
            TextButton(
              onPressed: () => setState(() => _asList = !_asList),
              child: Text(_asList ? 'Show chart' : 'Show as list'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _plot(
    BuildContext context,
    FlashhhColors colors,
    List<RetentionPoint> recent,
  ) {
    final theme = Theme.of(context);
    final axisStyle = theme.textTheme.labelSmall?.copyWith(
      color: colors.textMuted,
      fontFeatures: AppTypography.tabular,
    );
    final bar = theme.colorScheme.primary;
    return Column(
      key: const ValueKey('plot'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: _plotHeight,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Y axis: three labels only.
              ExcludeSemantics(
                child: SizedBox(
                  width: 34,
                  child: Stack(
                    children: [
                      for (final (fraction, label) in [
                        (1.0, '100%'),
                        (0.5, '50%'),
                        (0.0, '0%'),
                      ])
                        Positioned(
                          right: 6,
                          top: (1 - fraction) * (_plotHeight - 14),
                          child: Text(label, style: axisStyle),
                        ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: CustomPaint(
                  painter: _GridPainter(line: colors.hairline),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < recent.length; i++)
                        Expanded(
                          child: _Bar(
                            point: recent[i],
                            color: bar,
                            empty: colors.textMuted.withValues(alpha: 0.35),
                            selected: _selected == i,
                            dimmed: _selected != null && _selected != i,
                            label: _detail(recent[i]),
                            onSelect: () => setState(
                              () => _selected = _selected == i ? null : i,
                            ),
                            onHover: (inside) {
                              if (inside) {
                                setState(() => _selected = i);
                              }
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        // X axis: first, middle and last day.
        ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.only(left: 34),
            child: Row(
              children: [
                Text(_date(recent.first.day), style: axisStyle),
                const Spacer(),
                if (recent.length > 4)
                  Text(_date(recent[recent.length ~/ 2].day), style: axisStyle),
                const Spacer(),
                Text(_date(recent.last.day), style: axisStyle),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.point,
    required this.color,
    required this.empty,
    required this.selected,
    required this.dimmed,
    required this.label,
    required this.onSelect,
    required this.onHover,
  });

  final RetentionPoint point;
  final Color color;
  final Color empty;
  final bool selected;
  final bool dimmed;
  final String label;
  final VoidCallback onSelect;
  final ValueChanged<bool> onHover;

  @override
  Widget build(BuildContext context) {
    final hasData = point.attempts > 0;
    final reduced = AppMotion.reduced(context);
    return Semantics(
      label: label,
      button: true,
      selected: selected,
      excludeSemantics: true,
      child: MouseRegion(
        onEnter: (_) => onHover(true),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onSelect,
          child: Padding(
            // The 4px gap between bars comes from the surface, not a border.
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: hasData
                  ? TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: point.accuracy),
                      duration: reduced ? Duration.zero : AppMotion.chart,
                      curve: AppMotion.easeOut,
                      builder: (context, value, _) => AnimatedOpacity(
                        opacity: dimmed ? 0.45 : 1,
                        duration: AppMotion.micro,
                        child: FractionallySizedBox(
                          heightFactor: value.clamp(0.02, 1),
                          child: Container(
                            constraints: const BoxConstraints(maxWidth: 14),
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(4),
                              ),
                            ),
                          ),
                        ),
                      ),
                    )
                  : Container(
                      width: 6,
                      height: 2,
                      margin: const EdgeInsets.only(bottom: 1),
                      decoration: BoxDecoration(
                        color: empty,
                        borderRadius: AppRadius.borderPill,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  const _GridPainter({required this.line});

  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = line
      ..strokeWidth = 1;
    for (final fraction in [0.0, 0.5, 1.0]) {
      final y = (size.height - 0.5) * (1 - fraction) + 0.5;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter oldDelegate) => oldDelegate.line != line;
}

class _ListView extends StatelessWidget {
  const _ListView({required this.points, super.key});

  final List<RetentionPoint> points;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rows = points.where((p) => p.attempts > 0).toList().reversed;
    return Column(
      children: [
        for (final point in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _RetentionChartState._date(point.day),
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                Text(
                  '${point.successes} of ${point.attempts}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontFeatures: AppTypography.tabular,
                  ),
                ),
                SizedBox(
                  width: 56,
                  child: Text(
                    '${(point.accuracy * 100).round()}%',
                    textAlign: TextAlign.end,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontFeatures: AppTypography.tabular,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
