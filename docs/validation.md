# Cântări functional increment — 2026-11-16

See [audit, plan, schema and remaining scope](cantari-development.md). This pass adds search/recency/saved-song reader/key persistence and fixes rename provenance preservation without changing the tuner or introducing audio tools.

- Final `flutter test --no-pub --reporter expanded`: **128 passed**. The first full run exposed an outdated search selector matching both the query field and title; the corrected selector and final full suite pass. Coverage includes all 12 major/minor transposition steps, complex suffixes/slash basses, Romanian anchors, source/history immutability, favorites/reload/recency, corrupt/failed writes, dropdown rollback, slow writes and retained drafts.
- `node --test test/web_audio.test.cjs test/photo_web.test.cjs`: **7 passed**. Mocked boundaries, not live microphone/OCR acceptance.
- Backend pytest: **4 passed**, one existing Starlette/httpx deprecation warning. Default Windows pytest temporary directory raised WinError 5 and its cache was unwritable; a fresh unique `.tooling/cantari-pytest-<id>` basetemp with `-p no:cacheprovider` resolved setup without source changes. Disposable SQLite migration coverage does not establish PostgreSQL acceptance.
- Formatting: **60 lib/test/tool Dart files, 0 changes**. Full analysis: **0 errors, 0 warnings, 25 Material-import deprecation infos**, `--no-fatal-infos` exit 0. Final preview-tool analysis adds no errors/warnings (same import info).
- Two `preview_workspace.dart` render tests passed at **320×1000/1.5× text** and **393×852**, with simulated 24dp Android insets. Eighteen PNGs were generated. Both new minor-reader views were inspected: key controls, original mode, transposed slash chords/sections and scrolling remain usable. The large-text selector label uses ellipsis and retains its accessible full label. These are widget captures, not live-device evidence.
- All **21 protected controller/DSP/capture/platform SHA-256 values match** `.tooling/design-review/protected-before.json`. Scoped changed-file whitespace checks pass. Full diff also reports a pre-existing trailing blank line in docs/tuner.md outside this increment; it was retained.
- Android `flutter build apk --debug --no-pub`: **passed in 38.0s**. APK **209,947,846 bytes**, SHA-256 **73708B5BC50FD376DDDAE1FF3720E55AF5CDB3177D015D8AFDE9A7EF3CC11F86**, `frontend/build/app/outputs/flutter-apk/app-debug.apk`. Existing future Gradle/AGP/Kotlin support warnings remain.
- `flutter build web --no-pub`: **passed in 56.9s**, including WASM dry run. Output: `frontend/build/web`. Compilation does not prove live browser storage/download/microphone behavior.

No physical Samsung/live-browser acceptance was performed. Next: search `pasii`/`Pașii`, read saved major/minor songs, change keys/slash chords, restart and check key/favorites/Recente, Edit with a cached draft, then unchanged tuner permission/start-stop/swipes/background. Complete remaining Cântări metadata/sections/import/PDF/library-backup work before live chords/harmonizer/transcription.

# Validation record - 2026-10-19

## 2026-11-16 authoritative Android-first UI refresh

Read the complete authoritative specification and reviewed all 45 raster references, including extensionless/duplicate resources and the new three-screen concept. The archived swipe SVG was decoded and inspected. See [implementation and changed files](design-refresh.md).

Final full Flutter regression suite: **101 passed**. Node Web audio/photo adapters: **7 passed**. Formatting across lib/test/tool: **54 files, 0 changed**. Flutter 3.50.0 / Dart 3.14.0 analysis reports **0 errors, 0 warnings and 23 informational `package:flutter/material.dart` deprecations**. Plain `flutter analyze --no-pub` exits 1 because infos are fatal by default; `--no-fatal-infos` exits 0. No lints were suppressed. Earlier compile errors in const icon-button parents were fixed. This is not a completely clean analysis claim.

Regression coverage adds >=48dp mapped string targets, synthetic low-E manual→Auto recovery, held-reading distinction, permission cancellation/error visibility, background capture release, pushed-route Back/state retention, gesture-inset clearance, genuine song filters/recency/favorites, large text and score width/disabled exports. An initial 320dp/1.5x song-header overflow was fixed by adaptive stacking. Painted text font inheritance and a zero-width accessibility dial were found through render inspection and fixed; a regression now checks active dial dimensions.

Six final render tests passed, generating 48 widget PNGs under ignored `.tooling/design-review/previews`: 320×1000 at 1.5x text, 360×740, 360×800, 393×852, 430×932 and 1440×1100. Phone fixtures use 24dp simulated top/bottom Android insets. All six contact sheets and selected full-size views were inspected, including idle and explicitly synthetic live/flat/held tuner states, songs, Tools and scrollable sample notation. These are widget renders with local fonts, not device/live-browser evidence. Before/after SHA-256 checks match all 21 recorded protected controller/DSP/capture/native/Web files; `git diff --check` passes.

