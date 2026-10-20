# MusicMind AI — agent instructions and project checkpoint

Last updated: 2026-10-20. Read this file before changing the project. Update the checkpoint after meaningful implementation or validation work. Record evidence, remaining gaps, and the next concrete step; never mark a phase complete solely because source code exists.

## Objective and working rules

Build a functional, production-oriented music application for Android and Web incrementally. The user's master development specification is the product direction. Do not restart the existing application or attempt all modules at once.

- Never fabricate microphone readings, recognition, transcription, processing progress, or benchmark results. Clearly distinguish synthetic test fixtures from real user audio.
- Keep UI, persistence, deterministic music theory, DSP, platform capture, backend processing, and notation adapters separate. Prefer typed contracts and minimal abstractions.
- Preserve original audio, raw timing, chord progressions, and transformations; important edits must use revisions and support correction.
- A feature needs actual processing, error handling, appropriate tests, realistic-input verification, platform validation, and documented limitations before being declared complete.
- Do not store secrets in source. Authentication and per-user authorization must precede private backend data endpoints. Validate uploads by content; bound FFmpeg/worker resources and clean temporary files.
- Use deterministic algorithms for theory. Treat transcription and harmonic estimates as uncertain. Declare supported chord vocabularies explicitly and harmonization without melody as provisional.
- Update documentation when scope or verification changes. Do not claim planned infrastructure or unavailable modules are implemented.

## Architecture and source of truth

Phase 0 architecture and Phase 1 foundation already exist. Read these before implementation:

- `README.md`: Windows setup, execution commands, supported functionality.
- `docs/architecture.md`: architecture diagram, screen map, decisions, roadmap, acceptance criteria, risks.
- `docs/schema.md`: relational schema and typed musical value objects; distinguishes migrated tables from planned tables.
- `docs/api.md`: implemented API and proposed versioned contracts.
- `docs/tuner.md`: tuner design and device acceptance protocol.
- `docs/validation.md`: recorded verification evidence and unresolved environment/platform gaps.

Client: Flutter/Dart, Material 3, Riverpod, go_router, Dio. Dark graphite/charcoal with teal, blue, purple accents; optional light theme. Responsive desktop rail/mobile bottom navigation.

Backend: FastAPI, Pydantic, SQLAlchemy, Alembic, PostgreSQL. Redis, Celery, private S3-compatible storage, FFmpeg, and SSE are the intended asynchronous analysis architecture; do not assume they are integrated merely because development infrastructure is defined.

Real-time tuning runs locally to reduce latency and avoid continuous audio upload. Expensive offline recognition/transcription belongs in bounded asynchronous server workers. Evaluate librosa, NumPy/SciPy, Essentia, Basic Pitch, PyTorch/source separation, and music21 as relevant to each phase, including licensing and runtime compatibility. MusicXML is the score interchange format; retain MIDI-like events and separate notation rendering from score editing/playback. Web JS renderers require an Android-compatible alternative.

## Repository map

- `frontend/lib/core`: API, storage, domain contracts.
- `frontend/lib/features`: UI and application state.
- `frontend/test`: widget, persistence, DSP, controller, and Web audio adapter tests.
- `frontend/web`: browser integration and audio capture assets.
- `frontend/android`: native Android application and capture integration.
- `backend/app`: API, configuration, SQLAlchemy models.
- `backend/migrations`: Alembic migrations.
- `backend/tests`: API and migration tests.
- `infra`: local service configuration.
- `.github/workflows`: automated checks.
- `.tooling`: ignored local tooling/cache; not product source.

## Current implementation checkpoint

