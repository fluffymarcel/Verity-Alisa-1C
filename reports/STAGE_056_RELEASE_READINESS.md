# Stage 056 - Release Readiness Matrix

**Date:** 2026-12-23
**Stage 056 work commits:** `b292eeb` (package workflow + lifecycle test), `b180606` (owner decisions and public docs), `a4ea494` (acceptance evidence), `7c2373d` (project-state append). The final readiness/reproducibility update is the last Stage 056 commit.
**Platform tested:** genuine 1C:Enterprise 8.3.27.1859 on Windows 11 Enterprise LTSC Evaluation (development host, user `roma\roman`), no 1C processes left running.
**Candidate archive:** `dist/VERITY-ALISA-AI-v0.1.2-preview-source.zip`
**Candidate archive SHA-256:** `1d57af9fe92401201fbf5eb035be6682522ce0417ce353860e5c867284032f69` (274,631 bytes; 139 entries = 137 source/documentation files + `PUBLIC_PACKAGE_MANIFEST.json` + `SHA256SUMS.txt`; 212 tracked repository files omitted by distribution rules).
**Public GitHub Preview Release:** **NOT PUBLISHED.** No tag, Release or asset upload was created.
**Publication decision:** **DO NOT PUBLISH.** Mandatory gates remain unresolved. No owner approval exists.

This matrix separates **mandatory publication gates** from **known Preview limitations**. A gate is never waived by this document; only a documented owner decision can resolve an owner gate. See `reports/STAGE_056_OWNER_DECISIONS.md` for the decision groups (no owner input received).

---

## 1. Mandatory publication gates

