# API v1

Phase 3 photo imports use local camera/gallery and OCR adapters; there is no photo upload, OCR HTTP endpoint or server image store. Device-local provenance and image persistence are described in [photo import](photo-import.md).
JSON, UUID identifiers, ISO-8601 UTC times. Implemented OpenAPI: /openapi.json; interactive /docs.

Implemented:
Phase 3 transposition, notation and instrument-pitch conversion execute in the local Dart theory engine. No theory HTTP endpoint was added; the proposed /theory/transpose route below remains unavailable.
- GET /api/v1/health ? 200 {status:ok,api_version:v1}; process liveness.
- GET /api/v1/ready ? SELECT 1; 200 {status:ready} or 503 {detail:Database unavailable}; database connectivity only.

Planned, unavailable until authentication/ownership exists:
| Route | Contract |
|---|---|
| GET/POST /projects | paginated list / create {title 1..120,description 0..4000} |
| GET/PATCH/DELETE /projects/{id} | detail / optimistic {expected_revision,...} / 204 |
| POST /projects/{id}/duplicate | {title} ? 201 new project |
| POST /projects/{id}/audio | bounded multipart, validated content ? 201 asset; 413/415 |
| GET /assets/{id}/download | ownership-checked short-lived signed URL |
| POST /projects/{id}/jobs | {asset_id,target,parameters,idempotency_key} ? 202 job |
| GET /jobs/{id} | status,stage,progress,error_code?,result_id? |
| GET /jobs/{id}/events | SSE sequence IDs; Last-Event-ID reconnect |
| POST /jobs/{id}/cancel | cooperative cancellation ? 202 |
| GET /results/{id} | versioned estimates/events/confidence/provenance |
| PUT /progressions/{id}/events | expected_revision and corrected events ? new revision |
| POST /theory/transpose | text,source_key,target_key,notation,concert_or_written ? tokens/text |
| POST /progressions/{id}/harmonizations | style,intensity,difficulty,count,melody_id? ? variants/reasons/provisional |
| POST /scores/{id}/revisions | expected_revision,editable_score,reason ? revision |
| POST /scores/{id}/exports | revision,format ? 202 job |
| GET/PUT /settings | validated user preferences |

All planned data endpoints require bearer tokens. 401 invalid/missing identity; 404 unavailable owned resource; 409 revision conflict; 422 validation; 429 quota. Pagination cursor plus limit 1..100. Jobs queued?running?succeeded/failed/cancelled, queued?cancelled; terminal states immutable. Progress reflects observed stages, not invented precision. Store algorithm/input/schema versions. Before public data APIs introduce stable {code,message,request_id,details} errors.
