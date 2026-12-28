# PDF → Study Deck: Flutter Learning App — Full Phase Plan

> **How to use this file (for the human):** put it in the project root as `PLAN.md` (or `docs/PLAN.md`). In your IDE agent, start with the *Kickoff prompt* at the bottom, then work **one phase at a time**. After each phase, run the phase's acceptance checks before moving on.
>
> **How to use this file (for the AI agent):** this document is the source of truth. Implement exactly one phase per request, keep the architecture and naming below, write tests where the spec says so, and never add a backend or network dependency.

---

## 1. Product summary

**Name (working):** DeckLearn (rename freely).

**One sentence:** The user imports a vocabulary PDF; the app reads its structure on the phone, turns it into a complete course (flashcards, quizzes, daily study plan, progress stats) and stores everything locally.

**First deck / test document:** `german_A1_vocabulary_by_topic.pdf` — 149 pages, 20 categories, roughly 2,000 entries, columns German / Plural / Pronunciation / Nepali pronunciation / English. The app must NOT be hard-coded to German: German is simply the first deck.

**Primary user:** a self-learner (the developer) learning German A1 in 30 days. Later: anyone with a similarly structured PDF.

### Goals
1. Import a PDF with tables and build a full course automatically.
2. Spaced-repetition flashcards (SM-2).
3. Quizzes: MCQ, typing, article (der/die/das), plural, mixed test.
4. A daily study plan (default 30 days) that divides topics, inserts review days, and tracks completion.
5. Detailed statistics: words learned, repetitions, quizzes taken, MCQs answered, accuracy, time, streaks, weak words.
6. Works fully offline, on-device. Backup/restore through a local file.

### Non-goals (do NOT build)
- No backend, no accounts, no cloud sync, no analytics SDKs, no ads.
- No AI/LLM calls and no network calls of any kind (the PDF never leaves the phone).
- No OCR in v1: scanned PDFs are detected and rejected with a clear message.
- No CSV import in v1 (PDF is the only importer; keep the importer behind an interface so more can be added later).

---

## 2. Technical decisions

| Area | Decision |
| --- | --- |
| Framework | Flutter (stable channel), Dart 3, null safety, `flutter_lints` |
| Platforms | Android first (min SDK per Flutter default); iOS must compile but is secondary |
| State management | Riverpod (`flutter_riverpod`, use `riverpod_annotation` only if the team wants codegen) |
| Navigation | `go_router` |
| Local DB | Drift (SQLite) with migrations and generated DAOs |
| PDF reading | A Dart/Flutter PDF package that exposes **text with positions** (word/line bounding boxes). Candidate: `syncfusion_flutter_pdf` (`PdfTextExtractor.extractTextLines`, word bounds). Check its licence terms before use; if unsuitable, a pdfium-based package that exposes text fragment rectangles is an alternative. **Wrap whichever is chosen behind `PdfTextSource` (see §6) so it can be swapped.** |
| File picking | `file_picker` |
| Audio | `flutter_tts` (German locale `de-DE`) |
| Notifications | `flutter_local_notifications` (+ `timezone` package) |
| Charts | `fl_chart` |
| Backup/share | `path_provider`, `share_plus` |
| Fonts | Bundle **Noto Sans Devanagari** and a clean Latin font so Nepali text renders consistently |
| Tests | `flutter_test`, plain Dart unit tests for domain logic, golden/widget tests for key screens |

> Verify every package's current version, platform support and licence on pub.dev before adding it. Pin versions in `pubspec.yaml`.

### Architecture

Feature-first folders, with a strict layering rule: **`domain/` is plain Dart with no Flutter or Drift imports** (so it is fast to unit-test).

