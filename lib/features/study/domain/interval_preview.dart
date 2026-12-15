import '../../flashcards/domain/flashcard.dart';
import 'sm2_scheduler.dart';
import 'study_models.dart';

/// What each grade would schedule for [card], computed by the same
/// [Sm2Scheduler] the repository uses. Read-only: it never writes, so the
/// presentation can show real intervals without owning any scheduling.
abstract final class IntervalPreview {
  static Map<RecallGrade, int> forCard(Flashcard card, DateTime now) {
    final snapshot = SchedulingSnapshot(
      easeFactor: card.easeFactor,
      intervalDays: card.intervalDays,
      repetitions: card.repetitions,
      lapses: card.lapses,
    );
    return {
      for (final grade in RecallGrade.values)
        grade: Sm2Scheduler.schedule(
          current: snapshot,
          grade: grade,
          now: now,
        ).intervalDays,
    };
  }

  /// Compact label: 1d, 6d, 3w, 4mo, 1.5y.
  static String shortLabel(int days) {
    if (days < 14) {
      return '${days}d';
    }
    if (days < 60) {
      return '${(days / 7).round()}w';
    }
    if (days < 365) {
      return '${(days / 30).round()}mo';
    }
    final years = days / 365;
    return years >= 10 || years == years.roundToDouble()
        ? '${years.round()}y'
        : '${years.toStringAsFixed(1)}y';
  }

  /// Spoken label for screen readers.
  static String spokenLabel(int days) =>
      days == 1 ? 'in 1 day' : 'in $days days';
}
