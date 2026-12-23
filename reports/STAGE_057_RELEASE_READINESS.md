# Stage 057 - Release Readiness Matrix

**Date:** 2026-12-23
**Starting baseline:** `1d694050db6fb17dfa614072ea2ef69a2a071213` (Stage 056 final, pushed to `origin/main`).
**Candidate archive (preserved, not rebuilt):** `dist/VERITY-ALISA-AI-v0.1.2-preview-source.zip`
**Candidate archive SHA-256:** `1d57af9fe92401201fbf5eb035be6682522ce0417ce353860e5c867284032f69` (274,631 bytes; 139 entries; 137 files + `PUBLIC_PACKAGE_MANIFEST.json` + `SHA256SUMS.txt`; 212 tracked repository files omitted by package rules).
**Public GitHub Preview Release:** **NOT PUBLISHED.** No tag, Release, asset upload or release URL was created.
**Publication decision:** **DO NOT PUBLISH.** Mandatory owner and environment gates remain unresolved; no owner approval exists.

This matrix separates **mandatory publication gates** from **known Preview limitations**. No gate is waived by this report. The actionable owner handoff is `reports/STAGE_057_OWNER_APPROVAL.md`; the opening decision package is preserved in `reports/STAGE_056_OWNER_DECISIONS.md`.

---

## 1. Mandatory publication gates

| # | Requirement | Status | Evidence / remaining requirement |
|---|---|---|---|
| M1 | Owner selects and authorizes the project code license and copyright-holder text | **OWNER DECISION REQUIRED** | No `LICENSE`/`COPYING`; GitHub license metadata empty. `reports/STAGE_057_OWNER_APPROVAL.md` Decision 1 presents MIT, Apache-2.0, GPL-3.0 and Proprietary/all-rights-reserved with consequences. Nothing selected or inferred. |
| M2 | Artwork/icons have documented publication/redistribution rights, or unverified artwork stays excluded and repository disposition/permanent artwork-free scope is confirmed | **OWNER DECISION REQUIRED / BLOCKED** | Archive verifier confirms zero image/icon binaries and zero `CommonPictures/*/Ext/Picture*` payloads. `reports/ARTWORK_RIGHTS_REGISTER.md` marks every artwork group `UNVERIFIED / EXCLUDED`; Decision 2 asks for documented permission, explicit permanent exclusion/disposition, or a later independently licensed replacement. |
| M3 | Project name/logo/branding ownership, clearance and third-party reference review | **OWNER DECISION REQUIRED** | No trademark search/registration, logo ownership record, assignment, contributor agreement or written permission found. `docs/LEGAL_AND_BRAND_ATTRIBUTION.md` and `docs/RESEARCH_AND_REFERENCES.md` warnings remain in force; Decision 3 lists the owner confirmations. |
| M4 | Explicit owner authorization for the public Preview version/tag/source snapshot/archive and release notes | **OWNER DECISION REQUIRED** | No authorization recorded; Decision 4 lists the exact artifact, scope and known limitations. Silence or repository visibility is not consent. |
| M5 | Public source distribution passes package verification | **PASS** | Fresh Stage 057 `reports/runtime-verification/stage057/public-package-verification.json`: **26 PASS / 0 FAIL** for artifact `1d57af9f...` (source-only, no platform/private/artwork payloads, complete manifest/checksums, safe paths/secrets, accurate installation docs). |
| M6 | Candidate archive is preserved and reproducible under its recorded Stage 056 evidence | **PASS** | Stage 056 `reports/runtime-verification/stage056/reproducibility.json`: two clean-clone builds matched `1d57af9fe92401201fbf5eb035be6682522ce0417ce353860e5c867284032f69`; `public-package-verification.json` 26/26; Stage 057 re-verification 26/26. Archive was not rebuilt or overwritten in Stage 057; Stage 053 (`3d29dcd...`) and Stage 054 (`ae5874f...`) archives are unchanged. |
| M7 | Clean-machine isolated install/uninstall acceptance passed, or explicitly resolved by the owner in writing | **BLOCKED** | Environment audit `reports/runtime-verification/stage057/environment-audit.json`: Windows Sandbox executable absent; Docker daemon unavailable; VirtualBox has one inaccessible VM and no usable isolated Windows/1C image; current host is a preconfigured development machine and is not accepted as clean-machine evidence. |
| M8 | No unresolved mandatory distribution gate remains | **FAIL** | M1, M2, M3, M4 and M7 remain unresolved. |
| M9 | No existing duplicate tag/Release for the selected version | **PASS** | Repository has no local or remote tags and GitHub reports zero releases/tags at audit time. Tag/release candidate is `v0.1.2-preview-source`; none was created. |