```text
lib/
  main.dart
  app/                # MaterialApp, router, theme, providers bootstrap
  core/               # utils, clock, result/error types, constants
  data/
    db/               # Drift database, tables, DAOs, migrations
    repositories/     # DeckRepository, CardRepository, StatsRepository, SettingsRepository
  domain/
    models/           # Deck, Topic, Section, Item, CardState, ReviewEvent, ...
    scheduler/        # sm2_scheduler.dart
    quiz/             # question_generator.dart, answer_checker.dart
    plan/             # study_plan_generator.dart
    stats/            # stats_calculator.dart
    importer/         # pdf_text_source.dart, layout_analyzer.dart, row_parser.dart, deck_builder.dart
  features/
    home/ import/ course/ study/ quiz/ stats/ plan/ settings/
  l10n/               # (optional) UI strings
test/
  domain/ ...         # scheduler, generator, importer, plan, stats tests
  fixtures/           # sample text-line fixtures extracted from the real PDF
assets/
  fonts/ seed/
```

Rules:
- Inject a `Clock` (`DateTime Function()`) everywhere time is used, so tests are deterministic.
- Inject a seeded `Random` into quiz generation.
- Repositories return domain models, not Drift row classes.
- Heavy work (PDF parsing, deck generation) runs in an **isolate** (`Isolate.run` / `compute`) and reports progress through a stream.

---

## 3. Data model

Everything is generic so any imported PDF works. German-specific fields live in `extra` JSON and in optional typed columns.

### Tables (Drift)
- **`decks`** — `id`, `name`, `sourceFileName`, `sourcePageCount`, `createdAt`, `schemaJson` (describes which fields this deck has, see below), `targetDays` (default 30), `dailyNewLimit`, `startedAt` (nullable)
- **`topics`** — `id`, `deckId`, `orderIndex`, `title` (e.g. "Food & Drinks"), `subtitle` (e.g. "Essen und Getränke"), `sourceLabel` (e.g. "Category 4"), `firstPage`, `lastPage`, `notes` (text)
- **`sections`** — `id`, `topicId`, `orderIndex`, `title` (e.g. "Fruits (Das Obst)")
- **`items`** — `id`, `deckId`, `topicId`, `sectionId`, `orderIndex`, `front` (German, noun without article), `article` (nullable: `der`/`die`/`das`), `plural` (nullable), `pronunciation` (nullable), `pronunciationLocal` (nullable; the Nepali column), `back` (English), `extraJson`, `sourcePage`, `confidence` (0–1), `needsReview` (bool)
- **`card_state`** — `itemId` (PK), `status` (`new` / `learning` / `mature` / `suspended`), `ease` (real, start 2.5), `intervalDays` (int), `repetitions` (int), `lapses` (int), `dueAt` (nullable), `lastReviewedAt`, `introducedOnDay` (nullable int, the plan day it was first shown)
- **`review_log`** — `id`, `itemId`, `deckId`, `timestamp`, `mode` (`flashcard` / `mcqForward` / `mcqReverse` / `typing` / `article` / `plural` / `mixedTest`), `rating` (nullable 0–3 for flashcards), `wasCorrect` (bool), `timeMs`, `quizSessionId` (nullable), `intervalBefore`, `intervalAfter`
- **`quiz_sessions`** — `id`, `deckId`, `type`, `startedAt`, `finishedAt`, `totalQuestions`, `correctAnswers`, `topicId` (nullable)
- **`study_plan_days`** — `id`, `deckId`, `dayNumber`, `kind` (`learn` / `review` / `finalReview` / `test`), `title`, `topicIds` (json), `itemIds` (json, ordered), `completedAt` (nullable), `recallPercent` (nullable)
- **`daily_stats`** — `date` (`yyyy-MM-dd`, PK with `deckId`), `deckId`, `newLearned`, `reviewsDone`, `quizzesTaken`, `mcqAnswered`, `correct`, `minutesStudied`
- **`settings`** — key/value: `reminderTime`, `reminderEnabled`, `darkMode`, `showLocalPronunciation`, `autoPlayAudio`, `ttsRate`, `dailyNewLimit`

### Deck schema (`decks.schemaJson`)
Records which columns the PDF provided, so UI and quizzes adapt:

```json
{
  "hasArticle": true,
  "hasPlural": true,
  "hasPronunciation": true,
  "hasLocalPronunciation": true,
  "frontLabel": "German",
  "backLabel": "English",
  "ttsLocale": "de-DE"
}
```

`frontLabel`/`backLabel` are read from the PDF's table headers. `ttsLocale` is guessed from the front label (e.g. "German" → `de-DE`) and editable in settings.

