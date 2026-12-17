# Building VERITY ALISA AI

## Prerequisites

- Rust toolchain (cargo/rustc), Node.js with pnpm, Windows x64 with WebView2 Runtime.
- No 1C installation is required by the standalone desktop application.

## Development

```
cd ui
pnpm install --allow-build=esbuild
pnpm check
pnpm build
cd ..
cargo test --workspace
cargo fmt --all -- --check
cargo clippy --workspace --all-targets -- -D warnings
```

## Windows release

From `apps/desktop`:

```
..\..\ui\node_modules\.bin\tauri.cmd build
```

Artifacts:

- `target/release/verity-desktop.exe` (portable executable; app data location is OS-specific).
- `target/release/bundle/nsis/VERITY ALISA AI_0.1.0_x64-setup.exe` (NSIS installer).

Verified 2026-12-13: installer 2,686,088 bytes, SHA-256 `4CBF7AB3B1E319469AEB8B5C22A35C6B1B22D499100E3603743498B9D21B9811`; release exe launched with window title `VERITY ALISA AI` and responded.

## Not yet available

- Portable ZIP distribution, MSI, Linux packages, macOS DMG, GitHub Release automation.

## Private offline bundle (Stage 040)

Optimized ZIP: .private-build\VERITY-ALISA-1C-Offline-v0.1-stage040-optimized.zip (975.4 MB, SHA-256 456942562E87114F0C494B071927B4B287BED4B593FF0AE90CCC19E2DBB76C5E). Never publish; contains original stock installer. Verify checksums before installation.

## Stage 041 private bundle

Refined ZIP: .private-build\VERITY-ALISA-1C-Offline-v0.1-stage041-refined.zip (975.5 MB, SHA-256 7E0F5C7C25767F7F12CD37E462D23C1EFF9D86780B7380E09FB51BDAD87174C8). Contains corrected native mascot payload; stock installer unchanged.

## Stage 042 test harness

Run: powershell -ExecutionPolicy Bypass -File tests\native\Verify-VerityNative.ps1. It verifies the real 1C process, window, controls, mascot resources and 12 expression bindings; text entry via UIA is not reliable.

Stage 043 results export: powershell -ExecutionPolicy Bypass -File tests\native\Export-TestResults.ps1 (writes results.json, exits 1 if any test failed).

Stage 044: tests\native\Verify-BslCore.ps1 validates the separated BSL engine and persistence statically; real BSL execution without a GUI is still blocked.

Stage 045: no supported non-GUI BSL execution mechanism available (COMConnector absent, no /Execute option); see tests/native/README.md.

Stage 045.1: V83.COMConnector is registered to the stock 8.3.27.1859 comcntr.dll; connection works, but exported common modules are not exposed through the connection object here.

Stage 045.2 - native COM bridge:
- Create narrow facade in `src/1c/Ext/ExternalConnectionModule.bsl`; register `<ExternalConnectionModule/>` in `src/1c/Configuration.xml`; load, CheckConfig and UpdateDBCfg all exit 0.
- 'For' loops in ExternalConnectionModule fail module initialization on 8.3.27.1859; use 'While' loops instead.
- COM invocation: `New-Object -ComObject V83.COMConnector`, then `$c.Connect('File="<path>";')`; call facade exports via `InvokeMember($name, [System.Reflection.BindingFlags]::InvokeMethod, $null, $conn, @())`.
- PowerShell `$obj.Property` late binding returns blank on 1C COM structures; use `InvokeMember(..., GetProperty, ...)` or the method-call form.
- Run `powershell -ExecutionPolicy Bypass -File tests\native\Invoke-VerityComTests.ps1` (writes `reports/runtime-verification/stage0452/com_results.json`); run `tests\native\Invoke-VerityAllTests.ps1` or `tests\native\Run-AllNativeTests.ps1` for the aggregate report (PASS/FAIL/BLOCKED; exits 1 on FAIL, GUI chat failures retained).

Stage 048 - native VERITY shell and controller refinement:
- Introduced `VerityConversationController` common module for shared workflow orchestration across native MainForm and COM bridge.
- Added persistent character preferences (`VerityPreferences` in SystemSettingsStorage) for ThemeMode, ReducedMotion, CharacterVisibility, LanguageMode.
- Added "New Conversation" navigation command on MainForm.
- Unified runner `Run-AllNativeTests.ps1` reports 46 PASS, 4 GUI FAIL, 5 BLOCKED, 1 NOT RUN. Private bundle: `.private-build\VERITY-ALISA-1C-Offline-v0.1-stage048-shell.zip`.