| # | Requirement | Status | Evidence / remaining requirement |
|---|---|---|---|
| M1 | Owner selects and authorizes project code license and copyright holder text | **OWNER DECISION REQUIRED** | No `LICENSE`/`COPYING` file; GitHub license metadata empty; `reports/STAGE_056_OWNER_DECISIONS.md` Group A offers MIT / Apache-2.0 / GPL-3.0 / Proprietary / Defer. Nothing selected or inferred. |
| M2 | Included artwork/icons have documented publication + redistribution rights, or are excluded (and repository-artwork disposition is explicit) | **BLOCKED / OWNER DECISION REQUIRED** | Archive excludes all image/icon binaries and the entire `CommonPictures/*/Ext/Picture*` layer (verifier PASS). Repository artwork remains `UNVERIFIED / EXCLUDED`; Groups B requires separate app-use, public-repo, downloadable-redistribution and attribution decisions for each asset group. Owner has not confirmed permanent artwork-free scope or repository-artwork disposition. |
| M3 | Project name/logo/branding ownership/permission and third-party reference review | **OWNER DECISION REQUIRED** | Audit in `reports/STAGE_056_OWNER_DECISIONS.md` Group C: no trademark search/registration/assignment, no creator/parody legal review, no logo asset ownership record, no written permission; `docs/LEGAL_AND_BRAND_ATTRIBUTION.md` and `docs/RESEARCH_AND_REFERENCES.md` warnings remain in force. |
| M4 | Owner explicitly authorizes public Preview release/tag/version and archive | **OWNER DECISION REQUIRED** | No authorization recorded; `reports/STAGE_056_OWNER_DECISIONS.md` Stage 056 input table is blank. |
| M5 | Public source distribution passes verification (source-only, no stock/private/artwork payloads, complete manifest/checksums, accurate install docs requiring user's own licensed 1C platform) | **PASS** | Stage 056 `public-package-verification.json`: **26 PASS / 0 FAIL**. Checks include no binary/stock payloads, no picture payloads, no private/machine paths, no secrets, manifest/checksum coverage and hash match, XML/PS syntax, installer has no bundled setup/download, README Preview/native scope. `README.md`, `INSTALL.md`, `docs/INSTALLATION.md`, `tools/install/README.md` and release notes require the user's own licensed 1C 8.3.27.x platform. |
| M6 | Reproducible two-build candidate archive with complete manifest and SHA-256 | **PASS** | Two independent builds from a clean clone at `7c2373d5f3078e1a5e4ecfa2239b36be5c8aa922` (the final tracked-tree state after all evidence files were added) both produced SHA-256 `1d57af9fe92401201fbf5eb035be6682522ce0417ce353860e5c867284032f69` (274,631 bytes, 139 entries, 137 source files, 212 omitted). Later report-only edits touch already-tracked excluded files, so the tracked-file count and archive bytes stay unchanged; a clean-clone rebuild at the final commit confirmed the same digest. `reports/runtime-verification/stage056/reproducibility.json`. Stage 053/054 archives unchanged (`3d29dcd...`, `ae5874f...`). |
| M7 | Clean-machine isolated install/uninstall acceptance passed, or explicitly resolved by authorized owner decision | **BLOCKED** | No isolated Windows/1C environment available: development host is already configured Windows 11 LTSC Evaluation; Windows Sandbox absent; Docker daemon unavailable; VirtualBox has one inaccessible VM and no Windows installer ISO/isolated 1C environment. Not claimed from configured host. Owner has not resolved/waived this gate. |
| M8 | No unresolved mandatory distribution gate remains | **FAIL** | M1, M2, M3, M4, M7 are unresolved. |
| M9 | No existing duplicate tag/release for selected version | **PASS** | Repository has no tags and no GitHub Releases at Stage 056 audit time (GitHub API releases `[]`, tags `[]`; `git ls-remote --tags origin` empty). Version chosen for candidate is `v0.1.2-preview-source`; no tag/release created. |

**Mandatory outcome: DO NOT PUBLISH.** Conditions 1-6 of the conditional publication step are not met.

---

## 2. Technical acceptance matrix

### 2.1 Unified native regression

| Requirement | Status | Evidence |
|---|---|---|
| Unified suite exits 0 and matches Stage 055 baseline | **PASS** | `tests/native/Run-AllNativeTests.ps1 -OutDir reports/runtime-verification/stage056` exited 0; `unified_results.json`: **108 PASS / 0 FAIL / 3 BLOCKED / 1 NOT RUN** (Stage 055: identical 108 / 0 / 3 / 1; Stage 054 baseline was 102 / 4 / 5 / 1). |
| Layer totals | **PASS** | static_metadata 52 PASS; bsl_execution 23 PASS; persistence 12 PASS + 2 BLOCKED; native_process 7 PASS; gui_input 8 PASS; visual_rendering 2 PASS; deployment 2 PASS + 1 BLOCKED + 1 NOT RUN; packaging 2 PASS. |
| Non-pass classification | **BLOCKED / NOT RUN** | Only non-passes: `user_isolation` BLOCKED, `multi_user_isolation` BLOCKED, `license_activation` BLOCKED, `idempotent_install_uninstall` NOT RUN in unified runner. No FAIL. |

### 2.2 GUI evidence (Stage 056 fresh run)

| Requirement | Status | Evidence |
|---|---|---|
| Real 1C thin-client window/foreground ownership | **PASS** | `native_window_inspection.json` / `results.json`: platform 8.3.27.1859; window `VERITY ALISA AI`; foreground/target PID match (`fg=4420 target=4420` in unified run; `results.json` diagnostic run pid=25872); UIA elements 125, no child HWNDs. |
| Verified-foreground Unicode input integrity | **PASS** | `gui_textpattern.json`: 2/2 `inputCalls` with `SendInputCalled=true`, `Returned=Requested` (46/46), Medium(8192)/Medium(8192), session 1/1, desktop Default/Default/Default, 40/40 INPUT size, clean modifiers, foreground/focus/active match. `results.json` 11/11 calls successful. |
| Message submission | **PASS** | `chat_submissions` PASS: 5/5 messages persisted via verified-foreground keyboard input (`freshConversation=True`; per-message 5 entries passed). |
| History rendering | **PASS** | `history_nonempty` PASS: len=790, containsLastSent=True via Edit ValuePattern. |
| Edit input value round-trip | **PASS** | `edit_value_after_insert` PASS: Unicode `SendInput` called=True, 46/46, value `Stage055 keyboard probe`. |
| History update after keyboard Send | **PASS** | `history_changed` PASS: before=790 after=972; Space activation on UIA-focused Send called=True (2/2). |
| Keyboard input capability / GUI chat automation | **PASS** | `keyboard_input_capability` PASS; `gui_chat_automation` PASS. |
| New conversation and restoration | **PASS** | `freshConversation=True`; COM tests `conversation_listing_active`, `conversation_open_continue`, `conversation_title_fallback`, `persistence_reconnect` PASS. |
| Empty-input / invalid-input protection | **PASS** | COM `error_handling` PASS; static `form_no_false_success`, `form_duplicate_submission_guard`, `form_preference_input_validation` PASS; `preferences_invalid_values` PASS. |
| Standalone keyboard lifecycle (Stage 055) | **PASS (Stage 055; not rerun in Stage 056)** | Stage 055 `reports/runtime-verification/stage055/gui-keyboard.json`: 14/14 PASS. Stage 056 re-verified the GUI path through the unified suite; Stage 055 harness `tests/native/VerityGuiInput.ps1` remains the single injection path. |
| UIA label/Invoke workaround regressions | **NONE** | No reversion to old UIA label selection/Invoke; only verified foreground `SendInput` + keyboard activation used. |

### 2.3 Configuration, BSL/COM, artwork-free and optional asset-pack

| Requirement | Status | Evidence |
|---|---|---|
| Configuration register/load/check/update | **PASS** | unified `configuration_registration`, `LoadConfigFromFiles`, `CheckConfig`, `UpdateDBCfg` PASS; artifacts `CheckConfig.log`, `LoadConfigFromFiles.log`, `UpdateDBCfg.log` in `stage056/`. |
| BSL/COM conversation, persistence, preferences, history, deletion, reset | **PASS (except documented BLOCKED gate)** | `com_results.json`: 31 PASS / 0 FAIL / 1 BLOCKED (`user_isolation`); persistence layer 12 PASS / 2 BLOCKED (`user_isolation`, `multi_user_isolation`); BSL execution layer 23 PASS. Covers send/get/reset, reconnect persistence, session isolation, preferences save/restore/persistence/invalid values, title derivation, conversation listing/open/delete, expression state and language mode. |
| Artwork-free fallback | **PASS** | Stage 054 `artwork-runtime.json` 6/6 PASS (all moods dispatch, guarded picture assignment, neutral fallback declared, visibility independent, conversation pipeline untouched, no image substitution); Stage 056 installer/COM lifecycle runs on the artwork-free archive successfully. No artwork/icon files in archive. |
| Optional asset-pack validation | **PASS (Stage 054 fixture evidence)** | `reports/runtime-verification/stage054/asset-pack-tests.json`: 4/4 PASS (valid fixture accepted; unverified rights, incomplete pack, tampered payload rejected). No real pack created/installed; validator remains fixture-only. |

### 2.4 Installer lifecycle (fresh Stage 056 evidence)

**Method:** `tests/native/Invoke-InstallerLifecycleTests.ps1` against the extracted Stage 056 candidate archive, using disposable install/infobase/shortcut/preserved directories under the temp workspace, `-PlatformExe` pointing at the installed 8.3.27.1859 `1cv8.exe`, and disposable COM seeds. Evidence: `reports/runtime-verification/stage056/installer-lifecycle.json`.

| Requirement | Status | Evidence summary |
|---|---|---|
| Extracted candidate archive has installer/uninstaller/diagnostic/checksums | **PASS** | `candidate_package_extracted` |
| Fresh installation with automatic platform discovery | **PASS** | `fresh_install_auto_discovery` (exit 0, `1Cv8.1CD` created, `install-report.txt` and log present) |
| Deployed configuration matches package; no artwork/icons/picture payload deployed | **PASS** | `fresh_install_config_matches_no_artwork` |
| Unactivated license reported owner-action-required; absent BSL diagnostics skipped safely | **PASS** | `fresh_install_license_report` |
| Disposable shortcut targets discovered platform/infobase without unverified icon | **PASS** | `fresh_install_shortcut_disposable` |
| Seed user data via production COM bridge | **PASS** | `seed_user_data` (conversation, message, preferences Calm/Russian/visibility/reduced-motion) |
| Repeated identical installation is idempotent, verifies checksums, creates no backup, honors explicit `-PlatformExe` | **PASS** | `repeat_install_idempotent` |
| Repeat install preserves conversation, history and all six preferences | **PASS** | `repeat_install_preserves_user_data` |
| Upgrade from changed configuration creates single `.previous` backup | **PASS** | `upgrade_changed_package_creates_single_backup` (disposable changed package fixture with updated checksum) |
| Upgrade preserves user data | **PASS** | `upgrade_preserves_user_data` |
| Uninstall removes app and matching shortcut, preserves recoverable infobase, backup and unrelated dir | **PASS** | `uninstall_preserves_infobase_and_backup` |
| Preserved infobase remains readable with data/preferences intact | **PASS** | `preserved_infobase_data_readable` |
| Uninstall refuses non-VERITY directory and unrelated shortcut | **PASS** | `uninstall_refuses_unrelated_paths` |
| Reinstall over restored preserved infobase keeps user data | **PASS** | `reinstall_restores_preserved_user_data` |
| Uninstall `-ConfirmRemoveInfobase` moves base recoverably (no permanent delete) | **PASS** | `uninstall_confirm_moves_infobase_recoverably` |
| Clean reinstall after uninstall creates fresh app/base/shortcut | **PASS** | `reinstall_after_uninstall_clean` |
| Tampered package file rejected before deployment (no app/base created) | **PASS** | `checksum_mismatch_blocked` (exit non-zero, `Checksum mismatch` reported) |
| Missing explicit platform exits 2 with actionable message, creates nothing | **PASS** | `missing_platform_actionable_exit_2` |
| License diagnostics default and explicit platform | **PASS** | `license_diagnostics_default` (owner-action-required, no credentials/protection/hosts changes) and `license_diagnostics_explicit_platform` (platform installed, 8.3.27.x) |
| Installer/diagnostics do not modify extracted package | **PASS** | `package_directory_not_modified` |
| Unrelated directory/file survives entire lifecycle | **PASS** | `unrelated_directory_preserved_end_to_end` |
| **Lifecycle total** | **22 PASS / 0 FAIL** | `installer-lifecycle.json` records package SHA-256 `1d57af9fe92401201fbf5eb035be6682522ce0417ce353860e5c867284032f69`, 22 PASS / 0 FAIL, runner exited 0. |

**Known test-scope note:** the lifecycle test uses disposable directories and a disposable shortcut path; the real default Desktop shortcut path is NOT RUN. Unified runner check `idempotent_install_uninstall` still shows historical NOT RUN text because the standalone lifecycle test is separate; it is not counted as a unified PASS.

### 2.5 Environment / product gates

| Requirement | Status | Evidence / missing prerequisite |
|---|---|---|
| Second authenticated 1C user provisioned and isolation tested | **BLOCKED** | No `ibcmd.exe` under installed 8.3.27.1859; configuration uses `SystemSettingsStorage` with no second authenticated infobase user; no safe provisioning mechanism/account available. Not simulated via caller-supplied user ID or alternate conversation ID under same account. Unified: `user_isolation` BLOCKED, `multi_user_isolation` BLOCKED; persistence layer 2 BLOCKED. Required to clear: provision authenticated user through supported 1C platform mechanism in an authorized environment and run conversation/preferences/reset/deletion isolation tests. |
| Genuine 1C platform license activation owner action | **BLOCKED** | `license-state.json` / `Diagnose-License.ps1`: `owner-action-required`; platform installed flag false on default discovery and true only when pointed at the installed 8.3.27.1859 client; no credentials/activation/bypass bundled. `license_activation` BLOCKED. Owner must license through supported 1C channels; this does not alter source-package verification. |
| Clean-machine isolated install/uninstall | **BLOCKED** | See M7. No clean Windows/1C image or sandbox available on host; configured development host not accepted as clean-machine evidence. |
| Real default Desktop shortcut path | **NOT RUN** | Lifecycle verified shortcut creation/removal only at a disposable path; no real user Desktop file was created or modified. Not a mandatory source-publication gate but an unverified acceptance item. |
| `tools/validate-repo.ps1` on repository tree | **NOT RUN in Stage 056** | Public package verifier passed 26/26; repository validator requires artwork files present locally and was not rerun separately in Stage 056 (unified static layer 52 PASS covers repository source). |

---

## 3. Archive contents and exclusion audit

- Archive: `dist/VERITY-ALISA-AI-v0.1.2-preview-source.zip`; SHA-256 `1d57af9fe92401201fbf5eb035be6682522ce0417ce353860e5c867284032f69`; 274,631 bytes; 139 entries; single top-level `VERITY-ALISA-AI-v0.1.2-preview-source/`.
- Manifest: schema 1, version `0.1.2-preview`, sourceDate `2026-12-22T00:00:00Z`, status `prepared-not-published`, `codeLicense: no-license-granted-see-docs-DISTRIBUTION-md`, `artwork: excluded-pending-redistribution-rights-review`, 137 files / 902,342 bytes, 212 omitted.
- Diff vs Stage 054 archive (`v0.1.1-preview-source`): one added doc (`docs/RELEASE_NOTES_0.1.2_PREVIEW.md`) and updated docs/tools; **no** new image/binary/picture/private payloads. Changes reflect committed HEAD only (clean clone at `7c2373d`); uncommitted unrelated dirty working-tree docs and local files were excluded. The manifest records repository omission counts, so commits that add tracked repository-only reports change only manifest/sums metadata, not archive payload content; the canonical archive is built after all evidence files are tracked.
- Omitted categories: all image/icon binaries; `CommonPictures/*/Ext/Picture*`; `reports/runtime-verification/`; internal reports except `ASSET_REGISTER.md`, `PUBLIC_DISTRIBUTION_AUDIT.md`, `PROJECT_LICENSE_DECISION.md`, `ARTWORK_RIGHTS_REGISTER.md`; prompts/agent metadata/active/old; machine-bound tests except the two artwork/asset validators; `tools/validate-repo.ps1`; release/private/dist paths.
- Stage 053 and Stage 054 archives preserved with unchanged hashes:
  - `dist/VERITY-ALISA-AI-v0.1.0-preview-source.zip`: `3d29dcd083f7978d2ab6a6deb960b8bcd9721c2e74509acf699dee606a3bddfc`
  - `dist/VERITY-ALISA-AI-v0.1.1-preview-source.zip`: `ae5874f201537112f85bb5dffb2a5319b432bfdf9c681b347abab6de7e8cb4e9`

---

## 4. Mandatory gates vs known Preview limitations

**Mandatory publication gates (unresolved):**
1. Code license selection/authorization and authentic license text (M1).
2. Artwork/icon rights per channel or explicit artwork-free scope/repository disposition (M2).
3. Name/branding ownership, permission and trademark/parody review (M3).
4. Explicit owner release authorization for version/tag/archive (M4).
5. Clean-machine acceptance PASS or authorized owner resolution (M7).
6. No unresolved mandatory distribution gate remains (M8 = FAIL while above remain).

**Known Preview limitations (disclosed; not silently waived):**
- Second authenticated 1C user isolation remains BLOCKED (no provisioning mechanism available; not simulated).
- Genuine 1C license activation remains BLOCKED owner action; package never bundles/activates/bypasses licensing.
- Clean-machine acceptance remains BLOCKED (listed as mandatory above).
- Real default Desktop shortcut path NOT RUN.
- Dialogue engine is deterministic/rule-based, not an LLM; provider integrations, voice/TTS/speech are not in Preview runtime.
- Artwork-free mode shows a neutral text fallback; optional asset-pack validator is fixture-only and no artwork pack exists.
- Experimental Rust/Tauri desktop shell is source-only, not part of the verified 1C runtime, and not buildable into an icon-complete installer while icons are excluded.
- Catalog of third-party notices is incomplete for any future compiled binary distribution; source-only archive vendors no dependency binaries.
- Historical intermittent `SendInput=0` observation was not reproduced in Stage 055 (994/994 calls succeeded) or Stage 056 (all GUI input calls returned requested counts); cause remains unclassified.

---

## 5. Publication decision

**DO NOT PUBLISH.** No owner decision has been received (Groups A/B/C blank; no release authorization), mandatory gates M1, M2, M3, M4, M7 remain unresolved and M8 fails. No GitHub tag, Release, asset upload or release URL exists. All independent preparation (tests, lifecycle, owner-decision package, reproducible verified candidate archive, documentation) is complete and recorded above. Next action belongs to the owner: complete `reports/STAGE_056_OWNER_DECISIONS.md` and clear or explicitly resolve the environment gates, then re-run package verification and publish only after every mandatory gate passes.