### Derived definitions (used by stats; implement once in `stats_calculator.dart`)
- **New:** `status == new` (never reviewed).
- **Learning:** reviewed at least once and `intervalDays < 21`.
- **Mature:** `intervalDays >= 21`.
- **Words learned:** items that are learning or mature.
- **Accuracy:** correct answers ÷ answers, from `review_log`.
- **Repetitions:** count of `review_log` rows (per item and total).
- **Lapses:** times an item was rated Again after being learned.
- **Streak:** consecutive calendar days with ≥ 1 review or quiz answer.

---

## 4. Spaced-repetition scheduler (SM-2 variant)

File: `domain/scheduler/sm2_scheduler.dart`. Pure Dart, fully unit tested.

Ratings: `again`, `hard`, `good`, `easy`.
State: `ease` (min 1.3, start 2.5), `intervalDays`, `repetitions`, `lapses`.

Rules:
- **`again`**: `repetitions = 0`, `lapses += 1` (only if the card was already learned), `ease = max(1.3, ease - 0.20)`, `intervalDays = 0`, due again **in the same session** (re-queue after ~10 cards or 10 minutes; implement as `dueAt = now + 10 min`).
- **`hard`**: `ease = max(1.3, ease - 0.15)`, `intervalDays = max(1, round(intervalDays * 1.2))`.
- **`good`**: if `repetitions == 0` → interval 1; if `repetitions == 1` → interval 3; else `round(intervalDays * ease)`. `repetitions += 1`.
- **`easy`**: like good, then `intervalDays = round(intervalDays * 1.3)` (at least `good + 1`), `ease += 0.15`, `repetitions += 1`.
- `dueAt = startOfDay(now) + intervalDays days` (for `intervalDays >= 1`).
- Add ±5% "fuzz" to intervals above 7 days, using the injected seeded `Random`, to avoid cards clustering.

Daily queue (`buildTodayQueue`):
1. All due cards (`dueAt <= now`), oldest first, capped by a `maxReviewsPerDay` setting (default 200).
2. Then up to `dailyNewLimit` new cards from today's plan day (or the next unlearned items if no plan).
3. Interleave: show new cards in groups of 5, mixed with due reviews.

Quiz answers also update the scheduler: a correct MCQ or typed answer counts as **good**; a wrong one counts as **again** (configurable). Flashcard ratings use the four buttons.

**Required tests:** first review → 1 day; second good → 3 days; then multiplication by ease; again resets repetitions and lowers ease; ease never below 1.3; deterministic fuzz with a seeded random.

---

## 5. Quiz engine

File: `domain/quiz/question_generator.dart` and `answer_checker.dart`. Pure Dart.

### Question types
1. **MCQ forward:** show front (German), choose the English.
2. **MCQ reverse:** show English, choose the German (with article if the deck has it).
3. **Typing:** show English, type the German. Compare using `answer_checker`.
4. **Article quiz:** show the noun, choose `der` / `die` / `das` (only for items with an article).
5. **Plural quiz:** show the singular, choose or type the plural (only for items with a plural).
6. **Mixed test:** N questions (default 20) drawn from all types, weighted toward weak items.

### Distractor rules (MCQ)
- 1 correct + 3 wrong options, shuffled with the seeded `Random`.
- Pick distractors from the **same section**; if fewer than 3, from the same topic; then from the same deck.
- Prefer distractors with the same article (for nouns) and similar length.
- Never include duplicates, and never include a distractor whose English meaning equals the correct one.
- If the deck has fewer than 4 items in total, fall back to typing questions only.

### Answer checking (typing)
- Case-insensitive, trim whitespace, ignore trailing punctuation.
- Accept answers with or without the article (configurable; default: article required for nouns, but give "almost correct" feedback if only the article is wrong).
- Accept `ae`/`oe`/`ue`/`ss` for `ä`/`ö`/`ü`/`ß` (configurable, default on).
- Accept any one of several English meanings separated by `/` or `,` (e.g. "Happiness / Luck").
- Return a result object: `correct`, `almost`, `expected`, `feedback`.

