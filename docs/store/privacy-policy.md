# Flashhh privacy policy

Last updated: 15 December 2026 (Europe/London).

Flashhh is a local-first study app. The hosted HTML copy of this policy is at
the GitHub Pages URL configured in `AppInfo.privacyPolicyUrl`. Replace the
contact line before a public release.

## What stays on your device

- Decks, flashcards, study sessions, quiz attempts, and insights are stored in
  an on-device SQLite database (native Drift, or SQLite WASM on web).
- Theme and onboarding preferences stay on the device.
- Optional email, Google, or Apple linking stores a local session token in the
  platform secure store. Provider buttons appear only when those sign-in
  services are configured for the build.

## What may leave the device

- PDF bytes and pasted notes leave the device only when you start a generation
  job. The API keeps them only for that job; the app does not retain PDF bytes
  after upload. If the API operator has configured an AI provider (currently
  OpenAI), the extracted or pasted text, up to 12,000 characters per job, is
  sent to that provider to draft cards. Without one, drafting happens on the
  API or on your device.
- When cloud sync is enabled and you are signed in, queued deck and card
  changes may sync to the Flashhh API over HTTPS.
- Analytics events, when enabled, never include question text, answers, emails,
  tokens, or file contents.
- Optional crash reports send scrubbed diagnostics (error type, truncated
  message), never card content or tokens.

## Your choices

- Guest mode works fully offline for decks, cards, study, cram, quizzes, and
  insights.
- You can delete decks, cards, and import metadata from the app.
- You can sign out to guest mode; cloud sync then pauses until you link an
  account again.

## Contact

privacy@flashhh.app (placeholder: update before store submission)
