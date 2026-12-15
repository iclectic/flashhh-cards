# Testing and quality

Flashhh has three automated suites and a screenshot harness. All of them run without a device, an emulator or a network connection.

## Running the checks

From the repository root:

```bash
dart format --output=none --set-exit-if-changed lib test tool
```

```bash
flutter analyze
```

```bash
flutter test
```

For the backend:

```bash
cd backend && npm ci && npm test
```

### Results at the time of writing

These were run in December 2026 on Flutter 3.47.9 and Dart 3.13.7, against the code described in the README:

| Check | Result |
| :-- | :-- |
| `flutter test` | 101 tests, all passed |
| `npm test` (backend) | 4 tests, all passed |
| `flutter analyze` | 1 informational lint (`prefer_const_constructors` in `drift_quiz_repository.dart`), no warnings or errors |
| `flutter build web` | Compiled successfully. Not checked in a browser |

Run the commands yourself for the current picture. Test coverage is not measured, so no coverage figure is given.

## Continuous integration

[`.github/workflows/ci.yml`](../.github/workflows/ci.yml) runs on pushes to `main` and on every pull request. It has two jobs:

- **Flutter analyze & test**: `flutter pub get`, `flutter analyze --no-fatal-infos` and `flutter test` on the latest stable Flutter.
- **Backend tests**: `npm ci` and `npm test` on Node.js 22.

CI does not build any platform binaries or check formatting. A second workflow, [`pages.yml`](../.github/workflows/pages.yml), deploys `docs/` to GitHub Pages.

## How the tests are built

The app's dependency graph is built entirely from Riverpod providers, so tests swap out only the edges:

- `test/support/pump_app.dart` starts the real `FlashhhApp` with an in-memory SQLite database, a fixed clock (15 June 2026, 12:00 UTC), sequential IDs and no-op analytics.
- `test/support/fakes.dart` provides `MemorySecureStore`, `FakeClock`, `SequentialIdGenerator` and `RecordingLogger`.
- Collaborators are replaced with small hand-written fakes rather than mocks. `mocktail` is declared as a development dependency, but the current suites don't use it.

Because the database is real SQLite, repository and journey tests exercise the actual SQL, transactions and indexes rather than a mock.

## What is covered

### Unit tests (`test/unit/`, 25 files)

| Area | Files |
| :-- | :-- |
| Scheduling and study | `sm2_scheduler_test`, `study_policy_test`, `study_repository_test`, `cram_mode_test`, `cloze_and_study_face_test`, `interaction_domain_test` |
| Quizzes | `quiz_builder_test`, `quiz_repository_test` |
| AI drafting | `heuristic_generator_test`, `generation_stages_test`, `validators_test` |
| Insights | `insights_reader_test` |
| Persistence | `persistence_test`, `deck_cards_pagination_test` |
| Accounts and sync | `account_auth_test`, `secure_store_test`, `sync_outbox_test`, `sync_worker_test` |
| Platform and configuration | `app_config_test`, `api_client_test`, `app_failure_test`, `connectivity_and_crash_test`, `analytics_test`, `redirect_test` |
| Design | `theme_contrast_test` |

### Widget tests (`test/widget/`, 13 files)

Most of these are journeys that drive the app the way a person would: tapping, typing and navigating through GoRouter.

- **Journeys:** first launch and onboarding, decks, cards, study, advanced study (cloze, reverse, cram and typed answers), quizzes, PDF import, notes drafting, insights and account settings.
- **Hardening:** the bundled privacy policy screen and the offline banner on import. Pagination is covered at unit level in `deck_cards_pagination_test`.
- **Interaction quality** (`interaction_quality_test.dart`):
  - one review from a rapid double tap and from overlapping grade calls;
  - keyboard grading, and interrupting the flip mid-animation;
  - swipe thresholds and spring-back;
  - reduced motion;
  - no correctness shown before quiz results, and no double quiz submission;
  - real generation stages, with no auto-save;
  - accessible heatmap cells;
  - a retention chart that plots only days with data;
  - wide layouts, and small phones at 200% text.

The duplicate-tap tests for study and quizzes were each checked by removing the guard and confirming that the test then fails.

### Backend tests (`backend/test/`)

Run with Node's built-in test runner:

- `heuristic.test.js`: section splitting and heuristic drafting;
- `crash_ingest.test.js`: the diagnostics endpoint;
- `sync.test.js`: push and pull round trips, and rejecting requests without a bearer token.

## Screenshot harness

`tool/screenshots/capture_test.dart` seeds realistic data through the real repositories, drives the router and writes a PNG of each main screen in light and dark themes. It lives outside `test/`, so `flutter test` does not run it.

```bash
flutter test tool/screenshots/capture_test.dart --dart-define=SHOT_DIR=$PWD/build/shots
```

The images in `docs/redesign/` and the README were produced this way.

## Not covered yet

- Integration tests on real devices or browsers (there is no `integration_test/` directory).
- Database migration tests from older schema versions.
- Automated screen reader checks beyond semantic labels. A manual TalkBack and VoiceOver pass is still outstanding.
- Performance benchmarks.
