# Installing VERITY ALISA AI

## Requirements

- 1C:Enterprise 8.3.27.1859, Designer and Thin Client.
- A local file-mode infobase (the canonical test base is `VERITY-ALISA-LOADTEST-003`).

## Steps

1. Create an empty infobase in the 1C launcher.
2. Open it in Designer.
3. Configuration → Open configuration.
4. Configuration → XML files → Load configuration from files… → select the `src/1c/` directory.
5. Configuration → Database configuration → Update database configuration.
6. Close Designer and launch the infobase in Enterprise mode.

The application opens on the native Home page with the Verity chat interface.

## Offline operation

No internet connection is required. No provider keys or accounts are used. Do not add external LLM endpoints.

## Verification

After loading, confirm:

- Window title contains `VERITY ALISA AI`.
- The chat input, Send and "Скажи ещё что-нибудь" controls are present.
- Mascot expressions change with mood.
- Arabic/Hebrew are not used; only Russian, Ukrainian and English appear.

## Current limitations

- No persistent settings or conversation history across restarts.
- No voice, audio or speech recognition.
- Procedural generation is deterministic rule-based logic, not an LLM.