Android packaging initially stopped before app compilation because installed Flutter 3.50.0 requires AGP >=9.1.1; the project had 9.1.0. Updated only the AGP patch version to 9.1.1, without bypassing dependency validation. The SDK also refreshed five development test/analyzer lockfile entries automatically. No runtime dependencies, capture logic or permissions changed. Final `flutter build apk --debug --no-pub` **passed in 369.3s**, including uncached dependencies. Artifact: `frontend/build/app/outputs/flutter-apk/app-debug.apk`, **188,950,030 bytes**, SHA-256 `1233E267712C7AFF56B923EF05CC6324D6F77849E1C108B71586247C420832F6`. This is a debug build, not a signed release. Future-support warnings remain for Gradle/AGP/Kotlin; no broad toolchain migration was attempted. Generated Android `build/reports` output is now ignored. No new Web build was run.

Remaining: actual Samsung microphone/real guitar/silence/latency, system insets and accessibility text, swipes/manual→Auto/background cleanup, song import/read/transpose/export, and live-browser acceptance. Recognition/harmonization/transcription engines remain unavailable. No phone or browser processing benchmark is claimed.

## 2026-10-22 minimal headstock connectors and string-label alignment

`dart format .` processed 49 files; `flutter analyze` found no issues. Sixteen responsive/workspace/preview tests passed, including a new all-six-label geometry and callback test using standard MIDI targets E2/A2/D3/G3/B3/E4. The test checks each label center against the shared attachment fraction, the correct side, D/A/low-E vertical ordering and each tap's original selection index. Existing phone zero-scroll, safe-inset, larger-text and synthetic-PCM capture-retention/start-stop tests remain passing. Final phone preview at 393dp was visually inspected. Yellow tuning-key heads and metallic peg shapes were removed; labels and string paths now meet through grey horizontal connectors. Label-circle diameter scales to prevent neighbor overlap.

Protected tuner controller, pitch/DSP and native/Web capture source paths have no Git diff. No new APK, physical-device microphone test or live-browser acceptance is claimed. Changed files: tuner screen, responsive test, tuner documentation, validation log and AGENTS checkpoint. Next: verify actual-phone alignment and string selection while tuning a real instrument.

## 2026-10-22 balanced tuner layout and idle-text removal

Formatted the four changed Dart files; flutter analyze found no issues. Forty-seven selected tests passed: responsive, workspace lifecycle, tuner controller, pitch estimation/tracking, and four viewport render tests. Zero-scroll and visible-controls checks pass at 360x740, 360x800, 393x852, 430x932 and 412x915 with simulated 24px top/bottom Android safe insets. Tests assert the three removed idle phrases are absent and the Auto string control stays near, but above, navigation. Existing 320px/1.5x text layout, synthetic-PCM live-frequency/Tuned feedback, capture retention across main tabs, stop/disposal, watchdog and permission cancellation regressions pass. Render previews at 360/393/430dp were opened and visually inspected; ignored PNGs are `.tooling/phase0/tuner-360.png`, `tuner-393.png`, `tuner-430.png`.

Pre/post SHA-256 checksums match for tuner controller, pitch/DSP, capture factory, Android Dart adapter and Web Dart adapter. No audio/state logic was edited. New UI feedback uses actual pitch and preserves held-reading distinction. No APK build or device/browser microphone test was run for this refinement; hardware accuracy/latency acceptance remains open. Next: validate this spacious layout and actual instrument capture on Samsung, including system text/inset settings.

## 2026-10-22 compact tuner layout

`dart format .`: 49 files, final 0 changed. `flutter analyze`: no issues. Ten targeted tests passed across responsive, workspace lifecycle and preview tooling. Added explicit 360x800 and 412x915 layout checks with 24px top/bottom safe insets: zero scroll extent, Start/Auto controls hit-testable and above navigation, removed dropdown/chromatic/help text absent. Existing 320px at 1.5x text-scale route checks and synthetic PCM capture-retention/start-stop/disposal tests pass. The first 360x800 check caught 12px of scroll; increasing the fixed-control height budget resolved it without changing capture logic. Preview renders regenerated at 320/1440px; phone tuner render visually inspected. No new APK, hardware microphone, latency or live-browser result is claimed. Next: run on Samsung to accept actual safe insets, font settings, Start/Stop and instrument behavior.

## 2026-10-22 tuner reference-photo visual refinement

