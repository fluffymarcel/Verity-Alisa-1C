# Stage 060 - Real Image Generation Hardening, Quick Slop and Content Library

## Starting state

HEAD `9be5f8171a11ccee41fa3eaca3d9699e010ec719` (Stage 059 committed and pushed; unified regression 214 PASS / 0 FAIL / 3 BLOCKED / 0 NOT RUN). Existing Stage 059 modules, mascot artwork, conversation engine, preferences and installer were extended, not replaced.

## Implementation inventory

| Feature | Implemented | Partial | Missing |
|---|---|---|---|
| Friendly Verity mascot | 12 expressions, active native resources, provenance, fallback | Thin-client dynamic local file preview | Public redistribution rights (owner decision B) |
| Native Content Studio | 10 wired workspaces, default Quick Slop | Thumbnail-grid gallery UX | - |
| Quick Slop | Idea -> elaboration -> visual prompt -> caption -> optional image -> pack -> variations -> confirmation -> library | External text-LLM elaboration (truthful local engine used) | - |
| Image provider interface | Provider-neutral contract, structured errors, quality/style, confirmation, duplicate guard, image validation | - | - |
| Real image provider | Official OpenAI Images API adapter, secure key reference, validation | Live smoke test impossible without credential | `REAL - VERIFIED` status |
| Content Library | Per-user metadata, packs, search/filter/favorite/preview/copy/regenerate/delete/pack delete/export | Platform clipboard API (honest selectable-output fallback) | - |
| Image persistence | Managed files, SHA-256, size cap, no overwrite, safe paths | Thin-client rendered local preview | - |
| Export | TXT, Markdown, JSON, IMAGE, COMBINED, ZIP, pack ZIP, configurable safe directory | - | - |

## Real image-generation status

**`REAL - NOT CONFIGURED - NOT VERIFIED`** (no `C:\ProgramData\VERITY\secrets\openai.key` present). The adapter targets the official `POST https://api.openai.com/v1/images/generations` endpoint with `dall-e-3` (`standard`/`hd`, `vivid`/`natural`, `b64_json`, `n=1`, documented sizes) and `gpt-image-1` (`low`/`medium`/`high`/`auto`, `output_format=png`, `b64_json`, `n=1`, documented sizes). Credentials are resolved server-side from `openai.images` and never embedded, exported or logged.

Mock provider `verity-mock-v1` remains **`MOCK ONLY - deterministic test provider`**; its fixed 16x16 PNG is validated (signature, IHDR 16x16, 148 bytes, SHA-256 `f040e3f6...`) and is never claimed as real AI generation. Unsupported providers return `NOT IMPLEMENTED`.

To verify real generation: provision the secret file with restricted ACL, open Settings and AI Providers, select OpenAI / model / size / quality / style, explicitly check `Confirm paid real-provider image request`, generate one image and record the provider smoke-test result.

## Quick Slop end-to-end

Idea -> RU/UA/EN elaboration (truthful local creative engine) -> friendly visual prompt -> funny caption -> explicit paid confirmation (real provider only) -> duplicate-request check -> provider image request -> signature/dimension/size validation -> managed asset file -> combined display and Content Library text + image records linked by `PackId`. Missing credential yields `Image not generated (MissingCredential)` with text still available. Variation seeds and `Regenerate(..., "VARIATION")` work; `Regenerate` on images explicitly allows a fresh generation.

## Content Library and export

Per authenticated 1C user in `SystemSettingsStorage` object `VerityContentStudio` with IDs `ct-<n>`. New metadata fields `PackId` and `RequestHash` extend the schema non-destructively (migration `current-2`). Managed asset files live under `C:\ProgramData\VERITY\content-assets`; configurable exports live under `C:\ProgramData\VERITY\content-exports` (or a configured path under `C:\ProgramData\VERITY`) with unique timestamped names. Operations: search, category/favorite filter, preview, copy fallback, favorite, regenerate, delete one, delete pack, TXT/Markdown/JSON/IMAGE/COMBINED/ZIP/pack-ZIP export.

## Safeguards

- Explicit user confirmation required for paid real-provider requests; cost estimate is not exposed by the API and the UI tells the user to review provider pricing.
- Duplicate-request SHA-256 fingerprint returns `DuplicateRequest` and reuses the existing verified asset with no new paid call.
- No automatic retry after uncertain OpenAI `Timeout`/`TransportFailure`; bounded retries only for `RateLimited`, `ProviderUnavailable` and free Mock triggers.
- Default batch size 1; social batch bounded by `MaxBatch` (1-8) and `CostLimitUnits` (1-100); cooperative cancellation.
- Image validation rejects invalid base64, wrong signature, format mismatch, invalid dimensions (<16 or >8192 px) and sizes outside 16 B - 20 MB. Safe relative filenames, no path traversal, no accidental overwrite.

## Verification

`tests/native/Run-AllNativeTests.ps1 -OutDir reports/runtime-verification/stage060`:
**227 PASS / 0 FAIL / 3 BLOCKED / 0 NOT RUN**

- Stage 059 COM suite: 45/45 PASS
- Stage 060 COM suite (`Invoke-ContentStudioStage060Tests.ps1`): 8/8 PASS (valid PNG validation, invalid payload rejection, paid confirmation, duplicate detection and forced regeneration, quality/style/export directory, pack relationship and pack ZIP, delete pack with asset cleanup, no secret leakage and cost note)
- Stage 059 static + Stage 060 static: 51/51 PASS
- Content Studio GUI suite: 9/9 PASS with 1920x1080 screenshots
- Stage 058 baseline and `v0.1.3-preview` archive unchanged

BLOCKED gates unchanged: second authenticated user isolation, clean-machine acceptance, genuine license activation.

## Honest limitations and next work

- No real provider credential; real generation remains unverified.
- Thin-client rendering of arbitrary local image files in the native preview control remains NOT VERIFIED (guarded companion fallback); asset files and exports are verified valid images.
- Platform clipboard API remains unverified (selectable-output fallback).
- Stage 061: Meme Factory, Social Media Factory, Character Studio, Story Generator and Random Chaos UX completion, visual gallery/thumbnail presentation, artwork-free layout polish and full regression.
- **Publication: DO NOT PUBLISH.** No tag, GitHub Release or asset created; owner decisions A-E and explicit Preview authorization remain open.
