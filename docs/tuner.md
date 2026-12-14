# Tuner implementation and device evaluation

Status: Phase 2 source implementation, automated DSP/adapter tests and Web compilation. Android debug packaging also passed during the Phase 3 implementation work on 2026-10-19. Real-instrument/device acceptance remains pending; APK compilation does not establish tuner accuracy, latency or microphone behavior.

## Implementation

Authoritative-design refresh (2026-11-16): native graphite/teal replaces the earlier neon glow. The −50/0/+50 dial's teal zone matches the unchanged ±5-cent threshold; real note/octave/Hz/status occupy its open center. Six mapped headstock targets have at least 48dp hit areas and spaced shared anchors. Start Tuner/Stop Tuner and Auto String retain existing callbacks. Large-text/short-window/error layouts scroll as needed; capture/DSP/controller/native/Web implementations are unchanged. See [evidence and device gaps](design-refresh.md).

Headstock visual correction (2026-10-22): label centers, minimal grey connectors and string paths use shared vertical anchors. Viewed from the front, left top-to-bottom is D/A/low E, right is G/B/high E; nut positions retain low-to-high E/A/D/G/B/E. Yellow key heads and metallic tuning-post decoration were removed. Original selection indices and all audio/tuner calculations are unchanged.

Balanced-layout follow-up (2026-10-22): the idle phrases Play one string clearly, Waiting for pitch and No live reading and their containers are removed. Expanded gauge/headstock sections share actual viewport height, with proportional gaps and controls at the bottom of the content area. Live note/frequency/cents/tuning/held-reading feedback stays with the gauge, without restoring idle instructions. Six headstock labels, manual selection, Auto string reset, Start/Stop, permissions/errors and app lifecycle behavior are preserved. The existing shell provides safe insets and keeps navigation separate. Scroll is retained only as an accessibility/short-window fallback. Audio/controller/DSP source checksums are unchanged.

Compact-screen update (2026-10-22, supersedes the visual-control description below): the main page now exposes the live dial/note/status, compact headstock/manual string selection, Start/Stop and Auto string. The requested lower dropdown, custom/chromatic modes, duplicate numbered string chips, target/periodicity diagnostics, waveform and explanatory text were removed from this screen. Standard guitar targets are used; Settings A4 calibration still applies. No capture or DSP code changed. The viewport/text-scale budget shrinks the visual to keep controls above the separate navigation bar. Scroll is only a fallback when content cannot fit, such as large text or long permission/error messages.


2026-10-22 visual update follows `lib/assets/design_references/tuner.png`: centered headline, dark green glow, color-zone semicircular dial, detected note under the dial, conditional Tuned pill and circular string targets around a native-painted guitar headstock. Idle readings remain empty; held readings request another pluck and cannot show Tuned. The existing ±5-cent acceptance condition, estimator, tracker, microphone adapters and lifecycle behavior are unchanged. Presets/custom tuning, chromatic/auto/manual modes, calibration reference, waveform and diagnostics remain below the main visual in the scrollable screen.

- Pure Dart YIN: DC-invariant RMS gate, 31-tap Hamming-windowed sinc low-pass before integer decimation, cumulative mean normalized difference, local minimum selection, strong-harmonic comparison, full-resolution period refinement and parabolic interpolation.
- Search range 35-1400 Hz; custom tuning permits E1-E6. A4 defaults to 440 Hz and is persisted in Settings.
- Five-frame median plus log-frequency smoothing; large changes require two agreeing frames. Rejected estimates hold the last reading for at most 0.9 seconds of received PCM, visibly labeled Last reading. Stop/errors clear immediately; missing-PCM watchdog remains. RMS gate lowered from 0.008 to 0.003 for quiet decay; periodicity threshold remains 0.9, a heuristic rather than a calibrated probability.
- Large target display and headstock-inspired manual string buttons. Auto string restores automatic targeting. Held measurements do not show a fresh in-tune confirmation.
- Chromatic nearest-note targets, automatic nearest-string targets or manual string selection. Standard, Drop D, DADGAD, half/full-step down, Open G/Open D and six-note custom tuning.
- Web: Dart JS interop calls AudioWorklet; native-rate mono PCM with echo cancellation/noise suppression/AGC requested off. Browsers may ignore constraints. Batches: 4096 samples up to 48 kHz, 8192 above 48 kHz. Worklet speaker output is zero. Actual PCM drives the waveform; no simulated input exists in application code.
- Android: MethodChannel control, EventChannel little-endian PCM16, AudioRecord 48 kHz mono on a dedicated read thread, runtime permission and foreground-only capture. Unsupported hardware reports an error.
- No audio uploads or saved recordings. Release on stop, route disposal, backgrounding, disconnect/error or three seconds without PCM. Cancelled permission requests cannot revive capture. Browser tracks arriving after cancellation are stopped.

Nominal batch duration is approximately 85 ms at 48/96 kHz and 93 ms at 44.1 kHz. This is not measured end-to-end latency: drivers, browser buffers, smoothing and rendering add delay. CPU, power and latency still need device measurements. DSP currently runs on the Dart UI isolate once per batch; move to a worker/isolate if profiling shows dropped frames.

## Try it
Run using the root README commands. Open Guitar Tuner, press Start Tuner and allow microphone access. Web requires HTTPS or localhost; insecure LAN HTTP cannot capture browser microphone audio. Play one open string and mute others. Auto String restores automatic selection; headstock labels select manual Standard guitar targets. The intentionally simplified screen has no preset/custom/chromatic controls or waveform panel. Change A4 in Settings. Backend/database services are not required for tuning.

## Manual acceptance protocol (not executed here)
1. Compare E2/A2/D3/G3/B3/E4 against a reference tuner on recorded and live guitars, including attack/decay, detuning and alternate tunings.
2. Measure cents error and octave-error rate on a consented labeled corpus, separately from synthetic tests. Record device, rate, OS, browser, noise and algorithm version.
3. Check quiet, muted, noisy and polyphonic input. There must be no stale pitch after signal loss; periodicity is not guaranteed musical correctness.
4. Deny/revoke permission, disconnect input and switch tabs/apps. Verify recovery and that microphone indicators turn off on stop/navigation/backgrounding.
5. Cancel a pending permission dialog, then grant it; verify late stream cleanup. Repeat starts/stops.
6. Profile CPU, memory, frame times, battery and end-to-end latency on physical Android and supported browsers. Test Bluetooth separately.

An acoustically absent fundamental cannot be inferred reliably. Strong harmonics, distortion, room sound, low level and simultaneous strings can yield wrong octaves or no pitch. Weak-fundamental fixtures do not establish general immunity to octave errors.

References: [Android AudioRecord](https://developer.android.com/reference/android/media/AudioRecord), [AudioWorklet](https://developer.mozilla.org/en-US/docs/Web/API/AudioWorklet), [microphone secure contexts](https://developer.mozilla.org/en-US/docs/Web/API/MediaDevices/getUserMedia).
# Visual fidelity pass — 2026-11-16

Presentation now uses a continuous shaded cents arc with 10-cent labels, actual-measurement glow/needle, real note/Hz/cents/held status, native textured headstock and gradient Start/Stop. Six shared attachment anchors and original selection indices remain. The flat symbol is painted for reliable glyph coverage. Compact 360/393/430dp fixtures fit; large text and long errors retain scroll fallback. Controller/DSP/capture hashes match the protected manifest. All 101 Flutter tests and final Android debug packaging passed; no physical microphone or accuracy/latency acceptance is claimed. See [scope](visual-fidelity-rebuild.md) and [evidence](validation.md).

