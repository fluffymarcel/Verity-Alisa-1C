# Stage 052 — Release Bundle Rebuild, Installer Lifecycle & Distribution Integrity

Date: 2026-12-17
Status: **private release candidate — packaging verified; production-readiness and public redistribution remain BLOCKED.**
Public release: **not produced, not uploaded.**

## 1. Repository state at start

- Starting HEAD `0644123` (`docs: record Stage 051 product polish and reconcile stage history`); `origin/main` identical.
- Stage 051 commits inspected: `dc05ff7` (128×128 expression artwork, single authoritative `ApplyViewAtClient(GetConversationViewServer())` refresh, removal of `AppendToHistory`/`RefreshHistoryListClient`), `69df6e4` (static checks `form_single_view_refresh`, `expression_artwork_size`), `0644123` (roadmap/history docs).
- Source/asset changes carried into the bundle: `src/1c/**` (81 files, including `MainForm\Ext\Form\Module.bsl` and all 13 `CommonPictures\...\Picture.png`), `tools/install/*`, `tests/native/*.ps1`, `tests/native/README.md`.
- Existing private bundles found: stage039…stage048. **No Stage 049, 050 or 051 ZIP existed** (the earlier Stage 050 packaging script referenced a non-existent stage0491 ZIP and was never successfully run). Stage 048 (`1022910483` bytes, mtime `2026-12-15 16:29:55`) was therefore the latest pre-existing package used as the upgrade fixture. It was not modified.

## 2. New Stage 052 bundle

