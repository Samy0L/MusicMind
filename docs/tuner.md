# Tuner implementation and device evaluation

Status: Phase 2 source implementation, automated DSP/adapter tests and Web compilation. Android debug packaging also passed during the Phase 3 implementation work on 2026-10-19. Real-instrument/device acceptance remains pending; APK compilation does not establish tuner accuracy, latency or microphone behavior.

## Implementation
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
Run Flutter Web using the root README commands. Open Guitar Tuner, press Start tuner and allow microphone access. Use HTTPS or localhost; insecure LAN HTTP cannot capture browser microphone audio. Play one open string and mute others. Choose Auto string, a manual target or Chromatic. Select a preset or apply six custom note names with octaves. Change A4 in Settings. Backend/database services are not required for tuning.

## Manual acceptance protocol (not executed here)
1. Compare E2/A2/D3/G3/B3/E4 against a reference tuner on recorded and live guitars, including attack/decay, detuning and alternate tunings.
2. Measure cents error and octave-error rate on a consented labeled corpus, separately from synthetic tests. Record device, rate, OS, browser, noise and algorithm version.
3. Check quiet, muted, noisy and polyphonic input. There must be no stale pitch after signal loss; periodicity is not guaranteed musical correctness.
4. Deny/revoke permission, disconnect input and switch tabs/apps. Verify recovery and that microphone indicators turn off on stop/navigation/backgrounding.
5. Cancel a pending permission dialog, then grant it; verify late stream cleanup. Repeat starts/stops.
6. Profile CPU, memory, frame times, battery and end-to-end latency on physical Android and supported browsers. Test Bluetooth separately.

An acoustically absent fundamental cannot be inferred reliably. Strong harmonics, distortion, room sound, low level and simultaneous strings can yield wrong octaves or no pitch. Weak-fundamental fixtures do not establish general immunity to octave errors.

References: [Android AudioRecord](https://developer.android.com/reference/android/media/AudioRecord), [AudioWorklet](https://developer.mozilla.org/en-US/docs/Web/API/AudioWorklet), [microphone secure contexts](https://developer.mozilla.org/en-US/docs/Web/API/MediaDevices/getUserMedia).
