# Quick Slop (Stage 060)

Quick Slop is the default native Content Studio workspace and the first complete content-generation flow.

## Workflow

1. Enter an idea, for example: **"A cute yellow AI creature accidentally becomes the ruler of Mars."**
2. Choose format (`Post`, `Short`, `Script`, `Idea`) and language (`Auto`, `Russian`, `Ukrainian`).
3. Keep `Also generate image via configured AI provider` enabled to request an image; disable it for text-only operation.
4. If a real provider is selected, explicitly check `Confirm paid real-provider image request` before sending a paid request. Cost is not exposed by the API; review provider pricing first.
5. Set `Variation seed` (0 = baseline, 1+ = deterministic new variation).
6. Click **Generate Quick Slop**.

Server-side (`VerityContentStudioService.QuickSlopStudio`) performs:

- Idea elaboration in RU/UA/EN via the truthful local creative engine (`LocalCreativeEngine`), never claiming an external text-LLM call.
- Visual prompt construction with the friendly yellow spherical Verity companion identity and safety descriptors.
- Funny caption generation in the detected/selected language.
- Optional provider image request (real OpenAI if configured and confirmed, or deterministic Mock).
- Local validation and managed asset storage of the returned image.
- Combined display of text, caption, visual prompt and image status in the shared result panel.
- Content Library persistence of both text and image records linked by a shared `PackId`, supporting preview, search, favorite, caption/image regeneration, variation regeneration, delete pack and exports (TXT, Markdown, JSON, IMAGE, COMBINED, ZIP, pack ZIP).

## Honest failure states

- **No OpenAI credential**: text, visual prompt and caption are generated and saved; image status explicitly reports `Image not generated (MissingCredential)` with configuration guidance. No fake image success is displayed.
- **Unconfirmed paid request**: `ConfirmationRequired`; no HTTP request is sent.
- **Duplicate request**: `DuplicateRequest` reuses the existing verified asset without a new paid call.
- **Provider error**: structured `Timeout`, `RateLimited`, `InvalidResponse`, `InvalidCredential`, `Cancelled`, `UnsupportedProvider`, etc.; text remains available.

The **Verity: suggest an idea** button provides workspace-aware deterministic suggestions (Quick Slop, Meme, Social, Character, Story, Chaos) with a matching mascot expression and never overwrites an edited idea silently.

Text generation works even when image generation is unavailable. Random Chaos uses the same confirmation, validation and persistence safeguards.
