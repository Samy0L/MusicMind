# Cântări functional development — 2026-11-16

This increment follows the existing UI implementation. It retains the Flutter application, tuner, navigation, projects, original text, chart history, settings and export paths. Live chords, harmonization and transcription remain gated on the complete Cântări acceptance criteria.

## Audit and plan

Source audit covered frontend domain/platform adapters, UI/routes/state, tests/tooling, package declarations/lockfile, backend application/models/migrations/tests and CI. Historical validation was distinguished from the checks rerun for this increment.

| Feature | Existing implementation at audit | Missing functionality | Next action |
|---|---|---|---|
| Tuner | Android AudioRecord/Web AudioWorklet PCM, YIN, smoothing, Hz/cents, manual/Auto, permission/lifecycle handling | Real-instrument/device accuracy and latency acceptance | Preserve; physical-device protocol |
| Navigation/settings | Retained PageView, tabs/swipes/routes/Back, theme/A4/backend origin | Physical-device/live-browser acceptance | Preserve |
| Song storage and management | SharedPreferences v1 project envelope, CRUD/duplicate, immutable bounded revisions, local original photos | Rich song metadata, library-specific management affordances | Add optional metadata without replacing existing data |
| Search and favorites | Title-only lowercase search, durable favorite IDs | Lyrics and Romanian folding | Implemented in this increment |
| Recency | Local charts ordered by last modification | Actual opened timestamps | Implemented in this increment |
| Reading and selected key | Demo reader; saved songs opened editor; selected transform saved only with revision | Local song reader and automatic reading-key persistence | Implemented in this increment |
| Theory | Deterministic major/minor, enharmonics, slash bass, 7/sus/dim/aug/extensions, instruments, Roman/Nashville, anchored lyrics | Reader integration and all-12-key acceptance | Reused with new coverage |
| Content | Title, source key/mode, raw chord anchors/lyrics, revisions | Author/categories/tempo/meter/typed verse, chorus and bridge | Next Cântări milestone |
| Imports/exports | Photo/OCR review and local provenance; text/ChordPro/individual-chart JSON export; pasted JSON restore | ChordPro/text file import, PDF, library-level backup/restore | Following Cântări milestone |
| Live chords and harmonizer | Routes with explicit unavailable processing and disabled input/start controls | Real engines, audio inputs, timeline, corrections and harmony rules | Remain gated |
| Transcription | Explicitly illustrative optional sample notation, settings and disabled exports | Recording/import/processing/real score/playback/export | Remain gated |
| Backend | FastAPI versioned health/readiness, SQLAlchemy users/projects/settings, Alembic, tests | Authenticated private CRUD, jobs, bounded audio processing and storage | Unnecessary for this offline increment |

Existing dependencies cover this increment; no dependency was added. PDF generation, text file selection and audio workers are absent rather than silently assumed installed. A SQLite/IndexedDB migration is deferred until the metadata/import schema and transactional collection requirements are defined. The current store remains bounded local text, with the existing documented multi-tab limitation.

## Implemented behavior

- Search combines title and chord-free lyrics. Every whitespace-separated query term must occur in either field. Romanian breve/circumflex/comma-below and legacy cedilla spelling, case and decomposed Romanian combining characters are folded only for lookup. Original text remains unchanged. Inline chords inside words do not split searchable syllables; explicit alternating chord rows and chord-only charts do not produce lyric hits.
- Recente now shows only songs actually opened from the library, ordered by opening time, including original demos. The old edit timestamp is not reinterpreted as an opening. Unopened songs remain in Toate. Deleted projects are excluded because rows still come from current projects.
- Local songs open the existing-style reading page with favorites, current-key dropdown, ±1 semitone and Show chords. Major/minor mode comes from the saved chart; transposition preserves mode. Conventional minor enharmonics include C#, F# and G#. Original source text is transformed once using its saved layout, input/output pitch conventions and instrument. A saved extra semitone offset is resolved once before applying the reader selection. Concert key selection is labeled for written-pitch charts.
- The selected reading key is saved automatically per song. Editor revision options remain independent: Edit song opens the existing editor and preserves its session draft. Reading does not save unsaved editor changes, append revisions or modify project timestamps. Existing editor/export/JSON restore paths remain available.
- Reader navigation happens immediately; a slow history write cannot push a page later over a newer navigation. A rejected dropdown write restores both selector and rendered sheet to the previous key and reports an error. Queued preference writes preserve independent opens and key changes.
- Project rename now uses copyWith so it retains the original-photo reference as well as revision history. Duplication retains those values too.

## Persistence contract and limits

The existing `musicmind.projects.v1` envelope and `musicmind.songFavorites` list retain their formats. A new optional SharedPreferences key, `musicmind.songReading.v1`, holds `{schema: 1, songs: {id: {openedAt: UTC timestamp, tonic?: spelling}}}`. Old installations need no migration. At most 1,000 entries are accepted; this includes retained preferences for previously deleted IDs. No automatic destructive reset occurs on corrupt data. Read errors are visible and block writes to the corrupt preference record while songs can still be read.

State advances only after successful platform persistence. Failed writes reload the legacy SharedPreferences cache, which otherwise eagerly contains the rejected value. If both the write and cache reload fail, durability cannot be established until storage recovers or the application restarts; the screen reports failure and retains its previously published key. Preferences are device/browser-scoped, not synchronized or included in existing individual-chart JSON exports. These are not transactional cross-process/multi-tab writes.

## Remaining acceptance and next step

This is a completed search/recency/reading increment, not completion of all requested Cântări functionality. Remaining work includes richer validated song metadata/categories and structured sections, lyrics-only authoring, ChordPro/text import, PDF export and library backup/restore. In particular the existing inline validator interprets entirely bracketless author input as a chord-only chart; this limitation was found in the audit and is not claimed fixed here. Existing UTF-16 column-rendering limits are documented in transposer.md.

After the automated/package checks, physical Samsung and live-browser acceptance remain necessary: search with and without diacritics, open/reopen songs, major/minor and slash-chord key changes, restart and verify key/favorites/recency, edit without losing a cached draft, deny/fail storage, confirm Back/swipes and run the unchanged tuner. No real microphone, latency, real-photo OCR or live-browser acceptance is inferred from widget tests or compilation.

The next implementation step is an additive typed song metadata/section model with legacy chart compatibility and reversible import/export mapping, before implementing more audio modules.

## Executed verification

Final regression: **128 Flutter tests passed**, **7 Node adapter tests passed**, **4 backend tests passed**. Formatting: 60 files, 0 changes. Analysis: 0 errors/0 warnings, 25 Material-import deprecation infos. Two phone/accessibility render tests passed; both new reader views were inspected. Protected audio/controller/platform hashes match all 21 entries. Android debug packaging and Web release compilation including WASM dry run passed. Commands, artifact checksum, setup issues and platform limits are recorded in [validation.md](validation.md).

Product files changed: new `frontend/lib/core/song_search.dart` and `song_reading.dart`; `frontend/lib/features/songs.dart`, `state.dart`, and the provenance-preserving rename in `screens.dart`. Tests: new `song_search_test.dart`, `song_reading_test.dart`, `project_metadata_test.dart`, expanded `songbook_design_test.dart`, adjusted `workspace_test.dart`. Existing `tool/preview_workspace.dart` adds an authored minor-song fixture/reader capture. Documentation: this audit, README, AGENTS checkpoint, schema, architecture, transposer and validation records. Earlier unrelated worktree changes were retained.
