# Phase 3 replacement: Christian song library

Date: 2026-10-20. Status: architecture proposal; implementation and platform acceptance pending.

This specification supersedes the standalone-transposer Phase 3 product scope. Preserve and audit the existing deterministic theory engine and revision/export tools for reuse. Historical transposer test/build evidence does not establish acceptance of this library.

## Reference investigation and rights

Public catalog: https://melodia.ro/cantari . Observed search entry, alphabetical/new/popular sorting, pagination, category/theme/key filters, chord availability and author metadata. Public feature descriptions at https://melodia.ro/functionalitati describe diacritic/typo search, syllable-aligned chords, semitone controls, saved keys, diagrams, PDF, metronome and performance mode. These are advertised capabilities, not independently tested interactions.

Terms: https://melodia.ro/termeni . Reviewed terms describe community content, contributor licenses to Melodia and restrictions on access circumvention. They do not establish permission for MusicMind catalog redistribution. No official API, licensed export or partnership grant was established in this investigation. Homepage returned 403; requested chord-filter page, Cantarea-mea detail and robots.txt could not be retrieved. Robots policy and exact detail/mobile/minor-selector behavior remain unknown. Do not infer access permission from unavailable robots.txt or public pages. Do not bypass failures. No third-party song content has been imported.

Melodia adapter defaults to disabled and performs no requests without a recorded grant covering automated access, fields, redistribution, caching and exports. Use newly authored, clearly labeled demonstration worship songs and rights-attested private imports first. Public-domain eligibility must cover lyrics, translations and arrangements individually. Contacting rights holders is a separate user-authorized action.

## Architecture

Flutter catalog/search -> song repository -> FastAPI catalog and PostgreSQL.
Flutter song reader -> immutable song revision -> existing audited chord parser/transposer -> anchored renderer and export snapshot.
Authenticated preferences/songbooks and private editor use separate repositories. Licensed offline cache stores eligible revisions and settings; local-only state is clearly labeled. Metronome uses a reusable platform audio service, independent of rendering.

Make the library the main Phase 3 destination; retain manual editing as an own-song/import capability. Do not delete existing saved charts. Define a versioned migration/import path for those charts after inspecting their schema.

## Persistence and contracts

- Songs: UUID, title, normalized title/search fields, author/composer, original tonic and mode, nullable tempo/meter, language, source, ownership, visibility/moderation, timestamps, current revision.
- Song revisions: immutable content/version hash, editor, provenance, revision number and licensing snapshot. Optimistic concurrency prevents lost edits.
- Sections: revision ID, ordered typed section and label. Lines: ordered immutable lyric strings. Anchors: line ID, Unicode scalar offset, stable order at equal offsets, parsed original symbol. Permit offsets 0 through lyric length and empty instrumental lines.
- Rights grants: rights holder, evidence reference, covered content, view/export/offline/redistribution permissions, expiry and revocation. A license-status label alone never authorizes content access.
- User preferences: unique user/song, selected tonic (same song mode), display mode, capo 0–12, bounded font size, favorite, last opened, update version. Songbooks and ordered entries are owned and authorization checked.
- Import jobs/items: adapter/source IDs, grant, cursor, bounded counts, status/errors and hashes. Unique source/external ID; content hashes identify duplicate candidates without merging unrelated arrangements merely because titles match.
- Usage events only if real and authorized; no fabricated popularity. Public sorting exposes popularity only after a documented real metric exists.

Normalize incoming text to NFC before computing anchors. API offsets count Unicode scalars; Python indexes code points and Dart uses an explicit rune-to-UTF16/grapheme mapping. Reject offsets inside grapheme clusters, malformed chords, duplicate order keys and oversized documents. Do not renormalize lyrics after anchoring. Preserve original ChordPro source separately for audit/round trips.

## Search

PostgreSQL maintains folded searchable title, author, composer, lyric, category and keyword data. Romanian folding handles comma/cedilla variants, combining marks and case. Use indexed exact/prefix matching, full-text ranking and pg_trgm fallback, with title/exact matches strongest. Deploy extension/index migrations explicitly and validate on PostgreSQL. Parameterize queries, bound query length/page size and use stable pagination. Test accented/unaccented and typo examples against actual stored fixtures. Recently opened/favorite sorting is user scoped.

## Reader and transposition

Header shows original key, selected key/mode, minus/dropdown/plus, favorite and export. Desktop catalog uses readable rows and filters; mobile uses compact filters and a dedicated scrollable reader. Keyboard actions operate only outside editable fields. No network request is needed to change key.

Every displayed chord derives from immutable original symbols and the original-to-selected tonic interval. Preserve suffixes/alterations and transpose slash bass. Use target-key spelling through the existing structured theory engine after audit. Major/minor indicate song mode; changing mode is not ordinary transposition and must not silently reharmonize a song. Offer all 12 tonics within the song's mode.

Use a measured line layout shared by screen and export: lyric grapheme runs plus anchor positions, measured with the chosen font. Break at word boundaries and split oversized words at grapheme boundaries. Compute chord positions from measured lyric advances, allocate chord lanes for collisions/equal-offset chords, and keep anchors with their next lyric segment at wrap boundaries. End anchors remain with the preceding segment. Preserve lyric text independently of layout. Instrumental lines allocate chord-only lanes. Never insert padding spaces into stored lyrics. Test at 320/360/768/1440px, large text and diacritics; validate screenshots and semantic reading order.

