# Privacy and security

This document describes what Flashhh does with your data today, as the code stands. It is written for engineers and reviewers. The user-facing policy is [store/privacy-policy.md](store/privacy-policy.md).

Flashhh makes no claims of regulatory compliance or certification, and none should be inferred from this document.

## Principles

1. Study data lives on the device and works without a network.
2. Anything sent off the device is sent because you started an action that needs it.
3. The app never holds a credential for a third-party service.
4. Generated content is untrusted until a person approves it.
5. Diagnostics and analytics never carry study content.

## Data flows

```mermaid
flowchart LR
    subgraph Device
        DB[("SQLite<br/>decks, cards, reviews,<br/>quizzes, preferences, outbox")]
        SEC[("Secure storage<br/>session tokens")]
        MEM["Memory only<br/>pending PDF bytes"]
    end
    subgraph API["Flashhh API"]
        EXT["extract"]
        GEN["generate"]
        SYNC["sync<br/>(in memory)"]
        CR["crash log"]
    end
    OAI["OpenAI"]
    MEM -- "PDF import" --> EXT
    DB -- "notes text, when the API is reachable" --> GEN
    GEN -- "only if the server has a key" --> OAI
    DB -- "Sync now" --> SYNC
    DB -- "only if CRASH_INGEST_URL is set" --> CR
```

| Data | Stored where | Leaves the device when |
| :-- | :-- | :-- |
| Decks, cards, tags | SQLite | You press **Sync now** with a linked account |
| Reviews, sessions, quiz attempts | SQLite | Never |
| Preferences (theme, onboarding) | SQLite | Never |
| Pasted notes | Memory during drafting, then as saved cards | Drafting, if the API is reachable |
| PDF bytes | Memory only, never SQLite | PDF import (always uses the API) |
| Import metadata (name, size, hash, status) | SQLite | Never |
| Account name and email | SQLite | **Sync now**, as part of the outbox |
| Session tokens | Platform secure storage | **Sync now**, as a bearer token |
| Crash diagnostics | Not stored | Only if `CRASH_INGEST_URL` is configured |
| Analytics events | Debug log only | Never |

## Safeguards in the app

**Transport.** `AppConfig` validates every configured URL at start-up. In `staging` and `production`, `API_BASE_URL`, `CRASH_INGEST_URL` and `PRIVACY_POLICY_URL` must be HTTPS. Plain HTTP is accepted only for `localhost` and `127.0.0.1` in `development`. A URL that contains a user name or password is rejected in every environment. These rules are covered by `test/unit/app_config_test.dart`.

**No embedded keys.** The OpenAI key exists only in the server's environment. The app has no runtime secrets; all configuration is set at compile time with `--dart-define`, and none of those values is a credential.

**Documents.** Imports are checked for file name, extension and size before upload. Bytes are kept in memory and discarded when drafts are saved or the import is discarded. Only metadata reaches the database.

**Generated content.** `GeneratedFlashcardValidator` treats model output as untrusted. Malformed payloads are rejected outright; malformed, oversized, duplicate or over-limit cards are dropped. Drafts are saved only by an explicit action on the review screen.

**Tokens.** Session tokens are written with `flutter_secure_storage` (Keychain on Apple platforms, Keystore-backed storage on Android), never to SQLite or preferences. Signing out to guest clears them.

**Crash reports.** `scrubCrashText` replaces email addresses and bearer tokens and truncates messages to 240 characters before anything is sent. Reporting failures are swallowed so they can't crash the app. The server writes the truncated error type and message to its log and stores nothing.

**Analytics.** Events are defined in `AnalyticsEvent` and carry no question, answer, email, token or file content. In debug builds they go to the local log. In release builds the analytics client does nothing.

**Local integrity.** Multi-row writes use database transactions, migrations only add tables and columns, and deletes are soft. See [architecture.md](architecture.md#persistence).

## Known gaps

These are real limitations of the current code. Be clear about them before deploying the API or describing the app to others.

- **Account linking is not authentication.** Email addresses are not verified. Session tokens are random values minted on the device. Google and Apple sign-in obtain a name and email from the platform SDK, but no token is checked by a server.
- **The sync API trusts its callers.** `POST /v1/sync/push` and `GET /v1/sync/pull` accept any non-empty bearer token, together with a user ID header. Anyone who can reach the server can read or write any user's entries. The store is in memory and is lost on restart.
- **Generation routes are open.** `/v1/documents/extract` and `/v1/flashcards/generate` have a per-client in-memory rate limit. Generate also clamps `desiredCount` to 1–40 and keeps at most 40 sections and 12,000 characters of source text. There is still no authentication, so a public deployment with an OpenAI key can be abused up to those limits.
- **No encryption at rest beyond the platform's.** The SQLite file is protected by the operating system's app sandbox and device encryption, not by Flashhh.
- **Third-party processing.** If the server has an OpenAI key, up to 12,000 characters of your source material are sent to OpenAI for each generation. The user-facing privacy policy should say so before any public release.
- **Hosted policy.** The most recent GitHub Pages deployment run failed, so the hosted policy URL may not be live. The app bundles its own copy.

Treat the backend as a development service until these gaps are closed. The [roadmap](product-roadmap.md) lists the work.

## Reporting a vulnerability

There is no dedicated security contact yet. Please open a GitHub issue that describes the affected area without including exploit details, and ask the maintainer for a private channel.
