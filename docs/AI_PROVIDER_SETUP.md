# AI Provider Setup (Stage 060)

## OpenAI Images API (optional real provider)

The adapter uses the official documented endpoint:

`POST https://api.openai.com/v1/images/generations`

Supported models and parameters (see `docs/IMAGE_GENERATION.md`):

- `dall-e-3`: `size` 1024x1024 / 1792x1024 / 1024x1792, `quality` standard / hd, `style` vivid / natural, `response_format=b64_json`, `n=1`.
- `gpt-image-1`: `size` 1024x1024 / 1536x1024 / 1024x1536, `quality` low / medium / high / auto, `output_format=png`, `n=1`, `b64_json` returned by default.

### Credential provisioning

1. Obtain an API key from the provider.
2. Create the operator-owned directory `C:\ProgramData\VERITY\secrets`.
3. Store the key in `C:\ProgramData\VERITY\secrets\openai.key` with restrictive NTFS ACLs (owner/system only).
4. Do **not** paste the key into the 1C form, repository, exported content, logs or COM calls.

`VeritySecretStoreServer` resolves the server-only reference `openai.images` to that file path and never returns the secret value through COM/form attributes/exports. A dedicated encrypted application secret vault remains an owner/security decision (SEC-001).

### Verification status

Without the file, capability reports `REAL - NOT CONFIGURED - NOT VERIFIED` and generation returns structured `MissingCredential` with no fabricated image. With the file, capability reports `REAL - CONFIGURED - NOT VERIFIED` until an operator performs a genuine paid smoke test and records the result. **Mock tests never upgrade the status to `REAL`.**

### Settings and confirmation

Settings and AI Providers allows selection of provider, model, size, quality, style, timeout (5-180 s), max attempts (1-3), max batch (1-8), cost limit units (1-100) and export directory (under `C:\ProgramData\VERITY`). Paid real-provider requests require the explicit `Confirm paid real-provider image request` checkbox in Quick Slop or Image Generator; the API does not expose a cost estimate in the response, so review provider pricing before confirming.

## Mock provider (always available, MOCK ONLY)

`Mock` / `verity-mock-v1` returns a deterministic valid 16x16 PNG for workflow testing and is labeled `MOCK ONLY - deterministic test provider` in all statuses, records and outputs. It is never presented as real AI image generation. Deterministic prompt triggers exercise failure paths:

- `[mock:timeout]` -> `Timeout` (bounded retry)
- `[mock:rate-limit]` -> `RateLimited` (bounded retry)
- `[mock:invalid]` -> `InvalidResponse` (no retry)
- `[mock:unauthorized]` -> `InvalidCredential` (no retry)

## Diagnostics

`VerityBridge_Content_Capability('OpenAI')`, `VerityBridge_Content_Capability('Mock')` and `VerityBridge_Content_ProviderStatus` return classification, configured/verified flags, credential reference and location, endpoint, models and manual-publishing policy. All COM responses and reports exclude secret values.
