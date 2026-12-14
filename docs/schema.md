# Database design

The 2026-11-16 Cântări reader additionally stores optional device-local reading preferences outside projects: `musicmind.songReading.v1` contains `{schema: 1, songs: {id: {openedAt, tonic?}}}`, bounded to 1,000 entries. This records library openings and selected concert tonic without changing chart generations, source text or modification timestamps. Existing project/favorite formats are unchanged; no PostgreSQL migration occurred. See [scope and limits](cantari-development.md).

Phase 3 photo import additionally stores optional device-local project `photoSource: {id, rawText, engine}` metadata. The immutable source image is stored separately in Android application-support files or browser IndexedDB, not SharedPreferences/PostgreSQL. Project copies share a source reference. Chart backups do not embed the image or this provenance; see [photo import](photo-import.md).
PostgreSQL UUID primary keys; created_at/updated_at timestamptz on all tables. Index every FK; owner/updated project index and job status index. Phase 1 migrates users/projects/user_settings only; remaining tables are planned.

| Table | Key columns / constraints |
|---|---|
| users | subject unique (OIDC issuer + subject), display_name |
| projects | owner_id FK users, title varchar(120), description, revision >=1, musical_metadata JSON |
| audio_assets | project_id FK, parent_id optional FK, private storage_key unique, sha256, MIME, filename, bytes>0, duration>0, rate, channels, kind |
| analysis_jobs | project_id FK, audio_asset_id FK, target, status, progress 0..1, stage, cancellation_requested, parameters JSON, algorithm_version, error_code, started/completed_at, idempotency_key |
| analysis_results | job_id FK, schema_version, algorithm_version, estimates/provenance JSON; unique(job_id,schema_version) |
| chord_progressions | project_id FK, source_result_id nullable FK, original_id nullable FK, name, revision |
| chord_events | progression_id FK, ordinal, start>=0,end>start, symbol JSON, confidence nullable 0..1, alternatives JSON, user_corrected; unique(progression_id,ordinal) |
| midi_note_events | score_revision_id FK, track_id, pitch 0..127, start>=0,end>start, velocity 0..127, confidence nullable, raw_event_id nullable |
| scores | project_id FK, title, source_result_id nullable FK, active_revision_id nullable FK |
| score_revisions | score_id FK, parent_id nullable FK, revision, private musicxml_key, editable_score JSON, author_id FK users, change_reason; unique(score_id,revision) |
| harmonization_variants | progression_id FK, result_progression_id FK, style,intensity 0..100,difficulty,rules_version, explanations JSON, melody_reference, provisional |
| user_settings | user_id unique FK, a4_hz 400..480, theme, preferred_tuning/preferences JSON |

Project data cascades on authorized deletion; object deletion is scheduled transactionally. Raw analysis remains immutable; edits create revisions. Cross-project FK ownership must be validated in the transaction. PATCH uses expected_revision and returns 409 on conflict.

Versioned value objects: Key {tonic:{letter,accidental},mode,confidence?}; Chord {root,quality,extensions,alterations,bass?,display}; Note {pitch,start_seconds,end_seconds,confidence?,track_id}; Measure {number,meter:{numerator,denominator},events:[{offset_quarters,duration_quarters,tie?,pitch?}]}; TempoMap [{time_seconds,bpm,beat_unit}]. Unknown confidence is null. Store raw timing separately from quantized timing.

Phase 3 local storage adds an optional `chart` to each existing device-local project. Chart schema 1 contains an append-only `revisions` list, `active` cursor, `generation`, and redo cursor stack. A revision contains `number`, parent index, immutable source `text`, typed transformation `options`, stored derived `rendered` output, and UTC timestamp. Legacy projects without `chart` remain readable. The first revision is the original; new edits append, cursor moves retain every branch. This is bounded text metadata in the local project envelope (40 revisions/project, 2 MB total), not a PostgreSQL migration or transactional multi-tab database. MusicMind JSON export wraps this history and a separately labeled pending draft using `format: musicmind.chart.v1`.
