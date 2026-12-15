# Flashhh product roadmap

Flashhh is a local-first study engine, not a chat wrapper. A chatbot can quiz you once. Flashhh keeps the whole loop: capture material, turn it into cards you trust, schedule review, test yourself under exam conditions and see what stuck.

This document holds the product thinking. For how the code is built, see [architecture.md](architecture.md). For what has already shipped, see the [changelog](../CHANGELOG.md).

## North star

> Give Flashhh what you need to learn. It helps you understand it, remember it and prove that you know it, offline and on your terms.

### How Flashhh differs from a general AI chat

| A general AI chat | Flashhh |
| :-- | :-- |
| Questions and answers vanish into a thread | Persistent decks, tags and history |
| No spaced repetition | SM-2 scheduling, with real intervals shown before you grade |
| Results aren't kept | Sessions and quiz results stored on your device |
| You prompt again every time | One import gives editable cards you review for years |
| The model holds the knowledge | You hold the knowledge; the model only drafts |

## Who it is for

1. **Exam candidates.** Lecture PDFs, past papers and dense notes become cards, timed quizzes and a clear view of weak topics.
2. **Interview candidates.** Concepts, trade-offs and definitions, practised as factual and conceptual cards and mock quizzes.
3. **Course and certification learners.** Chapter decks, topic tags and progress per deck.
4. **Lifelong learners.** A short PDF or a page of notes, reviewed for a few minutes on the commute, offline.

## Experience principles

- **One primary action per screen.** Home means "study what is due", a deck means "manage these cards", import means "review these drafts".
- **Never pretend a feature works.** A thin feature that works end to end beats a broad one that doesn't.
- **Offline is the default.** Only PDF extraction, server-side drafting and sync need a network.
- **AI drafts, people approve.** Generated cards are never saved automatically.
- **Privacy by design.** No PDF bytes kept after the job, no provider keys in the app, no study content in analytics.
- **Truthful numbers.** Every statistic comes from real history. No invented percentages or decorative progress.
- **Accessible and quick.** Large touch targets, labelled progress, layouts that survive 200% text, and no stutter on large decks.

## Where things stand

| Area | Status |
| :-- | :-- |
| Decks, cards, tags, search, duplication | Shipped |
| Basic, reverse and cloze cards | Shipped |
| SM-2 study, cram and typed answers | Shipped |
| PDF and notes import, drafting and human review | Shipped (PDF needs the API) |
| Quizzes with timer and history | Shipped |
| Insights and next actions | Shipped |
| Redesign: design system, motion, accessibility hardening | Shipped |
| Email linking, Google and Apple sign-in | Device-local only; Google and Apple need configuration |
| Sync | Push only, manual, in-memory server store |
| Store release | Not yet |

The [README](../README.md#implementation-status) has the detailed status table.

## What comes next

Roughly in priority order:

1. **Trustworthy sync.** A durable server store, real authentication with server-verified tokens, automatic background sync, and calling `pull` so changes reach other devices.
2. **A safe public API.** Authentication, rate limits and cost caps on the extraction and generation routes, and recording generations in `generation_usage_records`.
3. **Store readiness.** Real device screenshots, production OAuth client IDs, a support contact, a version bump, and a TalkBack and VoiceOver pass. See [store/listing-checklist.md](store/listing-checklist.md).
4. **Platform verification.** Build jobs in CI for Android, iOS and web, and testing the web build in real browsers.
5. **Better capture.** OCR for scanned PDFs, and keeping each draft's source reference on the saved card.
6. **Better organisation.** Moving cards between decks in the interface (the repository already supports it), and grouping decks into courses.
7. **Deeper study.** Learning steps within a day for cards graded *Again*, an optional "explain this card" panel that never rewrites the card, and true or false questions in quizzes.
8. **Portability.** Exporting decks and results as CSV or an Anki-compatible package, and importing from CSV or Anki.

FSRS is worth evaluating once there is enough real review data to compare it with SM-2. Any change to scheduling would be a deliberate, tested decision, never a side effect of interface work.

## Non-goals for now

- Book-length ingestion as a first-class feature. Page caps and chunking are enough.
- Provider API keys in the app, ever.
- Saving AI output without a person reviewing it, ever.
- Monetisation. Flashhh is intended to be freely available.

## Data the roadmap will need

| Need | Approach |
| :-- | :-- |
| Course folders | A `collections` table and `decks.collectionId` |
| Source citations | Store `sourceReference` on the card |
| Multi-device sync | Durable server storage, tombstones from the existing `deletedAt`, and a pull cursor |
| Learning steps | A short-interval queue alongside the SM-2 fields, added by migration |