**Mandatory outcome: DO NOT PUBLISH.** Publication remains blocked until every mandatory owner decision is recorded in writing and all mandatory environment gates pass or are formally resolved by the authorized owner.

---

## 2. Technical acceptance

### 2.1 Final unified native regression (Stage 057)

**Command:** `powershell.exe -NoProfile -ExecutionPolicy Bypass -File tests\native\Run-AllNativeTests.ps1 -OutDir reports\runtime-verification\stage057`

| Requirement | Status | Evidence |
|---|---|---|
| Unified suite completes with no FAIL | **PASS** | `reports/runtime-verification/stage057/unified_results.json`: **109 PASS / 0 FAIL / 3 BLOCKED / 0 NOT RUN**. Stage 056 baseline was 108 PASS / 0 FAIL / 3 BLOCKED / 1 NOT RUN; the one former NOT RUN (`idempotent_install_uninstall`) is now executed through the verified standalone lifecycle test. |
| Layer totals | **PASS** | `static_metadata` 52 PASS; `bsl_execution` 23 PASS; `persistence` 12 PASS + 2 BLOCKED; `native_process` 7 PASS; `gui_input` 8 PASS; `visual_rendering` 2 PASS; `deployment` 3 PASS + 1 BLOCKED; `packaging` 2 PASS; no layer has FAIL or NOT RUN. |
| Non-pass classifications | **BLOCKED** | Only `user_isolation`, `multi_user_isolation` and `license_activation` remain BLOCKED; no FAIL and no NOT RUN. |
| Unified installer wiring | **PASS** | `tests/native/Run-AllNativeTests.ps1` invokes `tests/native/Invoke-InstallerLifecycleTests.ps1` with the preserved candidate archive and records `idempotent_install_uninstall` from its JSON result (`disposable installer lifecycle 22 PASS / 0 FAIL; packageSha256=1d57af9fe92401201fbf5eb035be6682522ce0417ce353860e5c867284032f69; evidence=installer-lifecycle.json`). |
| GUI evidence (Stage 056 retained; Stage 057 rerun) | **PASS** | Stage 056 evidence preserved: 5/5 chat submissions, history len 790 → 972, Edit value probe 46/46, verified-foreground input diagnostics in `reports/runtime-verification/stage056/`. Fresh Stage 057 run: 5/5 chat submissions via verified-foreground keyboard input, history len 850 → 1009 via Edit ValuePattern, Edit probe 46/46 with error=0, 12 expression bindings, screenshot 1150×596. |
| Package/model behavior | **PASS** | Unified layers: `static_metadata` 52 PASS; `bsl_execution` 23 PASS; `persistence` 12 PASS + 2 BLOCKED; `native_process` 7 PASS; `gui_input` 8 PASS; `visual_rendering` 2 PASS; `deployment` 3 PASS + 1 BLOCKED; `packaging` 2 PASS. Artwork-free runtime and optional asset-pack fixture evidence remain preserved under `reports/runtime-verification/stage054/`. |

### 2.2 Installer lifecycle (fresh Stage 057 evidence)

**Method:** the existing `tests/native/Invoke-InstallerLifecycleTests.ps1` runs against the preserved candidate archive, extracts it under disposable temp directories, installs/extracts disposable infobases and a disposable shortcut path, and cleans up its own run directory. Evidence: `reports/runtime-verification/stage057/installer-lifecycle.json`; the standalone Stage 056 evidence is preserved separately at `reports/runtime-verification/stage056/installer-lifecycle.json`.

| Requirement | Status | Evidence |
|---|---|---|
| Candidate archive extraction and safety | **PASS** | Archive and disposable extracted package contain installer, uninstaller, license diagnostic and checksums; package tree hash unchanged after tests; no artwork/icons/picture payload deployed. |
| Fresh installation and platform discovery | **PASS** | `fresh_install_auto_discovery`, `fresh_install_license_report`, `fresh_install_shortcut_disposable`; automatic read-only discovery found local 1C 8.3.27.1859; report says `owner-action-required`; disposable shortcut uses platform/infobase and no unverified icon. |
| Idempotent reinstall and data retention | **PASS** | `repeat_install_idempotent` (exit 0, checksums verified, no `.previous` backup created, explicit platform override reported), `repeat_install_preserves_user_data`; user data seeded through production COM bridge. |
| Changed-package upgrade and backup | **PASS** | `upgrade_changed_package_creates_single_backup` (single `.previous` backup of prior configuration), `upgrade_preserves_user_data`. |
| Uninstall preservation/refusal/recovery | **PASS** | `uninstall_preserves_infobase_and_backup`, `preserved_infobase_data_readable`, `uninstall_refuses_unrelated_paths`, `uninstall_confirm_moves_infobase_recoverably`, `reinstall_after_uninstall_clean`, `reinstall_restores_preserved_user_data`. |
| Integrity/error/diagnostics/cleanup | **PASS** | `checksum_mismatch_blocked` (tampered README rejected before deployment), `missing_platform_actionable_exit_2`, `license_diagnostics_default`, `license_diagnostics_explicit_platform`, `package_directory_not_modified`, `unrelated_directory_preserved_end_to_end`. |
| **Stage 057 lifecycle total** | **PASS** | **22 PASS / 0 FAIL** (platform 8.3.27.1859); package SHA-256 `1d57af9fe92401201fbf5eb035be6682522ce0417ce353860e5c867284032f69`. Standalone Stage 056 run was also 22 PASS / 0 FAIL. |

