# AI-assisted card drafting

Flashhh can draft flashcards from your notes or a PDF. This document covers how that works, what leaves the device and what is checked along the way. The code is in `lib/features/ai_generation/` and `backend/src/`.

One rule runs through every part of it: **generated content is a draft until a person saves it.** Nothing the pipeline produces reaches a deck by itself.

## End to end

```mermaid
flowchart TD
    subgraph Input
        N["Paste notes or open a .txt file"]
        P["Pick a PDF"]
    end
    P --> V["DocumentImportPolicy<br/>name, extension, size"]
    N --> V
    V --> M["document_imports row<br/>metadata only"]
    P --> B["PendingDocumentBytesStore<br/>bytes in memory"]
    N --> C["chunkNotes<br/>sections of about 900 characters"]
    B --> X["POST /v1/documents/extract"]
    X --> S["Text sections"]
    C --> S
    S --> G{"POST /v1/flashcards/generate<br/>reachable?"}
    G -- "yes" --> R["Server: OpenAI if a key is set,<br/>otherwise heuristic"]
    G -- "no, or error" --> H["On-device heuristic"]
    R --> VAL["GeneratedFlashcardValidator"]
    H --> VAL
    VAL --> REV["Draft review<br/>edit, remove, keep"]
    REV -- "Save" --> D["Cards in a deck<br/>source = pdf or ai_generated"]
    D --> CLR["Pending bytes discarded,<br/>import marked saved"]
```

## Step by step

### 1. Choosing material

`DocumentImportPolicy.validateNew` runs on the device before anything else. It rejects empty names and names containing path separators or `..`, names over 255 characters, anything that is not `.pdf` or `.txt`, empty files and files over `MAX_UPLOAD_BYTES` (20 MB by default). A `document_imports` row records the name, size and status. **The file's bytes are never written to the database.** They are held in memory by `PendingDocumentBytesStore` and discarded when the drafts are saved or the import is discarded.

### 2. Getting text

- **Notes** are split on the device by `chunkNotes`. Paragraphs are packed into sections of about 900 characters, each with a reference such as `section-1`.
- **PDFs** are uploaded to `POST /v1/documents/extract`. The server holds the upload in memory (`multer` memory storage), extracts text with `pdf-parse`, and splits it the same way. If fewer than 40 characters come out, it returns a single placeholder section and sets `usedOcr: true`. That flag only marks a thin result; **no OCR is performed**, so scanned, image-only PDFs don't produce useful drafts yet.

PDF extraction needs the API. Without it the app explains that, and suggests pasting notes instead.

### 3. Drafting

You choose how many cards you want (up to `MAX_GENERATED_CARDS`, 40 by default), a difficulty (`beginner`, `intermediate` or `advanced`) and a style (`factual_recall`, `conceptual_understanding` or `mixed`). `GenerationPipeline` then calls the configured generator:

| Generator | Where | When |
| :-- | :-- | :-- |
| OpenAI chat completions | API | `OPENAI_API_KEY` is set on the server. The model defaults to `gpt-4o-mini` (`OPENAI_MODEL` changes it), with temperature 0.2 and a JSON response format. The generate route keeps at most 40 sections and 12,000 characters of source text before either generator runs |
| Server heuristic | API | The server has no key |
| On-device heuristic | Device | The API can't be reached, or returns an error |

The heuristic drafters pair a leading sentence with the sentences that support it. With the conceptual style, the question reads "Explain the idea behind: …"; with factual recall it reads "What does this note establish? …". The mixed style alternates between the two. This is useful for structured notes and noticeably weaker on dense prose. The review screen marks drafts made on the phone as *On-device draft* and everything returned by the API as *AI draft*. The API includes a `generator` field in its response, but the app doesn't read it yet, so the server's heuristic drafts are also labelled *AI draft*.

### 4. Validating

Model output is treated as untrusted input. `GeneratedFlashcardValidator`:

- rejects the whole response if it is not an object with a `flashcards` list, so free text can never be mistaken for cards;
- drops any card whose question or answer is missing, empty or not a string;
- drops questions over 500 characters and answers over 2,000;
- drops cards with an unrecognised difficulty value;
- drops duplicates, comparing questions after normalising case and spacing;
- stops accepting once the card limit is reached, and counts everything it dropped.

### 5. Reviewing and saving

The review screen lists every accepted draft in an editor, marked *AI draft* or *On-device draft*. You can rewrite either side, remove drafts and choose the target deck. Pressing save writes the cards with `source` set to `pdf` for PDF imports or `ai_generated` for notes, marks the import as saved and discards the pending bytes. Leaving the screen without saving saves nothing.

## Progress you can trust

The generating screen shows a list of steps, driven by real events from the pipeline (`GenerationStage`):

| Stage | Emitted when |
| :-- | :-- |
| `readingNotes` | Notes are being split into sections |
| `extractingPdf` | The PDF upload has started |
| `generating` | The generator has been called |
| `fallingBackOnDevice` | The configured generator failed and the device took over |

There are no percentages, timers pretending to be progress, or invented log lines. When the drafts arrive, the screen reports how many came back. This behaviour is covered by `test/unit/generation_stages_test.dart` and a widget test in `test/widget/interaction_quality_test.dart`.

## Contracts

**Generate request** (`POST /v1/flashcards/generate`):

```json
{
  "documentImportId": "uuid",
  "sections": [{ "reference": "section-1", "text": "…" }],
  "desiredCount": 12,
  "difficulty": "intermediate",
  "questionStyle": "mixed"
}
```

**Generate response:**

```json
{
  "documentImportId": "uuid",
  "flashcards": [
    { "question": "…", "answer": "…", "difficulty": "medium", "sourceReference": "section-1" }
  ],
  "generator": "openai"
}
```

`generator` is `openai` or `heuristic`. Errors use `{ "error": { "code": "…", "message": "…" } }`, and the app shows the message.

## Privacy in brief

- Pasted notes stay on the device only if the API can't be reached. When it can, the section text is sent to it, and on to OpenAI if the server has a key.
- PDFs always go to the API for extraction.
- The app never holds a provider key.

The full picture is in [privacy-and-security.md](privacy-and-security.md).

## Not built yet

- OCR for scanned PDFs.
- Authentication on the generation routes. A per-client in-memory rate limit is in place, `desiredCount` is clamped to 1–40, and generate keeps at most 40 sections and 12,000 characters of source text.
- Writing `generation_usage_records`. The table and store exist, but nothing records generations yet.
- Showing the `sourceReference` of a draft on the saved card.
- Using the response's `generator` field to tell model drafts from server-heuristic drafts on the review screen.
