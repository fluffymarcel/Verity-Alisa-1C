# Image Generation (Stage 060)

## Provider-neutral contract

`VerityContentStudioService.GenerateImageContent` is the single server-side workflow entry point. It validates input, applies per-user settings and cost/cancel limits, detects duplicate requests, enforces explicit confirmation for paid providers, delegates to `VerityImageProviderServer.Generate`, validates the returned image bytes, and persists metadata plus a managed asset file.

`VerityImageProviderServer.Generate(Request)` accepts a structure:

| Field | Meaning |
|---|---|
| `Provider` | `OpenAI`, `Mock`, or unsupported value |
| `Model` | `dall-e-3`, `gpt-image-1`, or `verity-mock-v1` |
| `Prompt` | Provider-submitted image prompt (<= 4000 chars) |
| `Size` | Documented provider size |
| `TimeoutSeconds` | 5-180 |
| `MaxAttempts` | 1-3 (real provider never auto-retries uncertain timeout/transport outcomes) |
| `Quality` | `standard`/`hd` (dall-e-3), `low`/`medium`/`high`/`auto` (gpt-image-1) |
| `Style` | `vivid`/`natural` (dall-e-3 only) |

Result structure includes `Success`, `ErrorCode`, `ErrorDetail`, `Provider`, `Model`, `Classification`, `IsMock`, `Attempts`, `Format`, `Mime`, `Width`, `Height`, `Bytes`, `ImageBase64`, `HttpStatus`, `UsageUnits` and `CostNote`. No credential material is ever included.

## Supported providers and status

| Provider | Status | Endpoint / model |
|---|---|---|
| OpenAI | `REAL - NOT CONFIGURED - NOT VERIFIED` (without credential); `REAL - CONFIGURED - NOT VERIFIED` (credential present, live smoke test still required) | Official `POST https://api.openai.com/v1/images/generations`; `dall-e-3` (`b64_json`, `size` 1024x1024 / 1792x1024 / 1024x1792, `quality` standard/hd, `style` vivid/natural, `n=1`), `gpt-image-1` (`b64_json` default, `size` 1024x1024 / 1536x1024 / 1024x1536, `quality` low/medium/high/auto, `output_format=png`, `n=1`) |
| Mock | `MOCK ONLY - deterministic test provider` | `verity-mock-v1`, fixed valid 16x16 PNG; deterministic triggers `[mock:timeout]`, `[mock:rate-limit]`, `[mock:invalid]`, `[mock:unauthorized]` |
| Any other | `NOT IMPLEMENTED` | Explicit `UnsupportedProvider`; no fabricated success |

**REAL is never claimed from mock tests.** A live provider smoke test with an operator-provisioned key is required to change `NOT VERIFIED` to `REAL - VERIFIED`.

## Security and cost safeguards

- Secret reference `openai.images` resolves server-side via `VeritySecretStoreServer` to `C:\ProgramData\VERITY\secrets\openai.key`. No key is embedded, entered in the form, logged, exported or returned by COM.
- HTTPS with `OpenSSLSecureConnection`, bounded timeout and 30 MB response cap in `VerityHttpTransportServer`.
- Paid real-provider requests require explicit user confirmation (`Confirm paid real-provider image request` checkbox). The API does not expose a reliable cost estimate in the response; the UI states that pricing must be reviewed in the provider dashboard before confirming.
- Batch size defaults to 1 image per action; social batch generation is bounded by the configurable per-user `MaxBatch` (1-8) and `CostLimitUnits` (1-100).
- Limited bounded retries apply only to transient `RateLimited`, `ProviderUnavailable` and free Mock `Timeout`/`TransportFailure` triggers. For OpenAI `Timeout`/`TransportFailure`, no automatic retry is performed because the request may already have been billed.
- Cooperative cancellation is checked before requests, attempts and batches.

## Image validation and file storage

Every provider image is validated before storage:

1. Base64 decoding and byte size bounds (16 bytes to 20 MB).
2. File signature check (PNG `\x89PNG\r\n\x1a\n` or JPEG `\xFF\xD8\xFF`).
3. Format agreement with the expected output format.
4. Dimension parsing from PNG IHDR or JPEG SOF markers (16-8192 px).
5. Safe managed relative filename `<id>.png` / `<id>.jpg`; no path separators or `..`.
6. Refusal to overwrite an existing asset file (`AssetAlreadyExists`).
7. SHA-256 hash and byte size recorded in metadata; raw image bytes are never stored in `SystemSettingsStorage` ordinary text fields.

Assets live in `C:\ProgramData\VERITY\content-assets`. Metadata lives per authenticated 1C user in `SystemSettingsStorage` object `VerityContentStudio`.

## Duplicate requests

`VerityContentStudioCore.RequestFingerprint` computes a SHA-256 digest of provider, model, prompt, size, quality and style. If a completed `Ready` image record with a valid managed asset matches the fingerprint, `GenerateImageContent` returns `DuplicateRequest` with the existing `ContentId` and `PreviewPath` and sends no new provider request. Callers may pass `AllowDuplicate = True` to force a new request.

## Known limitations

- Thin-client rendering of arbitrary local image files in the native form's `PictureDecoration` is NOT VERIFIED; assignment is guarded and falls back to `PictureLib.VerityMascotCompanion`. Asset files and exports are verified valid images with exact SHA-256 hashes.
- Provider artwork usage terms are governed by the provider's terms; generated images are not assumed unrestricted or sublicensable.