### 2.3 Desktop shortcut

| Requirement | Status | Evidence / reason |
|---|---|---|
| Disposable shortcut target/arguments/icon and removal | **PASS** | Lifecycle tests create a disposable `.lnk`; target is discovered platform, arguments reference the disposable infobase, no unverified icon is used, and matching shortcut is removed/preserved as expected. |
| Real default Desktop shortcut path | **NOT RUN** | Environment audit: `GetFolderPath('Desktop')` and `WScript.Shell` both return `%USERPROFILE%\Desktop`; only the active local interactive user profile has available credentials. Other local accounts have no safely usable disposable credentials/profile (`CodexSandbox*` accounts have no user profiles; `WsiAccount` is disabled; Administrator/Guest/DefaultAccount/WDAG are disabled). The owner's real Desktop was not modified and no disposable Windows profile exists. Required owner/environment action: provide a safe disposable profile or explicitly accept this disclosed limitation. |

### 2.4 Clean-machine acceptance

| Requirement | Status | Evidence / reason |
|---|---|---|
| Run documented source-package installation in a genuinely clean isolated Windows/1C environment | **BLOCKED** | `environment-audit.json`: development host is Windows 11 Enterprise LTSC Evaluation (24H2, build 26100) with an existing 1C installation and a configured local interactive profile; Windows Sandbox executable absent; optional-feature query requires elevation; Docker CLI exists but daemon pipe unavailable; VirtualBox has one inaccessible VM and no usable ISO/clean environment. Existing host tests are not clean-machine evidence. Required owner/environment prerequisite: provide an isolated clean Windows environment with the user's licensed 1C platform installed, or document an explicit owner resolution. |

### 2.5 Second authenticated 1C user isolation

| Requirement | Status | Evidence / reason |
|---|---|---|
| Provision a second authenticated 1C user and verify conversation/preferences/session-reset/history/deletion isolation | **BLOCKED** | `environment-audit.json`: no `ibcmd.exe` found under `D:\Windows-Lib\1C\install`, `C:\Program Files\1cv8` or `C:\Program Files (x86)\1cv8`; no second authenticated infobase user or supported provisioning mechanism available. Not simulated with a caller-supplied user ID or a different conversation ID under the same authenticated user. Unified checks `user_isolation` and `multi_user_isolation` remain BLOCKED; persistence layer has 2 BLOCKED. Required owner/environment action: provision a genuinely separate authenticated 1C user through supported platform means and authorize the isolation run. |

### 2.6 Genuine 1C licensing

| Requirement | Status | Evidence / reason |
|---|---|---|
| Supported license diagnostic behavior | **PASS** | Unified `license` group: `diagnostic_executed` PASS via `tools/install/Diagnose-License.ps1`; Stage 057 `license-state.json` reports `owner-action-required`; no credentials, protection changes, host redirects or bypass actions. |
| Genuine 1C platform license activation | **BLOCKED** | Owner/1C-controlled action; no credentials or activation/licensing manipulation attempted. The source package remains unchanged and installs only with a user-supplied licensed 1C platform. |

### 2.7 Artwork, icons and branding rights

| Requirement | Status | Evidence |
|---|---|---|
| Candidate archive contains no artwork, icons or picture payloads | **PASS** | Package verifier: `no_binary_or_stock_payloads`, `no_1c_picture_payloads`, `no_picture_layer_files` all PASS; 26/26 total. |
| Public redistribution rights for artwork/icons | **OWNER DECISION REQUIRED / BLOCKED** | All asset groups remain `UNVERIFIED / EXCLUDED` in `reports/ARTWORK_RIGHTS_REGISTER.md`; owner must provide documented permissions or confirm permanent exclusion/repository disposition. |
| Project name, logo and branding ownership/permission | **OWNER DECISION REQUIRED** | No verified ownership, trademark clearance or written permission in the audit; see Decision 3. |

