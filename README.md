# MusicMind AI

Incremental music application for Flutter Web and Android. Phase 0 design and Phase 1 foundation are implemented. Phase 2 includes real local microphone capture and YIN tuning; device acceptance remains pending. Phase 3 transposer feature implementation includes notation, instrument conversion, saved revisions and file exports; Android/Web compilation is verified, with live device/browser acceptance still pending. Chord recognition, harmonization and transcription are not implemented yet.

## Try the transposer
The [Cântări functional increment](docs/cantari-development.md) adds title/lyric search with Romanian diacritic folding, actual recently opened songs and a saved-song reader. Open a library song, choose its key or use ±1 semitone; the reading key persists automatically without changing source lyrics or revisions. Major/minor mode and instrument conventions come from the saved chart. Edit song opens the existing editor with its retained draft. Favorites keep their existing storage. Rich song metadata/categories, structured sections, ChordPro/text import, PDF and library backup remain upcoming Cântări work.

The subsequent [visual fidelity rebuild](docs/visual-fidelity-rebuild.md) brings the existing tuner, Cântări, Tools and floating navigation closer to the approved three-screen concept with native painted illustrations. The tuner/audio logic remains unchanged. Final validation: 101 Flutter tests, 7 Node tests and Android debug APK build passed; real-phone microphone acceptance remains open.

The 2026-11-16 Android-first visual refresh follows the complete [authoritative design specification](lib/assets/design_references/MusicMind_AI_Design_Spec.md). It adds graphite/teal styling, a labeled cents gauge, 48dp string targets, compact song filters and dedicated tool surfaces while retaining existing audio processing. See [changed files and verification](docs/design-refresh.md). Recognition, harmonization and transcription remain labeled previews.

The app now opens on **Tuner**. Swipe right for **Cântări** and left for **Tools**, or use the centered bottom bar. Main pages retain their state, including an active tuner session; Stop tuner or backgrounding the app still stops capture. Cântări searches saved local songs and offers favorites and clearly labeled original demos with key/transpose controls. **Add / edit songs** opens the existing full song editor. Projects and calibration/settings remain in the top bar; the dashboard is available from Tools. The three future audio tools show honest preview states; transcription's optional sample notation is not an audio result. See [integration report and limitations](docs/phase0-integration.md).

**Import a photo:** Add song now offers **Take photo** and **Choose from gallery**. Review the extracted chords/lyrics against the image, correct mistakes, confirm the review and create the song. Original photo reopens the local source afterward. Android uses bundled on-device OCR; Web downloads its browser OCR engine on first use. Photos stay local and are excluded from chart exports. See [photo import and limits](docs/photo-import.md). After updating, stop the running app and run `flutter pub get` followed by `flutter run` again; hot restart alone does not register the new native plugins.

The Phase 3 editor includes a song reading card with chords above lyrics, a Show chords toggle and text size controls. Choose Add song to open the creation form, enter a title and lyrics such as `[C]Your words [G]here`, then press Create song. This saves a separate song in My Projects and opens it for editing. Cancel leaves the current chart intact. To add further chords, place the cursor before a word and use Insert chord at cursor, then Save revision. Select a saved project to reopen it. New songs start with C as both source and target key; adjust the keys to match your song. Transpose updates the reading card using the key and notation controls. Long lines scroll horizontally to preserve chord alignment. This is a local song editor, without a shared online song catalogue.

Open Chord Transposer, choose source/target concert tonic and major/minor mode, enter `Cmaj7 | Am7 Dm9 G7(b9) | C/E`, then press Transpose. Add a semitone offset, select chord symbols/Roman/Nashville, or select written/concert pitches and a B-flat/E-flat/F instrument. For lyrics use `[C]Sing [G/B]along`, or select alternating chord/lyric pairs. Save revision creates or updates a local project; edit undo/redo and saved revision history preserve originals. Export text, ChordPro or JSON backup through browser downloads or the Android file picker; restore a JSON backup into a new project by pasting its contents. Drafts survive navigation during the session; save before closing the app. See [Phase 3 scope and conventions](docs/transposer.md).

Read [architecture and roadmap](docs/architecture.md), [target database schema](docs/schema.md), [API contracts](docs/api.md), and [validation status](docs/validation.md).

## Windows setup
Install Flutter stable (with compatible Dart), Android SDK/JDK through Android Studio, Python 3.11+ and uv, Docker Desktop with Compose. Run `flutter doctor` and resolve Android toolchain issues. The latest validation used installed Flutter 3.50.0 / Dart 3.14.0; AGP is 9.1.1 to meet that SDK's minimum. Dependency lockfiles are resolved. The older ignored workspace SDK is historical. Do not commit .env files or local tool caches.

From repository root in PowerShell:
```powershell
docker compose -f infra/compose.yaml up -d
Copy-Item backend/.env.example backend/.env
Set-Location backend
uv sync
uv run alembic upgrade head
uv run uvicorn app.main:app --host 127.0.0.1 --port 8000
```
New terminal:
```powershell
Set-Location frontend
flutter pub get
flutter run -d chrome --web-port 8080
```
Open Settings and test `http://localhost:8000`. Health and database readiness are real HTTP checks. Open `http://localhost:8000/docs` for executable API contracts. Redis and object storage are development infrastructure only; no Celery/audio jobs exist yet. Compose credentials are local development defaults; bind addresses restrict services to loopback.

For Android emulator:
```powershell
Set-Location frontend
flutter devices
flutter run -d <android-device-id>
```
Set backend origin to `http://10.0.2.2:8000`. Debug manifest permits local HTTP; release requires HTTPS. For physical device development, explicitly bind backend to an appropriate private interface, configure firewall and use its LAN address. Web hosted over HTTPS requires an HTTPS API. Microphone permission is requested only when Start tuner is pressed. Tuning does not require the backend. See [tuner design and validation](docs/tuner.md).

## Checks
```powershell
Set-Location backend
uv run pytest
uv run alembic upgrade head
uv run alembic downgrade base
uv run alembic upgrade head
Set-Location ../frontend
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
node --test test/web_audio.test.cjs
flutter build web
flutter build apk --debug
```
Run migration round trips only against a disposable development database. Automated migration tests use temporary SQLite, not a substitute for PostgreSQL verification. Future data endpoints must have authentication and per-user authorization before exposure.

## What works in the source foundation
Responsive rail/bottom navigation, dashboard with actual recent projects, local create/edit/rename/duplicate/delete, persistent theme/calibration/backend-origin settings, actual HTTP connection diagnostics, process health and database readiness, SQLAlchemy models and reversible initial migration. Local data is device/browser scoped, without cloud sync or audio storage. Browser cleanup can remove local projects; use durable server persistence in a later phase before relying on this for valuable recordings.

SharedPreferences is suitable for this small foundation's metadata, not large audio or score collections. Move to IndexedDB/SQLite and transactional revisions when musical assets arrive. No private backend CRUD is exposed in this phase; schema ownership is ready for later authenticated endpoints.

## Try the tuner
The app opens on Guitar Tuner. Press Start Tuner, allow microphone access and play one string. Web requires localhost or HTTPS. Select a headstock target or use Auto String to restore nearest-string detection. The simplified screen uses Standard guitar tuning; A4 remains in Settings. Note/frequency/cents and held/tuned status come from captured PCM only. Real-instrument accuracy, latency and the updated phone layout still require device acceptance.