1. Phase 0: architecture, schema, API plans, design system, and milestone documentation present.
2. Phase 1: responsive dashboard/navigation; local create/edit/rename/duplicate/delete projects; persisted theme, A4 calibration, and backend origin; real backend connection diagnostics. FastAPI health/readiness endpoints and initial users/projects/user_settings models/migration exist. Local projects are device/browser scoped, without cloud synchronization or audio storage. PostgreSQL acceptance is pending.
3. Phase 2: real microphone capture adapters for Web (AudioWorklet) and Android (AudioRecord), local YIN pitch estimation, chromatic/automatic string modes, presets/custom tuning, frequency/cents/confidence feedback. Automated fixtures pass and Android debug packaging is verified during Phase 3; real-instrument/device accuracy and latency acceptance remain pending. Do not call this a fully validated tuner yet.
4. Phase 3 feature implementation includes typed quality/sus/add/alteration accessors, key-aware major/minor and semitone transposition, Roman/Nashville views, concert/written instrument conversion, bracketed and alternating chord/lyric layouts, bounded local revision histories with edit/saved undo/redo, project save/reopen/duplicate, clipboard, text/ChordPro/JSON file export and pasted-JSON restore. Originals/branches are retained. All 68 Flutter tests pass, analysis/formatting are clean, Android debug APK and Web release compilation pass, and 320/1440px widget previews were visually inspected. Live browser and physical-device file export/persistence acceptance remain pending; do not call this fully platform-accepted. See docs/transposer.md for grammar/conventions/limits. Phases 4–7 remain unimplemented.

## Verification evidence and limitations

Most recent status inspection on 2026-10-19:

- Backend tests rerun: 4 passed; one Starlette/httpx deprecation warning.
- Node Web audio adapter tests rerun: 4 passed; mocked browser boundaries, not live microphone evidence.
- Existing validation record reports 37 Flutter tests passed, clean Dart analysis/formatting, and a successful Web release build. These were not successfully rerun during the latest status inspection.
- Flutter rerun blockers: workspace SDK launcher reports missing Git clone metadata; invoking the cached Flutter tool directly encounters denied telemetry writes outside the workspace. Earlier validation used a workspace SDK and temporary drive mapping to avoid paths-with-spaces issues. Resolve execution environment without changing application behavior or overstating validation.
- Android build previously blocked by Gradle download/network restrictions. No verified APK or Android microphone result.
- Docker unavailable on PATH. PostgreSQL/Redis/MinIO execution and PostgreSQL migration round trip remain unverified. SQLite migration tests do not substitute for PostgreSQL.
- Live browser microphone, latency, real-instrument accuracy, and visual browser/device acceptance remain open.
- No `.git` repository found at workspace root during status inspection. Do not claim commit/branch/clean-working-tree status without checking again.

The user is currently trying to run on an Android phone from Windows. Their `flutter doctor --android-licenses` reports that the option is no longer needed. This alone does not establish a working Android toolchain or a connected device. Request actual `flutter doctor`, `flutter devices`, or build output when diagnosing further. Tuning and local projects do not require Docker/backend.

## Commands

From `frontend`:

```text
flutter pub get
flutter run -d chrome --web-port 8080
flutter devices
flutter run -d <actual-android-device-id>
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
node --test test/web_audio.test.cjs
flutter build web
flutter build apk --debug
```

From `backend`:

```text
uv sync
uv run pytest
uv run alembic upgrade head
uv run uvicorn app.main:app --host 127.0.0.1 --port 8000
```

Existing backend environment can run tests with `.venv\Scripts\python.exe -m pytest -q`. From the root, Docker services use `docker compose -f infra/compose.yaml up -d`; Docker Desktop must be installed/running. Copy `backend/.env.example` to `backend/.env` only for initial setup; do not overwrite existing configuration. Run migration downgrade/upgrade checks only against disposable databases.

Web backend origin: `http://localhost:8000`. Android emulator: `http://10.0.2.2:8000`. A physical phone needs a reachable development backend address/configuration if backend features are used; its localhost is the phone itself. Web microphone capture needs localhost or HTTPS. Android native development requires SDK/JDK, USB debugging and an authorized device. iOS native builds require macOS/Xcode and are outside the current Android/Web target.

## Next work and phased roadmap

Android troubleshooting update: the user's Samsung SM S938B (R3CY80EBGAB) is detected over USB. After the NDK installation step, the next build installed Android platforms 35/36 and reached Kotlin compilation, then failed in shared_preferences_android incremental caches because Pub sources are on C: and the project is on D:. `frontend/android/gradle.properties` now disables Kotlin incremental compilation (`kotlin.incremental=false`) to bypass that cross-drive path conversion. This can slow rebuilds. A clean rebuild/device launch still needs verification; no successful APK is claimed.

First resolve Android execution and finish Phase 2 acceptance: inspect actual toolchain/device output, compile debug APK, validate permission/start/stop/error behavior, test real guitar and silence, assess octave stability, and measure latency. Record hardware, inputs, methodology, and outcomes; do not invent scores.