Full Flutter suite: 79 passed; flutter analyze clean; changed Dart files formatted. The existing synthetic-PCM lifecycle regression now also confirms that out-of-tune A4 against guitar string targets does not show Tuned and accepted synthetic E2 does. Main-page state/capture retention, explicit stop and disposal still pass. Two preview render tests passed; final 320px and 1440px tuner screenshots were opened and visually inspected under `.tooling/phase0/tuner-320.png` and `tuner-1440.png`. A missing flat glyph in the local preview font was corrected with a native symbol painter. No screenshot is used as an application background.

Final Android debug APK: build passed in 24.9s; `frontend/build/app/outputs/flutter-apk/app-debug.apk`, 211,642,446 bytes, SHA-256 `223FE98A447607813D7C9DF24676288274B6F7EDA3BA6A245A5273D98149F6DA`. Controller, DSP/tracker, capture adapters, native Android audio/permission and Web capture source paths have no Git diff. Production changes are confined to the tuner screen; test changes extend `workspace_test.dart`. No physical microphone testing or new Web build was performed. Next acceptance is the updated layout, real guitar/silence/start-stop, string selection and swipe retention on Samsung.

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
# 2026-10-20 song page iteration

## Gradle native-access warning

Reproduced System::load from native-platform on Gradle 9.3.1 / JetBrains JDK 25.0.3. Configured --enable-native-access=ALL-UNNAMED in both wrapper launchers and daemon org.gradle.jvmargs. Windows gradlew --version and gradlew help --console=plain then passed without the restricted-native-access warning (help: BUILD SUCCESSFUL, 19s). POSIX launcher not executed here. Existing AGP/Kotlin compatibility deprecation warnings are separate and remain. This was a launcher configuration check, not a new APK build.

## Camera/gallery import verification

Final source: 76 Flutter regressions passed, seven Node Web audio/photo adapter tests passed, clean lib/test/tool analysis and formatting (45 Dart files). New coverage includes geometry/unknown-text preservation, slash-chord anchors/transposition, required review/correction/source persistence, picker cancellation/failure/late completion, failed-save retry, and shared-photo duplicate/delete retention. CI now includes the photo Web adapter tests; no CI execution is claimed.

Real Tesseract.js 6.0.1 English/Romanian OCR ran on tool/fixtures/song_photo.png, an original authored synthetic printed sheet. Output contained 16 words and the intended C, G/B, Am7 and F symbols; the actual output geometry passed a separate Dart chart/transposition test. This is not a real-camera dataset, browser-runtime pass, ML Kit evaluation or recognition benchmark. Two photo-review widget renders at 320/1440px passed and were visually inspected with the image loaded. OCR JSON/PNGs are in ignored .tooling/photo-ocr-validation.

Final Android debug packaging passed: 190,821,290 bytes; SHA-256 944C126D84406F7DF53B84DD43E34C14E59F250A2747130C97F722C94375FA6F. A known missing Git-metadata launcher problem required the reversible cached-tool shim. A later incremental packageDebug run failed with a stale classes.dex mapping; clearing only the verified generated packageDebug cache resolved it (final cached build 5.3s). Launcher and original Android local SDK path were restored. Web release compilation passed in 38.8s including WASM dry run; existing nonfatal Cupertino font warning remains.

Samsung/live-Web acceptance is pending: camera/gallery access, cancel/denial, real-page orientation/blur/accidental/diacritic accuracy, correction/save/reopen/source-photo persistence, Android lost-picker recovery, browser model downloads and IndexedDB/quota failures. Photos are local, capped at 12 MiB/24 MP, with 100 MiB application photo storage and 60s Android/90s Web recognition bounds. Cross-store crash cleanup is not transactional; chart backups exclude originals/provenance. See [photo import](photo-import.md). Native plugins require a full stop and flutter run after flutter pub get.

Add song fix: replaced the cached-draft switch with an explicit creation dialog and durable new project save. Full suite passed 71 tests; lib/test/tool analysis found no issues. Regression exercises title validation, first-song save, chord insertion, cancel and creating a second song without modifying the first. New song options use C-to-C. Live phone/browser dialog and keyboard acceptance remains pending. Restart the running Flutter application to load the fix.

Final visual QA: both 320px and 1440px preview renders passed and were visually inspected; chord/lyric alignment is visible in the new card. Updated preview tooling targets Transposed song. Final lib/test/tool analysis found no issues. These renders do not establish live browser/device acceptance.

Phase 3 now renders bracket anchors as chords above lyrics and offers lyrics-only display, font sizing and validated chord insertion at the text cursor. Existing revisions remain the storage model. Full Flutter suite: 70 passed before adding the cursor insertion test; the updated three-test editor file subsequently passed, including invalid chord rejection and saved lyric/chord text. New renderer coverage checks adjacent long chords, plain lyrics, blank lines, alternating pairs and 320px lyrics-only rendering. Dart lib/test analysis passed. Execution used temporary M: mapping after the direct SDK native-hook runner failed on spaces in the workspace path. No new Android/Web package build or live platform acceptance is claimed. Check Samsung and browser author/save/reopen/transpose/export next.