### Logging
Every answer writes a `review_log` row (mode, correctness, `timeMs`) and updates `card_state` through the scheduler, and `daily_stats`. Finishing a quiz writes a `quiz_sessions` row.

**Required tests:** distractor uniqueness; fallback when a section is small; umlaut-lenient matching; article-only-wrong → "almost"; deterministic output with a fixed seed.

---

## 6. PDF import (on-device)

This is the hardest part, so it is built last (Phase 6). Until then the app runs on a hand-written seed deck.

### 6.1 Facts about the reference PDF (verified)
- Every page has a real text layer (no scanned pages).
- Each topic starts with a heading line `Category N` followed by a title line such as `Food & Drinks (Essen und Getränke)`.
- Topics contain numbered sections such as `1. Food Vocabulary`, `2. Fruits (Das Obst)`.
- Vocabulary is in tables with a header row. Observed headers:
  - 5 columns: `German | Plural | Pronunciation | नेपाली उच्चारण | English`
  - 4 columns: `German | Plural | Pronunciation | English`
  - 3 columns: `German | Pronunciation | English` (here the plural is written inside the German cell, e.g. `das Gefühl (-e)`)
- Sample rows:
  - `das Brot | die Brote | broht | दास ब्रोट | Bread`
  - `der Reis | - | ryse | डेर राइस | Rice`
  - `die Angst (Ängste) | आंग्स्ट | Fear` (3-column style; Nepali shown instead of Latin pronunciation)
  - `die Wut (no plural)`, `das Glück (-)` (plural conventions inside the cell)
- Some pages contain notes (`Note: ...`), intro text, and `"Total: 90+ vocabulary words"` lines. These are not vocabulary rows.
- Devanagari text sometimes breaks across several lines inside a cell (a combining mark ends up on a separate line). The parser must re-join fragments by position.
- Category 20 (verbs, adjectives, miscellaneous) has entries **without articles**.

### 6.2 Pipeline
```text
PdfTextSource (words + bbox)
  → LayoutAnalyzer (topics, tables, column bounds)
  → RowParser (cells → Item fields)
  → DeckBuilder (topics, sections, study plan)
  → Preview (user fixes)
  → Save (Drift, card_state, plan)
```

- **`PdfTextSource` (interface)** — returns, per page, a list of `TextLine { text, words: [Word { text, left, top, right, bottom }] }`. One implementation wraps the chosen PDF package. Tests use a fake implementation fed from JSON fixtures. Reject the file with a friendly error if it has no text layer on most pages.
- **`LayoutAnalyzer`**:
  1. Detect topic headings: line matching `^Category\s+(\d+)$`; the next non-empty line is the title; split `Title (Subtitle)` into title + subtitle.
  2. Detect section headings: line matching `^\d+\.\s+.+` that is not inside a table.
  3. Detect table headers: a line whose words (case-insensitive) are drawn from the known header vocabulary (`German`, `Plural`, `Pronunciation`, `English`, plus any non-Latin header word) and contains `English` (or the last column word) — **the header word x-positions define the column boundaries** for the rows below.
  4. Assign each following word to a column by its x-position; stop the table at a blank gap, a new heading, `Note:`, or page end. Carry the current table across page breaks (a new page that starts with data rows and no header continues the previous table; a repeated header starts a new table).
  5. Merge wrapped lines: a row whose first column is empty, or contains only combining/continuation characters, is merged into the row above (this fixes broken Devanagari).
- **`RowParser`**:
  - German cell regex (conceptual): `^(der|die|das)\s+(.+?)(?:\s*\((.+)\))?$`. Article optional.
  - Plural from the Plural column if present: `die Brote` → plural `Brote`; `-`, `–`, empty → no plural.
  - Plural from inside the German cell (3-column style): `(-e)` / `(-n)` / `(-en)` / `(-er)` / `(-s)` → append to the singular; `(-)` → same as singular; `(Ängste)` → full form; `(no plural)` → none. Forms with umlaut marks (e.g. `(¨-e)`) → set confidence lower and flag `needsReview`.
  - Pronunciation: Latin column → `pronunciation`; Devanagari column → `pronunciationLocal`. In a 3-column table the single pronunciation column is classified by script (Devanagari or Latin).
  - Normalise Unicode (NFC), collapse repeated spaces, strip stray bullets.
  - Every row stores `sourcePage` and a `confidence`. Set `needsReview = true` and lower confidence when: German or English cell is empty, there are too many/few cells, the cell contains a digit-only token, or characters look broken.
