# Flashhh architecture

This document explains how Flashhh is put together. It describes the code as it stands on `main` and was last checked against the source in December 2026. For a shorter tour, start with the [README](../README.md#architecture).

The guiding constraint is simple: **everything that can work offline must work offline.** Decks, cards, study, quizzes and insights all run against a local SQLite database. The optional backend adds PDF text extraction, server-side drafting, crash ingest and a sync endpoint, and the app keeps working when it can't reach it.

## Contents

- [The shape of the system](#the-shape-of-the-system)
- [Layers and boundaries](#layers-and-boundaries)
- [Dependency injection with Riverpod](#dependency-injection-with-riverpod)
- [Persistence](#persistence)
- [Navigation](#navigation)
- [Networking and the backend](#networking-and-the-backend)
- [Accounts and synchronisation](#accounts-and-synchronisation)
- [Design system](#design-system)
- [Packages](#packages)
- [Decisions on record](#decisions-on-record)
- [Historical notes: the build phases](#historical-notes-the-build-phases)

## The shape of the system

```mermaid
flowchart TB
    subgraph App["Flutter app"]
        direction LR
        P["Presentation<br/>pages, widgets, AsyncNotifier controllers"]
        D["Domain<br/>Freezed models, policies, pure services"]
        DA["Data<br/>Drift repositories, Dio clients"]
        P --> D
        P --> DA
        DA --> D
    end
    DA --> DB[("SQLite<br/>native file, or WebAssembly on web")]
    DA --> SS[("Platform secure storage")]
    DA -- "HTTPS" --> API["Flashhh API<br/>Express 5 on Node.js"]
    API -. "only with OPENAI_API_KEY" .-> OAI["OpenAI chat completions"]
```

| Runs on the device | Runs on the API |
| :-- | :-- |
| Decks, cards, study, quizzes, insights, settings | PDF text extraction with `pdf-parse` |
| Document name, type and size checks before upload | Card drafting through OpenAI or a heuristic |
| Validation of every generated draft | Crash log ingest (logged, not stored) |
| On-device drafting from notes | Sync push and pull (held in memory) |
| Session tokens in secure storage | |

## Layers and boundaries

Code is grouped by feature under `lib/features/`. Inside a feature, `domain`, `data` and `presentation` folders exist only where the feature has something real to put in them.

**Domain** code is plain Dart. It holds Freezed models, validators and the logic that matters most: `Sm2Scheduler`, `DuePolicy`, `StreakCalculator`, `ClozeParser`, `IntervalPreview`, `QuizQuestionBuilder`, `QuizAnswerGrader`, `GeneratedFlashcardValidator` and `GenerationPipeline`. It imports neither Flutter widgets nor Drift, so it can be unit tested without a device or a database.

**Data** code implements the repository interfaces declared in the domain. `DriftDeckRepository`, `DriftFlashcardRepository`, `DriftStudyRepository`, `DriftQuizRepository` and `DriftSyncOutboxRepository` own every SQL query. `HttpAiFlashcardGenerator`, `HttpDocumentTextExtractor` and `HttpSyncTransport` own every network call. Repository interfaces use domain types only, so nothing above this layer knows SQLite exists.

**Presentation** code holds pages and Riverpod controllers. Controllers turn user intent into repository and domain calls, and expose immutable state for widgets to render. For example, `StudySessionController` loads a queue, tracks the reveal and typed-answer state, and calls `StudyRepository.gradeCard`. It never computes an interval itself.

Two separations are worth calling out:

- **Scheduling is independent of the interface.** The only code that writes `easeFactorMillis`, `intervalDays`, `repetitions`, `lapses` and `nextReviewAt` is `DriftStudyRepository.gradeCard`, which calls `Sm2Scheduler` inside a database transaction. Cram sessions take a different branch and leave those fields untouched.
- **Quizzes and reviews never mix.** Quiz answers go to `quiz_answers` through `DriftQuizRepository`, and nothing in the quiz feature calls the scheduler. The two histories meet only in `InsightsReader`, which reads both.

## Dependency injection with Riverpod

`lib/app/dependencies.dart` is the composition root. Every long-lived service (the database, clock, ID generator, logger, API client, repositories, generators, sync worker and auth service) is a hand-written `Provider`. Screens use `AsyncNotifierProvider` controllers, several of them `autoDispose` and `family` so that state belongs to one deck, session or attempt.

```mermaid
flowchart LR
    CFG["appConfigProvider"] --> DIO["dioProvider"] --> API["apiClientProvider"]
    DB["appDatabaseProvider"] --> REPO["deck, card, study,<br/>quiz and outbox repositories"]
    CLK["clockProvider"] --> REPO
    IDS["idGeneratorProvider"] --> REPO
    API --> GEN["generationPipelineProvider"]
    REPO --> CTRL["page controllers"]
    GEN --> CTRL
    API --> SYNC["syncWorkerProvider"]
    REPO --> SYNC
```

Because the whole graph hangs off a handful of root providers, tests override just those. `test/support/pump_app.dart` replaces the database with in-memory SQLite, the clock with a fixed time, IDs with a sequence and analytics with a no-op. The rest of the real graph then runs unchanged.

Providers are written by hand rather than with `riverpod_generator`. That was a deliberate choice, made so the dependency graph stays readable alongside the Drift and Freezed generators that already run.

## Persistence

`AppDatabase` (`lib/core/storage/database/`) is a Drift database at **schema version 4**. On native platforms it opens a file in the application support directory. On the web, `DriftWebOptions` loads `web/sqlite3.wasm` and `web/drift_worker.js`.

| Table | Holds |
| :-- | :-- |
| `users` | The local account: guest, or linked by email, Google or Apple |
| `decks` | Name, description, owner, timestamps, soft-delete marker |
| `flashcards` | Question, answer, card type, difficulty, source, SM-2 fields, soft-delete marker |
| `flashcard_tags` | Up to eight normalised tags per card |
| `study_sessions` | One sitting, its mode (`review` or `cram`) and grade counts |
| `review_results` | One graded recall, with previous and new interval and time taken |
| `quiz_attempts`, `quiz_answers` | One exam sitting and each scored answer |
| `document_imports` | Import metadata: name, size, hash, status. **Never the file** |
| `generation_usage_records` | Per-generation counts, sizes, token usage and failures. The table and its store exist, but the pipeline does not write to them yet |
| `app_preferences` | Theme, onboarding and similar settings |
| `sync_outbox_entries` | Pending upserts and deletes awaiting push |

Indexes cover the hot paths: cards by deck and by due date, reviews by time and by card, quiz attempts by start time and deck, and outbox entries by creation time and entity.

**Integrity.** Migrations are additive (`createTable` and `addColumn` only), so upgrading never drops data. Multi-row writes such as grading, recording a quiz answer and deleting a deck with its cards run inside transactions. Deletes are soft (`deletedAt`), and card counts are computed from living rows. Identifiers are UUID v4, and stored timestamps are UTC. "Today", streaks and calendars use the device's local date.

**Conventions.** Ease is stored as integer thousandths (`easeFactorMillis`, 2500 meaning 2.5) to avoid floating-point drift. Enums are stored by `.name` in SQLite (`aiGenerated`) and in snake case on the wire (`ai_generated`). JSON uses camel case.

Generated code (`*.g.dart`, `*.freezed.dart`) is committed. Regenerate it with `dart run build_runner build --delete-conflicting-outputs` after changing a table or model.

## Navigation

GoRouter routes are declared in `lib/app/router/`. The redirect is the pure function `redirectFor`. While onboarding state is loading it sends you to `/splash`. Until onboarding is complete it sends you to `/onboarding`. After that, it moves you on from either to `/`. Because it is pure, it is unit tested directly in `test/unit/redirect_test.dart`.

| Route | Screen |
| :-- | :-- |
| `/splash`, `/onboarding`, `/` | Start-up, first run, home |
| `/decks`, `/decks/new`, `/decks/:deckId`, `/decks/:deckId/edit` | Deck library, form and detail |
| `/decks/:deckId/cards/new`, `/decks/:deckId/cards/:cardId/edit` | Card editor |
| `/study`, `/study/:deckId` | Study. Query `mode=cram` for cram and `typed=1` for typed answers |
| `/quiz`, `/quiz?deckId=…`, `/quiz/:attemptId` | Quiz setup, history and the exam itself |
| `/import`, `/import/notes`, `/import/:importId/review` | PDF import, notes import, draft review |
| `/insights` | Insights |
| `/settings`, `/settings/privacy` | Settings and the bundled privacy policy |

Page transitions are defined once in `lib/app/theme/flash_page_transitions.dart`.

## Networking and the backend

`ApiClient` wraps a single Dio instance with a 15-second connect timeout. `dio_exception_mapper.dart` turns transport errors into `AppException` subclasses with messages fit for people. `AppConfig` validates every URL at start-up. Staging and production require HTTPS, URLs may not contain credentials, and plain HTTP is accepted only for `localhost` and `127.0.0.1` in development.

The backend (`backend/src/server.js`) is a single Express 5 application:

| Method and path | Behaviour |
| :-- | :-- |
| `GET /health` | Liveness, and whether an OpenAI key is configured |
| `POST /v1/documents/extract` | Multipart PDF upload held in memory by `multer`. Text is extracted with `pdf-parse` and split into sections of about 900 characters. If fewer than 40 characters come out, a placeholder section is returned with `usedOcr: true`. That flag marks a thin result; **no OCR is performed** |
| `POST /v1/flashcards/generate` | Sections plus count, difficulty and style in, `{ flashcards: [...] }` and the generator name out. `desiredCount` is clamped to 1–40, and the source is capped at 40 sections and 12,000 characters |
| `POST /v1/diagnostics/crash` | Logs a truncated error type and message as one JSON line and returns 204 |
| `POST /v1/sync/push`, `GET /v1/sync/pull` | Need a bearer token and an `X-Flashhh-User-Id` header. Entries are kept in memory, per user, up to 200 per push |

Generation routes have a per-client in-memory rate limit, a generate input cap and no authentication, and the sync routes check only that a token is present. See [privacy-and-security.md](privacy-and-security.md) before deploying the API anywhere public.

The generation pipeline is described in [ai-generation.md](ai-generation.md).

## Accounts and synchronisation

Flashhh opens on a local guest account, seeded on first launch. Linking an email, or signing in with Google or Apple when configured, upgrades **that same row** in place, so no data moves and nothing is lost. `LocalAuthService` then mints a session on the device and stores it with `flutter_secure_storage`. There is no server-side account service yet. The Google and Apple buttons use the platform SDKs to obtain a name and email, and are hidden unless `GOOGLE_SIGN_IN_CLIENT_ID` or `APPLE_SIGN_IN_ENABLED` is set.

Every deck, card and account write also enqueues a `sync_outbox_entries` row. When you press **Sync now** in Settings, `SyncWorker.runOnce` takes up to 100 pending rows and pushes them with `HttpSyncTransport`, then marks accepted rows as processed. Failures are recorded on the row and retried on the next run. It does nothing when there is no session or when `CLOUD_SYNC_ENABLED` is false. The transport implements `pull`, but the app does not call it yet.

## Design system

Tokens live in `lib/app/theme/`: `app_colors.dart` (palette, deck hues, the `FlashhhColors` theme extension, shadows), `app_typography.dart`, `app_spacing.dart`, `app_radius.dart` and `app_motion.dart` (curves, durations and the reduced-motion check). Shared building blocks such as `Pressable`, `Entrance`, `AnimatedNumber`, `ProgressRing`, `DeckStack` and the empty, error and loading views live in `lib/core/widgets/`. The reasoning behind the visual and motion choices is written up in [redesign/README.md](redesign/README.md).

## Packages

| Package | Why it is here |
| :-- | :-- |
| `flutter_riverpod` | State management and dependency injection |
| `go_router` | Declarative routes and a testable redirect |
| `drift`, `drift_flutter`, `path_provider` | Typed SQLite with migrations and reactive queries |
| `freezed_annotation`, `json_annotation` | Immutable models and JSON |
| `uuid` | Identifiers that can be created offline |
| `dio` | HTTP with timeouts and one place to map failures |
| `flutter_secure_storage` | Session tokens |
| `file_picker` | Choosing PDFs and text files |
| `connectivity_plus` | The offline banner on import screens |
| `url_launcher` | Opening the hosted privacy policy |
| `google_sign_in`, `sign_in_with_apple` | Optional social linking |
| `build_runner`, `drift_dev`, `freezed`, `json_serializable` | Code generation (development only) |
| `mocktail`, `flutter_secure_storage_platform_interface` | Test doubles (development only) |

The backend depends on `express`, `multer` and `pdf-parse`, and uses Node's built-in `fetch` and test runner.

## Decisions on record

These were written down when the foundation was laid and still hold:

- Feature-first layout, with layers only where needed.
- Riverpod as the composition root, with providers written by hand.
- Repository interfaces free of Drift types, so a remote implementation can sit beside the local one.
- Authentication must never block someone from creating a deck; the guest account is permanent until linked.
- UUID v4 identifiers, UTC storage and local-calendar "today".
- Soft deletes, so deletions can be synchronised.
- SM-2 rather than FSRS. Moving to FSRS later would be a schema migration.
- The client never holds an AI provider key.
- Generated drafts are never saved without a person's approval.

## Historical notes: the build phases

Flashhh was built in numbered phases between September and December 2026. The phase numbers still appear in commit messages, so here is what each one delivered. The [changelog](../CHANGELOG.md) links each phase to its commit.

<details>
<summary>Phase summary</summary>

| Phase | Delivered |
| :-- | :-- |
| 1 | Project foundation, database, guest account, onboarding, theme settings |
| 2 | Deck creation, renaming and deletion |
| 3 | Card creation, editing, duplication, deletion, search and tags |
| 4 and 5 | Study sessions and the SM-2 scheduler |
| 6 | PDF selection and validation, metadata only |
| 7 and 8 | The API, notes import, the generation pipeline and draft review |
| 9 | Email linking and the sync outbox |
| 10 | Accessibility labels, pagination, the offline banner and the privacy screen |
| 11 | Quizzes with stored results |
| 12 | Insights |
| 13 | Notes import polish, which was largely absorbed into phases 7 and 8 |
| 14 | Cloze, reverse, cram and typed-answer study |

Later work (store polish, platform groundwork and the redesign) was not numbered.

</details>

### Corrections to earlier versions of this document

Earlier revisions said that the API performs OCR on image-only PDFs, that generation routes have authentication, rate limits and usage accounting on the server, and that no scheduler writes the SM-2 fields. None of these matches the current code. OCR is not implemented, the server has no authentication or usage accounting (the device has a `generation_usage_records` table and store, but nothing writes to them yet), extract and generate share a per-client in-memory rate limit, generate also caps source text, and `DriftStudyRepository` has applied SM-2 since phase 5.
