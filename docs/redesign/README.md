# Flashhh redesign: engineering report

Branch `claude/brave-bell-cc6gus`, nine commits on top of `90207c2`. Nothing is pushed or deployed. Data model, migrations, SM-2 scheduling, quiz scoring, generation validation and the backend are all unchanged.

Before and after: `before/` and `after/` (13 screens × light and dark, 390×844 @2x). The comparison sheets are `compare-light-1.png`, `compare-light-2.png`, `compare-dark-1.png` and `compare-dark-2.png`.

## 1. Emil Kowalski skills

The skills came from `emilkowalski/skills`, cloned read-only for reference. They are not vendored into this repo.

| Used, read in full | How it shaped the work |
|---|---|
| `emil-design-eng` | Curves (`easeOut` 0.23,1,0.32,1; `easeInOut`; `drawer`), UI under 300 ms, press scale 0.97, exits faster than entrances, no animation on keyboard actions, one entrance per container. |
| `gestures` | Card drag tracks 1:1 and rubber-bands before reveal. Release springs are seeded with gesture velocity; distance or velocity commits. |
| `interrupt-ui` | Every motion is interruptible, and grades are accepted mid-flip. State changes on tap, never after an animation. |
| `choreograph` | The card rise, the exit direction per grade, and the summary sequence (ring, then check, then confetti). |
| `apple-design` | Springs in damping-ratio/response terms, critically damped unless a gesture supplied momentum. |
| `review-animations` (STANDARDS) | Used as the checklist for every animated element. |
| `mobile-native` | Haptics only on causal events; native page transitions on iOS and macOS. |
| `ui-cheatsheet.md`, `performance-cheatsheet.md`, `animation-performance` | Tabular figures, tight display tracking, and transform/opacity-only animation. Painters repaint only on value change. |

These were present but not used: `animate`, `animate-expo` (Expo/React), `improve-animations`, `remove-animations`, `break-ui`, `prototype`, `fix-layout-shift`, `animation-vocabulary`, `learn-taste`, `find-animation-opportunities`, `write-swift`, `pick-ui-library`, `ask-sonner`, `ask-emil`. Most target web, React or Swift. None were unavailable. The repo's `dataviz` skill guided the charts.

## 2. Weaknesses found in the original UI

- Home had five unlabeled header icons and three equal-weight outlined buttons, with no single primary action.
- The study card was a flat grey box. Grade buttons had no identity and showed no intervals.
- The study summary was a plain list. The calendar strip and retention bars had no axis or legend.
- Quiz answers had no letter keys and a weak selected state.
- Generation showed an indefinite spinner and said nothing about what was happening.
- **Bug: double grading.** A double tap could grade a study card twice. The controller had no in-flight guard.
- **Bug: double quiz submit.** The same race existed between quiz submit, Enter and the countdown timer.
- **Stale copy.** Onboarding said document import was still to come, though it already exists.

## 3. Direction and design system

The direction is calm, tactile paper over ink, with teal as the action colour and one warm "spark" for streaks and achievement.

- **Tokens** live in `lib/app/theme/`:
  - `FlashhhColors` ThemeExtension: surfaces, ink, grade hues, a five-step heatmap ramp, card faces. Light and dark are each tuned by hand, and dark is not an automatic inversion.
  - `DeckHue`: eight hues assigned by a stable FNV-1a hash of the deck id, so no schema change was needed. The values are pinned by a test.
  - `AppRadius`, `AppSpacing`, `AppBreakpoints`, and `AppShadows.level`.
- **Type:** Bricolage Grotesque for display and Figtree for body, both bundled under the OFL licence, so they work offline. `AppTypography.cardText` sizes card text by its length.
- **Motion** (`AppMotion`): durations, curves and springs; `reduced(context)` and `of(context, d)` (120 ms fades when reduced motion is on); `rubberBand`.
- **Pages:** `FlashPageTransitionsBuilder` (slide plus fade, fade-only when reduced); Cupertino on iOS and macOS.

## 4. Screens

- **Home ("command centre"):**
  - A focus card with a ring for the real due count and one primary action, then vitals.
  - Then a deck carousel, a 28-day activity card, the top insight, and tools.
  - Above 640 px, the focus card and vitals sit side by side.
- **Deck library:** a searchable grid of layered stacks. Layer count comes from the real card count, and the progress ring shows cards reviewed at least once. Hovering fans the stack, and a Hero carries it into deck detail.
- **Deck detail:**
  - A hero stack, one primary "Study deck" action, and three mode tiles.
  - Cards show their real schedule state (New / Due / Due in N), type and tags.
  - "Add card" lives in the Cards header, because the FAB covered the menu of the only card on short screens.
- **Study (signatures 1 and 2):**
  - A 3D flip is driven by an interruptible spring. Only the answer face is built after reveal.
  - Dragging grades the card: right is Good, left is Again. The commit uses distance or a velocity over 800 px/s. Before reveal, the card rubber-bands.
  - Each grade exits in its own direction; keyboard grading swaps instantly.
  - The grade bar shows the interval `Sm2Scheduler` would actually set (`IntervalPreview`, read-only). In cram mode it shows no interval.
- **Session summary (signature 6):**
  - A check-draw badge, with confetti only when something was reviewed.
  - Cards reviewed, recall rate ((Good+Easy)/reviewed), real study time, and the grade distribution.
