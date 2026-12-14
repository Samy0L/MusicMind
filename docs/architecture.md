# MusicMind AI — architecture and roadmap

2026-11-16 functional Cântări increment: search now covers Romanian-folded title/lyrics; actual library openings and selected reading keys persist independently of authored project revisions. Saved songs use the existing-style reader and retain an Edit path into the unchanged editor session. No backend or dependency was added. The full Cântări scope still requires metadata/sections, more import/export and physical-platform acceptance before the next audio modules. See [audit, plan and limits](cantari-development.md).

2026-11-16 design refresh: [MusicMind_AI_Design_Spec.md](../lib/assets/design_references/MusicMind_AI_Design_Spec.md) supplies the authoritative UI/UX tokens and behavior. Native graphite/teal presentation refines retained root pages; pushed details hide the root pill and preserve natural Back. Tuner processing/platform capture remain unchanged. The new colors/navigation supersede the older design-system paragraph below. See [scope and evidence](design-refresh.md).

2026-10-22 navigation integration: the production shell now uses retained horizontal pages Cântări / Tuner / Tools, starts at Tuner, and synchronizes bottom navigation and routes. Existing project/settings/dashboard/editor routes remain accessible. Tuner capture, DSP and controller contracts are unchanged. See [integration details](phase0-integration.md). This supersedes the older rail/four-tab screen-map description below.

Phase 3 photo import adds separate platform image-picker/OCR adapters, a deterministic word-box-to-chart proposal, an editable review dialog, and device-local original-image storage. Android uses bundled ML Kit Latin OCR; Web uses on-demand Tesseract.js in a browser worker. No backend uploads or recognition service was added. See [photo import boundaries](photo-import.md).

Phase 3 feature implementation: standalone Dart chord parser, key-aware/semitone transposition, Roman/Nashville views, instrument concert/written conversion, inline/column lyric handling, bounded local chart revisions and UTF-8 text/ChordPro/JSON export adapters. See [scope, conventions and acceptance](transposer.md). Platform acceptance is recorded separately in validation.md.

Implementation update: tuner DSP, Web AudioWorklet and Android AudioRecord adapters are present. See [tuner status](tuner.md) and [validation](validation.md). Physical-device acceptance remains pending.

Phase 0 design; Phase 1 implementation scope is navigation, dashboard, local projects/settings, backend health connection and relational infrastructure. Later music modules expose availability explanations, never fabricated recognition.

## Architecture
Flutter / Riverpod / go_router / Dio forms a modular client. Domain objects and persistence are independent of widgets. Device-local audio adapters feed PCM into deterministic DSP. FastAPI validates versioned contracts; SQLAlchemy and Alembic manage PostgreSQL. Redis/Celery workers perform bounded decoding and ML; private S3 storage holds immutable originals and derived assets. music21 creates score interchange; renderer adapters are platform-specific.

```mermaid
flowchart LR
 Mic[Microphone] --> Capture[Android / Web PCM adapter]
 Capture --> YIN[Local YIN and confidence gating]
 YIN --> UI[Flutter / Riverpod]
 UI <--> Local[Local projects and settings]
 UI --> API[FastAPI /api/v1]
 API --> Auth[OIDC and ownership]
 API --> DB[(PostgreSQL)]
 API --> Redis[(Redis)]
 Redis --> Worker[Celery workers]
 Worker <--> Storage[(Private S3)]
 Worker --> FFmpeg[Bounded FFmpeg decode]
 FFmpeg --> ML[DSP / models / harmonic engine]
 ML --> Score[music21 / MIDI / MusicXML]
 Worker --> DB
 DB --> SSE[SSE progress]
 SSE --> UI
 Score --> Renderer[Web WASM / Android SVG adapter]
```

Local tuning avoids network jitter and continuous audio upload. Server jobs allow longer context, reproducible models and GPU processing without blocking requests. Local projects are not automatically synchronized: authentication, asset ownership and revision conflict handling precede sync.

## Repository structure
- frontend/lib/core: API, storage and domain contracts
- frontend/lib/features: screens and application state
- frontend/test: persistence and responsive widget tests
- backend/app: configuration, API and SQLAlchemy models
- backend/migrations: reviewed Alembic revisions
- backend/tests: validation and database tests
- infra: PostgreSQL, Redis, object storage development services
- docs: architecture, schema, API and evaluation protocol
Future backend/audio, backend/theory and frontend notation adapters remain separate modules when implemented.

## Design system and screen map
Material 3. Graphite #101419 canvas, charcoal #1B222A surfaces, teal #51DFC3 primary, blue #69B9FF secondary, purple #B6A4FF tertiary. 16px body, 24px gutters, 16px card radii, at least 48px controls. Dark default; light optional. Confidence uses text and symbols as well as color. Desktop navigation rail at 900px; mobile Dashboard/Tools/Projects/Settings bottom navigation. Routes: /, /tuner, /chords, /transpose, /harmonize, /transcribe, /projects, /settings. Dashboard shows actual local projects; imported audio and scores appear only after corresponding features exist.

