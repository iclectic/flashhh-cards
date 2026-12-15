import 'package:flashhh_cards/app/theme/app_colors.dart';
import 'package:flashhh_cards/features/flashcards/domain/flashcard.dart';
import 'package:flashhh_cards/features/study/domain/cloze_parser.dart';
import 'package:flashhh_cards/features/study/domain/interval_preview.dart';
import 'package:flashhh_cards/features/study/domain/sm2_scheduler.dart';
import 'package:flashhh_cards/features/study/domain/study_models.dart';
import 'package:flutter_test/flutter_test.dart';

Flashcard _card({
  double ease = 2.5,
  int interval = 0,
  int repetitions = 0,
  int lapses = 0,
}) {
  final at = DateTime.utc(2026, 6, 1);
  return Flashcard(
    id: 'c1',
    deckId: 'd1',
    question: 'Q',
    answer: 'A',
    createdAt: at,
    updatedAt: at,
    source: FlashcardSource.manual,
    easeFactor: ease,
    intervalDays: interval,
    repetitions: repetitions,
    lapses: lapses,
  );
}

void main() {
  group('IntervalPreview', () {
    final now = DateTime.utc(2026, 6, 15, 12);

    for (final (name, card) in [
      ('a new card', _card()),
      ('a young card', _card(interval: 1, repetitions: 1)),
      ('a mature card', _card(ease: 2.2, interval: 24, repetitions: 5)),
      (
        'a lapsed card',
        _card(ease: 1.4, interval: 3, repetitions: 1, lapses: 4),
      ),
    ]) {
      test('matches the scheduler exactly for $name', () {
        final preview = IntervalPreview.forCard(card, now);
        for (final grade in RecallGrade.values) {
          final scheduled = Sm2Scheduler.schedule(
            current: SchedulingSnapshot(
              easeFactor: card.easeFactor,
              intervalDays: card.intervalDays,
              repetitions: card.repetitions,
              lapses: card.lapses,
            ),
            grade: grade,
            now: now,
          );
          expect(preview[grade], scheduled.intervalDays, reason: '$grade');
        }
      });
    }

    test('does not change the card it previews', () {
      final card = _card(ease: 2.2, interval: 24, repetitions: 5);
      final before = card.toJson();
      IntervalPreview.forCard(card, now);
      expect(card.toJson(), before);
    });

    test('labels intervals compactly and speaks them in full', () {
      expect(IntervalPreview.shortLabel(1), '1d');
      expect(IntervalPreview.shortLabel(13), '13d');
      expect(IntervalPreview.shortLabel(21), '3w');
      expect(IntervalPreview.shortLabel(120), '4mo');
      expect(IntervalPreview.shortLabel(365), '1y');
      expect(IntervalPreview.shortLabel(548), '1.5y');
      expect(IntervalPreview.spokenLabel(1), 'in 1 day');
      expect(IntervalPreview.spokenLabel(6), 'in 6 days');
    });
  });

  group('DeckHue', () {
    test('is stable for an id across runs and releases', () {
      expect(DeckHue.forId('deck-42').name, DeckHue.forId('deck-42').name);
      // Pinned values: changing the hash would recolour every user's decks.
      expect(DeckHue.forId('a').name, 'sky');
      expect(DeckHue.forId('deck-1').name, 'amber');
      expect(DeckHue.forId('b2c3').name, 'coral');
    });

    test('spreads ids across the palette', () {
      final used = {
        for (var i = 0; i < 200; i++) DeckHue.forId('deck-$i').name,
      };
      expect(used.length, greaterThanOrEqualTo(6));
    });
  });

  group('ClozeParser.segments', () {
    test('reassembles to the revealed text and marks deletions', () {
      const question = 'The {{c1::mitochondria}} is the {{c2::powerhouse}}.';
      final segments = ClozeParser.segments(question);
      expect(
        segments.map((segment) => segment.text).join(),
        ClozeParser.revealed(question),
      );
      expect(segments.where((s) => s.isDeletion).map((s) => s.text).toList(), [
        'mitochondria',
        'powerhouse',
      ]);
    });

    test('returns one plain segment for text without markup', () {
      final segments = ClozeParser.segments('Plain prompt');
      expect(segments, hasLength(1));
      expect(segments.single.isDeletion, isFalse);
    });
  });
}
