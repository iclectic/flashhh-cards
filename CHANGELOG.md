# Changelog

This file records how Flashhh has changed over time. No version has been released yet: `pubspec.yaml` is still at `0.1.0+1` and the app is not in any store. So rather than version numbers, entries are grouped by the pull requests and commits that landed on `main`. The dates are commit dates.

The build was originally planned as numbered "phases". Those numbers are kept here because older commits and documents refer to them.

## Unreleased

### Redesign and interaction quality ([#13](https://github.com/iclectic/flashhh-cards/pull/13), 15 December 2026)

**Design system** ([775a019](https://github.com/iclectic/flashhh-cards/commit/775a019))
- Design tokens for colour, spacing, radius, motion and shadow, delivered through a Material 3 `ThemeExtension`.
- Bundled Bricolage Grotesque and Figtree typefaces, so the app looks the same offline.
- Light and dark themes designed separately, with eight deterministic deck hues and heatmap ramps for each theme.
- A motion system with shared curves and durations. When the operating system asks for reduced motion, movement becomes short cross-fades.

**Study experience** ([775a019](https://github.com/iclectic/flashhh-cards/commit/775a019))
- A study card with a 3D reveal, swipe-to-grade, and springs that start from the speed of your finger.
- Grade buttons labelled with the real next interval, computed by the same SM-2 code that saves the review.
- A guard against a second grade while the first is still being saved.

**Home, decks and quizzes** ([43d6669](https://github.com/iclectic/flashhh-cards/commit/43d6669), [d95f2bf](https://github.com/iclectic/flashhh-cards/commit/d95f2bf))
- A home "command centre" showing what is due, a carousel of decks, recent activity and tools.
- A deck library with layered stacks and a hero transition into deck detail, with study modes grouped together.
- Quiz exam mode: lettered choices, a question track, a timer pill, confirmation before ending early, and a full answer review at the end.
- A submit guard, so a double tap, keyboard submit and timer expiry cannot record the same answer twice.

**Insights and generation** ([ca24348](https://github.com/iclectic/flashhh-cards/commit/ca24348), [51f429c](https://github.com/iclectic/flashhh-cards/commit/51f429c))
- Insights rebuilt around an activity calendar and a retention chart that plots only days with data, with a table view.
- The generation screen reports only the stages the pipeline actually reaches, and each draft shows whether it came from the API or the device.

**Robustness and housekeeping** ([af4e182](https://github.com/iclectic/flashhh-cards/commit/af4e182), [e3166a7](https://github.com/iclectic/flashhh-cards/commit/e3166a7), [1435e46](https://github.com/iclectic/flashhh-cards/commit/1435e46))
- Layouts hardened for 200% text: the grading bar, study faces, quiz header and home activity row.
- New interaction tests. Each guard test was confirmed to fail when its guard is removed.
- Onboarding, splash and the offline banner restyled; an unused widget removed; existing tests formatted.

**Documentation** ([46bd173](https://github.com/iclectic/flashhh-cards/commit/46bd173), [acac69a](https://github.com/iclectic/flashhh-cards/commit/acac69a))
- Before and after screenshots for every main screen in both themes, and a written redesign report.
- README platform claims corrected to match the code.

### Platform groundwork ([#12](https://github.com/iclectic/flashhh-cards/pull/12), [90207c2](https://github.com/iclectic/flashhh-cards/commit/90207c2), 10 December 2026)
- An HTTP sync transport and `SyncWorker`, with `POST /v1/sync/push` and `GET /v1/sync/pull` on the API. The server store is in memory.
- Google and Apple sign-in, shown only when configured with `--dart-define`.
- Drift running on SQLite WebAssembly for web builds.
- The privacy policy prepared for hosting on GitHub Pages, and store screenshot slots added.

### Store polish ([fd979e6](https://github.com/iclectic/flashhh-cards/commit/fd979e6), 14 November 2026)
- Branded launcher icons and splash screens for Android, iOS, macOS and web.
- `CrashReporter`, with optional scrubbed crash ingest to `POST /v1/diagnostics/crash`.
- GitHub Actions CI for Flutter analysis, Flutter tests and backend tests, plus a GitHub Pages workflow for `docs/`.

### Phase 10: hardening ([ec71f2c](https://github.com/iclectic/flashhh-cards/commit/ec71f2c), 14 November 2026)
- Semantic labels on study and quiz progress, and live regions on loading views.
- Deck detail loads cards in pages of 50.
- An offline banner on import screens, using `connectivity_plus`.
- A privacy screen in Settings and a store listing checklist.

### Phase 14: advanced study ([b45c7bb](https://github.com/iclectic/flashhh-cards/commit/b45c7bb), 14 November 2026)
- Cloze cards with `{{c1::text}}` markup, reverse cards, cram mode and typed-answer study.
- Schema version 4: `flashcards.card_type` and `study_sessions.mode`.

### Phase 12: insights ([a0578ef](https://github.com/iclectic/flashhh-cards/commit/a0578ef), 13 November 2026)
- Weak tags and cards, a 28-day study calendar, daily retention and suggested next actions.

### Phase 11: quizzes ([7b83526](https://github.com/iclectic/flashhh-cards/commit/7b83526), 13 November 2026)
- Offline quizzes from a deck: multiple choice, short answer or mixed, with an optional timer.
- Schema version 3: `quiz_attempts` and `quiz_answers`. Quiz results never change SM-2 scheduling.

### Phase 9: accounts and outbox ([f66c41d](https://github.com/iclectic/flashhh-cards/commit/f66c41d), 13 November 2026)
- Email linking that upgrades the guest account in place, with session tokens in secure storage.
- Schema version 2: `sync_outbox`, filled by deck, card and account writes.

### Phases 7 and 8: AI drafting ([#3](https://github.com/iclectic/flashhh-cards/pull/3), [655f2f2](https://github.com/iclectic/flashhh-cards/commit/655f2f2), 13 November 2026)
- The Express API, with PDF text extraction and card generation (OpenAI when configured, a heuristic otherwise).
- Notes import with an on-device fallback drafter.
- Draft review: edit or remove drafts, then save them into a chosen deck.

### Phases 1 to 6: foundation and the study loop ([#2](https://github.com/iclectic/flashhh-cards/pull/2), [3bd4197](https://github.com/iclectic/flashhh-cards/commit/3bd4197), 13 November 2026)
- The Flutter project, Riverpod composition root, GoRouter, Drift schema and a local guest account.
- Deck and card management with tags, search and duplication.
- Study sessions with Again, Hard, Good and Easy grades, and the SM-2 scheduler.
- PDF selection and validation, storing metadata only.

### Initial commit ([cfe1cab](https://github.com/iclectic/flashhh-cards/commit/cfe1cab), 28 September 2026)
- An empty repository with a title.
