# The study engine

This document explains how Flashhh decides what you study and when you see it again. All of it lives in `lib/features/study/`, and the scheduling itself is one file: [`sm2_scheduler.dart`](../lib/features/study/domain/sm2_scheduler.dart).

## The idea in one paragraph

You remember something better if you have to retrieve it, and retrieval works best just before you would have forgotten. So Flashhh shows you a question, asks you to recall the answer before revealing it, and then asks how it went. Your answer to that last question decides how long the card waits before it comes back. Cards you know well drift apart, to weeks and then months. Cards you miss return the next day.

## What a card remembers

Each card carries five scheduling fields in the `flashcards` table:

| Field | Meaning | Starts at |
| :-- | :-- | :-- |
| `easeFactorMillis` | How quickly intervals grow, stored as thousandths (2500 is 2.5) | 2500 |
| `intervalDays` | Days between the last review and the next | 0 |
| `repetitions` | Successful reviews in a row | 0 |
| `lapses` | Times the card has been forgotten | 0 |
| `nextReviewAt` | When the card is next due (UTC) | empty |

A card with an empty `nextReviewAt` is new and therefore due straight away (`DuePolicy.isDue`).

## Building a session

A review session loads up to 50 living cards, from one deck or from all of them. New cards come first, then the cards that have been due longest. Cards in deleted decks are skipped. A cram session loads living cards whether or not they are due.

Each card is then shown according to its type:

- **Basic** cards show the question, then the answer.
- **Reverse** cards show the answer first and ask for the question.
- **Cloze** cards replace every `{{cN::text}}` deletion with a blank, then reveal the full sentence. In typed-answer mode the expected answer is the hidden text, with multiple deletions joined by "; ".

In typed-answer mode you write your answer before revealing. The app compares it with the expected answer after normalising case, spacing and punctuation, and shows whether it matched. You still choose the grade yourself, because you know better than a string comparison whether you really knew it.

## The four grades

The scheduler is a four-button adaptation of SM-2, close to the version Anki popularised. Ease never falls below 1.3, and no interval is shorter than one day.

| Grade | Ease | Interval | Repetitions | Lapses |
| :-- | :-- | :-- | :-- | :-- |
| **Again** | minus 0.20 | 1 day | reset to 0 | plus 1 |
| **Hard** | minus 0.15 | 1 day if the card is new, otherwise the previous interval × 1.2 | plus 1 | unchanged |
| **Good** | unchanged | 1 day, then 6 days, then the previous interval × ease | plus 1 | unchanged |
| **Easy** | plus 0.15 (applied first) | 4 days, then 8 days, then the previous interval × ease × 1.3 | plus 1 | unchanged |

Intervals are rounded to the nearest whole day. The next review is set to **midnight UTC today plus the interval**, so a card always becomes due at the start of a day rather than at the minute you happened to grade it.

### Worked examples

Starting from a new card with ease 2.5:

| Step | Grade | Ease after | Interval | Repetitions |
| :-- | :-- | :-- | :-- | :-- |
| 1 | Good | 2.50 | 1 day | 1 |
| 2 | Good | 2.50 | 6 days | 2 |
| 3 | Good | 2.50 | 15 days (6 × 2.5) | 3 |
| 4 | Good | 2.50 | 38 days (15 × 2.5, rounded) | 4 |
| 5 | Again | 2.30 | 1 day | 0, with 1 lapse |
| 6 | Good | 2.30 | 1 day | 1 |
| 7 | Good | 2.30 | 6 days | 2 |
| 8 | Good | 2.30 | 14 days (6 × 2.3, rounded) | 3 |

A card you find easy from the start:

| Step | Grade | Ease after | Interval |
| :-- | :-- | :-- | :-- |
| 1 | Easy | 2.65 | 4 days |
| 2 | Easy | 2.80 | 8 days (6 × 1.3, rounded) |
| 3 | Easy | 2.95 | 31 days (8 × 2.95 × 1.3, rounded) |

The lapse in step 5 is the important part. Forgetting resets the run of repetitions and lowers ease permanently, so a card that has tripped you up once climbs more slowly afterwards.

## How the interface stays honest

The grade buttons show the interval each grade would produce. That label comes from `IntervalPreview.forCard`, which calls `Sm2Scheduler.schedule` four times without writing anything. It is the same function the repository uses when you actually grade, so the preview can't drift from the real outcome.

## Saving a grade

`DriftStudyRepository.gradeCard` first asks the scheduler for the card's new fields (in a review session; cram skips this). It then makes three writes inside one database transaction:

1. updates the card's scheduling fields;
2. inserts a `review_results` row with the grade, the previous and new interval and how long the card was on screen;
3. updates the session's review and grade counts.

If any write fails, none of them is kept. In the interface, `StudySessionController` ignores a new grade while one is still being saved, so a double tap, a swipe and a button press arriving together produce exactly one review. `test/widget/interaction_quality_test.dart` covers both the double tap and two overlapping calls.

## Cram mode

Cram is for the night before an exam, when you want to see everything regardless of schedule. Cram sessions are stored with `mode = cram`. Their reviews are recorded, so they count towards your activity and insights, but the card's ease, interval, repetitions, lapses and due date are left exactly as they were. This is covered by `test/unit/cram_mode_test.dart`.

## Streaks

A day counts towards your streak when at least one review falls on it, in your device's local calendar. The streak is the run of consecutive counted days ending today, or yesterday if you have not studied yet today.

## What the engine deliberately does not do

- **Quizzes never reschedule cards.** See [the README](../README.md#why-quizzes-dont-affect-scheduling) for why.
- **There is no learning-step queue within a day.** A card graded Again comes back tomorrow, not in ten minutes.
- **There is no FSRS.** The schema stores everything SM-2 needs. Moving to FSRS later would mean a migration and a deliberate decision, not a cosmetic change.

## Tests

- `test/unit/sm2_scheduler_test.dart` covers each grade, the easy bonus and the ease floor.
- `test/unit/study_policy_test.dart` covers due rules and streaks.
- `test/unit/interaction_domain_test.dart` covers interval previews and cloze segments.
- `test/unit/study_repository_test.dart` and `test/unit/cram_mode_test.dart` cover persistence for both modes.
