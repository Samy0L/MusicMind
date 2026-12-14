# Visual fidelity rebuild — 2026-11-16

This is a second, substantial presentation pass over the existing frontend. The primary reference is the inspected three-screen `lib/assets/design_references/MusicMind AI Neon Tuner Showcase.png`; it is present. The complete design specification, `tools.png`, `tuner.png`, and four contact sheets covering all 45 decoded rasters (including extensionless archived images and duplicates) were reviewed. Existing implementation captures were used only for before/after comparison.

## Presentation changes

- Shared near-black atmospheric canvas, restrained teal ribbons, custom painted audio logo, refined typography and lighting. All artwork is native Flutter; no reference screenshot is bundled as a background and no dependencies were added.
- Tuner: continuous shaded semicircular arc, fine internal ticks and −50 through +50 labels, glowing measurement needle, prominent actual note/Hz/cents/held status inside the dial, flat/sharp symbols, gradient Start/Stop and outlined Auto String. Headstock gains grain, binding, metallic grey attachment centers and inlay. Shared string anchors and all six callbacks are retained. Minimum 48dp string targets remain.
- Tools: layered tinted panels with individual teal waveform, violet harmonic ribbons and gold clef/staff/note artwork. Primary cards omit the redundant unavailable footer; each still opens its existing detail explaining unavailable processing. Decorative notes/waves are static illustrations, never analysis results.
- Cântări: painted guitar masthead, outlined pill search, compact filters, individual rounded song rows, musical artwork, key metadata and favorite controls. The same songs, query/filter logic, favorite persistence, detail routes and structural transposition remain.
- Navigation: translucent dark gradient pill with an animated full-height teal selection capsule. Existing NavigationBar semantics, retained PageView, swipes, tab routes, details/back and audio lifecycle remain. The route-keyed header corrects an observed missing-header render after root navigation.

## Exact files changed in this pass

Product: `frontend/lib/core/design.dart`, new `frontend/lib/core/music_visuals.dart`, `frontend/lib/features/screens.dart`, `frontend/lib/features/songs.dart`, `frontend/lib/features/tool_surfaces.dart`, `frontend/lib/features/workspace.dart`, `frontend/lib/features/tuner/screen.dart`.

Test/tooling: `frontend/test/tool_surfaces_test.dart` now expects the removed footer to be absent; `frontend/tool/preview_workspace.dart` repaints retained layers before capture. Existing responsive, audio and navigation tests were kept. Ignored `.tooling/fidelity-*` artifacts retain logs and comparison captures. Documentation: this report, AGENTS.md, README.md, docs/tuner.md and docs/validation.md. Pre-existing source and Android/build configuration edits were preserved.

## Verification and limits

Final results are recorded in [validation.md](validation.md). Automated tuner validation uses explicitly synthetic PCM, with real estimator/controller execution. It checks manual/Auto selection, pitch/cents, held-reading honesty, permission cancellation and errors, Start/Stop, background cleanup and retained capture across swipes. SHA-256 comparison matched all 21 previously recorded protected controller/DSP/capture/platform files. Audio services, persistence, theory and the song editor were not changed.

Six preview tests generate 48 images at 320×1000 with 1.5× text, 360×740, 360×800, 393×852, 430×932 and 1440×1100. Mobile fixtures include simulated 24dp top/bottom system insets. Render comparison caught and corrected crowded filters, a missing flat glyph, button font fallback, a long-error visibility regression, large-text navigation overflow and the missing retained header. The tuner fits the tested normal phone heights without scroll; large text/short windows retain scroll fallback. Songbook/tools can scroll naturally; navigation does not cover content.

The native illustrations approximate the richer reference artwork; no pixel-identity or physical-device acceptance is claimed. No phone microphone, real guitar/silence, latency, actual system text/insets, live browser microphone or new Web release build was tested. Next: `flutter run -d R3CY80EBGAB` from `frontend`, then validate permission/start-stop, real strings and silence, manual → Auto, swipes, background cleanup, song search/favorites/transposition and the layout with the Samsung's actual font/inset settings.