# 2026-10-22 Phase 0 integration into existing Flutter app

`flutter pub get` passed; `dart format .` processed 49 files and the final pass changed none; final `flutter analyze` found no issues. The complete Flutter suite passed 79 tests. A later visual-only desktop tools-card correction passed eight targeted responsive/navigation/preview tests. Seven Node Web audio/photo adapter tests passed. Two render tests generated eight phone/desktop screen captures at 320/1440px; all were visually inspected, with the final desktop Tools layout additionally opened at full resolution. Screenshots are ignored artifacts under `.tooling/phase0`.

New regression coverage verifies default Tuner route, main-page swipes/tab synchronization, identical retained tuner State, one capture start across navigation, genuine estimator output from explicitly synthetic 440 Hz PCM driving frequency/gauge, explicit stop and disposal cleanup, Android back, library search/favorite persistence, deterministic demo transposition, and explicit sample-score labeling. Existing permission-cancellation, errors, no-sample watchdog, silence/dropout, DSP, persistence, photo, revision and export tests remain in the suite. No hardware microphone acceptance is implied by synthetic fixtures or mocked browser boundaries. The unchanged watchdog stopped the first navigation fixture after it sent no samples for three seconds; providing PCM between gestures corrected the fixture.

Final `flutter build apk --debug` succeeded in 17.5s (initial build also succeeded in 127.1s). Artifact: `frontend/build/app/outputs/flutter-apk/app-debug.apk`; 211,632,719 bytes; SHA-256 `4E89C6E71103D5A9D981FCA72D0862FA3985AB6B4A4108304C56AEE7069B60C4`. Installed C:/Project/flutter worked directly, without SDK launcher changes or drive mapping. Protected capture/controller/DSP/native/Web source paths have no Git diff. Dependencies and lockfile were not changed.

Remaining: physical Samsung permission/start-stop/real guitar/silence/latency/calibration/navigation/background acceptance; live-browser microphone/storage/visual acceptance; prior real-photo/OCR acceptance. No new Web build was run. Chord recognition, harmonization and audio transcription remain unavailable; sample notation and demo songs are explicit illustrations. Full scope, file lists and inspected-reference inventory: [integration report](phase0-integration.md).

# Visual fidelity rebuild — final evidence, 2026-11-16

See [scope and exact files](visual-fidelity-rebuild.md). The approved three-screen reference was available and inspected. This new record supersedes earlier same-day presentation/build artifacts; historical acceptance gaps remain.

- Flutter 3.50.0 / Dart 3.14.0: full suite **101 passed** after final route-keyed header correction. Synthetic PCM exercises real pitch estimation, target/cents presentation, manual/Auto, held status, permission errors/cancel, start/stop, background disposal and navigation retention. This is not phone microphone evidence.
- Node audio/photo adapters: **7 passed**; mocked browser boundaries.
- `dart format --output=none --set-exit-if-changed lib test tool`: **55 files, 0 changed**.
- `flutter analyze`: **0 errors, 0 warnings, 24 informational Material-import deprecations**. Default fatal-info analysis exits nonzero; it is not completely clean. No framework-wide Material package migration was attempted.
- Six preview tests passed; **48 captures** at 320×1000 (1.5× text), 360×740, 360×800, 393×852, 430×932 and 1440×1100. Mobile fixtures include 24dp top/bottom insets. Final three-screen contact sheet at 360/393/430 plus short-phone/accessibility/desktop samples inspected. Comparison corrections include compact filters, actual flat glyph, button font, visible long errors, large-text nav and retained header. Captures and logs: ignored `.tooling/fidelity-*` and `.tooling/design-review/previews`.
- SHA-256 comparison against the existing protected manifest: **21 files checked, 0 changed** for audio/controller/DSP/native/Web sources. No persistence/theory changes.
- Final `flutter build apk --debug --no-pub`: **passed, 23.8s, Flutter exit code 0**. `frontend/build/app/outputs/flutter-apk/app-debug.apk`: **209,933,096 bytes**, SHA-256 **38E35C32D37BB3C2F9AD45A57410D2AB5CC4DF94B226D8B9F3632BB9E7BFAA9A**. Gradle/AGP/Kotlin future-support warnings remain. First build also succeeded; PowerShell's stderr redirection reported a misleading shell failure despite the Built result, so the final build explicitly captured Flutter's native exit code.

No phone installation, live microphone/instrument/latency test, live browser or new Web release build. Next: Samsung SM S938B actual system/font layout, permission/start-stop, guitar/silence/manual→Auto, retained swipes and background release, then song search/favorites/transposition. Recognition/harmonization/transcription remain unimplemented and are disclosed within their detail screens.

