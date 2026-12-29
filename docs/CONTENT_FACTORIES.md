# Stage 061 Content Factories

Stage 061 completed the five content factories inside the native 1C Content Studio. All factories share the same orchestration, persistence, pack and export infrastructure. See `reports/STAGE_061_CONTENT_FACTORIES.md` for verification details.

## Shared orchestration

`VerityContentStudioService` provides `FactoryLanguage`, `StudioVisualPrompt`, `SetPackRoot` and `FinalizeFactoryPack`. `FinalizeFactoryPack` snapshots primitive values before calling `GenerateImageContent` to avoid BSL structure aliasing across nested common-module calls, then builds the COM result with explicit `PackId`, `Caption`, `VisualPrompt`, `ImageErrorCode`, `ImageClassification` and `PreviewPath`.

## Workspaces

- **Meme Studio** (`MemeStudio`): styles `absurd`, `reaction`, `relatable`, `gaming`, `workplace`, `tech`, `random`; 3 deterministic concept variations; editable top/bottom text; variation seeds; optional confirmed image.
- **Social Studio** (`SocialStudio`): platforms Instagram, TikTok, YouTube, X, Facebook, Telegram; tones funny, casual, chaotic, informative, promotional, minimal; post text, short caption, longer description, hashtags, visual concept and image prompt; bounded variants; manual publishing only.
- **Character Studio** (`CharacterProfileStudio`, `CharacterVariation`): persistent profile with name, appearance, personality, visual style, setting, structured reference prompt and portrait/expression/pose/outfit variations linked by `PackId`. Text-only consistency; no reference-image conditioning in the current adapter; distinct from the Verity mascot.
- **Story Studio** (`StoryStudio`): title, idea, characters, setting, tone, length, 1-6 ordered scenes with descriptions, dialogue and per-scene image prompts; illustration requires explicit confirmation.
- **Random Chaos** (`RandomChaosStudio`): deterministic seeded character/setting/object/event/humor/visual combinations, 1-8 variations, component reroll, optional confirmed image.

Verity's **Suggest an idea** button (`VerityStudioSuggestion`) provides workspace-aware ideas and matching mascot expressions without replacing user input.

## Provider context

YandexGPT, DeepSeek and Alice appear only in design documents (`docs/DEEPSEEK_ADAPTER_DESIGN.md`, `docs/PROVIDER_GATEWAY_CONTRACT.md`, `docs/PROVIDER_CONNECTION_DESIGN.md`). No runtime bridge or adapter exists for them; active runtime image providers remain OpenAI (`REAL - NOT CONFIGURED - NOT VERIFIED`) and Mock (`MOCK ONLY`).
