# Stage 058 - Proposed GitHub Release (UNPUBLISHED DRAFT)

**Status:** DRAFT ONLY - **DO NOT PUBLISH.** No owner authorization, code license, artwork/branding clearance or clean-machine acceptance is recorded. This file is repository-only and is not included in the candidate archive.

## Proposed metadata

- **Repository:** `fluffymarcel/Verity-Alisa-1C` (already public; do not change visibility)
- **Release title:** `VERITY ALISA AI v0.1.3-preview - Source Preview`
- **Tag candidate:** `v0.1.3-preview-source`
- **Target:** `main` at the authorized Stage 058 release commit; archive content source commit `090fa4ba1d5323fa10d510980289e9ece8200cc1` (public materials plus repository-only Stage 058 records; later report-only checksum-pin edits are excluded from archive content)
- **Prerelease flag:** `true` (Preview/experimental)
- **Asset (only if authorized):** `VERITY-ALISA-AI-v0.1.3-preview-source.zip`
- **Asset size:** 279,885 bytes
- **Asset SHA-256:** `8b1f5dc7d7ff5a73a0b104e4b7687bbeb776a7239e9e04747814326cfbb04815`
- **License metadata:** none; no `LICENSE` file exists

## Proposed release description

---

# VERITY ALISA AI `v0.1.3-preview` - Source Preview

**Preview / experimental software - not production-ready.**

VERITY ALISA AI is an independent, parody-inspired character companion implemented as a **native 1C:Enterprise configuration** with BSL modules and a managed-form chat shell. It runs inside the user's own 1C:Enterprise environment. It is a native 1C companion, not a standalone replacement for 1C:Enterprise and not a general-purpose AI assistant.

This is a **source-only** Preview release candidate. It contains no stock 1C:Enterprise platform binaries or installers, no private offline bundles, no credentials/local infobases/logs, no compiled desktop binaries and no mascot/expression/icon artwork.

## Required platform

- Windows x64.
- A locally installed and properly licensed **1C:Enterprise 8.3.27.x** platform with Designer (`1cv8.exe`) and Thin Client (`1cv8c.exe`), supplied by the user from their own 1C distribution.
- A local file-mode infobase directory; the installer creates one if absent.
- At least 2 GB free space on the install target drive.
- No internet connection is required for installation or runtime.

The package never bundles, downloads, activates or bypasses the 1C platform or its licensing. You must have your own valid 1C license.

## Installation

Verify the downloaded archive checksum, extract it, and from the extracted package root run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\package\Verify-PublicSourcePackage.ps1 -Package ..\VERITY-ALISA-AI-v0.1.3-preview-source.zip
powershell -NoProfile -ExecutionPolicy Bypass -File tools\install\Install.ps1
```

The installer verifies `SHA256SUMS.txt`, discovers a supported locally installed 1C 8.3.27.x platform read-only (or accepts `-PlatformExe <path-to-1cv8.exe>`), deploys `src/1c/`, loads/checks/updates the infobase configuration, and creates a desktop shortcut unless `-SkipShortcut` is used. Existing infobases are preserved.

See `INSTALL.md`, `docs/INSTALLATION.md`, `docs/BUILDING.md` and `docs/DISTRIBUTION.md` in the archive for options, manual Designer installation, uninstall, license diagnostics, reproducibility and rights status.

## Verified capabilities (project test environment)

- Native 1C configuration with BSL conversation engine, per-user persistence, history navigation, preferences and COM bridge (`VerityBridge_*`).
- Native managed-form chat window with message submission, Unicode keyboard input, conversation history, new-conversation/restoration controls and preference controls.
- Offline deterministic/rule-based dialogue generation with bounded lexical fragments; no LLM/network dependency in the Preview runtime.
- **No-artwork mode:** configuration loads and runs without the excluded picture payload layer; expression switching is guarded and the shell uses a neutral native label fallback. Optional asset-pack schema/validator is included for future fixtures only; no real pack is distributed.
- Source-only installer verified on disposable directories: fresh install with auto-discovery, idempotent reinstall, changed-package upgrade backup, uninstall preservation/refusal/recovery, checksum-tamper rejection, missing-platform exit code 2, license diagnostics and package non-modification.
- Unified project regression baseline: **109 PASS / 0 FAIL / 3 BLOCKED / 0 NOT RUN** (Stage 057); disposable installer lifecycle **22 PASS / 0 FAIL**. Final Stage 058 candidate verification is recorded in repository-only reports.
- Reproducible deterministic source archive (sorted entries, single top-level directory, fixed timestamp, manifest and SHA-256 checksums) and 26-check package verification.

## Known limitations and Preview status

- **Preview / experimental, not production-ready.** Interfaces, configuration details and packaging may change without compatibility guarantees. Validate in your own environment before relying on it.
- **Rights/publication context:** the project currently has no project code license, artwork/icons remain unverified and excluded, and name/branding clearance is not documented. Repository visibility is not a reuse or redistribution license. See `docs/DISTRIBUTION.md`, `THIRD_PARTY_NOTICES.md`, `reports/PROJECT_LICENSE_DECISION.md` and `reports/ARTWORK_RIGHTS_REGISTER.md` in the repository. This release must not be treated as an open-source license grant.
- Mascot/expression/icon artwork is excluded; the shell is intentionally artwork-free with a neutral text fallback.
- The dialogue engine is deterministic and rule-based, not a neural network or semantic model. Provider integrations described in design docs, voice/microphone and speech recognition are not part of this Preview runtime.
- Clean-machine isolated install/uninstall acceptance remains **BLOCKED** in the project test environment; second authenticated 1C user isolation remains **BLOCKED** (single-user behavior is what was tested); genuine 1C platform license activation remains an owner/user action and is **BLOCKED** in the test environment; real default Desktop shortcut verification is **NOT RUN** (disposable shortcut paths were verified; the user's real Desktop was not modified).
- Native GUI and installer tests ran in a specific project test environment (`1C:Enterprise 8.3.27.1859` on Windows 11); they do not replace per-machine acceptance. The historical intermittent `SendInput=0` issue was not reproduced in Stages 055-057 and remains unclassified.
- The experimental Rust/Tauri desktop shell under `apps/desktop/` and `ui/` is source-only, is not part of the verified 1C runtime, and is not buildable into an icon-complete installer while artwork is excluded. Complete third-party notices are not assembled for future compiled binary distribution.

## Defect reporting

Report defects at <https://github.com/fluffymarcel/Verity-Alisa-1C/issues> with the package version, Windows and 1C platform versions, exact steps, expected/actual result and relevant redacted `%TEMP%\verity-install-*.log` excerpts. Do not post license files, activation data, API keys, credentials or private conversation contents.

---

## Publication guard

Do not create the tag, publish this Release, upload the asset, add `LICENSE` or change repository visibility until the owner records decisions A-E in `reports/STAGE_058_OWNER_APPROVAL.md` and all mandatory gates are satisfied. If any file inside the archive changes, rebuild a new versioned archive and re-verify the checksum before authorization.
