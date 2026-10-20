# Phase 3 photo-to-song import

Open Chord Transposer → Add song → Take photo or Choose from gallery. Enter a title. A selected image is processed locally, then displayed alongside editable extracted lyrics and bracketed chords. Review chord symbols and their positions, correct the text, tick the review confirmation and choose Create song. If text was already typed, importing does not replace it until Replace draft with extracted text is pressed. Cancel leaves the current project intact. Failed saves can be retried by opening Add song again while this editor remains mounted.

Original photo opens the saved source and raw recognized text. The reviewed chart becomes revision 1; subsequent changes use the existing revision history. The uncorrected OCR text is separate from edited lyrics. Duplication keeps the same original-photo reference. The final referencing project deletes the local image on a best-effort basis.

## Processing and boundaries

- Android: Flutter image_picker 1.2.4 uses the system camera/photo picker; ML Kit Latin text recognition 16.0.1 runs through google_mlkit_text_recognition 0.17.1. The model is bundled in the APK. Minimum Android API is now 24. No broad storage or camera permission was added to the app manifest; camera capture is delegated to the system camera activity. The transposer checks for image_picker lost results when opened after an interrupted Android picker flow. Typed dialog fields do not survive process death.
- Web: image_picker opens the browser's image chooser, with camera capture requested when applicable. Browser/device support determines whether this opens a camera or a file chooser. Tesseract.js 6.0.1 is downloaded on demand from jsDelivr and loads English/Romanian model files. First use requires network access to those assets. Images are processed in the browser, without a MusicMind backend upload. Deployments with restrictive content policies must allow the engine/worker/model assets.
- Word bounding boxes are grouped into approximate rows. A row consisting entirely of supported chord symbols is treated as a candidate chord row and attached to the next nearby lyric row. Horizontal word positions propose bracket anchors. Unknown text is retained, rather than silently discarded. These are uncertain heuristics, especially for ambiguous single letters, small accidentals, section labels and multi-column pages. Confirmation is required before saving a photo-derived song.
- Supported input: clear, upright, single-column printed lyrics with chord symbols above them. JPEG/PNG recommended. Limits: 12 MiB encoded image, 24 megapixels, 20,000 recognized/chart characters, 6,000 OCR words. Native recognition times out at 60 seconds; browser OCR at 90 seconds. No fabricated progress percentage is displayed.
- This is text OCR, not staff-notation, handwriting or audio transcription. If no usable chords are detected, correct/add bracketed chord symbols manually before creating a chart. Unknown OCR characters are not silently changed into guessed chords. Complex spacing, blank stanza boundaries and title detection are not guaranteed.

## Local persistence

`MusicProject.photoSource` optionally records an opaque source ID, unmodified OCR text and engine label. Older projects remain readable. Photos are stored separately from SharedPreferences: application-support files under `song_photos` on Android, IndexedDB `musicmind.photos.v1` on Web. The application photo limit is 100 MiB; browser quotas can be lower. Existing 2 MB project-metadata and 40-revision limits still apply.

Metadata save failure rolls back the newly retained image. Process termination between photo and metadata writes, or deletion failure, can leave an orphan; there is no transactional cross-store recovery/janitor yet. Clearing app/browser data removes these local originals. Text, ChordPro and JSON chart exports do **not** include the photo or raw OCR provenance. Retain your source photo independently for transfer/backup. No cloud synchronization or private backend endpoint was introduced.

## Verification and remaining acceptance

Automated coverage includes synthetic word geometry, slash-chord transposition, required review, correction/save/raw-source persistence, camera cancellation/failure, late-result disposal, failed-save retry, and duplicate/delete reference retention. Node browser tests mock engine boundaries and verify actual output forwarding, worker/image cleanup and encoded-size rejection.

`tool/create_photo_fixture.py` produces an original authored printed-sheet PNG. `tool/verify_photo_ocr.cjs` runs real Tesseract.js English/Romanian OCR against it and records word boxes in ignored tooling; `tool/photo_ocr_fixture_test.dart` then verifies those real boxes produce a valid transposable chart. This is a synthetic printed image, **not** a camera photo, ML Kit accuracy benchmark or held-out evaluation dataset. `tool/preview_photo_import.dart` renders phone/desktop review dialogs using this image and output.

Remaining device/browser checks: Samsung camera and gallery selection, picker cancel, unavailable/denied access, orientation and blur, actual chord/accidental/diacritic accuracy, manual correction, save/reopen/source view after process restart, interrupted-picker recovery, and Web CDN/storage failures. No live OCR accuracy/latency claim is made.

References: [image_picker setup and Android recovery](https://pub.dev/packages/image_picker), [ML Kit Android text recognition](https://developers.google.com/ml-kit/vision/text-recognition/v2/android), [Tesseract.js worker API](https://github.com/naptha/tesseract.js/blob/master/docs/api.md).
