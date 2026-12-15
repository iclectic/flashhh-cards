<div align="center">

<img src="docs/store/assets/app-icon-1024.png" alt="Flashhh app icon" width="104" />

# Flashhh

**A local-first study engine for people who need to remember what they learn.**

Capture your material, turn it into cards you have checked yourself, and let spaced repetition decide when you see each one again. Then sit a timed quiz to find out what actually stuck.

[![CI](https://github.com/iclectic/flashhh-cards/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/iclectic/flashhh-cards/actions/workflows/ci.yml)
![Flutter 3.47](https://img.shields.io/badge/Flutter-3.47-02569B?logo=flutter&logoColor=white)
![Dart 3.13](https://img.shields.io/badge/Dart-3.13-0175C2?logo=dart&logoColor=white)
![Node.js 20+](https://img.shields.io/badge/Node.js-20%2B-417E38?logo=nodedotjs&logoColor=white)
![SQLite via Drift](https://img.shields.io/badge/Storage-SQLite%20via%20Drift-0F6E62)
![Status: pre-release](https://img.shields.io/badge/status-pre--release-8A6D1E)

[Quick start](#quick-start) · [Screenshots](#a-look-around) · [How it works](#how-flashhh-works) · [Architecture](#architecture) · [Status](#implementation-status) · [Changelog](CHANGELOG.md)

</div>

---

## Why Flashhh exists

Most people revise by re-reading. It feels productive, but it isn't. What helps is pulling an answer out of your own memory, and doing so again just before you would have forgotten it. Flashcard apps have known this for decades. The hard part has always been making the cards in the first place.

Flashhh tries to remove that friction without handing your learning over to a chatbot. You can paste lecture notes or import a PDF and get a set of draft cards back. Those drafts stay drafts, though. Nothing joins a deck until you have read it, edited it if needed, and chosen to save it. From then on the cards belong to you, live in a database on your own device, and work with no connection at all.

It is built for people with something specific to learn and a date to learn it by:

| If you are… | Flashhh helps you… |
| :-- | :-- |
| A university student | turn lecture notes into a deck the same evening, then revise a little each day instead of cramming. |
| An engineer preparing for interviews | keep definitions, trade-offs and complexity facts warm over weeks, then test yourself under time pressure. |
| Studying for a professional certification | split a syllabus into tagged decks and see which topics you keep getting wrong. |
| Sitting a written examination | rehearse with timed, mixed-format quizzes that never reveal answers mid-exam. |
| A researcher | hold terminology, methods and key findings from papers in long-term memory. |
| Learning for its own sake | review on a commute, offline, for a few minutes at a time. |

### What makes it different

- **You own the knowledge, not the model.** A language model can draft cards, but you approve every single one. The app never saves generated content by itself.
- **Local first, not local eventually.** Decks, cards, study sessions, quizzes and insights all run against SQLite on the device. The network is only needed to extract text from a PDF, to reach a hosted model or to sync.
- **Scheduling you can see.** Grading buttons show the real next interval the SM-2 scheduler will assign, so "Good" on a card you have seen once means "see you in 6 days", not a vague promise.
- **Honest numbers.** Insights only plot days that have data, and every figure is computed from your own review and quiz history. There are no invented percentages or progress bars that fill for show.
- **Free to use.** Flashhh is intended to be freely available. There are no subscriptions, paywalls or premium tiers in the code.

> [!NOTE]
> Flashhh is pre-release software (version `0.1.0+1`). It is not yet published on the App Store or Google Play. The [implementation status](#implementation-status) table says exactly what works today and what still depends on configuration.

---

## Contents

<details open>
<summary><strong>Jump to a section</strong></summary>

1. [A look around](#a-look-around)
2. [Quick start](#quick-start)
3. [How Flashhh works](#how-flashhh-works)
4. [Features](#features)
5. [The study engine](#the-study-engine)
6. [AI-assisted card drafting](#ai-assisted-card-drafting)
7. [Quizzes and exam mode](#quizzes-and-exam-mode)
8. [Learning insights](#learning-insights)
9. [Interface and interaction design](#interface-and-interaction-design)
10. [Architecture](#architecture)
11. [Privacy and security](#privacy-and-security)
12. [Accessibility and performance](#accessibility-and-performance)
13. [Implementation status](#implementation-status)
14. [Recent engineering improvements](#recent-engineering-improvements)
15. [Developer guide](#developer-guide)
16. [Testing and quality](#testing-and-quality)
17. [Roadmap and known limitations](#roadmap-and-known-limitations)
18. [Contributing](#contributing)
19. [Licence and acknowledgements](#licence-and-acknowledgements)

</details>

<details>
<summary><strong>Not sure where to start? Pick your path</strong></summary>

| I want to… | Read this |
| :-- | :-- |
| understand what the app does | [How Flashhh works](#how-flashhh-works), then [Features](#features) |
| run it on my machine | [Quick start](#quick-start) |
| understand the code | [Architecture](#architecture) and [docs/architecture.md](docs/architecture.md) |
| check what data leaves the device | [Privacy and security](#privacy-and-security) and [docs/privacy-and-security.md](docs/privacy-and-security.md) |
| see what is finished and what isn't | [Implementation status](#implementation-status) |
| contribute | [Contributing](#contributing) and [docs/testing.md](docs/testing.md) |

</details>

---

## A look around

These are genuine captures of the current build, rendered by the repository's own screenshot harness at a 390 × 844 phone size. On GitHub they follow your theme, so switch between light and dark mode to see both palettes.

<table>
  <tr>
    <td align="center" width="25%">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/redesign/after/02-home-dark.png" />
        <img src="docs/redesign/after/02-home.png" alt="Home screen showing today's due cards, deck carousel and study activity" width="200" />
      </picture>
      <br /><b>Home</b><br /><sub>What is due today, at a glance</sub>
    </td>
    <td align="center" width="25%">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/redesign/after/05-study-question-dark.png" />
        <img src="docs/redesign/after/05-study-question.png" alt="Study session showing the question side of a card" width="200" />
      </picture>
      <br /><b>Study</b><br /><sub>Recall before you reveal</sub>
    </td>
    <td align="center" width="25%">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/redesign/after/06-study-answer-dark.png" />
        <img src="docs/redesign/after/06-study-answer.png" alt="Study session showing the answer and four grading buttons with their next intervals" width="200" />
      </picture>
      <br /><b>Grade</b><br /><sub>Each button shows its real interval</sub>
    </td>
    <td align="center" width="25%">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/redesign/after/10-insights-dark.png" />
        <img src="docs/redesign/after/10-insights.png" alt="Insights screen with an activity calendar and retention chart" width="200" />
      </picture>
      <br /><b>Insights</b><br /><sub>Built only from your history</sub>
    </td>
  </tr>
</table>

<details>
<summary><strong>More screens: decks, quizzes, import and settings</strong></summary>
<br />

<table>
  <tr>
    <td align="center" width="25%">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/redesign/after/03-decks-dark.png" />
        <img src="docs/redesign/after/03-decks.png" alt="Deck library with layered deck stacks" width="190" />
      </picture>
      <br /><sub><b>Deck library</b></sub>
    </td>
    <td align="center" width="25%">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/redesign/after/04-deck-detail-dark.png" />
        <img src="docs/redesign/after/04-deck-detail.png" alt="Deck detail with study modes and card list" width="190" />
      </picture>
      <br /><sub><b>Deck detail</b></sub>
    </td>
    <td align="center" width="25%">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/redesign/after/08-quiz-setup-dark.png" />
        <img src="docs/redesign/after/08-quiz-setup.png" alt="Quiz setup with deck, question count, format and timer" width="190" />
      </picture>
      <br /><sub><b>Quiz setup</b></sub>
    </td>
    <td align="center" width="25%">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/redesign/after/09-quiz-question-dark.png" />
        <img src="docs/redesign/after/09-quiz-question.png" alt="Exam-mode quiz question with lettered choices" width="190" />
      </picture>
      <br /><sub><b>Exam mode</b></sub>
    </td>
  </tr>
  <tr>
    <td align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/redesign/after/07-study-summary-dark.png" />
        <img src="docs/redesign/after/07-study-summary.png" alt="Study session summary" width="190" />
      </picture>
      <br /><sub><b>Session summary</b></sub>
    </td>
    <td align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/redesign/after/12-notes-import-dark.png" />
        <img src="docs/redesign/after/12-notes-import.png" alt="Paste notes import screen" width="190" />
      </picture>
      <br /><sub><b>Notes import</b></sub>
    </td>
    <td align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/redesign/after/11-import-dark.png" />
        <img src="docs/redesign/after/11-import.png" alt="PDF import screen" width="190" />
      </picture>
      <br /><sub><b>PDF import</b></sub>
    </td>
    <td align="center">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/redesign/after/13-settings-dark.png" />
        <img src="docs/redesign/after/13-settings.png" alt="Settings with theme, account and sync" width="190" />
      </picture>
      <br /><sub><b>Settings</b></sub>
    </td>
  </tr>
</table>

Side-by-side comparisons of the previous and current design live in [docs/redesign](docs/redesign/README.md).

</details>

---

## Quick start

You need a stable Flutter release that bundles Dart 3.13.4 or later (the project is developed on Flutter 3.47.9 with Dart 3.13.7) and, if you want PDF import, Node.js 20 or later.

```bash
git clone https://github.com/iclectic/flashhh-cards.git
```

```bash
cd flashhh-cards && flutter pub get
```

```bash
flutter run
```

That is all you need to create decks, write cards, study, take quizzes and see insights. Everything runs offline.

To try PDF import and server-side drafting as well, start the API in a second terminal and point the app at it:

```bash
cd backend && npm install && npm start
```

```bash
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8080
```

The full set of options is in the [developer guide](#developer-guide).

---

## How Flashhh works

Flashhh is built around one loop. Each step feeds the next, and the data from every step stays on the device.

```mermaid
flowchart TD
    A["Capture<br/>notes or PDF"] --> B["Draft<br/>cards generated"]
    B --> C{"You review<br/>each draft"}
    C -- "edit, keep or drop" --> D["Save to<br/>a deck"]
    M["Write cards<br/>by hand"] --> D
    D --> E["Study<br/>active recall"]
    E --> F["SM-2 schedules<br/>the next review"]
    F -- "when due" --> E
    D --> G["Quiz<br/>timed exam mode"]
    E --> H["Insights<br/>weak tags and cards"]
    G --> H
    H -- "suggested next action" --> E
    H -- "suggested next action" --> G
```

1. **Capture.** Paste notes, open a `.txt` file or import a PDF. You can also skip this step entirely and write cards yourself.
2. **Draft.** The notes are split into sections and sent to a generator. If the Flashhh API is reachable it drafts the cards; if not, an on-device generator does the job instead. PDFs need the API for text extraction.
3. **Review.** Every draft appears in an editor marked either *AI draft* or *On-device draft*. You can change the wording, delete it or keep it. Nothing is saved until you press save.
4. **Organise.** Saved cards join a deck and can carry up to eight tags, a difficulty and one of three card types.
5. **Study.** A session shows the cards that are due. You try to recall the answer, reveal it and grade yourself honestly.
6. **Schedule.** The SM-2 scheduler turns that grade into a next review date. Cards you know drift further apart; cards you miss come back tomorrow.
7. **Quiz.** When you want proof rather than practice, a quiz draws questions from a deck as multiple choice or short answer, optionally against the clock.
8. **Analyse.** Insights combine review grades and quiz answers from the last 28 days to show which tags and cards you miss most, and suggest what to do next.

---

## Features

<details open>
<summary><strong>Cards and decks</strong></summary>

- Create, rename and delete decks. Deletion is a soft delete (a `deletedAt` timestamp), so a future sync can propagate it, and you are asked to confirm first.
- Create, edit, duplicate and delete cards. Questions are limited to 500 characters and answers to 2,000.
- Three card types:
  - **Basic.** Question on the front, answer on the back.
  - **Reverse.** The answer is shown first and you recall the question.
  - **Cloze.** Anki-style `{{c1::hidden text}}` markup. Study blanks out each deletion, and typed-answer mode checks what you write against the hidden text.
- Optional difficulty (easy, medium or hard) and up to eight tags per card.
- Search a deck by question, answer or tag text. The repository also filters by difficulty, source and exact tag.
- Large decks load 50 cards at a time with a "load more" control, so opening a deck never means loading every card in it at once.
- Each card shows its status: *New*, *Due*, *Due tomorrow* or *Due in N days*.

</details>

<details>
<summary><strong>Study modes</strong></summary>

| Mode | What it loads | Changes the schedule? |
| :-- | :-- | :-- |
| **Review** | Cards that are due, across all decks or a single deck | Yes, through SM-2 |
| **Cram** | Every living card, due or not, from one deck or all of them | No. Reviews are recorded, but intervals and ease are left alone |
| **Typed answer** | As review, but you type your answer before revealing | Yes. The match result guides you; you still choose the grade |

</details>

<details>
<summary><strong>Import and drafting</strong></summary>

- PDF import with on-device checks on name, type and size (20 MB by default) before anything is uploaded.
- Paste notes or import a plain-text file. This path works fully offline.
- Choose how many cards to draft (capped at 40 by default), a difficulty (*beginner*, *intermediate* or *advanced*) and a style (*factual recall*, *conceptual understanding* or *mixed*).
- Validation drops malformed, oversized, duplicate or over-limit drafts before you see them.
- A review screen where every draft can be edited or removed before you choose a deck to save into.

</details>

<details>
<summary><strong>Quizzes</strong></summary>

- Multiple choice, short answer or a mixed quiz, drawn from a deck you choose.
- Between 1 and 40 questions (10 by default) and an optional timer of up to 60 minutes for the whole quiz.
- Answers are written to the database as you go, and the quiz ends itself when the timer runs out.
- Results show your score, how many answers were correct, missed or left blank, and a review of every question with the correct answer beside yours.
- Recent attempts appear on the quiz setup screen as a history.

</details>

<details>
<summary><strong>Insights</strong></summary>

- A study streak and a 28-day activity calendar.
- A daily retention chart that plots only days on which you actually studied, with a pooled figure for the whole window and a list view.
- Weak tags and weak cards, ranked by how often you miss them.
- Suggested next actions: study what is due, focus on your weakest tag or take a quiz.

</details>

<details>
<summary><strong>Accounts and sync</strong></summary>

- Flashhh opens on a local guest account. You never need to sign in to use it.
- An email address can be linked to that same account, and Google or Apple sign-in appear only when a build is configured for them.
- Every change to a deck, card or account is queued in a local outbox, and a linked account can push that queue to the API from Settings.

</details>

---

## The study engine

The study engine is deliberately small and deliberately pure. The scheduler is a single Dart class with no dependencies on Flutter, the database or the clock. It takes the card's current state, a grade and the current time, and returns the new state. That makes it trivially testable, and it means nothing in the interface can quietly change how cards are scheduled.

### SM-2, as implemented

Flashhh uses a four-button variant of the SM-2 algorithm, in the style popularised by Anki. Each card stores an ease factor (starting at 2.5 and never dropping below 1.3), an interval in days, a repetition count and a count of lapses (times it has been forgotten).

```mermaid
flowchart TD
    G{"Your grade"}
    G -->|Again| A["Repetitions reset to 0<br/>Lapses + 1<br/>Ease − 0.20<br/>Interval: 1 day"]
    G -->|Hard| H["Ease − 0.15<br/>Interval: 1 day if new,<br/>otherwise interval × 1.2"]
    G -->|Good| O["Interval: 1 day, then 6 days,<br/>then interval × ease"]
    G -->|Easy| E["Ease + 0.15<br/>Interval: 4 days, then 8 days,<br/>then interval × ease × 1.3"]
    A --> N["Next review = start of today (UTC) + interval"]
    H --> N
    O --> N
    E --> N
```

A few details that matter in practice:

- **New cards are due immediately.** A card with no `nextReviewAt` is always due, so anything you create today can be studied today.
- **Reviews land on day boundaries.** The next review date is midnight UTC plus the interval, so every card scheduled for a given day becomes due at the same moment rather than at the minute you graded it. Outside the UK's winter time, that moment falls at a different local hour.
- **The buttons tell the truth.** Before you grade, `IntervalPreview` runs the scheduler against each of the four grades and labels the buttons with the result. The preview and the real write use exactly the same code.
- **Grading is atomic.** The review record and the card's new scheduling fields are written in a single database transaction, and the session controller ignores a second grade while the first is still in flight, so a double tap cannot schedule a card twice.
- **Cram never touches the schedule.** Cram sessions write review records, so they count towards your activity, but leave ease, interval and due date exactly as they were.

The full algorithm, with worked examples, is in [docs/study-engine.md](docs/study-engine.md).

### Why quizzes don't affect scheduling

Quizzes and reviews answer different questions. A review asks "do I still remember this, and when should I see it next?" A quiz asks "could I perform under exam conditions today?" Mixing the two would let a lucky multiple-choice guess push a card weeks into the future. So quiz answers live in their own tables (`quiz_attempts` and `quiz_answers`) and never reach the scheduler. Both sources do feed insights, which is where you want the combined picture.

---

## AI-assisted card drafting

This is the feature most likely to be misunderstood, so it is worth being precise.

**A draft is not a card.** Generated output is treated as untrusted input from start to finish. It is validated, shown to you in an editor and saved only when you choose to. Cards saved this way are tagged with a source of `pdf` or `ai_generated`, so they stay distinguishable from cards you wrote by hand.

```mermaid
sequenceDiagram
    autonumber
    actor You
    participant App as Flashhh app
    participant API as Flashhh API (optional)
    participant LLM as OpenAI (optional, server side)

    You->>App: Paste notes, or pick a PDF
    App->>App: Check name, type and size
    alt Pasted notes
        App->>App: Split into sections of about 900 characters
    else PDF
        App->>API: POST /v1/documents/extract (bytes held in memory)
        API-->>App: Text sections
    end
    App->>API: POST /v1/flashcards/generate
    alt OPENAI_API_KEY set on the server
        API->>LLM: Sections, count, difficulty, style
        LLM-->>API: JSON flashcards
    else No key
        API->>API: Local heuristic drafter
    end
    API-->>App: Draft flashcards
    Note over App: If the API cannot be reached,<br/>the on-device drafter runs instead
    App->>App: Validate: drop malformed, oversized,<br/>duplicate and over-limit drafts
    App->>You: Review screen: edit, remove, keep
    You->>App: Save to a deck
    App->>App: Write cards, clear pending bytes
```

Three generators sit behind one interface:

| Generator | Where it runs | Used when |
| :-- | :-- | :-- |
| OpenAI chat completion (`gpt-4o-mini` by default, `OPENAI_MODEL` to change) | The Flashhh API | The API is reachable and has `OPENAI_API_KEY` set |
| Server heuristic | The Flashhh API | The API is reachable but has no key |
| On-device heuristic | The phone | The API cannot be reached, or returns an error |

The heuristic drafters are simple. They pair up sentences within each section, which is useful for well-structured notes and much less useful for dense prose. The review screen marks drafts made on the phone as *On-device draft* and anything returned by the API as *AI draft*. That second label doesn't yet distinguish the model from the server's heuristic; `GET /health` on the API tells you whether a key is configured.

The progress screen reports only the stages the pipeline actually reaches: reading notes, extracting the PDF, generating and, if it happens, falling back to the device. There are no simulated percentages or made-up log lines.

More detail, including the request and response contracts, is in [docs/ai-generation.md](docs/ai-generation.md).

---

## Quizzes and exam mode

Quizzes are built from your existing cards at the moment you start one. The builder shuffles the deck and takes the number of questions you asked for. For multiple choice it gathers distinct answers from other cards as distractors. If a card has no plausible distractors it quietly becomes a short-answer question instead.

Exam mode behaves like an exam:

- **No early feedback.** You are not told whether an answer is right until the quiz is finished.
- **One submission per question.** A guard in the controller ignores a second tap, a keyboard submit or the timer firing while an answer is already being saved.
- **The clock is real.** With a timer set, the quiz finishes and is marked as expired when time runs out, and whatever you answered is scored.
- **Fair marking for short answers.** Answers are compared after trimming whitespace, ignoring case and stripping punctuation. The comparison is exact beyond that, so "photosynthesis" matches "Photosynthesis." but not "photo synthesis".

Ending a quiz early asks for confirmation. The results screen shows your score, the number of correct, missed and blank answers, and every question with your answer and the correct one.

---

## Learning insights

Every number on the insights screen is computed from rows in your local database. Nothing is estimated or smoothed.

| Insight | How it is calculated |
| :-- | :-- |
| Streak | Consecutive local calendar days with at least one review |
| Activity calendar | Reviews and quiz answers per day over the last 28 days |
| Retention | Per day, the share of attempts that succeeded. Reviews graded *Good* or *Easy* and correct quiz answers count as successes; *Again*, *Hard* and wrong answers count as misses. Days without attempts are left empty rather than drawn as zero |
| Weak tags | Tags with at least one miss, ranked by misses and then by accuracy (top eight shown) |
| Weak cards | Cards with at least one miss, ranked by misses (top eight shown) |
| Next actions | Study what is due, focus on your weakest tag, or take a quiz on the cards you miss most |

Charts follow the same discipline: a single axis, a single-hue colour ramp and hairline gridlines. The retention chart also has a list view of the same figures for anyone who would rather read than look.

---

## Interface and interaction design

The interface was redesigned in [pull request #13](https://github.com/iclectic/flashhh-cards/pull/13). The goal was an app that feels calm and quick in the hand without decoration getting in the way of study.

<details>
<summary><strong>Visual identity and design system</strong></summary>

- **Typography.** Bricolage Grotesque for display text and Figtree for body text, both bundled with the app so they work offline. Changing numbers use tabular figures so they don't jitter.
- **Colour.** A teal-led palette with a warm "spark" accent, and eight deck hues assigned deterministically from each deck's ID, so a deck always keeps the same colour.
- **Light and dark themes** are designed separately rather than inverted, including dedicated heatmap ramps for each.
- **Tokens.** Spacing, radius, motion, shadow and colour tokens live in `lib/app/theme/` and reach widgets through a Material 3 `ThemeExtension`, so screens don't need to hard-code values.

</details>

<details>
<summary><strong>Motion and touch</strong></summary>

- **A study card you can handle.** The card turns over in 3D on reveal. Once revealed you can swipe it towards a grade, and it settles with a spring that starts from the speed of your finger. Buttons do exactly the same thing for anyone who prefers them.
- **Short, interruptible motion.** Most transitions finish within 300 milliseconds using a strong ease-out curve, and the card animations can be interrupted mid-flight.
- **Pressable surfaces** scale down slightly under your finger so every tap is acknowledged.
- **Layered deck stacks** in the library carry over into deck detail with a shared-element hero transition.
- **Haptics only when something happens.** A selection tick when the answer is revealed, a firmer tap when a swipe crosses the grading threshold, a light tap when a grade is recorded, a tick when you pick a quiz answer and a success pulse when a session ends. Nothing buzzes for decoration.
- **Reduced motion is respected.** When the system asks for less motion, movement is replaced by short cross-fades.

The full rationale, including the curves and durations used, is in [docs/redesign/README.md](docs/redesign/README.md).

</details>

---

## Architecture

Flashhh is a Flutter application backed by an optional Node.js service. The app is complete on its own. The service adds PDF text extraction, server-side drafting and somewhere to push synchronised changes.

```mermaid
flowchart TB
    subgraph Device["On the device"]
        direction TB
        UI["Presentation<br/>screens, widgets, controllers"]
        DOM["Domain<br/>models, policies, SM-2, quiz builder"]
        DATA["Data<br/>Drift repositories, HTTP clients"]
        DB[("SQLite<br/>via Drift")]
        SEC[("Secure storage<br/>session tokens")]
        UI --> DOM
        UI --> DATA
        DATA --> DOM
        DATA --> DB
        DATA --> SEC
    end

    subgraph Server["Flashhh API (optional)"]
        direction TB
        EX["/v1/documents/extract"]
        GEN["/v1/flashcards/generate"]
        SYNC["/v1/sync/push and pull<br/>in-memory store"]
        CR["/v1/diagnostics/crash"]
    end

    OAI["OpenAI API<br/>(optional, key held by server)"]

    DATA -- "HTTPS (HTTP allowed for localhost in development)" --> Server
    GEN -.-> OAI
```

### How the app is organised

The code is arranged by feature rather than by layer. Each feature under `lib/features/` has a `domain`, `data` and `presentation` folder, but only where it has something real to put in them.

- **Domain** holds immutable models (written with Freezed), validation rules and pure logic such as the SM-2 scheduler, the due policy, the cloze parser and the quiz builder. It never imports Flutter or Drift.
- **Data** implements the domain's repository interfaces using Drift for SQLite and Dio for HTTP. Swapping the storage engine, or adding a remote implementation beside the local one, does not touch the screens.
- **Presentation** holds screens and Riverpod controllers. Controllers call repositories and domain services; widgets render state and forward intent.

```mermaid
flowchart LR
    W["Widget"] -- "watch / read" --> C["Riverpod controller<br/>(AsyncNotifier)"]
    C --> R["Repository interface<br/>(domain)"]
    C --> P["Pure domain logic<br/>Sm2Scheduler, DuePolicy,<br/>QuizQuestionBuilder"]
    R -. "implemented by" .-> D["Drift repository<br/>(data)"]
    D --> S[("SQLite")]
    ROOT["lib/app/dependencies.dart<br/>composition root"] -. "provides" .-> C
    ROOT -. "provides" .-> D
```

### Key technical decisions

Where the repository documents a reason, it is given here. Where it doesn't, the benefit is described rather than guessed at.

| Choice | Role in Flashhh |
| :-- | :-- |
| **Flutter and Dart** | One codebase for Android, iOS, web and desktop, with full control over rendering for the card animations. |
| **Riverpod 3** | State management and dependency injection in one. Every service is a provider in a single composition root, so tests replace the database, clock or network with one override. Providers are written by hand; `riverpod_generator` was skipped so the dependency graph stays readable next to the Drift and Freezed generators (documented in [docs/architecture.md](docs/architecture.md)). |
| **Drift** | Typed, compile-time checked SQL over SQLite, the same code on native and web, and reactive queries where a screen needs to follow a value (theme and onboarding state, for example). Migrations are additive: schema version 4 adds tables and columns, never drops them. |
| **Freezed** | Immutable models with value equality and JSON serialisation, which keeps controller state predictable. |
| **GoRouter** | Declarative routes, deep links into decks and sessions, and a redirect function that is a pure function of onboarding state, so it can be unit tested. |
| **Dio** | One HTTP client with timeouts and a single place that maps network failures to friendly messages. |
| **UUID v4 identifiers and UTC timestamps** | Records can be created offline on several devices without clashing. "Today" and streaks use the device's local calendar. |
| **Soft deletes and a sync outbox** | Deletions and edits become rows that can be replayed against a server later, without changing how the app works offline. |

<details>
<summary><strong>Database schema (schema version 4)</strong></summary>
<br />

```mermaid
erDiagram
    USERS ||--o{ DECKS : owns
    DECKS ||--o{ FLASHCARDS : contains
    FLASHCARDS ||--o{ FLASHCARD_TAGS : "tagged with"
    STUDY_SESSIONS ||--o{ REVIEW_RESULTS : records
    FLASHCARDS ||--o{ REVIEW_RESULTS : "graded in"
    QUIZ_ATTEMPTS ||--o{ QUIZ_ANSWERS : contains
    FLASHCARDS ||--o{ QUIZ_ANSWERS : "asked in"
    DOCUMENT_IMPORTS ||--o{ GENERATION_USAGE_RECORDS : "metered by (not yet written)"

    FLASHCARDS {
        text id PK
        text deckId FK
        text question
        text answer
        text cardType "basic, cloze or reverse"
        text difficulty
        text source "manual, pdf or aiGenerated"
        int easeFactorMillis "2500 means 2.5"
        int intervalDays
        int repetitions
        int lapses
        datetime nextReviewAt
        datetime deletedAt
    }
    STUDY_SESSIONS {
        text id PK
        text mode "review or cram"
    }
    REVIEW_RESULTS {
        text id PK
        text grade "again, hard, good or easy"
        datetime reviewedAt
    }
    QUIZ_ANSWERS {
        text id PK
        bool isCorrect
        datetime answeredAt
    }
    SYNC_OUTBOX_ENTRIES {
        text id PK
        text entityType
        text entityId
        text operation
        datetime createdAt
    }
```

Only the columns that matter for understanding the design are shown. The full definitions are in [`lib/core/storage/database/tables.dart`](lib/core/storage/database/tables.dart). `app_preferences` stores settings such as theme and onboarding state. `document_imports` stores import **metadata only**; file bytes are never written to the database.

</details>

<details>
<summary><strong>Synchronisation outbox</strong></summary>
<br />

```mermaid
sequenceDiagram
    participant Repo as Deck / card / account repository
    participant Outbox as sync_outbox_entries (SQLite)
    participant Worker as SyncWorker
    participant API as /v1/sync/push

    Repo->>Outbox: Enqueue upsert or delete with each local write
    Note over Worker: Runs when you press "Sync now" in Settings
    Worker->>Worker: Skip if sync is disabled or no account is linked
    Worker->>Outbox: Read up to 100 pending entries
    Worker->>API: Push entries with bearer token
    API-->>Worker: Accepted entry IDs
    Worker->>Outbox: Mark accepted entries as processed
    Note over Worker,Outbox: On failure, record the error on each entry<br/>and try again on the next run
```

The transport can also pull, and the API exposes `GET /v1/sync/pull`, but the app does not call it yet. Changes flow from the device to the server, not back. The server keeps them in memory, so they are lost when it restarts.

</details>

<details>
<summary><strong>Repository layout</strong></summary>
<br />

```text
flashhh-cards/
├── lib/
│   ├── app/              configuration, theme tokens, router, composition root
│   ├── core/             database, networking, diagnostics, validation, shared widgets
│   └── features/
│       ├── ai_generation/   import, generation pipeline, draft review
│       ├── authentication/  guest account, email and social linking, secure session
│       ├── decks/           deck library and detail
│       ├── flashcards/      card model, validation, editor
│       ├── home/            dashboard and splash
│       ├── insights/        streak, calendar, retention, weak spots
│       ├── onboarding/
│       ├── quiz/            question builder, grader, exam mode, history
│       ├── settings/        theme, account, sync, privacy policy
│       ├── study/           SM-2, due policy, cloze, study session
│       └── sync/            outbox, HTTP transport, sync worker
├── backend/              Express API: extract, generate, sync, crash ingest
├── test/                 unit and widget tests, shared fakes
├── tool/screenshots/     golden-style screenshot harness
├── docs/                 architecture, roadmap, store assets, redesign report
├── web/                  includes sqlite3.wasm and drift_worker.js for Drift on the web
└── android/ ios/ macos/ windows/ linux/
```

</details>

A longer walkthrough of every layer, model and route is in [docs/architecture.md](docs/architecture.md).

---

## Privacy and security

Flashhh is designed so that your study material stays with you unless you deliberately send it somewhere. To be clear about the exceptions:

| Activity | Works offline? | What leaves the device |
| :-- | :-- | :-- |
| Decks, cards, study, cram, quizzes, insights | Yes | Nothing |
| Drafting cards from pasted notes | Yes, with the on-device drafter | If the API is reachable, the note text is sent to it for drafting. If the server has an OpenAI key, the text (up to 12,000 characters) is forwarded to OpenAI |
| Importing a PDF | No | The PDF is uploaded to the API for text extraction, then the extracted text is sent for drafting as above |
| Sync now | No | Outbox entries for decks, cards and account details |
| Crash reporting | Only if `CRASH_INGEST_URL` is set | Error type and a scrubbed, truncated message and stack trace |

Safeguards that exist in the code today:

- **No provider keys in the app.** The OpenAI key, if any, lives only in the server's environment.
- **HTTPS enforced by configuration.** Staging and production builds refuse any API, crash or privacy URL that is not HTTPS or that contains embedded credentials. Plain HTTP is accepted only for `localhost` and `127.0.0.1` in development.
- **Document bytes are temporary.** Picked PDFs are held in memory only until the drafts are saved or discarded. The server reads uploads from memory and doesn't write them to disk.
- **Untrusted output is validated.** Generated cards are checked for shape, length, difficulty values and duplicates before you see them.
- **Session tokens use secure storage** (Keychain on iOS, Keystore-backed storage on Android) rather than SQLite or preferences.
- **Crash reports are scrubbed** of email addresses and bearer tokens and truncated to 240 characters. The server logs them and stores nothing.
- **Analytics never leave the device.** In debug builds events are written to the local log; in release builds they are discarded. They never carry card, question or file text.

> [!IMPORTANT]
> Account linking is currently **device-local**. Linking an email doesn't verify it, and the session token is generated on the device. The API's sync routes accept any bearer token together with a user ID header. That is fine for local development, but it is not authentication, and the sync service should not be exposed publicly in its current form. The local database isn't encrypted at rest beyond what the operating system provides.

The full threat model and data flow are in [docs/privacy-and-security.md](docs/privacy-and-security.md). The user-facing privacy policy is in [docs/store/privacy-policy.md](docs/store/privacy-policy.md) and is bundled with the app.

---

## Accessibility and performance

<details>
<summary><strong>Accessibility</strong></summary>

- Swiping a card to grade it always has a button equivalent, and icon-only buttons carry tooltips and semantic labels.
- Progress through study sessions and quizzes is announced with labelled semantics, and loading states are live regions.
- Layouts are tested at 200% text scale. The grading bar, for example, folds from one row into a two-by-two grid when the buttons would otherwise be too narrow.
- Colour contrast for theme text and accents is checked by an automated test (`test/unit/theme_contrast_test.dart`).
- Reduced motion swaps movement for short cross-fades.
- The retention chart can be switched to a list of the same figures, and calendar cells announce their date and counts.

A full manual pass with TalkBack and VoiceOver has not yet been done, and it is listed as outstanding in the [store checklist](docs/store/listing-checklist.md).

</details>

<details>
<summary><strong>Performance</strong></summary>

- Indexed queries on deck, due date, review time and outbox order keep the common screens fast as data grows.
- Card lists are paginated at 50 rows, and lists are built lazily.
- Insights load question text only for the short weak-card list, not for every card.
- Animations run on transforms and opacity, and repaint boundaries isolate the study card.

No formal benchmarks or device profiling have been recorded yet, so no performance figures are claimed here.

</details>

---

## Implementation status

| Capability | Status | Notes |
| :-- | :-- | :-- |
| Decks, cards, tags, search, duplication | ✅ Implemented | Fully offline |
| Basic, reverse and cloze cards | ✅ Implemented | |
| SM-2 review, cram and typed-answer study | ✅ Implemented | |
| Quizzes with timer, scoring and history | ✅ Implemented | Fully offline |
| Insights and next actions | ✅ Implemented | |
| Notes import with on-device drafting | ✅ Implemented | Works offline |
| PDF import | ⚙️ Needs the API | Text extraction runs on the server. Image-only PDFs are not run through OCR, so they return a placeholder section |
| Model-drafted cards | ⚙️ Needs configuration | Requires `OPENAI_API_KEY` on the server; otherwise the heuristic drafter is used |
| Email account linking | 🧪 Local only | Not verified with a server |
| Google sign-in | ⚙️ Needs configuration | Hidden unless `GOOGLE_SIGN_IN_CLIENT_ID` is set. Identity is linked locally; there is no server-side token exchange |
| Apple sign-in | ⚙️ Needs configuration | Hidden unless `APPLE_SIGN_IN_ENABLED=true`, and needs the Sign in with Apple capability, which the iOS project doesn't include yet |
| Cloud sync (push) | 🧪 Experimental | Manual "Sync now". Server storage is in memory and is not authenticated |
| Cloud sync (pull to other devices) | 🚧 Partial | Implemented in the transport and API, not called by the app |
| Crash reporting | ⚙️ Needs configuration | Only when `CRASH_INGEST_URL` is set |
| Android and iOS builds | 🧪 Not verified in CI | Projects, icons and splash screens are configured; CI runs analysis and tests only |
| Web | 🧪 Experimental | Drift runs on SQLite WebAssembly. A release build compiles, but the app hasn't been checked in a browser |
| macOS, Windows and Linux | 🧪 Not verified | Flutter projects exist |
| App Store and Google Play | ❌ Not published | See the [store checklist](docs/store/listing-checklist.md) |

✅ Implemented · ⚙️ Works once configured · 🧪 Experimental or unverified · 🚧 Partially built · ❌ Not available

---

## Recent engineering improvements

The full history is in the [changelog](CHANGELOG.md). These are the highlights.

**A redesign built on a real design system** ([#13](https://github.com/iclectic/flashhh-cards/pull/13), December 2026). The redesign added design tokens, bundled typefaces, separately designed light and dark themes and a motion system that respects reduced-motion settings. It also brought the tactile study card with a 3D reveal and velocity-aware swipes, interval previews on the grade buttons, a home "command centre" and a deck library with layered stacks.

**Exam mode that behaves like an exam** ([d95f2bf](https://github.com/iclectic/flashhh-cards/commit/d95f2bf)). Quizzes hold back correctness until the end, keep the timer authoritative, and guard against double submission.

**Insights you can trust** ([ca24348](https://github.com/iclectic/flashhh-cards/commit/ca24348)). The charts were rebuilt to plot only days with data, pool the headline figure, offer a list view and drop anything decorative.

**An honest generation pipeline** ([51f429c](https://github.com/iclectic/flashhh-cards/commit/51f429c)). The pipeline now reports the stages it actually reaches, and each draft is labelled as an AI draft or an on-device draft.

**Robustness under pressure** ([af4e182](https://github.com/iclectic/flashhh-cards/commit/af4e182)). Layouts now hold up at 200% text, and in-flight guards stop duplicate grades and quiz submissions. Each guard's test was checked by removing the guard and watching the test fail.

**Platform groundwork** ([#12](https://github.com/iclectic/flashhh-cards/pull/12)). This added the sync transport and API routes, gated Google and Apple sign-in, Drift on SQLite WebAssembly for the web and the hosted privacy policy.

**Store preparation** ([fd979e6](https://github.com/iclectic/flashhh-cards/commit/fd979e6), [ec71f2c](https://github.com/iclectic/flashhh-cards/commit/ec71f2c)). Branded icons and splash screens, optional crash ingest, GitHub Actions CI, pagination for large decks, an offline banner on import screens and accessibility labelling.

---

## Developer guide

### Requirements

| Tool | Version | Needed for |
| :-- | :-- | :-- |
| Flutter (stable) | 3.47.9 is known to work | The app. `pubspec.yaml` requires Dart `^3.13.4`, so any stable Flutter bundling Dart 3.13.4 or later should do |
| Node.js | 20 or later (CI uses 22) | The optional API |
| Xcode | Current release | iOS and macOS builds only |
| Android Studio or the Android SDK | Current release | Android builds only |

### Run the app

```bash
flutter pub get
```

```bash
flutter run
```

Without any configuration the app runs in `development` mode and points at `https://api.flashhh.app`. Nothing in this repository deploys to that host, so for PDF import you will normally run the API yourself, as below. When the API can't be reached, everything except PDF import still works, and notes are drafted on the device.

### Run the API

```bash
cd backend
```

```bash
npm install
```

```bash
npm start
```

The API listens on port 8080. Check it with `curl http://127.0.0.1:8080/health`, which also reports whether an OpenAI key is configured.

### Configuration

The app has **no runtime secrets**. Everything is set at compile time with `--dart-define`, and all of it is optional.

<details>
<summary><strong>App options (<code>--dart-define</code>)</strong></summary>
<br />

| Name | Default | Purpose |
| :-- | :-- | :-- |
| `APP_ENV` | `development` | `development`, `staging` or `production`. Anything but development requires HTTPS URLs |
| `API_BASE_URL` | `https://api.flashhh.app` | The Flashhh API |
| `MAX_UPLOAD_BYTES` | `20971520` (20 MB) | Largest document accepted for import |
| `MAX_GENERATED_CARDS` | `40` | Most drafts per generation (1 to 100) |
| `CRASH_INGEST_URL` | none | Enables remote crash reports when set |
| `PRIVACY_POLICY_URL` | none | Overrides the hosted privacy policy link |
| `GOOGLE_SIGN_IN_CLIENT_ID` | none | Shows Google sign-in when set |
| `GOOGLE_SIGN_IN_SERVER_CLIENT_ID` | none | Optional server client ID for Google |
| `APPLE_SIGN_IN_ENABLED` | `false` | Shows Apple sign-in on supported platforms |
| `CLOUD_SYNC_ENABLED` | `true` | Allows "Sync now" to push the outbox |

A local development run against your own API looks like this:

```bash
flutter run \
  --dart-define=APP_ENV=development \
  --dart-define=API_BASE_URL=http://127.0.0.1:8080 \
  --dart-define=CRASH_INGEST_URL=http://127.0.0.1:8080/v1/diagnostics/crash
```

</details>

<details>
<summary><strong>API options (environment variables)</strong></summary>
<br />

| Name | Default | Purpose |
| :-- | :-- | :-- |
| `PORT` | `8080` | Listening port |
| `MAX_UPLOAD_BYTES` | `20971520` | Upload size limit for PDF extraction |
| `OPENAI_API_KEY` | none | Enables model drafting. Keep it in your shell or a secrets manager, never in the repository |
| `OPENAI_MODEL` | `gpt-4o-mini` | Model used for drafting |

</details>

### Code generation

Drift tables and Freezed models produce generated files (`*.g.dart` and `*.freezed.dart`), and these are committed. Regenerate them after changing a table or a model:

```bash
dart run build_runner build --delete-conflicting-outputs
```

### Building

```bash
flutter build apk
```

```bash
flutter build ios
```

```bash
flutter build web
```

The web build needs `web/sqlite3.wasm` and `web/drift_worker.js`, both of which are committed. None of these builds runs in CI, so treat them as unverified until you have tried them on your own target.

---

## Testing and quality

```bash
flutter analyze
```

```bash
flutter test
```

```bash
cd backend && npm test
```

| Suite | Location | What it covers |
| :-- | :-- | :-- |
| Unit tests | `test/unit/` | SM-2 scheduling, due policy and streaks, cloze parsing, interval previews, quiz building and grading, generation stages and validators, insights calculations, sync outbox and worker, configuration parsing, routing redirects, secure storage, theme contrast and persistence against in-memory SQLite |
| Widget tests | `test/widget/` | End-to-end journeys through onboarding, decks, cards, study, advanced study, quizzes, imports, notes drafting, insights and account settings, plus interaction quality: duplicate-tap guards, 200% text and reduced motion |
| Backend tests | `backend/test/` | Heuristic drafting, crash ingest and sync push and pull, using Node's built-in test runner |

CI ([`.github/workflows/ci.yml`](.github/workflows/ci.yml)) runs `flutter analyze`, `flutter test` and the backend tests on every push to `main` and on every pull request.

**Last verified for this README:** `flutter test` passed 101 of 101 tests, the backend suite passed 4 of 4, and `flutter analyze` reported a single informational lint that predates the redesign. Run the commands yourself for the current picture. No coverage percentage is published because coverage isn't measured yet.

More on the test strategy, fakes and the screenshot harness is in [docs/testing.md](docs/testing.md).

---

## Roadmap and known limitations

### What comes next

- **Durable sync.** Replace the in-memory server store with persistent storage, add real authentication, and call `pull` so changes reach other devices.
- **Store readiness.** Real device screenshots, production OAuth client IDs, a support contact, and a TalkBack and VoiceOver pass.
- **OCR for scanned PDFs.** The extraction route currently returns a placeholder when a PDF contains little or no text.
- **Platform verification.** Add build jobs to CI and check the web build in real browsers.
- **Organisation.** Moving cards between decks (the repository supports it; the interface doesn't yet) and grouping decks into courses.

The longer-term product thinking is in [docs/product-roadmap.md](docs/product-roadmap.md).

### Known limitations

- Sync is one-way, manual and backed by memory on the server.
- Linked accounts are not verified by a server.
- The heuristic drafters work best on well-structured notes and can produce weak cards from dense prose.
- Short-answer quiz marking requires an exact match after normalisation, so near misses count as wrong.
- Drafts returned by the API are all labelled *AI draft*, whether the model or the server's heuristic produced them.
- The most recent GitHub Pages deployment run did not succeed, so the hosted privacy policy URL may not resolve. The bundled copy in the app is unaffected.

---

## Contributing

Contributions are welcome. A good change for Flashhh:

1. keeps everything that works offline working offline;
2. never saves generated content without a person approving it;
3. leaves SM-2 scheduling behaviour alone unless the change is about scheduling and is covered by tests;
4. shows only real data, with no invented statistics or decorative progress;
5. passes `dart format`, `flutter analyze` and `flutter test`, and `npm test` if the backend changed;
6. regenerates and commits Drift and Freezed output when tables or models change.

Please open an issue to discuss anything substantial before starting on it.

---

## Licence and acknowledgements

No licence file has been added to this repository yet. Until one is, the code is not licensed for reuse, and you should ask the maintainer before using it beyond reading and evaluation.

Flashhh is built and maintained by [@iclectic](https://github.com/iclectic).

It is built with [Flutter](https://flutter.dev), [Riverpod](https://riverpod.dev), [Drift](https://drift.simonbinder.eu), [Freezed](https://pub.dev/packages/freezed), [GoRouter](https://pub.dev/packages/go_router), [Dio](https://pub.dev/packages/dio), [Express](https://expressjs.com) and [pdf-parse](https://www.npmjs.com/package/pdf-parse). The scheduling follows Piotr Woźniak's SM-2 algorithm as adapted by [Anki](https://apps.ankiweb.net). The typefaces are [Bricolage Grotesque](https://fonts.google.com/specimen/Bricolage+Grotesque) and [Figtree](https://fonts.google.com/specimen/Figtree), both under the SIL Open Font Licence.

<div align="center">
<br />
<sub>Made for people with something to learn and a date to learn it by.</sub>
</div>
