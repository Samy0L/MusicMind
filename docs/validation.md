# Validation record - 2026-10-19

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