### 2.8 Archive preservation and independent verification

- **Preserved candidate:** `dist/VERITY-ALISA-AI-v0.1.2-preview-source.zip` — SHA-256 `1d57af9fe92401201fbf5eb035be6682522ce0417ce353860e5c867284032f69`, 274,631 bytes, 139 entries (137 source/docs/files + manifest + `SHA256SUMS.txt`), record version `0.1.2-preview`, source date `2026-12-22T00:00:00Z`, status `prepared-not-published`.
- **Fresh Stage 057 package verification:** `reports/runtime-verification/stage057/public-package-verification.json` — **26 PASS / 0 FAIL**, checksum matches.
- **Reproducibility evidence:** Stage 056 `reports/runtime-verification/stage056/reproducibility.json` records two clean-clone builds matching. Stage 057 did not alter or overwrite the archive or historical evidence.
- **Historical archives preserved unchanged:**
  - `dist/VERITY-ALISA-AI-v0.1.0-preview-source.zip`: `3d29dcd083f7978d2ab6a6deb960b8bcd9721c2e74509acf699dee606a3bddfc`
  - `dist/VERITY-ALISA-AI-v0.1.1-preview-source.zip`: `ae5874f201537112f85bb5dffb2a5319b432bfdf9c681b347abab6de7e8cb4e9`

---

## 3. Exact owner decisions still missing

1. **Code license:** choose MIT, Apache-2.0, GPL-3.0 or Proprietary/all-rights-reserved; state copyright holder line(s)/terms and authority; no `LICENSE` file exists.
2. **Artwork/icons:** provide documented redistribution permission per asset/channel, explicitly confirm permanent artwork-free scope/repository disposition, or plan independently licensed replacements later.
3. **Name/branding:** document ownership/authority, trademark/name clearance or risk acceptance, character/parody permission or legal review, public-use scope and third-party reference wording.
4. **Public Preview authorization:** explicit written authorization naming `0.1.2-preview` / `v0.1.2-preview-source`, source snapshot, docs/release notes, and exact archive SHA-256 `1d57af9fe92401201fbf5eb035be6682522ce0417ce353860e5c867284032f69` (or authorizing a rebuild before publication).
5. **Technical/responsibility gates:** clean-machine acceptance and second authenticated 1C user isolation require owner/environment action; genuine 1C activation requires owner action through supported 1C channels; real default Desktop shortcut path needs a safe disposable profile or explicit limitation acceptance.

All owner input fields in `reports/STAGE_057_OWNER_APPROVAL.md` remain blank. No decision is inferred.

---

## 4. Mandatory gates vs known Preview limitations

**Mandatory publication gates still unresolved:** M1 code license; M2 artwork/icon rights or explicit artwork-free/repository disposition; M3 name/branding clearance; M4 explicit release authorization; M7 clean-machine acceptance. **M8 remains FAIL** while these are unresolved.

**Known Preview limitations (disclosed; not silently waived):**

- Second authenticated 1C user isolation remains **BLOCKED** (not simulated; no second user provisioned).
- Genuine 1C license activation remains **BLOCKED** owner action; no licensing manipulation or bypass.
- Clean-machine acceptance remains **BLOCKED** (mandatory gate above).
- Real default Desktop shortcut path remains **NOT RUN**.
- The dialogue engine is deterministic/rule-based, not an LLM; provider integrations, voice/TTS/speech are not in the Preview runtime.
- Artwork-free mode shows a neutral text fallback; the optional asset-pack validator is fixture-only and no real pack exists.
- The experimental Rust/Tauri desktop shell is source-only, not part of the verified 1C runtime, and is not built or released.
- Third-party notices are incomplete for any future compiled binary distribution; the source-only archive vendors no dependency binaries.
- Historical intermittent `SendInput=0` was not reproduced in Stage 055, Stage 056 or the Stage 057 rerun; cause remains unclassified.

---

## 5. Publication decision

**DO NOT PUBLISH.**

No owner approval was received; mandatory gates M1, M2, M3, M4 and M7 remain unresolved and M8 is FAIL. The repository is public, but public visibility does not grant reuse, artwork, branding or release permission. No GitHub tag, Release, downloadable asset upload or release URL exists, and no `LICENSE` file was created. All feasible automated checks are recorded above; the next step is the owner decision recorded in writing in `reports/STAGE_057_OWNER_APPROVAL.md`.
