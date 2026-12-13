# VERITY ALISA AI

**An offline, text-only character companion built on native 1C:Enterprise and BSL.**

VERITY ALISA AI is a yellow spherical fictional companion with a deliberately contradictory personality: Yandere obsession, Tsundere defensiveness and hidden affection, brainrot internet humor, crude jokes, Surzhyk, Russian and Ukrainian, with occasional English slang.

The current implementation generates replies **procedurally** from small lexical fragments using deterministic local rules. It is **not** a neural network or an LLM.

## Current features

- Local procedural dialogue generator (grammar-aware composition, bounded validation and regeneration).
- Session memory with topic callbacks, anti-repetition and bounded history.
- Mood and expression state mapped to 12 verified CommonPicture assets.
- Native managed-form chat interface with message history, input, Send and "Скажи ещё что-будь".
- Fully offline: no external LLM/API, no cloud dependencies, no network calls.

## Current limitations

- No real semantic understanding: intent routing is weighted keyword/context logic.
- No TTS, audio, microphone or speech recognition.
- No persistent user settings or conversation history across restarts yet.
- Prompt 03510 corpus verification is incomplete (see `reports/PROJECT_STATE.md`).
- No v0.2.0 release published; v0.1.0 archive is preserved unchanged.

## Standalone desktop application (implemented, manual acceptance pending)

The repository now builds a Windows desktop application: Rust core → Tauri shell → Svelte UI. It launches without 1C, Python, Rust or Node.js installed by the end user. See [BUILDING.md](docs/BUILDING.md) for development and release commands.

## Architecture transition

The project is migrating toward a standalone desktop application: Rust core + Tauri shell + Svelte UI. See [ADR 0001](docs/ADR/0001-standalone-desktop-architecture.md), the [migration inventory](docs/MIGRATION_FROM_1C.md) and the [platform matrix](docs/PLATFORM_MATRIX.md). The 1C configuration remains preserved as the current working implementation and optional compatibility reference. No standalone installer is published yet.

## Requirements

- 1C:Enterprise 8.3.27.1859 (Designer + Thin Client).
- Windows or Linux 1C client with a file-mode infobase.

## Installation

See [INSTALL.md](INSTALL.md). Canonical source is `src/1c/`; load it with Designer → Configuration → XML files → Load configuration from files, then update the database configuration.

## Repository structure

- `src/1c/` — canonical 1C configuration source (XML + BSL).
- `assets/verity_expressions/` — 12 expression PNGs and manifest.
- `release/` — v0.1.0 archive and staging (not published from CI).
- `reports/` — project state, decisions, runtime evidence and corpora.
- `docs/` — architecture, roadmap and character documentation.
- `tools/` — local validation helpers.
- `.github/` — issue templates, PR template and static CI.

## Documentation

- [Project state](reports/PROJECT_STATE.md)
- [Roadmap](docs/ROADMAP.md)
- [Character specification](docs/VERITY_CHARACTER_BIBLE.md)
- [Expression asset specification](docs/VERITY_EXPRESSION_ASSET_SPEC.md)
- [Contributing](CONTRIBUTING.md) · [Security](SECURITY.md) · [Changelog](CHANGELOG.md)