- **`DeckBuilder`**:
  - Builds topics → sections → items, removes exact duplicates inside a section (keeps the first), and creates `card_state` rows with `status = new`.
  - Builds the deck schema (§3) from the headers found.
  - Calls `StudyPlanGenerator` (§7).
  - Produces an `ImportReport`: topics found, items found, items per topic, rows flagged, pages skipped (with reasons), and a comparison to any `"Total: N words"` statement found.

### 6.3 Import UX
1. **Choose PDF** → progress bar (percent of pages, current topic name).
2. **Preview:** "Found 20 topics, ~2,000 items, 5 columns". List flagged rows; the user can edit a row, delete it, or accept.
3. A clear note: *"Works best with PDFs that have vocabulary tables like this one. Pages that could not be read are listed below."*
4. **Create my course** → writes everything in one database transaction, then opens Home.
5. Importing again creates a **new deck**; never overwrite an existing deck silently.

**Required tests (with fixtures from the real PDF):** category/section detection; 5-, 4- and 3-column tables; plural conventions (`die Brote`, `-`, `(-e)`, `(-)`, `(Ängste)`, `(no plural)`); article-less items; table continuing over a page break; broken Devanagari merge; a page with no tables is skipped without crashing; a scanned-style input (no text) is rejected with a clear message.

---

## 7. Study plan generator

File: `domain/plan/study_plan_generator.dart`. Pure Dart.

Input: items grouped by topic (with counts), `targetDays` (default 30), `maxNewPerDay` (default 120), review-day rule.

Algorithm:
1. Reserve **final days**: the last 4 days are final review/test (Cats-by-range review, hard cards, self-test).
2. Insert a **review day every 7th day** (days 7, 14, 21 for a 30-day plan).
3. The remaining days are **learn days**. Walk the topics in order and fill days up to a target of `totalItems / learnDays` new items per day (never above `maxNewPerDay`).
4. **Split** a topic larger than the daily target across consecutive days (at section boundaries when possible).
5. **Merge** consecutive small topics into one day, and give overlapping topics a lighter load if the user flags them (optional "recognition only" flag).
6. Each day stores ordered `itemIds`, a title (e.g. `"Day 6 — Home & Household"`), and the source page range.
7. If `targetDays` is too small for the item count (would exceed `maxNewPerDay`), return a warning with the minimum realistic number of days instead of failing.

The user can change the number of days in Plan settings; the plan is regenerated for **unlearned items only**, so progress is never lost.

**Reference (German deck, default 30 days):** about 1,985 new items. Day 1: Greetings + numbers; Day 2: Numbers/days/months/time; Day 3: Family; Days 4–5: Food & Drinks; Day 6: Home; Day 7: review; ... Days 27–30: review by category ranges and a 100-item self-test. Use this only as a sanity check for the generator's output shape, not as hard-coded data.

**Required tests:** day count equals `targetDays`; review days land every 7th day; no learn day exceeds `maxNewPerDay`; every item appears exactly once; the warning case; regeneration keeps completed days and learned items untouched.

---

## 8. Statistics

File: `domain/stats/stats_calculator.dart` (pure) + `features/stats/`. All numbers are computed from `review_log`, `card_state`, `quiz_sessions`, `daily_stats`; never store running totals that can drift.

### Stats screen sections
1. **Overview cards:** words learned / total, mature words, total repetitions, quizzes taken, MCQs answered, overall accuracy, current and best streak, total study time.
2. **Today:** new learned, reviews done, due now, time studied.
3. **Per topic:** progress bar (new / learning / mature), accuracy %, average answer time.
4. **Plan progress:** days completed of N, items learned vs plan, recall % per day (same fields as the planning spreadsheet).
5. **Charts (`fl_chart`):** reviews per day (last 30 days), accuracy trend, 7-day review forecast (cards due per day), distribution of intervals.
6. **Weak words:** items with most lapses or lowest accuracy; button "Practice weak words" starts a quiz from them.
7. **Filters:** this deck / all decks; last 7 / 30 days / all time.

