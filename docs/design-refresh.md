# Android-first design refresh — 2026-11-16

The complete [MusicMind_AI_Design_Spec.md](../lib/assets/design_references/MusicMind_AI_Design_Spec.md) is the authoritative UI/UX brief. This refines the existing Flutter app in `frontend`; no application was regenerated.

## Reference inspection

Reviewed all 45 decodable raster references: the new three-screen `MusicMind AI Neon Tuner Showcase.png`, `tools.png`, `tuner.png`, extensionless images, archived-page duplicates and small favicon/avatar assets. The saved HTML pages also contain a repeated embedded SVG swipe-direction diagram; its decoded geometry/text was inspected. The ordered raster inventory is [design-reference-inventory.txt](design-reference-inventory.txt). Reference images remain outside the application assets; none is used as a screen background.

The written brief takes precedence over neon decoration and obsolete controls in mockups. Native Material widgets use graphite `#0C1218`, panel `#15252D`, outline `#29424A`, teal `#1ED9BE`, amber `#F0B54B`, error `#EE4D68`, consistent typography, 8dp spacing and minimum 48dp interactive targets. Light theme remains available.

## Incremental implementation

- Tuner: functional −50/0/+50 semicircle, with teal matching the unchanged ±5-cent confirmation threshold. Real note/octave/Hz/cents/status share the dial; held readings remain labeled and cannot confirm tuning. Six mapped targets use thin grey connectors and at least 48dp hit areas. Front-view left D/A/low E and right G/B/high E retain the same low-to-high indices. Start Tuner/Stop Tuner is dominant; Auto String restores nearest-string selection. Large text, short windows and errors can scroll. Removed preset/chromatic/grid/help controls stay absent; A4 remains in Settings.
- Cântări: Romanian search and one compact horizontally scrollable filter row, dense song rows, persisted favorites and genuine saved-song recency/chord filters. Demo detail has original/current key and compact minus/key/plus controls. Existing structural transformations and anchored SongSheet rendering remain in use. Original demos are labeled.
- Tools: three unified modules with restrained teal waveform, violet harmonic paths and gold staff motifs. Dedicated details remain explicit unavailable previews. Transcription has four stages, an empty audio surface, instrument choice, unknown estimates and disabled processing/exports. Optional original notation says Exemplu/SAMPLE ONLY and retains a 640dp horizontally scrollable staff.
- Navigation: initial Tuner and retained horizontal Cântări/Tuner/Tools pages remain. The centered pill clears safe insets on root pages. Pushed details hide root navigation and pop through previous routes; the tuner stays mounted behind them.

## Preservation evidence

Before/after SHA-256 comparison matched all 21 recorded protected files: controller, pitch/DSP, capture contracts/factory/adapters, Web audio/worklet sources and Android source/permission resources. Frequency-to-MIDI, nearest-string selection, cents calculation, smoothing/gating and ±5-cent acceptance are unchanged. No audio service, native bridge, permission implementation, storage model, theory engine or editor was replaced.

Synthetic PCM is confined to regression/preview fixtures. App readings still require actual captured PCM. Tests cover manual→Auto recovery, held readings, permission cancellation/errors, background cleanup and retained capture during swipes. Existing persistence, photo import, revisions and file exports remain covered. Recognition, harmonization and transcription engines remain unavailable.

## Changed files for this refresh

Product: `frontend/lib/core/design.dart`, `frontend/lib/features/screens.dart`, `songs.dart`, `tool_surfaces.dart`, `workspace.dart`, `tuner/screen.dart`.

Tests/tooling: `frontend/test/navigation_design_test.dart`, `songbook_design_test.dart`, `tool_surfaces_test.dart`, `tuner_design_test.dart`, `responsive_test.dart`, `workspace_test.dart`, `widget_test.dart`, `frontend/tool/preview_workspace.dart`.

Build compatibility: `frontend/android/settings.gradle.kts` updates AGP 9.1.0→9.1.1, required by installed Flutter 3.50.0; `frontend/android/.gitignore` excludes generated build reports. `frontend/pubspec.lock` automatically refreshed five development test/analyzer packages to compatible versions. No runtime dependency or pubspec constraint was added. Documentation includes this report, README, AGENTS, architecture/tuner/validation records, historical integration notice and raster inventory. Pre-existing user edits were retained.

## Verification

Flutter 3.50.0 / Dart 3.14.0 from `C:/Project/flutter`:

- Full `flutter test --no-pub`: **101 passed**.
- Node Web audio/photo adapter tests: **7 passed**; browser boundaries are mocked.
- Formatting across lib/test/tool: **54 files, 0 changed**.
- `flutter analyze --no-pub`: **0 errors, 0 warnings, 23 informational Material-import deprecations** under the newer SDK. Default fatal-info policy exits 1; `--no-fatal-infos` exits 0. The existing Material import convention remains; a framework-wide import/dependency migration was outside this UI change. Analysis is not claimed completely clean.
- Six preview tests passed and generated **48 widget renders** at 320×1000 (1.5× text), 360×740, 360×800, 393×852, 430×932 and 1440×1100. Phones simulate 24dp top/bottom Android insets. Six contact sheets and selected full-size tuner/tool/song/score renders were visually reviewed. Synthetic live/flat/held renders are explicitly named fixtures. Artifacts are ignored under `.tooling/design-review/previews`.
- Android debug APK: **built successfully in 369.3s**, 188,950,030 bytes; SHA-256 `1233E267712C7AFF56B923EF05CC6324D6F77849E1C108B71586247C420832F6`. Future Gradle/AGP/Kotlin support warnings remain. No Web release build or device installation was performed.

Android packaging evidence is recorded in [validation.md](validation.md). No physical Samsung microphone, real-instrument accuracy/latency, actual system-inset/font-size or live-browser acceptance is claimed. Next: run on Samsung SM S938B; check permission/start-stop, real strings/silence, manual→Auto, swipe retention, background cleanup and song reading/transposition with actual text settings. Prior photo/export/backend acceptance gaps remain independent.