| Field | Value |
| --- | --- |
| Path | `D:\Windows-Lib\1C\Verity_alisa\.private-build\VERITY-ALISA-1C-Offline-v0.1-stage052-release.zip` |
| Size | 1,026,121,484 bytes (978.59 MiB) |
| SHA-256 | `2fafeb87a941f09860b86ceecf86f9416e4316670dd43772f1df1d9d015afbf0` |
| ZIP entries | 153 (45 stock `Installer\` entries, 107 staged files, 1 manifest); no directory entries |
| Manifest | `Checksums\SHA256SUMS.txt`, 152 entries (all files except the manifest itself) |
| Git status | `.private-build/` git-ignored; bundle never staged or committed |

### Contents (153 files)

- `Installer\` — 45 files, the unchanged stock 1C:Enterprise 8.3.27.1859 x64 distribution (`setup.exe`, `1CEnterprise 8 (x86-64).msi`, `Data1.cab`, language `.ini`/`.mst`, `Setup.ini`, `vc_redist.x64.exe`). Not modified.
- `Configuration\src\1c\` — 81 files, byte-identical copy of repository `src\1c` at commit `326c615`: `Configuration.xml`, 13 `CommonPictures` (12 `VerityExpression*` + `VerityMascot`, each `Picture.png` 128×128, plus `verity_mascot_master.png`), `VerityConversationCore`, `VerityConversationController`, `VerityVerityEngine`, `VerityShell` main form (`Module.bsl` + `Form.xml`), `ExternalConnectionModule` COM bridge, constants, languages, subsystem, extensions.
- `Assets\verity_expressions\verity.ico` — shortcut icon (SHA-256 `76e306da…`, same as tracked asset).
- `Documentation\` — `0002-private-1c-offline-bundle.md`, `INSTALLATION_PROFILES.md`, `MIGRATION_FROM_1C.md`, `STAGE_052_RELEASE.md`.
- `Runtime\` — 10 current `tests\native\*.ps1` scripts, `README-native-tests.md`, `stage052-results\` (Stage 052 unified/COM/static results, native window inspection, license state, results.txt).
- `Install.ps1`, `Uninstall.ps1`, `Diagnose-License.ps1` — equal to `tools/install/*` at commit `326c615`.
- `README.md`, `README.txt`, `Checksums\SHA256SUMS.txt`.

### Deliberately excluded (present in the Stage 048 archive)

- `install.log` — a local install artifact that leaked into the bundle root; it also made the Stage 048 manifest fail its own checksum verification (manifest hash ≠ archived content).
- `Diagnostics\license-state.txt` — machine-specific diagnostic output.
- `README-install.md` — duplicate of `README.md` with stale stage text.
- `Platform\`, `Verity\` — empty placeholder directories.
- `Runtime\stage0452…stage048-results\` — obsolete historical result folders.
- No `*.1CD`/`*.lg*` infobases, credentials, secrets, `techsys.dll`, hosts files, platform binaries outside `Installer\`, or `*.log` entries are present.

### Packaging method

Established ZIP layout preserved (same root names and backslash entry names as Stage 048, `Installer\` streamed byte-for-byte from the prior verified archive instead of re-copying 1 GB; all source/config/doc/runtime files staged from the working tree; manifest regenerated). Local build script: `%TEMP%\opencode\build_bundle052.ps1` (not committed).

## 3. Archive and content verification — 14/14 PASS

Evidence: `reports/runtime-verification/stage052/bundle-verification.json`.

| Check | Result |
| --- | --- |
| `zip_extract` — `ZipFile.ExtractToDirectory` full extraction | PASS |
| `zip_no_directory_entries` — 153 file entries | PASS |
| `manifest_present` — 152 manifest lines parsed | PASS |
| `manifest_hashes` — 152 matched, 0 mismatch, 0 missing | PASS |
| `manifest_matches_zip_entries` — 0 extra on disk, 0 manifest entries absent from ZIP | PASS |
| `expression_png_128` — 12 expressions + 1 mascot, all 128×128, 0 obsolete 512×512 in active config | PASS |
| `mascot_png_128` — 128×128 | PASS |
| `mascot_master_preserved` — `verity_mascot_master.png` present; canonical 512×512 originals remain in `assets\verity_expressions\v0.2.0` + `assets\generated` (untouched) | PASS |
| `configuration_matches_repo` — 81/81 files, SHA-256 identical both directions | PASS |
| `scripts_match_repo` — Install/Uninstall/Diagnose + all 10 runtime scripts identical to repo | PASS |
| `stock_installer_byte_identical` — 45/45 files match `D:\Windows-Lib\1C` distribution media SHA-256 | PASS |
| `no_local_artifacts_or_secrets` — pattern scan for logs, 1CD, keys, credentials, `.bak`/`.tmp`, `.env` | PASS |
| `required_entries_present` — all 15 required entries | PASS |
| `packaged_single_view_refresh` — `ApplyViewAtClient(GetConversationViewServer())` ×7, no `AppendToHistory`/`RefreshHistoryListClient` | PASS |

## 4. Installer defects found and fixed during Stage 052

Committed in `326c615` (`fix(installer): wait for 1C platform steps and harden install lifecycle`):

1. **Critical — configuration steps never waited.** `Install.ps1` ran `& $PlatformExe ...` and asserted `$LASTEXITCODE -eq 0 -or $null -eq $LASTEXITCODE`. `1cv8.exe` is a GUI-subsystem executable, so PowerShell returned immediately (~15 ms per step) with `$LASTEXITCODE` null; `LoadConfigFromFiles`/`CheckConfig`/`UpdateDBCfg` and `CREATEINFOBASE` were not actually completed when "Installation complete" was logged. Verified root cause with a fresh install: COM bridge exports were unknown. Fixed with `Start-Process -Wait -PassThru` per step, real exit-code assertion and post-create `1Cv8.1CD` check; confirmed steps take ~3–4 s each and the bridge answers (`VerityBridge_Ping`, `NewConversation` → `vc-2`).
2. `install.log` written into the extracted bundle directory → moved to `%TEMP%\verity-install-*.log`; report records `InstallLog=`.
3. Hardcoded machine paths in platform discovery and `Diagnose-License.ps1` (`D:\Windows-Lib\…`, `C:\Users\roman\…`) → removed; standard Windows locations only, optional `-PlatformExe` override.
4. Repeated installs created a new timestamped `<InstallDir>.backup-*` on every run → single `<InstallDir>.previous` only when the installed configuration tree hash differs from the bundle; identical reinstall creates no backup.
5. `Uninstall.ps1` shortcut match accepted only `1cv8c.exe` while the installer creates an `1cv8.exe` shortcut → now matches stock `1cv8.exe`/`1cv8c.exe` plus exact infobase argument.
6. `Uninstall.ps1` deleted `-InstallDir` unconditionally → now requires VERITY markers (`src\1c\Configuration.xml` or `install-report.txt`), and preserves the single `.previous` backup.
7. `Diagnose-License.ps1` default output path mismatched the installer's `Diagnostics\license-state.txt` lookup → aligned; Install.ps1 also accepts `license-state.txt` at bundle root.
8. Added `-ShortcutPath` / `-PreservedRoot` parameters so lifecycle tests can exercise shortcut and preservation logic without touching the real user Desktop or `%LOCALAPPDATA%`.

## 5. Installer lifecycle verification — 19 PASS, 0 FAIL, 3 BLOCKED, 1 NOT RUN

Evidence: `reports/runtime-verification/stage052/installer-lifecycle.json` (all runs used disposable directories under `%TEMP%\opencode\lifecycle\run`; stock platform `D:\Windows-Lib\1C\install\8.3.27.1859\bin\1cv8.exe`; neither `VERITY-ALISA-DEV` nor `VERITY-ALISA-DEV-DISPOSABLE-002` nor the canonical source was touched).

PASS (19):

- Fresh install from the extracted verified Stage 052 bundle: exit 0; deployed `src\1c` tree byte-identical to repo; 13 pictures; clean infobase created; `install-report.txt` records `LicenseState=owner-action-required`, `BSLBridge=skipped`.
- Shortcut created with stock platform target, correct `/F` infobase argument and `verity.ico`.
- Installer wrote nothing into the extracted bundle directory (log went to `%TEMP%`).
- Seeded via production COM bridge: conversation `vc-*`, message and all six preferences (Calm, ReducedMotion, CharacterVisibility, Russian, ShowTimestamps, ShowStatus).
- Second install of identical bundle: exit 0, no `.previous` backup, "already matches bundle; no backup needed"; conversation (1), history (2 entries, marker intact) and all six preferences preserved.
- Upgrade fixture from Stage 048 bundle (see note below): 512×512 expression picture deployed; Stage 048 config live via COM (`VerityBridge_Ping`, conversation + marker message created).
- Stage 052 installer over the Stage 048 fixture: exit 0; single `upgrade-app.previous` backup created containing the old 512×512 expression; active config upgraded to 128×128 and equals repo tree; pre-existing conversation preserved (1 conversation, 2 messages, marker intact, title derived); previously unsupported preference storage now present with validated defaults (Brainrot/Auto/true/true/true) and round-trips a saved Calm/Russian/true set through a new connection.
- Default uninstall: app dir removed, matching shortcut removed, infobase moved to `preserved\VERITY-ALISA-AI-Infobase-preserved-<ts>` with `1Cv8.1CD`.
- Uninstall safety: unrecognized non-VERITY directory and unrelated shortcut (notepad) left untouched.
- Reinstall after uninstall (with diagnostics enabled): fresh app dir, fresh infobase, shortcut recreated, conversation list empty, config matches repo, `BSLBridge=PASS`, `LicenseState=owner-action-required`.
- `-ConfirmRemoveInfobase`: infobase moved to recoverable `base.removed-<ts>` (no permanent delete); earlier preserved copy unchanged; app dir removed.
- `Diagnose-License.ps1`: exit 0; `state=owner-action-required`; `credentials_bundled=false`; bundled scripts contain no machine-specific paths. With `-PlatformExe` it reports `platform_installed=true`, `client_version=8.3.27.x` on the non-standard `D:\` install.

Upgrade fixture note: Stage 048 was the only pre-existing package (no Stage 050/051 ZIP). Its old installer had defect #1 and a manifest referencing archived `install.log`, so the fixture deployed the Stage 048 bundled configuration and executed the four stock platform steps synchronously to obtain a genuinely working pre-upgrade infobase. The upgrade itself and all preservation checks were then performed with the Stage 052 installer from the new bundle.

BLOCKED (3): `clean_machine_install` (no usable isolated Windows environment), `second_authenticated_user_data_preservation` (no second authenticated 1C user provisioned; not simulated), `license_activation` (owner action).
NOT RUN (1): `default_desktop_shortcut_path` — shortcut logic was exercised via `-ShortcutPath` in a disposable folder; the real user Desktop was intentionally not modified.

## 6. Regression suite (Stage 052)

Command: `powershell -ExecutionPolicy Bypass -File tests\native\Run-AllNativeTests.ps1 -OutDir D:\Windows-Lib\1C\Verity_alisa\reports\runtime-verification\stage052`

**102 PASS, 4 FAIL, 5 BLOCKED, 1 NOT RUN** — identical to the Stage 051 baseline; no result was reclassified.

- static_metadata 52 / 0 / 0 / 0 — includes `form_single_view_refresh` and `expression_artwork_size` (13 real PNGs ≤128×128).
- bsl_execution 23 / 0 / 1 / 0; persistence 12 / 0 / 2 / 0; native_process 7 / 0 / 0 / 0; visual_rendering 2 / 0 / 0 / 0; packaging 2 / 0 / 0 / 0.
- gui_input 2 / 4 / 1 / 0 — FAIL entries: `chat_submissions` 0/5, `history_nonempty` (ValuePattern unavailable), `edit_value_after_insert` (TextPattern unsupported), `history_changed` (before=0 after=0); BLOCKED `keyboard_input_capability` (no child HWND, no UIA focus, foreground unverifiable).
- deployment 2 / 0 / 1 / 1 — BLOCKED `multi_user_isolation`, BLOCKED `license_activation`, NOT RUN `idempotent_install_uninstall` (unified-runner placeholder; replaced for Stage 052 by the 23-check lifecycle run above).
- Stage 051 fixes confirmed intact in packaged configuration and repo: single `ApplyViewAtClient(GetConversationViewServer())` refresh path, no duplicate local append/refresh, 13 mascot images 128×128, BSL/COM/persistence behaviour unchanged.

## 7. Release decision

- **Private release candidate: YES** for the packaging and installer lifecycle — the bundle is fresh, verified, and contains the actual Stage 051 product fixes plus the repaired Stage 052 installer.
- **Public distribution: NO** — contains the stock 1C:Enterprise distribution and artwork whose redistribution rights are not established; licensing is not activated or bypassed; bundle stays in git-ignored `.private-build\`.
- **Production-readiness claim: NO** — blocked gates: native GUI text input (FAIL/BLOCKED by platform automation limits), second authenticated 1C user isolation (BLOCKED), clean-machine isolated install/uninstall (BLOCKED), genuine license activation (BLOCKED, owner action).
- Bundle integrity does not imply licensing entitlement; the platform owner must hold a valid 1C license.

## 8. Git

- `326c615` `fix(installer): wait for 1C platform steps and harden install lifecycle` (tools/install/{Install,Uninstall,Diagnose-License}.ps1, README.md).
- This report, Stage 052 evidence JSONs, roadmap/building/project-state/test README updates: committed separately and pushed to `origin/main`; final commit hash in the delivery message / `git log -1`.