**Required tests:** streak calculation across a missed day and a timezone/midnight boundary; accuracy with zero answers (no divide-by-zero); forecast counts.

---

## 9. Screens & UX

Material 3, light and dark themes, large tap targets, works one-handed.

1. **Home / Today:** today's plan card (day, topic, new count, reviews due), progress ring, streak, big Start button, quick buttons for Quiz and Weak words.
2. **Import:** pick PDF → progress → preview → create course (§6.3).
3. **Course:** list of topics with progress bars; a topic opens its sections and word list (search box, filter by status, tap a word to see all fields).
4. **Study (flashcards):** card flip animation; article colour-coding (`der` = blue, `die` = red, `das` = green); shows plural, Latin pronunciation, optional Nepali pronunciation; speaker button (TTS); four rating buttons with next-interval labels (e.g. `"Good · 3d"`); progress `"12 / 80"`; undo last answer.
5. **Quiz:** choose type, topic and length; one question per screen; immediate feedback with the correct answer; end-of-quiz summary (score, time, mistakes list, "retry mistakes").
6. **Stats:** §8.
7. **Plan:** the 30-day list (like the spreadsheet: day, type, topic, pages, new items, done, recall %); mark a day done; change number of days; set daily new-card limit.
8. **Settings:** reminder on/off + time, dark mode, show/hide Nepali pronunciation, auto-play audio, TTS speed, backup & restore, delete deck, about/privacy ("Your files never leave this device").

Empty states: no deck yet → big "Import your first PDF" button with a short explanation.

Accessibility: text scaling up to 200% without overflow, semantic labels on buttons, do not rely on colour alone for `der`/`die`/`das` (also show the word).

---

## 10. Backup & restore

- **Export:** one JSON file containing `decks`, `topics`, `sections`, `items`, `card_state`, `review_log`, `quiz_sessions`, `study_plan_days`, `daily_stats`, `settings`, plus a `backupVersion`. Share via the system share sheet.
- **Import:** validate `backupVersion`, show what will be restored, ask before replacing existing data, run in a single transaction.
- **Required test:** export → wipe database → import → every table matches.

---

## 11. Phases

Each phase ends with a working, runnable app and passing tests. Do not start the next phase until the acceptance checks pass.

### Phase 0 — Project setup (0.5 day)
- **Tasks:** create the Flutter project; add dependencies; set up lints; folder structure (§2); theme (light/dark); bundle fonts; router with placeholder screens; CI-style script (`flutter analyze && flutter test`).
- **Acceptance:** app launches to Home with bottom navigation; `flutter analyze` clean.

### Phase 1 — Data layer + seed deck (2 days)
- **Tasks:** Drift tables, DAOs, migrations (§3); domain models; repositories; `Clock` provider; seed loader that reads `assets/seed/sample_deck.json` (~40 hand-written German items across 3 topics, covering all plural styles, an article-less item, and Nepali pronunciation); Course screen listing topics and items.
- **Acceptance:** first launch loads the seed deck; Course screen shows topics → sections → items; unit tests for repositories using an in-memory database.

### Phase 2 — Scheduler + flashcard study (3 days)
- **Tasks:** SM-2 scheduler (§4) with full tests; today's queue builder; Study screen with flip animation, article colours, four rating buttons and interval labels; write `review_log`, `card_state`, `daily_stats` on every rating; undo.
- **Acceptance:** rating cards changes due dates exactly as the tests specify; closing and reopening the app keeps state; a card rated "again" returns in the same session.

### Phase 3 — Quizzes (3 days)
- **Tasks:** question generator and answer checker (§5); Quiz screens for MCQ, typing, article, plural, mixed; session summary with retry-mistakes; logging into `review_log` and `quiz_sessions`; scheduler updates from quiz answers.
- **Acceptance:** all generator tests pass; a full quiz can be played and appears in the log with correct counts.

### Phase 4 — Statistics (2 days)
- **Tasks:** stats calculator (§8) with tests; Stats screen with cards, per-topic bars, charts, forecast, weak words; "Practice weak words" button.
- **Acceptance:** numbers on the screen match manual counts from the database for a scripted sample of reviews.