- **Exam mode (signature 7):**
  - A per-question track records progress only, never correctness.
  - Choices are lettered A–D, with A–D, 1–6 and Enter on the keyboard.
  - A countdown pill changes tone in the last minute and ten seconds. It announces minute steps and the 30 s and 10 s marks, not every second.
  - Ending early asks first. Results include an answer review.
- **Insights (signature 5):**
  - A weekday-row heatmap with a Less→More legend and a streak chip.
  - Retention is a single-series bar chart. The headline is the pooled rate (successes / graded), not an average of daily percentages. A day with no data shows a baseline marker, not 0%. There is tap/hover detail, per-bar semantics and a list view.
  - Weak tags are shown as labelled accuracy bars.
- **Generation (signature 4):** `GenerationPipeline` reports four observable points through an optional `onStage` callback:
  - Steps: reading notes, sending a PDF for extraction, calling the generator, and falling back to on-device.
  - The UI shows four steps with a plain spinner, never percentages. It then reports the real outcome: drafts written and where, kept versus dropped by validation, and "Nothing is saved until you approve".
  - Each draft is labelled "AI draft" or "On-device draft".
- **Onboarding, splash, offline banner:**
  - Brand mark and page dots; slides on the drawer curve.
  - The offline banner now reads as information, not an error.
  - The onboarding copy was corrected.

## 5. Accessibility

- **Semantics:** every custom control has a label, including grade buttons with their spoken interval, heatmap cells, chart bars and pipeline steps. Selected and checked states are exposed, and live regions are used for the timer and active steps.
- **Keyboard:** every pressable is focusable with Enter/Space and shows a focus ring. Study has Space/Enter to reveal and 1–4 to grade (ignored before reveal). Quiz has A–D and Enter.
- **Colour:** never the only carrier. Grades have icons and labels, and charts have text equivalents.
- **Reduced motion:** opacity only, with no 3D rotation; this is tested.
- **Text scaling:** 200% on a 360×640 phone is tested for study, home, deck detail, quiz setup and exam. The test found and fixed seven overflows; the grade bar now drops to a 2×2 grid.

## 6. Architecture

- Presentation-only changes, except for three targeted logic fixes:
  - an in-flight guard in `StudySessionController.grade`;
  - an in-flight guard in `QuizSessionController.submitCurrent` and `finish`;
  - the additive `onStage` callback and `generatesOnDevice` on `GenerationPipeline`.
- `generationProgressProvider` (autoDispose family) carries stages to the loading view.
- No dependencies were added. No routes, tables or migrations changed.

## 7. Performance

| Target | Status |
|---|---|
| Animate only transform and opacity | Done by construction. Painters (ring, bar, grid, confetti) repaint on value change only. |
| No layout thrash in lists | Lists stay lazy. Entrances run once per container, never staggered per item. |
| 60/120 fps on device | **Not measured.** No device or DevTools profiling was possible in this headless environment. Profile `flutter run --profile` on a mid-range Android phone before release. |

## 8. Tests

The suite grew from 73 to 101 tests, and all pass. `flutter analyze` reports one info, which was already there before this work (`drift_quiz_repository.dart:90`).

**New tests:**
- `test/unit/interaction_domain_test.dart`: interval preview matches the scheduler for four card states without mutating the card; labels; pinned deck hues; cloze segments.
- `test/unit/generation_stages_test.dart`: stage order for notes, fallback and PDF, and no generation for empty notes.
- `test/widget/interaction_quality_test.dart` (14 tests):
  - Study: overlapping grade calls record one review, keyboard gating, grading mid-flip, drag to grade, short drag springs back, reduced motion without rotation.
  - Exam: answers stay unmarked, and a double submit records once.
  - Drafts show real stages and are not saved until approved.
  - Heatmap and retention-chart semantics and truthfulness.
  - The wide home layout, and two 200% text journeys.

**Guard tests fail without their fix:** with the study grade guard or the quiz submit guard removed, the overlapping-grade and double-submit tests fail.

**Existing tests that changed:**
- The quiz journey enters through the labelled "Take a quiz" button instead of the old header icon.
- The card journey waits for the list to reload after duplicating.

## 9. README and docs check (verified against source)

The README said cloud sync, Google/Apple auth and web were still to come. Commit `90207c2` already added them; the README is corrected:

- **Sync:** `HttpSyncTransport` push runs when an account is linked (`CLOUD_SYNC_ENABLED`, on by default). `pull()` is implemented, but nothing in the app calls it.
- **Google/Apple sign-in:** gated by `GOOGLE_SIGN_IN_CLIENT_ID` and `APPLE_SIGN_IN_ENABLED`.
- **Web:** the database opens through Drift's SQLite WASM worker.

## 10. Limitations

- Nothing was run on a device or in a browser. Screenshots come from a headless test harness, and web, iOS and desktop rendering of the redesign are unverified.
- Haptics and native page transitions were not felt on hardware.
- The quiz countdown is pre-existing and still mixes `DateTime.now()` with the injected clock. The redesign did not change timing.
- Reviewing a weak tag still opens the general study queue (pre-existing behaviour).
- The draft editor list is unkeyed (pre-existing). Removing a draft while another field has focus can show stale field text until the next rebuild.
- Settings, privacy and the card/deck forms are restyled through the theme only, not individually redesigned.
