# MusicMind AI

Incremental music application for Flutter Web and Android. Phase 0 design and Phase 1 foundation are implemented. Phase 2 includes real local microphone capture and YIN tuning; device acceptance remains pending. Phase 3 transposer feature implementation includes notation, instrument conversion, saved revisions and file exports; Android/Web compilation is verified, with live device/browser acceptance still pending. Chord recognition, harmonization and transcription are not implemented yet.

## Try the transposer
Open Chord Transposer, choose source/target concert tonic and major/minor mode, enter `Cmaj7 | Am7 Dm9 G7(b9) | C/E`, then press Transpose. Add a semitone offset, select chord symbols/Roman/Nashville, or select written/concert pitches and a B-flat/E-flat/F instrument. For lyrics use `[C]Sing [G/B]along`, or select alternating chord/lyric pairs. Save revision creates or updates a local project; edit undo/redo and saved revision history preserve originals. Export text, ChordPro or JSON backup through browser downloads or the Android file picker; restore a JSON backup into a new project by pasting its contents. Drafts survive navigation during the session; save before closing the app. See [Phase 3 scope and conventions](docs/transposer.md).

Read [architecture and roadmap](docs/architecture.md), [target database schema](docs/schema.md), [API contracts](docs/api.md), and [validation status](docs/validation.md).

## Windows setup
Install Flutter stable (with compatible Dart), Android SDK/JDK through Android Studio, Python 3.11+ and uv, Docker Desktop with Compose. Run `flutter doctor` and resolve Android toolchain issues. This workspace SDK metadata reports Flutter 3.47.7 / Dart 3.13.5; dependency lockfiles are now resolved. Do not commit .env files or local tool caches.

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
Run Flutter Web, open Guitar Tuner and press Start tuner. Use localhost or HTTPS, allow microphone access, and play one string. Choose Auto string, Chromatic, a preset or custom tuning; change A4 in Settings. Readings and waveform use captured PCM only. Real-instrument accuracy and Android execution still need validation.