### Phase 5 — Study plan (2 days)
- **Tasks:** plan generator (§7) with tests; Plan screen (day list, mark done, recall %); Home "Today" card driven by the plan; plan settings (days, daily limit) with regeneration that keeps progress.
- **Acceptance:** generating a plan for the seed deck and for a synthetic 2,000-item deck satisfies every rule in §7.

### Phase 6 — PDF import (5–7 days)
- **Tasks:** `PdfTextSource` interface + one implementation; `LayoutAnalyzer`, `RowParser`, `DeckBuilder` (§6); isolate-based pipeline with progress; Import screens with preview and flagged-row editing; `ImportReport`; fixtures from the real PDF and tests listed in §6.3.
- **Acceptance:** importing `german_A1_vocabulary_by_topic.pdf` produces 20 topics and roughly 2,000 items, with an import report whose per-topic counts look sensible; flagged rows are under about 5%; a scanned or unreadable PDF shows a clear message; the whole import runs without freezing the UI.

### Phase 7 — Polish features (3 days)
- **Tasks:** text-to-speech with speed setting and auto-play; daily reminder notifications (request permission properly on Android 13+); backup & restore (§10); settings screen; empty states; dark mode QA; Nepali font check.
- **Acceptance:** backup round-trip test passes; reminders fire at the chosen time; TTS pronounces German words.

### Phase 8 — QA & release prep (2–3 days)
- **Tasks:** performance pass (large deck scrolling, queries indexed on `dueAt`, `deckId`, `topicId`); accessibility pass; error handling and crash-free import of odd PDFs; app icon, name, splash; release build; short privacy statement.
- **Acceptance:** release APK/AAB builds; manual test script (below) passes on a real device.

**Manual test script:** import the PDF → create course → study 20 cards → do an MCQ quiz and a typing quiz → check the stats numbers → mark plan day 1 done → change plan to 45 days → close and reopen the app → export a backup → clear data → restore → confirm everything is back.

---

## 12. Quality bar
- `flutter analyze` has zero warnings.
- Domain code (scheduler, quiz, plan, stats, importer) has unit tests with the cases listed in each section.
- No network permission in the Android manifest (confirm `INTERNET` is not declared in the release manifest).
- No hard-coded German strings in domain code; labels come from the deck schema.
- All dates use the injected `Clock`; no `DateTime.now()` in domain or data code.
- Database writes for import, backup restore and plan regeneration happen inside transactions.

---

## 13. Risks & mitigations

| Risk | Mitigation |
| --- | --- |
| On-device table detection is fragile on other layouts | Header-driven column detection, confidence flags, preview/edit step, clear "works best with..." message |
| PDF package licence or capabilities | `PdfTextSource` interface lets the package be swapped |
| Broken Devanagari text from the PDF | Position-based merge of fragments, NFC normalisation, bundled Devanagari font, flagging |
| Importing 149 pages freezes the UI | Run in an isolate, stream progress |
| Too many new words per day | `maxNewPerDay` cap and warning from the plan generator |
| Data loss when changing phones | Backup/restore file in Phase 7 |

---

## 14. Definition of done (whole project)

A user can install the app, import the German A1 PDF, and without any other setup: study flashcards with spaced repetition, take MCQ/typing/article/plural quizzes, follow a 30-day plan with review days, see accurate statistics for words, repetitions, quizzes and MCQs, hear the pronunciation, get a daily reminder, and back up and restore everything — all offline.

---

## 15. Kickoff prompt (paste into the IDE agent)

> Read `PLAN.md` fully. We are building the Flutter app it describes. Implement **only Phase 0** now, following the architecture in §2 and the quality bar in §12. When finished, run `flutter analyze` and `flutter test`, summarise what you created, and list any decisions you had to make that the plan did not cover. Do not start Phase 1 until I say so.

For each later phase, use:

> Implement **Phase N** from `PLAN.md`, including every "Required tests" item for the sections it references. Keep `domain/` free of Flutter and Drift imports. Run analyze and tests, then report against the phase's acceptance checks.
