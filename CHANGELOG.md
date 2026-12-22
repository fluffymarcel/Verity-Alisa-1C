# Changelog

All notable changes are documented here. Versions follow Semantic Versioning.

## [Unreleased]

### Added
- GitHub repository foundation: issue/PR templates, static CI, contribution and security documentation.
- Grammar-aware procedural generator with bounded validation and explicit seeding (Prompt 03510).
- Stage 053 deterministic source-only public package builder and verifier (`tools/package/`).
- Public installation, distribution, third-party notice and 0.1.0-preview release-note documentation.

### Changed
- Repository identity documentation aligned with the offline character-companion direction.
- Stage 053 `tools/install/Install.ps1`: automatic read-only discovery of a user-supplied licensed 1C 8.3.27.x platform, actionable exit-code-2 platform errors, optional shortcut icon, source-relative configuration lookup and no-artwork package support.
- Public package model excludes stock/platform payloads, private bundles, local data/logs, machine-specific files, artwork/icon binaries and the 1C `CommonPictures/*/Ext/Picture*` payload layer.

### Verified
- `LoadConfigFromFiles`, `CheckConfig`, `UpdateDBCfg` exit 0 on `VERITY-ALISA-LOADTEST-003` and on disposable no-artwork source-package infobases.
- Stage 053 native regression and package verification evidence recorded under `reports/runtime-verification/stage053/`; public GitHub Release remains blocked by unresolved code-license and artwork-rights gates.

### Incomplete
- Fresh 150-response BSL diagnostic corpus for the final fixed generator remains blocked (unstable GUI session).
- No project code license has been authorized; artwork/redistribution rights unresolved; GitHub Release not published.
- Automated GUI text input, clean-machine install, second authenticated 1C user and genuine license activation remain FAIL/BLOCKED/NOT RUN as documented.

## [0.1.0] — 2026-12-10

- First released offline character-companion build.
- Native Home page integration, local phrase engine, 12 expression assets, chat UI and release archive `release/VERITY-ALISA-AI-v0.1.0.zip`.
