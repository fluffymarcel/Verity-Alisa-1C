# VERITY ALISA 0.2.0 Preview - AI Content Studio (unpublished candidate)

> **Status: PREPARED, NOT PUBLISHED — CANDIDATE ARCHIVE CHECKSUM STALE.** No GitHub Release, tag or asset upload. Owner decisions A-E and explicit Preview authorization remain unresolved. No code license or artwork redistribution rights are granted by this package. The earlier local candidate `dist/VERITY-ALISA-AI-v0.2.0-preview-source.zip` (SHA-256 `7503b4371ac09efc83cadbf63db26bb308133193e17cafac2769baaf94cc99ab`, built at commit `0cc9871`) predates commit `0cbca6d`, which repaired 28 double-encoded Russian/Ukrainian factory literals in `src/1c` and extended Stage 061 tests. Do not publish that checksum; rebuild and re-verify from the owner-authorized commit after decisions A-E and explicit authorization.

## Product direction

VERITY ALISA remains a native **1C:Enterprise 8.3.27.1859** application. The primary workspace is the **AI Content Studio** with 10 wired native workspaces: Quick Slop, Image Generator, Meme Factory, Social Media Factory, Character Studio, Story Generator, Random Chaos, Content Library, Verity Chat and Settings and AI Providers. No UI migration to Tauri, Electron, React or a web app occurred.

## Stage 059-061 capabilities

- **Quick Slop**: idea -> elaboration -> visual prompt -> funny caption -> optional provider image -> linked content pack, variations and regeneration, explicit paid confirmation.
- **Five content factories**: Meme Studio (7 styles, concept variations, editable captions), Social Studio (6 platforms x 6 tones, structured post/caption/description/hashtags/visual), Character Studio (persistent profiles + portrait/expression/pose/outfit variations), Story Studio (1-6 ordered scenes with dialogue and scene prompts, explicit illustration confirmation), Random Chaos (deterministic seeded components, variations, reroll).
- **Content Library**: per authenticated 1C user metadata (`VerityContentStudio`), managed image assets under `C:\ProgramData\VERITY\content-assets`, search/filter/favorites/preview/copy fallback/regenerate/delete/pack-delete, TXT/Markdown/JSON/IMAGE/COMBINED/ZIP/pack-ZIP exports with unique names and configurable safe export directory.
- **Verity mascot**: friendly golden-yellow spherical companion in 12 expressions (`assets/verity_expressions/v0.3.0`, active `VerityMood*` 128x128), provenance/manifest recorded, historical artwork preserved in repo, artwork-free fallback intact, workspace-aware idea suggestions.

## Image generation status

| Provider | Status |
|---|---|
| OpenAI Images (`/v1/images/generations`, `dall-e-3`, `gpt-image-1`) | `REAL - NOT CONFIGURED - NOT VERIFIED` (operator secret `C:\ProgramData\VERITY\secrets\openai.key` absent; no live paid call) |
| Mock (`verity-mock-v1`) | `MOCK ONLY - deterministic test provider` |
| Others | `NOT IMPLEMENTED` |

YandexGPT, DeepSeek and Alice are **design-document concepts only**; no runtime adapter or bridge exists.

## Known limitations

- Thin-client rendering of arbitrary local image files in the native form is `NOT VERIFIED` / unavailable; the library shows explicit metadata with an honest fallback and no fake thumbnails.
- Platform clipboard API is `NOT VERIFIED` / unavailable; copy uses a selectable-output fallback with `Ctrl+C` instruction or TXT/Markdown export.
- Public source archive excludes all artwork/icon binaries and 1C picture payloads pending owner decision B (no-artwork configuration mode loads cleanly).
- Automatic social publishing is not implemented; no official platform integrations are claimed.
- Second authenticated 1C user isolation, clean-machine acceptance and genuine license activation remain BLOCKED.

## Setup summary

See `docs/AI_PROVIDER_SETUP.md`, `docs/IMAGE_GENERATION.md`, `docs/CONTENT_LIBRARY.md`, `docs/QUICK_SLOP.md`, `docs/CONTENT_FACTORIES.md` and `docs/DISTRIBUTION.md`. Do not place API keys in source, form fields, exports or reports.

## Publication gate

No publication until owner decisions A-E are recorded in `reports/STAGE_058_OWNER_APPROVAL.md`, rights and environment gates are resolved, and the owner explicitly authorizes the final archive checksum.
