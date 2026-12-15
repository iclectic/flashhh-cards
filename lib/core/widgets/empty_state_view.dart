import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import 'motion.dart';

/// Empty state: a small illustrated glyph (the icon set on a tilted card,
/// echoing the flashcard motif), one sentence of why, and one action.
class EmptyStateView extends StatelessWidget {
  const EmptyStateView({
    required this.title,
    required this.message,
    required this.icon,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String title;
  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasAction = actionLabel != null && onAction != null;
    return Semantics(
      container: true,
      label: '$title. $message',
      child: Entrance(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                StateGlyph(icon: icon, color: theme.colorScheme.primary),
                const SizedBox(height: AppSpacing.mdl),
                Text(
                  title,
                  style: theme.textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  message,
                  style: theme.textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                if (hasAction) ...[
                  const SizedBox(height: AppSpacing.lg),
                  FilledButton(onPressed: onAction, child: Text(actionLabel!)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Icon on two tilted cards. Shared by empty and error states.
class StateGlyph extends StatelessWidget {
  const StateGlyph({required this.icon, required this.color, super.key});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = FlashhhColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ExcludeSemantics(
      child: SizedBox(
        width: 84,
        height: 84,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Transform.rotate(
              angle: -0.18,
              child: Container(
                width: 56,
                height: 68,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: dark ? 0.14 : 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            Transform.rotate(
              angle: 0.08,
              child: Container(
                width: 56,
                height: 68,
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: color.withValues(alpha: 0.45)),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
