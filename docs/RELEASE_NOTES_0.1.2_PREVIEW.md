# VERITY ALISA AI 0.1.2-preview - Source Candidate Notes

> **Historical document (Stage 056).** This describes the earlier `0.1.2-preview` candidate snapshot and is superseded by `docs/RELEASE_NOTES_0.1.3_PREVIEW.md`. Statements below about regression totals, package checksums and lifecycle results describe that historical stage only. It remains here for audit history.

**Status: PREPARED FOR REVIEW - NOT PUBLISHED.** No GitHub Release, tag or download URL exists for this candidate. The repository-only decisions and full status matrix are in `reports/STAGE_056_OWNER_DECISIONS.md` and `reports/STAGE_056_RELEASE_READINESS.md`.

## Summary

This Preview candidate packages VERITY ALISA AI as a **source-only native 1C:Enterprise companion**. The user supplies their own licensed 1C:Enterprise 8.3.27.x platform. The package contains no stock 1C platform/installer binaries, no private offline bundles, no local infobases/logs and no artwork/icon binaries.

Stage 056 supersedes the Stage 054 candidate (`v0.1.1-preview-source`) documentation snapshot. The Stage 053 and Stage 054 archives remain preserved unchanged; this candidate is a new `v0.1.2-preview-source` archive.

## Highlights

- Native 1C configuration (`src/1c/`) with BSL conversation engine, per-user persistence, preferences/history navigation and COM bridge.
- Source-only installer with automatic read-only discovery of a locally installed licensed 1C 8.3.27.x platform, explicit `-PlatformExe` support, and actionable exit code `2` when no supported platform is available. It never downloads, installs, activates or bypasses 1C licensing or modifies protection files/hosts.
- Reproducible deterministic source package builder and verifier under `tools/package/` (sorted entries, single top-level folder, fixed timestamp, manifest and SHA-256 list).
- **No-artwork mode:** `CommonPictures` metadata remains, but the picture payload layer (`CommonPictures/*/Ext/Picture*`), mascot/expression PNGs and icon binaries are excluded pending rights review. No replacement artwork is included; the native shell loads and runs without picture payloads and shows a neutral text fallback.
- Public installation, distribution, third-party notices and documentation updated for the verified Stage 055/056 baseline.
- Detailed owner decision package for code license, artwork/icon rights and brand/name ownership in the repository (`reports/STAGE_056_OWNER_DECISIONS.md`, repository-only).

## Installation

Requirements: Windows x64, a locally installed and properly licensed 1C:Enterprise 8.3.27.x platform (Designer + Thin Client), a local file-mode infobase, and at least 2 GB free space on the target drive.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\install\Install.ps1
```

See `INSTALL.md` and `docs/INSTALLATION.md`. The installer never bundles, downloads, activates or bypasses 1C licensing. Users must already hold a valid 1C license.

## Excluded from this package

- Stock 1C platform/installer files, libraries and documentation.
- Private offline bundles, runtime verification logs/screenshots, local infobases and machine-specific files/paths.
- Mascot, expression, contact-sheet, screenshot and icon binaries; 1C `CommonPictures/*/Ext/Picture*` payload layer.
- Internal planning/prompt/agent files and machine-bound native test harness scripts.
- Project `LICENSE`/`COPYING`/`NOTICE` - no project license has been granted yet.

## Verification snapshot

- Native regression (project test environment): **108 PASS / 0 FAIL / 3 BLOCKED / 1 NOT RUN** (Stage 056, matching Stage 055). The only non-passes are second-user/multi-user isolation and genuine license activation (BLOCKED) and the unified runner's installer check (NOT RUN; installer lifecycle is exercised separately).
- Native GUI keyboard path verified end-to-end in the project test environment: real thin-client `Edit` and `Button` controls, verified-foreground Unicode `SendInput`, 5/5 message submissions, history rendering/update, Edit value round-trip and conversation lifecycle. The four Stage 054 GUI failures were harness/automation defects resolved in Stage 055.
- Stage 056 disposable installer lifecycle on the extracted candidate archive (fresh auto-discovery install, identical reinstall without backup, changed-package upgrade backup, uninstall preserving infobase and backup, non-VERITY path refusal, reinstall over preserved data, clean reinstall after uninstall, checksum-tamper rejection, missing-platform exit 2, license diagnostics, package non-modification): see the repository-only `reports/runtime-verification/stage056/installer-lifecycle.json`.
- Package reproducibility, SHA-256, bytes/entries and the 26-check distribution verification result are recorded in the repository-only `reports/runtime-verification/stage056/reproducibility.json` and `public-package-verification.json`. The archive content is deterministic from the final source tree; the archive checksum cannot be embedded inside itself.

## Known limitations and blockers

- **Not published:** project code license missing; artwork redistribution rights unresolved; name/branding ownership and clearance not documented; owner release authorization absent.
- Artwork-free runtime uses guarded picture switching and a native text fallback. The optional-pack validator uses test fixtures only; no approved asset package is distributed.
- Clean-machine isolated install/uninstall, second authenticated 1C user isolation and genuine license activation remain BLOCKED environment/owner gates. The real default Desktop shortcut path is NOT RUN (lifecycle tests use disposable paths).
- The dialogue engine is deterministic and rule-based, not a neural network or LLM. Provider/LLM integrations, voice, microphone and speech recognition are not implemented in this Preview.
- The experimental Rust/Tauri desktop shell in `apps/desktop/` and `ui/` is source only, is not part of the verified 1C runtime, and is not buildable into an icon-complete installer while artwork is excluded.
- The harness is environment-specific (`1C:Enterprise 8.3.27.1859` on Windows 11) and does not replace per-machine acceptance testing; the historical intermittent `SendInput=0` observation was not reproduced and remains unclassified.

## Defect reporting and license

Report defects at <https://github.com/fluffymarcel/Verity-Alisa-1C/issues> without credentials, license material or private conversations. No project license is granted; see `docs/DISTRIBUTION.md` and `THIRD_PARTY_NOTICES.md`. Repository visibility is not a reuse or redistribution permission.