## Audio design
Capture mono PCM with timestamps and explicit sample rate; Android uses a native plugin adapter, Web browser capture requires secure context and a user gesture. Tuner applies DC removal, gentle filtering, RMS/noise gate, YIN normalized difference, interpolated period, confidence/harmonic checks and median/hysteresis tracking. Evaluate 2048–4096 samples at 48kHz against latency and low E accuracy. MIDI pitch = 69 + 12 log2(f/A4); retain octave for string matching. Silence yields no reading. Test overtones, low E, noise and changing strings.

Uploads: proposed limits 100MiB/10 minutes, validated at proxy/API/decoded output. Probe actual container/streams; never trust extension or client MIME. FFmpeg uses argument arrays, no shell, strict time/output/CPU/memory limits. Per-job temporary directories have finally cleanup and a janitor. Preserve original metadata; decoded float PCM and normalization metadata are derived assets. Denoising is optional and quality-gated.

Offline chord baseline: harmonic features/chroma templates, bass evidence, temporal smoothing, explicit major/minor/unknown vocabulary and scored alternatives. Expand extensions and inversions only after validation. Preserve manual corrections in revisions. Beat tracking does not imply confident downbeats/meter. Validate offline before introducing incremental windows and controllable live latency.

Transcription starts with explicit target selection. Evaluate Basic Pitch on suitable isolated instruments; pYIN for mono voice/bass; dedicated piano methods and source separation separately. Mixed sources must not collapse into an arbitrary melody. Evaluate separation quality, licensing, hardware cost and maintenance before selecting a model. librosa/NumPy/SciPy provide baseline DSP; Essentia licensing/distribution and PyTorch model dependencies require review. Models are optional worker extras, not frontend dependencies.

Raw MIDI-like events retain pitch/start/end/confidence/source. Quantization uses beat-relative grids, dotted values and triplets where appropriate, explicit rests and ties across barlines; original timings remain immutable. Meter is a ranked, user-confirmable estimate, never forced 4/4. music21 constructs clef/key/meter/tempo/measures/accidentals. Evaluate Verovio WASM behind Flutter Web JS interop; Android consumes SVG with note-ID mappings and native editing controls. Browser JS does not run natively in Android. Editing model, playback clock and rendering are separate. PDF/PNG require a verified renderer.

Theory engine structurally parses root/quality/extensions/alterations/bass, spells notes by key, generates scales/intervals/diatonic chords and computes Roman/Nashville functions. No language model performs deterministic transposition. Harmonization checks duration, harmonic rhythm, melody compatibility and voice leading; chord-only suggestions are provisional. Originals remain immutable, accepted changes create revisions and undo/redo history.

## Milestones and acceptance criteria
1. Phase 1: responsive navigation, durable local project CRUD/duplicate, settings, real backend check, PostgreSQL migration, setup and tests. Report unverified platforms honestly.
2. Phase 2: permission-aware capture, tested local YIN, calibration/presets; demonstrate recorded guitar, silence rejection and octave stability; measure device latency.
3. Phase 3: structured parser, key-aware major/minor transposition, lyric alignment, Nashville/Roman analysis, concert/written distinction and export; test advanced symbols and round trips.
4. Phase 4: authenticated uploads/private assets, queued offline analysis, timestamped editable timeline, confidence and key estimates; evaluate before live support.
5. Phase 5: simple/musical rules, style/intensity/difficulty, individual accept/reject, reasons and melody validation.
6. Phase 6a: isolated melody, events, key/tempo candidates, editable MusicXML and aligned playback. Expand polyphonic guitar, separated vocals and multi-part experiments independently.
7. Phase 7: OIDC PKCE, ownership, quotas, cancellation, monitoring, profiling, backup recovery, signed Android release and Web deployment. Authentication precedes any private server endpoint.

## Risks and validation
Octave errors: harmonic checks and recorded device corpus. Browser latency: explicit capture diagnostics. Mixed transcription: target selection and experimental labeling. Ambiguous meter/key: uncertainty and user correction. SVG editing/playback drift: shared note IDs and monotonic audio clock. Model size/license: optional workers and review. Sync conflicts: revision tokens before synchronization. Resource abuse: bounded workers, private storage and quotas.

Maintain a versioned evaluation manifest with source/license/consent, checksums, sample rate, labels and held-out split. Separate synthetic notes/chords from real guitar, voice, polyphonic and mixed recordings. Measure voiced cents error/octave rate/latency; duration-weighted chord accuracy and boundary error; onset/offset note precision/recall/F1; beat accuracy; key/meter confusion; confidence calibration; MusicXML import/round-trip and rendered measures. Record hardware/model/version. No benchmark scores exist yet.

Security: OIDC issuer/audience/JWKS verification, owner-scoped queries, no trusted client owner IDs; private signed object URLs, TLS, explicit CORS, sanitized structured logs, persisted jobs, idempotency and cooperative cancellation. Redis is not the durable source of truth. Phase 1 only exposes public health endpoints, no private data.

References consulted: https://docs.flutter.dev/install/archive ; https://riverpod.dev/docs/concepts2/containers ; https://fastapi.tiangolo.com/tutorial/sql-databases/ . Use latest stable compatible dependencies resolved by package managers and commit lockfiles; installed SDK version must be verified before claiming currency.
