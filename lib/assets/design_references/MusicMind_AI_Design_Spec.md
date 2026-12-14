# MusicMind AI — Android-first Design Reference

## Purpose
This is the authoritative UI/UX design brief for the existing Flutter app. The attached three-screen concept image is a visual reference, not a background image or a source of fictional live audio values. Implement with native responsive Flutter widgets. Preserve the existing working tuner logic, microphone permission flow, DSP, pitch calculations, state and lifecycle.

## Visual identity
- Personality: focused musician's instrument, elegant, tactile, precise; **not** generic gradient-heavy AI dashboards.
- Theme: near-black graphite `#0C1218`, elevated panels `#15252D`, outlines `#29424A`, primary text `#F2F6F6`, secondary text `#9EAFB4`, teal `#1ED9BE`, amber `#F0B54B`, error/off pitch `#EE4D68`.
- Typography: clean contemporary sans-serif, strong numerical hierarchy, legible Romanian diacritics. Use consistent 8dp spacing system and high-contrast hit targets >=48dp.
- Use extremely subtle wave motifs only as structural accents, not on top of content. Avoid glass blur everywhere, neon excess, stacked unrelated cards, and excessive visual decoration.
- Responsive portrait layout first for widths 360/393/430dp and limited viewport heights. No overlaps with status bar, Android gesture area or bottom navigation.

## Navigation
- Three horizontally swipable root pages: `Cântări` (index 0), `Tuner` (index 1, **initial**), `Tools` (index 2). From Tuner swipe right for Cântări and left for Tools.
- Centered floating pill navigation anchored above device gesture inset, in sync with page swipes. Root state should stay mounted if necessary to preserve microphone/audio state.
- Details (song, chord detector, harmonizer, sheet music, settings) are separate pushed routes with natural Back behavior, rather than extra root tabs. Avoid horizontal swipes clashing with a score editor or waveform timeline.

## Screen 1: Tuner — centerpiece
- The tuner opens first. Small logo/header, title, discreet tuning preset (only if it already exists), large *functional* semicircular cents gauge (-50 to +50), prominent detected note/frequency when a real signal exists, tuning status conveyed directly in the gauge rather than repetitive message cards.
- Below gauge: visually simplified guitar headstock. Exactly six labels linked clearly to the correct existing string indices and visual string positions; verify left/right mapping against actual displayed geometry, **do not guess from letters**. Use thin grey connectors, no yellow oval peg ornaments.
- Under headstock: a dominant `Start Tuner` / `Stop Tuner` control followed by a secondary `Auto String` control. Preserve its current meaning and behavior.
- Do not reintroduce the tuning dropdown, chromatic button, individual string button grid, or lengthy help paragraph if they were intentionally removed. Keep relevant working settings accessible via existing settings routes.
- No fake live readings. Maintain states: idle, requesting permission, listening, confident match, flat, sharp, unavailable/error. Model component heights using available viewport and keep sensible balance; do not cram the gauge and headstock together.

## Screen 2: Cântări — songbook and transposition
- Header `Cântări`, helpful search (`Caută o cântare...`), compact filters `Toate`, `Favorite`, `Cu acorduri`, `Recente` and high-density but legible song rows. Use licensed/original content only; illustrated song titles in mockups are **not proof of catalog ownership**.
- Song detail: title, songwriter if known, original key, current key, compact `[−] [key selector] [+]`, lyrics with precisely anchored chords above syllables, section labels and favorites.
- Transposition changes **all valid parsed chord symbols** instantly while preserving original lyrics and their anchors. Support inversions, minor, sevenths and meaningful enharmonic spelling. Do not rely on spaces or naive string replacement for alignment. Only authorized/demo original songs until rights to import external catalogs are confirmed.
- Readable on mobile. A vertical song view may scroll; the root navigation never obscures song text.

## Screen 3: Tools — deliberately simple
- Header `Tools` and small subtitle `Instrumente inteligente pentru muzicieni`.
- Three distinct, tall-but-not-oversized navigation modules: `Live Chord Detector` (teal waveform motif), `Smart Harmonizer` (violet harmonic paths), `Audio to Sheet Music` (warm gold staff motif). Each has icon, short explanation and affordance to open its own route.
- Accent differentiation is only on illustration/icon details; maintain one unified base design. Avoid stock-photo panels and huge unused decorations.

## Audio to Sheet Music — detail route
- Dedicated work surface, not a fourth root tab. Back button and title.
- Step flow: (1) record or import file; (2) select transcription target/instrument and optional analysis settings; (3) processing progress/error; (4) results.
- Audio player and waveform, then metadata chips for detected key, BPM, meter with confidence/uncertainty where relevant. Treble-clef score viewport, horizontal/vertical scrolling as needed, note editing tools and synchronized playback where implemented.
- Export PDF/MusicXML only when actually implemented; otherwise a clearly disabled state. Do not display fictional output as a real transcription. A demo score must say `Exemplu`.
- Prioritize score readability; do not compress musical staves into narrow cards merely to fit all content at once. Long score view should scroll naturally.

## Implementation guardrails for Codex
1. Inspect existing files, navigation, tuner logic and reference images before editing. Work in the current Flutter repo; never run `flutter create` over it.
2. Separate presentation refactor from domain/audio services; preserve existing functional tuner and microphone lifecycle.
3. Use a consistent ThemeExtension/token setup and reusable widgets for headers, fields, buttons, chips, bottom navigation and feature panels.
4. The reference image is directional. Reinterpret for clean high-fidelity native Flutter geometry; don't reproduce inaccurate notes, arbitrary song data, malformed strings, fake audio, or clutter.
5. Test `flutter analyze`, existing tuner tests, widgets for navigation and responsive layouts. Verify real microphone/pitch manually on Android before claiming it works.
6. Provide changed files and describe exactly how original functionality was preserved.

## Priority
Correctness and usability > ornament. Tuner functionality > visual imitation. Legible sheet music > forcing it into one viewport. Faithful chord positions > superficial effects.
