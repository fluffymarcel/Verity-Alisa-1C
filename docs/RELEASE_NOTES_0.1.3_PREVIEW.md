# VERITY ALISA AI 0.1.3-preview - Source Preview Notes

**Status: PREPARED FOR REVIEW - NOT PUBLISHED.** No GitHub Release, tag or download URL exists for this candidate. The repository-only owner decision handoff and final readiness matrix are `reports/STAGE_058_OWNER_APPROVAL.md` and `reports/STAGE_058_FINAL_RELEASE_READINESS.md`.

## Summary

VERITY ALISA AI is a **Preview / experimental native 1C:Enterprise companion**, not a standalone replacement for 1C:Enterprise or a general-purpose AI assistant. This source-only package contains a native 1C configuration, a deterministic offline dialogue engine, a managed-form chat shell and source-only installation/verification tools. It is not production-ready.

The user supplies their own locally installed and properly licensed **1C:Enterprise 8.3.27.x** platform. The package contains no stock 1C platform/installer binaries, no private offline bundles, no local infobases/logs and no artwork/icon binaries.

Stage 058 supersedes the Stage 056 `v0.1.2-preview-source` documentation snapshot with refreshed public materials for the first Preview review. The Stage 053 (`v0.1.0-preview-source`), Stage 054 (`v0.1.1-preview-source`) and Stage 056 (`v0.1.2-preview-source`) archives remain preserved unchanged; this candidate is a new `v0.1.3-preview-source` archive.

## Verified capabilities

- Native 1C configuration (`src/1c/`) with BSL conversation engine, per-user persistence, preferences/history navigation and COM bridge.
- Native managed-form chat window with message submission, Unicode keyboard input, persistent conversation history, new-conversation/restoration controls and preference controls, verified end-to-end in the project test environment.
- **No-artwork mode:** `CommonPictures` metadata remains, while the picture payload layer (`CommonPictures/*/Ext/Picture*`), mascot/expression PNGs and icon binaries are excluded pending rights review. No replacement artwork is supplied; the native shell runs with a neutral text fallback.
- Optional asset-pack schema and local validator under `tools/assets/` (fixture-only validation; no real pack, download or install path is enabled).
- Source-only installer with read-only auto-discovery of a locally installed 1C 8.3.27.x platform, explicit `-PlatformExe` support and actionable exit code `2` when no supported platform is available. Verified disposable lifecycle covers fresh install, idempotent reinstall, changed-package upgrade backup, uninstall preservation/refusal/recovery, checksum-tamper rejection, missing-platform handling, license diagnostics and package non-modification.
- Deterministic reproducible package builder and verifier under `tools/package/` (sorted entries, single top-level folder, fixed timestamp, manifest and SHA-256 list).

## Installation

Requirements: Windows x64, a locally installed and properly licensed 1C:Enterprise 8.3.27.x platform (Designer + Thin Client), a local file-mode infobase, and at least 2 GB free space on the target drive. No internet connection is required for installation or runtime.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\install\Install.ps1
```

See `INSTALL.md` and `docs/INSTALLATION.md`. The installer never bundles, downloads, activates or bypasses 1C licensing. Users must already hold a valid 1C license.

## Excluded from this package

- Stock 1C platform/installer files, libraries and documentation.
- Private offline bundles, runtime verification logs/screenshots, local infobases and machine-specific files/paths.
- Mascot, expression, contact-sheet, screenshot and icon binaries; 1C `CommonPictures/*/Ext/Picture*` payload layer.
- Internal planning/prompt/agent files, repository-only rights/readiness reports and machine-bound native test harness scripts.
- Project `LICENSE`/`COPYING`/`NOTICE` - no project license has been granted yet.

## Verification snapshot

- Stage 057 unified native regression baseline (project test environment, Windows 11 + 1C:Enterprise 8.3.27.1859): **109 PASS / 0 FAIL / 3 BLOCKED / 0 NOT RUN**. The only non-passes are `user_isolation`, `multi_user_isolation` and genuine `license_activation` (all BLOCKED by missing authenticated-user/owner prerequisites).
- Stage 057 disposable installer lifecycle on the extracted source archive: **22 PASS / 0 FAIL**, including fresh auto-discovery install, idempotent reinstall, changed-package upgrade backup, uninstall preservation/refusal and data recovery, tamper rejection, missing-platform exit code 2, license diagnostics and package non-modification. The test is wired into the unified runner.
- Native GUI regression: real thin-client `Edit` and `Button` controls, verified-foreground Unicode input, 5/5 message submissions, history rendering/update, Edit value round-trip, new-conversation/restoration and preference checks pass in the project test environment. The harness is environment-specific and does not replace per-machine acceptance testing.
- Stage 058 final candidate verification (archive reproducibility, 26-check package verification, unified regression and lifecycle rerun) is recorded in the repository-only `reports/STAGE_058_FINAL_RELEASE_READINESS.md` and `reports/runtime-verification/stage058/`. The archive checksum cannot be embedded inside itself.

## Known limitations and blockers

- **Not published and not production-ready:** project code license missing; artwork redistribution rights unresolved; name/branding ownership and clearance not documented; explicit owner release authorization absent.
- Artwork-free runtime uses guarded picture switching and a native text fallback. The optional-pack validator uses test fixtures only; no approved asset package is distributed.
- Clean-machine isolated install/uninstall, second authenticated 1C user isolation and genuine 1C license activation remain BLOCKED environment/owner gates. The real default Desktop shortcut path is NOT RUN (lifecycle tests use disposable paths; no real user Desktop was modified).
- The dialogue engine is deterministic and rule-based, not a neural network or LLM. Provider/LLM integrations, voice, microphone and speech recognition are not implemented in this Preview runtime.
- The experimental Rust/Tauri desktop shell in `apps/desktop/` and `ui/` is source only, is not part of the verified 1C runtime, and is not buildable into an icon-complete installer while artwork is excluded. Complete third-party notices are not assembled for any future compiled binary.
- The harness is environment-specific (`1C:Enterprise 8.3.27.1859` on Windows 11) and does not replace per-machine acceptance testing; the historical intermittent `SendInput=0` observation was not reproduced in Stages 055-057 and remains unclassified.

## Defect reporting and license

Report defects at <https://github.com/fluffymarcel/Verity-Alisa-1C/issues> without credentials, license material or private conversations. No project license is granted; see `docs/DISTRIBUTION.md` and `THIRD_PARTY_NOTICES.md`. Repository visibility is not a reuse or redistribution permission.
