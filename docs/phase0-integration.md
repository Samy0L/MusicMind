# Phase 0 integration into the existing application — 2026-10-22

Historical report: the complete authoritative design specification is now present and was read for the [2026-11-16 refresh](design-refresh.md). That report supersedes the specification-availability, palette, tuner-control and detail-navigation descriptions below; the current raster inventory contains 45 files.

The Flutter application remains in `frontend`. No project was regenerated and no dependencies were added or removed. The separately mentioned complete Phase 0 specification was not present as a standalone specification; the supplied requirements and local visual references guide this integration.

## Architecture and protected functionality

Later 2026-10-22 follow-up expanded the tuner visual refactor to match `tuner.png`: centered headline, green glow, colored dial, note beneath it, honest Tuned/waiting status, circular string controls and detailed native-painted headstock. This supersedes the gauge-only scope stated in the original integration paragraph below. All audio processing remains unchanged; see the latest validation/checkpoint evidence.

`main.dart` retains storage initialization, failure recovery, Riverpod and go_router. `/` redirects to `/tuner`; `/songs`, `/tuner`, `/tools` are the main pages. `MusicWorkspace` owns one horizontal PageView (initial page 1), retained page widgets and a centered rounded bottom navigation bar. Swipes and tabs update the URL and selected destination. Subscreens share the shell; the PageView remains mounted behind them. Android back from the outer tabs returns to Tuner; pushed screens retain router back behavior. The dashboard, projects, settings and transposer remain accessible.

Protected source files were left unchanged: `features/tuner/controller.dart`, `pitch.dart`, every `capture*.dart` adapter, native Android capture/permission handling and Web AudioWorklet assets. The only tuner screen changes are its arc gauge painter and punctuation in three status labels. The gauge still consumes actual cents and renders a needle only when a pitch exists. Calibration, presets/custom tuning, string selection, frequency, confidence/RMS, waveform, lifecycle stop, permission cancellation, start/stop and errors retain existing implementations. No microphone input is fabricated.

The new song library uses existing locally saved chart projects and opens the existing transposer editor for those songs. Search, local favorites and library filters accompany two clearly labeled original demonstration songs. Demonstration detail uses the existing deterministic ChartOptions transformation and SongSheet chord alignment; key/transpose and chord visibility alter a reading preview. Existing authoring, OCR/photo imports, immutable revisions, JSON restore and text/ChordPro/JSON exports remain in the existing editor. Favorites use a separate SharedPreferences key; charts and settings schemas are unchanged.

Tools opens dedicated chord-detector, harmonizer and transcription interfaces. Processing controls are unavailable and explain the absent engines. Transcription includes recording/upload sections, an empty waveform area, instrument/settings controls, status, key/tempo/meter information, and disabled PDF/MusicXML exports. Its optional notation is labeled SAMPLE ONLY and never presented as audio analysis. No audio is captured by these preview modules.

## Design inspection

Actual directory: repository-root `lib/assets/design_references`, outside Flutter's `frontend/lib`. All 44 decodable images were reviewed, including extensionless JPEG/PNG web assets and duplicate saved-page resources. `tuner.png` is JPEG content despite its filename. No WebP assets were found. `tools.png` and `tuner.png` were opened individually; the three avatar PNGs were also opened individually. All assets, including the remaining extensionless files, were opened in an indexed contact sheet. The complete ordered inventory is in [design-reference-inventory.txt](design-reference-inventory.txt).

The references show dark production interfaces, teal controls, rounded cards, a semicircular tuner, headstock string targets, transcription settings and score areas. These are recreated with Flutter widgets/painters, never static screenshot backgrounds. Captured examples from other music apps guide spacing and density only; they do not imply implemented recognition/transcription. The saved HTML pages themselves are conversation/browser exports, not additional Flutter source.

## Changed files

Modified: `frontend/lib/main.dart`, `frontend/lib/core/design.dart`, `frontend/lib/features/tuner/screen.dart`, `frontend/test/widget_test.dart`, `frontend/test/responsive_test.dart`, `README.md`, `AGENTS.md`, `docs/architecture.md`, `docs/validation.md`.

New: `frontend/lib/features/workspace.dart`, `frontend/lib/features/songs.dart`, `frontend/test/workspace_test.dart`, `frontend/tool/preview_workspace.dart`, this report and `docs/design-reference-inventory.txt`.

Unrelated pre-existing staged `.idea` changes and the user's reference folder were not altered.

## Remaining acceptance

No Android microphone hardware testing is claimed. Recheck Samsung permission denial/grant/cancel, start/stop, real guitar and silence, calibration/custom tuning, swiping during capture, app background/foreground and errors. Existing real-instrument accuracy/latency acceptance remains open. Browser live microphone, visual and storage acceptance also remains open. Tool analysis engines, genuine score rendering/export and an authorized online song catalogue remain unavailable. Demo key changes are reading previews; use the existing editor for durable song edits. Horizontal scrolling preserves long-line chord alignment.

Final automated and build evidence is recorded in `docs/validation.md` and the project checkpoint.
