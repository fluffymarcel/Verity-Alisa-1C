# Changelog

All notable changes are documented here. Versions follow Semantic Versioning.

## [Unreleased]

### Added
- GitHub repository foundation: issue/PR templates, static CI, contribution and security documentation.
- Grammar-aware procedural generator with bounded validation and explicit seeding (Prompt 03510).
- Stage 053 deterministic source-only public package builder and verifier (`tools/package/`).
- Public installation, distribution, third-party notice and 0.1.0-preview release-note documentation.
- Stage 054 artwork-free runtime fallback, neutral native label and optional asset-pack validator/schema (no install/download path; fixtures only).
- Stage 055 verified-foreground GUI input helper (`tests/native/VerityGuiInput.ps1`) and Stage 056 standalone disposable installer lifecycle test (`tests/native/Invoke-InstallerLifecycleTests.ps1`).
- Stage 056 owner decision document (`reports/STAGE_056_OWNER_DECISIONS.md`), release readiness matrix (`reports/STAGE_056_RELEASE_READINESS.md`) and `0.1.2-preview` source candidate notes.
- Stage 057 wired the verified disposable installer lifecycle test into the unified native runner and moved `idempotent_install_uninstall` from NOT RUN to PASS; lifecycle 22/0 and unified regression 109 PASS / 0 FAIL / 3 BLOCKED / 0 NOT RUN.
- Stage 058 owner approval handoff, final readiness matrix, distribution audit, proposed (unpublished) GitHub Release description and refreshed `0.1.3-preview` public source candidate documentation.

### Changed
- Repository identity documentation aligned with the offline character-companion direction.
- Stage 053 `tools/install/Install.ps1`: automatic read-only discovery of a user-supplied licensed 1C 8.3.27.x platform, actionable exit-code-2 platform errors, optional shortcut icon, source-relative configuration lookup and no-artwork package support.
- Public package model excludes stock/platform payloads, private bundles, local data/logs, machine-specific files, artwork/icon binaries and the 1C `CommonPictures/*/Ext/Picture*` payload layer.
- Stage 056 package builder default version `0.1.2-preview` (new filename `dist/VERITY-ALISA-AI-v0.1.2-preview-source.zip`; Stage 053/054 archives preserved unchanged); package verifier requires the new release-notes document.
- Stage 056 public docs updated for the verified GUI input path, installer lifecycle and artwork-free scope.
- Stage 058 package builder default version `0.1.3-preview` (new filename `dist/VERITY-ALISA-AI-v0.1.3-preview-source.zip`; Stage 053/054/056 archives preserved unchanged); package verifier requires the `0.1.3-preview` release-notes document.
- Stage 058 public docs refreshed for the first Preview review: installation, platform matrix, distribution rights gates, building/reproducibility and Preview limitations.

### Verified
- `LoadConfigFromFiles`, `CheckConfig`, `UpdateDBCfg` exit 0 on `VERITY-ALISA-LOADTEST-003` and on disposable no-artwork source-package infobases.
- Stage 053 native regression and package verification evidence recorded under `reports/runtime-verification/stage053/`; public GitHub Release remains blocked by unresolved code-license and artwork-rights gates.
- Stage 055 GUI reliability: the four Stage 054 GUI failures were harness/automation defects; real thin-client GUI message submission (5/5), history rendering/update (790 -> 972), Edit input round-trip and conversation lifecycle pass. Unified runner: **108 PASS / 0 FAIL / 3 BLOCKED / 1 NOT RUN**; standalone keyboard lifecycle 14/14 PASS.
- Stage 056 re-run: **108 PASS / 0 FAIL / 3 BLOCKED / 1 NOT RUN** matching Stage 055; only non-passes are `user_isolation`/`multi_user_isolation` (BLOCKED), genuine `license_activation` (BLOCKED) and the unified runner's separate `installer` check (NOT RUN; covered by the standalone lifecycle test).
- Stage 056 disposable installer lifecycle on the extracted candidate archive: see `reports/runtime-verification/stage056/installer-lifecycle.json` and `reports/STAGE_056_RELEASE_READINESS.md`.
- Stage 057 unified regression: **109 PASS / 0 FAIL / 3 BLOCKED / 0 NOT RUN**; installer lifecycle **22 PASS / 0 FAIL** on the preserved candidate archive. Only non-passes are `user_isolation`, `multi_user_isolation` and genuine `license_activation` (BLOCKED). Evidence: `reports/runtime-verification/stage057/`.
- Stage 058 final candidate verification and archive reproducibility evidence: see repository-only `reports/STAGE_058_FINAL_RELEASE_READINESS.md` and `reports/runtime-verification/stage058/`. No GitHub Release, tag or asset has been published.

### Incomplete
- Fresh 150-response BSL diagnostic corpus for the final fixed generator remains blocked (unstable GUI session).
- No project code license has been authorized; artwork/redistribution rights unresolved; name/branding ownership and permission not documented; GitHub Release not published.
- Clean-machine isolated install/uninstall, second authenticated 1C user, genuine license activation and the real default Desktop shortcut path remain BLOCKED/NOT RUN as documented.

## [0.1.0] — 2026-12-10

- First released offline character-companion build.
- Native Home page integration, local phrase engine, 12 expression assets, chat UI and release archive `release/VERITY-ALISA-AI-v0.1.0.zip`.