Capo is a second transformation: sounding chords follow selected key; shapes subtract capo semitones. Label both explicitly. Diagram lookup uses a curated, source-attributed fingering dictionary with string tuning, muted/open strings, frets, fingers and barre constraints. Unsupported chords show unavailable, never generated fingerings.

## API and authorization

GET /api/v1/songs and /songs/search: bounded catalog queries and access-filtered results.
GET /api/v1/songs/{id} and /{id}/chords: permitted published or owned revision.
POST /api/v1/songs and PATCH /{id}: authenticated own drafts, revision validation, concurrency control. Publication requires separate moderated authorization.
GET/POST /api/v1/songbooks; POST/DELETE entries: authenticated ownership.
PATCH /api/v1/users/me/song-preferences/{song_id}: authenticated access and bounded settings.
POST /api/v1/songs/{id}/export: check content rights, revision and requested format; accept selected tonic/capo/display options, never arbitrary fetched URLs.
POST /api/v1/admin/imports and GET /{job_id}: authenticated admin and source-grant checks.

Implement real authentication and per-user authorization before exposing private writes/preferences/imports. No user ID supplied by a request body establishes identity. Public demo catalog can be read without an account. Return explicit authentication/offline errors rather than simulating saves.

## Imports, cache and exports

Adapter interface separates source fetching from Pydantic validation, rights checks, normalization and SQLAlchemy transactions. Start with bounded authorized ChordPro/JSON uploads and manual editor. External adapters use HTTPX, permitted BeautifulSoup parsing, pagination/cursors, Retry-After, capped exponential backoff with jitter, timeouts, response limits, rate limits, cancellation and structured logs. Import jobs require an actually running worker or explicitly bounded synchronous execution; do not imply Celery exists. Melodia remains disabled until permission is recorded.

Cache only eligible previously opened content; retain revision/grant expiry, account partitioning and invalidation. Define a bounded offline lease for licensed content because disconnected clients cannot learn revocations instantly. Original demo content may allow unrestricted offline use. Report pending preference sync honestly and resolve conflicts explicitly.

Exports use the selected-key immutable snapshot, sections and attribution. ChordPro inserts chord markers at scalar anchors; JSON includes schema version and originals/current transformation. Plain text is permitted only by rights. PDF embeds Romanian-capable fonts, uses measured anchor layout, wraps/paginates without separating section headings from content, and supports lyrics-only and chords modes. Web print and Android file/share cancellation need real platform checks. Audit existing export code before choosing a Flutter PDF package or server renderer; avoid duplicated unchecked transposition rules.

## Delivery sequence and evidence gates

1. Inspect existing repository/docs, freeze contracts and record reference limits. Gate: reviewed schema/API/migration decisions; no claims of implementation.
2. Add auth/ownership prerequisites, relational models and Alembic migration. Gate: API permission tests and disposable PostgreSQL upgrade/downgrade/upgrade.
3. Store a small newly authored Romanian demonstration catalog with provenance, complete verses/chorus and advanced-chord fixtures. Add authorized ChordPro validation/import and deduplication tests. Clearly identify demonstration songs as original examples.
4. Implement catalog/search, filters and real empty/error/loading states. Gate: real database diacritic/typo ranking and pagination tests.
5. Implement song reader, measured chord anchors and adjustable type. Gate: Unicode/collision/wrapping fixtures and visual review on narrow/wide layouts.
6. Audit/reuse transposition engine and connect controls. Gate: all 12 offsets, minor/advanced/slash/enharmonic/octave cases, repeated changes from originals and unchanged lyric/anchor assertions.
7. Add capo and validated diagrams. Gate: sounding/shape round trips, known dictionary fixtures and explicit unsupported cases.
8. Add private editor, favorites, preferences, songbooks, licensed cache, exports and shared metronome. Gate: owner isolation, revision conflicts, reopen restoration, export-rights enforcement, PDF text/font/layout and audio start/stop/error verification.
9. Finish disabled Melodia adapter boundary, administrative controls and logs. Authorized HTTP behavior is tested with synthetic fixtures; enable only after a grant exists. No bulk import is required to ship the original catalog.
10. Run full regression, Web/Android builds and live workflow acceptance. Open stored song -> inspect lyrics/anchors -> select key -> verify symbols/text -> save -> reopen -> export selected-key PDF. Record devices/browsers, input, screenshots/files and failures. Compilation does not substitute for runtime acceptance.

Update AGENTS.md, docs/schema.md, docs/api.md, docs/architecture.md, README.md and docs/validation.md as implementation lands. Phase 3 remains incomplete until the full workflow meets the user's criteria on both platforms.

## Current execution limitation

Local command execution failed before process launch with `helper_unknown_error: setup refresh had errors`. A separate Node runtime also exited unexpectedly. Existing source has not been inspected in this turn; no code/tests/build/device claims are made. Next concrete step: restore workspace execution, inspect existing architecture and theory/storage contracts, then implement step 2 with verified integration points.
