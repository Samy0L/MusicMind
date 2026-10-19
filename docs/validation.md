# Validation record - 2026-10-19

## Phase 3 feature implementation verification

Final artifact rebuild after the availability-label update: Android debug APK passed (16.2 seconds with cached dependencies), Web release passed (43.0 seconds, WASM dry run succeeded). APK: `frontend/build/app/outputs/flutter-apk/app-debug.apk`, 178,559,122 bytes, SHA-256 `1D3BAC8E8DDD84DDC07F9982C5729D21055AE83119CECCFA962E4CD829CE77E6`. This is a debug build, not a signed production release. The temporary ignored SDK launcher shim was restored from its backup after validation. No source dependency on that shim or M: mapping was introduced.

- Full Flutter suite: 68 tests passed. Dart analysis across lib/test/tool found no issues; formatting check passed. Coverage includes typed qualities/suspensions/additions/alterations, scales/triads, advanced symbols/inversions, major/minor enharmonic round trips, Roman/Nashville altered and bass degrees, positive/negative/octave offsets, B-flat/E-flat/F instrument round trips, lyric anchors/column growth/CRLF, malformed/oversized input, immutable originals and branches, save/reload/undo/redo, stale generation/lineage rejection, legacy/corrupt storage, failed and oversized persistence, backup round trips and native export channel cancellation/errors. The lead-sheet fixture is self-authored deterministic text, not recorded music or benchmark evidence.
- Android debug APK build passed. Native export bridge compiled with ACTION_CREATE_DOCUMENT. Device enumeration via ADB returned no attached devices, so installation, picker cancellation/write/reopen and restored backup behavior on Samsung remain unverified. Earlier Gradle download and Git-metadata failures below are historical; the ignored workspace launcher was backed up and temporarily shimmed to invoke the cached Flutter tool.
- Web release build passed, including WASM dry run. Existing non-fatal missing Cupertino font-family warning remains. Live browser export completion and persistence acceptance remain unverified.
- Rendered desktop/mobile widget previews passed at 1440/320px and were visually inspected with actual local sans/monospace/icon fonts. PNGs are in ignored `.tooling/phase3-preview`; reproduce with `flutter test tool/preview_transposer.dart` on this Windows setup. Responsive tests separately include 320px at 1.5x text and 600/1440px. These screenshots are Flutter test renders, not browser/device screenshots.
- Windows/browser UI helper failed to initialize (sandbox setup error). Initial `flutter test --platform chrome` failed because package:test was missing; a compatible cached dev dependency was added. Retry launched headless Chrome but stalled at the test host and was stopped. No Chrome-runtime test pass is claimed. Concurrent Chrome/VM checks collided on generated shader assets; generated test assets were moved to an ignored backup and the sequential VM rerun passed all 68 tests. No product theme/processing behavior was changed to hide environment failures.

Feature implementation covers Phase 3; full platform acceptance remains open. Next: on Samsung SM S938B, save/reopen an advanced-symbol chart, undo/redo, export/cancel TXT/ChordPro/JSON and restore the JSON into a new project. Repeat in a supported live browser, including an external ChordPro viewer. Single-editor local text storage is bounded; multi-tab transactional persistence is not implemented. See transposer.md for conventions and supported grammar.

## Phase 3 initial milestone

Web release build also passed (41.3 seconds), including the WASM dry run. The existing non-fatal Cupertino font-family warning remains. This verifies compilation, not live browser behavior.

All 47 Flutter tests passed; Dart analysis of lib/test found no issues, and formatting ran successfully. New cases cover advanced suffix structures, slash bass, major/minor spelling, borrowed chords, round trips, double accidentals, invalid charts, lyric anchors/CRLF retention, source preservation and stale-output invalidation. Responsive route tests now include /transpose at 320/600/1440px, including 1.5x text at 320px. These are deterministic text fixtures and widget tests, not device acceptance. The existing M: workspace mapping/native-hook workaround was needed again. Android build/device clipboard and live browser acceptance were not run for this milestone. See transposer.md for remaining scope.

Phase 0 and Phase 1 foundation are present. Phase 2 tuner source implements real local PCM processing. Full platform/device acceptance remains open; no real-instrument accuracy benchmark is claimed.

## Executed
- Backend pytest: 4 passed. Health/OpenAPI, database readiness success/sanitized failure, CORS and SQLite migration round trip. Migration paths now resolve from the configuration file; tests pass from repository root and backend directory. One upstream Starlette/httpx deprecation warning remains.
- Flutter tests: 37 passed. Persistence/validation/corruption, project creation/navigation, layouts at 320/600/1440 px (320 with 1.5x text), YIN fixtures at 44.1/48 kHz from E1 through E6, detuning/DC/noise/silence, strong second harmonic, capture cancellation/error and missing-PCM timeout.
- Node Web adapter tests: 4 passed. Worklet framing/zero output at 48/96 kHz, late permission cleanup, denial cleanup and PCM forwarding with mocked browser API boundaries. These are unit fixtures, not live microphone evidence.
- Dart analysis: no issues found. Dart formatting passed.
- Final Web release build passed after all DSP/UI changes (71.6 seconds). WASM dry run also passed. Flutter emitted a non-fatal missing Cupertino font-family warning; the application uses Material icons.
- Previous foundation checks also parsed Android/Web manifests and compiled Python sources.

## Remaining acceptance
Dependencies are installed/resolved. frontend/pubspec.lock and backend/uv.lock are real generated lockfiles. Earlier package-download blockers are historical. SDK metadata reports Flutter 3.47.7 stable / Dart 3.13.5.

The installed Flutter SDK is read-only to the agent. An ignored workspace SDK copy was used. Its path contains spaces, exposing a native-hook command quoting failure; a temporary M: substitution of the workspace allowed tests and Web builds. This is an agent-local workaround, not a source dependency.

Android debug build attempted using the installed Android SDK and Android Studio JBR. Gradle 9.3.1 download failed due to denied network access. Kotlin adapter compilation and physical/emulator microphone tests remain unverified. No APK is claimed.

Docker remains unavailable/on no PATH. PostgreSQL/Redis/MinIO and PostgreSQL-specific migration checks remain pending; SQLite tests do not replace PostgreSQL checks. Private server CRUD is absent until authentication/ownership exists.

Browser automation had no available browser; opening the in-app browser returned unavailable. Live microphone, visual screenshot QA, permission UI, reload persistence and real input latency have not been verified. Responsive widget tests do not replace browser/device QA.

See tuner.md for the manual microphone/device protocol. CI includes backend tests, PostgreSQL migration round trip, Dart analysis/tests, Node adapter tests and Web build; CI itself has not run here.

## Tuner stability and layout iteration ? 2026-10-19

User confirms the previous Android tuner runs on Samsung SM S938B, but reports unstable detection. Updated bounded held-reading display, log-frequency smoothing, jump confirmation, quieter RMS gate, and headstock-style string controls. All 41 Flutter tests pass, including new tracking/quiet-tone tests and responsive 320/600/1440px layouts. Targeted Dart analysis is clean. Updated Android behavior and appearance still require physical-device acceptance; no new accuracy/latency benchmark is claimed.