Then Phase 3: standalone typed chord/theory engine, structural parsing (including extensions, alterations and slash bass), key-aware major/minor transposition, semitone offsets, lyric alignment, Roman/Nashville display, explicit concert/written pitch, export. Tests must cover advanced symbols, enharmonics, inversions, and round trips.

Phase 4: authenticated private uploads and bounded decoding/jobs, validated offline chord vocabulary and timeline with confidence/alternatives/manual revisions; only introduce live recognition after offline validation.

Phase 5: simple/musical harmonization, style/intensity/difficulty, duration and melody constraints, individual accept/reject, reasons, undo/redo, immutable originals.

Phase 6: isolated melody first, raw MIDI events, uncertain key/tempo/meter estimates, quantization preserving raw timing, valid editable MusicXML, playback and supported exports. Evaluate polyphonic/separated/mixed sources independently; never collapse mixtures into an arbitrary melody or hardcode meter.

Phase 7: authorization/security tests, quotas/cancellation, performance, monitoring, backups, signed Android release, Web deployment. Expand evaluation datasets with licensed/consented real recordings and task-specific metrics. No production-readiness claim until acceptance evidence exists.

## Latest implementation and validation

2026-10-20 Gradle native-access warning correction: reproduced the reported System::load/native-platform warning with Gradle 9.3.1 and Android Studio JetBrains JDK 25.0.3. Added --enable-native-access=ALL-UNNAMED to Windows/POSIX wrapper launcher defaults and the existing org.gradle.jvmargs daemon options. Windows gradlew --version and gradlew help --console=plain passed without that warning; help completed successfully in 19s. POSIX wrapper was edited for parity but not executed on Windows. Existing AGP builtInKotlin/newDsl/Kotlin-plugin deprecation warnings remain separate; no migration was attempted. No APK rebuild was needed or claimed for this launcher-only correction. Next step: rerun the user's Flutter Android command and verify their local Gradle invocation no longer prints the restricted-native-access warning.

2026-10-20 Phase 3 camera/gallery song import implemented. Add song offers Take photo and Choose from gallery, original-image preview, editable OCR-to-bracketed-chord proposal, mandatory review confirmation and save. Android bundles ML Kit Latin OCR through google_mlkit_text_recognition; Web uses on-demand Tesseract.js 6.0.1 English/Romanian in a browser worker. No image upload/backend endpoint. Original selected image and raw OCR provenance are retained locally, with duplicate/delete reference handling, failed-save rollback/retry, size/pixel/time/storage bounds and Android lost-picker recovery when the transposer opens. Chart exports exclude photos/provenance. See docs/photo-import.md for contracts and limits; minimum Android API is 24. New native plugins require stopping and rerunning Flutter, not just hot restart.

Final verification: 76 Flutter tests passed; seven Node adapter tests passed; lib/test/tool analysis and 45-file format check clean. Real Tesseract OCR on an authored synthetic printed-sheet PNG produced 16 words, including C, G/B, Am7 and F; a separate Dart test validated the actual word boxes and transposition. This is not camera/ML Kit accuracy evidence. Two 320/1440px review renders passed and were visually inspected. Final Web release compiled in 38.8s including WASM dry run (existing nonfatal Cupertino font warning). Final Android debug APK compiled after clearing only generated incremental packageDebug cache (stale classes.dex map); cached rebuild 5.3s. APK: frontend/build/app/outputs/flutter-apk/app-debug.apk, 190,821,290 bytes, SHA-256 944C126D84406F7DF53B84DD43E34C14E59F250A2747130C97F722C94375FA6F. Ignored SDK launcher shim and original local SDK path were restored after validation. CI includes new Node tests, but CI has not run here.

Acceptance still open: actual Samsung camera/gallery/cancel/access errors, upright/rotated/blurred song photos, diacritics and accidentals, source reopening after process restart, interrupted-picker recovery, and live-browser CDN/IndexedDB behavior. No real-photo accuracy or latency benchmark is claimed. Next concrete step: stop the old app, flutter pub get, flutter run -d R3CY80EBGAB, then Add song → Take photo/gallery → correct/confirm → Create song → reopen Original photo. Existing Phase 2 instrument/latency gaps remain open.