Stage 046 - session isolation and final private deployment:
- `VerityConversationCore` uses `SystemSettingsStorage` (per authenticated 1C user). Conversation IDs are generated internally (`vc-<counter>`) and validated against the user's registry before any read/write; caller-supplied IDs cannot address arbitrary keys. `Array.Delete` takes ONE argument on 8.3.27.1859; trim bounded history with a `While` loop.
- Session-aware bridge exports: `VerityBridge_NewConversation`, `ListConversations`, `RestoreConversation`, `SendMessageTo`, `GetHistoryFor`, `GetStateFor`, `SaySomethingTo`, `ResetConversation`, `MigrationStatus`. Legacy exports operate on the active conversation for GUI compatibility.
- `String(Boolean)` is locale-dependent in BSL; the facade emits explicit `true`/`false` strings.
- Harness: `powershell -ExecutionPolicy Bypass -File tests\native\Invoke-VerityComTests.ps1 -OutDir ..\reports\runtime-verification\stage046`. Aggregate: `Invoke-VerityAllTests.ps1`.
- Installer sources are tracked in `tools/install/` (`Install.ps1`, `Uninstall.ps1`, `README.md`) and copied into the private bundle; `.private-build/` stays git-ignored. Test idempotency only with disposable `-InstallDir`/`-InfobaseDir` and `-SkipShortcut`.

Stage 047 - acceptance diagnostics:
- `tests\native\Inspect-NativeWindow.ps1` records real PID/HWND, UIA element geometry and supported patterns. Evidence: managed form has 0 child HWNDs; `Your message:` edit cannot receive UIA focus; `TextPattern` unsupported; foreground PID cannot be verified from the automation session.
- `tests\native\Invoke-GuiTextPatternProbe.ps1` is a diagnostic of that limitation (not an input solution). `tests\native\Invoke-GuiFormOrchestrationTest.ps1` reports foreground capability and refuses to click without PID verification.
- `tests\native\Run-AllNativeTests.ps1` is the unified runner: categories reported as PASS / FAIL / BLOCKED / NOT RUN, JSON at `reports\runtime-verification\stage047\unified_results.json`; exits non-zero on FAIL.
- `tools\install\Diagnose-License.ps1` writes `license-state.json` without handling credentials.

Stage 052 - release bundle rebuild, installer lifecycle and distribution integrity:
- Private bundle: `.private-build\VERITY-ALISA-1C-Offline-v0.1-stage052-release.zip`, 1,026,121,484 bytes, SHA-256 `2fafeb87a941f09860b86ceecf86f9416e4316670dd43772f1df1d9d015afbf0`, 153 ZIP entries / 152 manifest files. Carries the Stage 051 configuration (81 files, all 13 pictures 128x128) and the byte-unchanged 45-file stock installer payload. Never commit or publish it.
- Contents rebuilt by streaming the unchanged `Installer\` payload from the Stage 048 bundle and staging current `src\1c`, `tools\install\*.ps1`, bundle READMEs/docs and `tests\native` from the working tree; `Checksums\SHA256SUMS.txt` regenerated. `install.log`, `Diagnostics\license-state.txt`, duplicate `README-install.md`, empty placeholder dirs and historical result folders are excluded.
- Verification (14/14 PASS): `reports\runtime-verification\stage052\bundle-verification.json`.
- Installer fixes: GUI-subsystem `1cv8.exe` must be launched with `Start-Process -Wait -PassThru` (plain `&` returns immediately and hides failures); log goes to `%TEMP%\verity-install-*.log`; no hardcoded machine paths; single `.previous` backup only when config differs; uninstall matches `1cv8.exe`/`1cv8c.exe` shortcut plus exact infobase and refuses non-VERITY directories; `-ShortcutPath`/`-PreservedRoot` for disposable testing.
- Installer lifecycle (disposable dirs only, `-PlatformExe` points at the installed stock 8.3.27.1859): 19 PASS, 0 FAIL, 3 BLOCKED (clean machine, second authenticated user, license activation), 1 NOT RUN (real Desktop shortcut path). Evidence: `reports\runtime-verification\stage052\installer-lifecycle.json`. Upgrade fixture uses Stage 048 (latest pre-existing ZIP; no Stage 050/051 ZIP exists).
- Unified runner `Run-AllNativeTests.ps1`: 102 PASS, 4 FAIL (GUI input), 5 BLOCKED, 1 NOT RUN - identical to the Stage 051 baseline. Report: `reports\STAGE_052_RELEASE.md`.