2026-10-20 Add song correction: the old action merely switched to the cached new-chart draft and could appear inert. It now opens a title/lyrics form, validates bracketed chords, saves a distinct project with revision 1, and opens that song only after persistence succeeds. Cancel preserves the current editor; switching after creation retains its session draft. New songs use C-to-C options to avoid an automatic key change. Full Flutter suite: 71 passed; lib/test/tool analysis clean. Regression covers empty-title validation, creation, cursor insertion, cancel, second-song creation and preservation of the first song. README updated. Physical Samsung/live-browser validation of the creation dialog remains pending; next step is Create song on the running app followed by reopen from My Projects.

Song-page visual verification: updated the preview script for the new card; both 320px and 1440px preview renders passed and were visually inspected for chord/lyric alignment. Final lib/test/tool Dart analysis found no issues. PNGs are in ignored .tooling/phase3-preview. These are widget renders, not live browser/device evidence.

2026-10-20 Phase 3 song-page iteration: added a song reading card with bracketed chords rendered above aligned lyrics, lyrics-only toggle, font sizing, Add song entry point and validated chord insertion at the lyric cursor. Uses existing local project/revision storage and transformations; no public catalogue or cloud publishing. README documents authoring. Full Flutter suite passed 70 tests; an additional end-to-end widget test then passed for invalid chord rejection, cursor insertion and saved source text (three editor tests passed). Dart lib/test analysis passed. SDK tests required temporary M: mapping due to the existing path-with-spaces native-hook failure. New APK/Web builds and physical Samsung/live-browser acceptance have not been run for this iteration. Next concrete step: author and save a song on Samsung, reopen it and check chord alignment, transposition and export.

Final Phase 3 artifacts: debug APK at frontend/build/app/outputs/flutter-apk/app-debug.apk (178,559,122 bytes; SHA-256 1D3BAC8E8DDD84DDC07F9982C5729D21055AE83119CECCFA962E4CD829CE77E6), final cached Android rebuild 16.2 seconds, Web release 43.0 seconds including WASM dry run. The ignored SDK launcher shim was restored from its backup after validation. Full source analysis/formatting are clean; 68 regression tests and two visual preview renders passed. Device/browser export acceptance is still pending.

Phase 3 completion verification: all 68 tests passed, clean lib/test/tool analysis and formatting, Android debug APK build passed, Web release build passed with WASM dry run. Two preview-render tests passed with local fonts; mobile/desktop PNGs visually inspected. New coverage includes authored lead-sheet text, instrument round trips, altered degrees, modifiers, column alignment, branching/lineage, save/reload/undo/redo, corruption/failure/size/stale-generation rejection, backup round trip and native export contracts. Browser helper initialization failed; Chrome runner initially lacked package:test (now resolved from cache), then stalled at the test host and was stopped. No Chrome-runtime pass or attached ADB device. Android packaging required a reversible shim of the ignored workspace SDK launcher to invoke its cached tool; no product processing was changed. SharedPreferences charts are bounded local text, not a transactional multi-tab store. Next concrete step: physical Samsung and live-browser save/reopen, export/cancel and JSON restore acceptance; see docs/validation.md and docs/transposer.md. Phase 2 real-instrument/latency acceptance is still open independently.

Historical Phase 3 initial milestone: Web release compilation passed in 41.3 seconds, including WASM dry run; existing non-fatal Cupertino font warning remained. Android compilation has since passed as recorded above; live browser acceptance remains pending.

Historical Phase 3 initial milestone: 47 Flutter tests passed and lib/test Dart analysis was clean. This has been superseded by the completed feature implementation and 68-test result above. The Phase 2 instrument/latency acceptance gaps remain open independently.

The user confirms Android tuner execution on Samsung SM S938B but reports unstable detection. Added a five-frame median/log-frequency smoother, two-frame large-jump confirmation, and a labeled 0.9-second hold across rejected PCM frames. RMS gate lowered to 0.003; periodicity rejection unchanged. Added headstock-inspired string buttons and a larger target-note display. New regression fixtures cover dropouts, outliers, string changes, jitter, and quiet tones. Phone acceptance of this iteration is pending. Earlier Android-not-running statements above are historical.

Verification for this iteration: all 41 Flutter tests passed, including 320px/1.5x text responsive layout, and targeted Dart analysis found no issues. Used temporary M: workspace mapping and explicitly compiled the objective_c hook to bypass local SDK path-with-spaces/cache problems. No new Android APK or real-device stability benchmark was run by the agent.
