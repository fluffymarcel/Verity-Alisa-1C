# VERITY ALISA AI — private offline installation (Stage 052)

This bundle contains the **original stock 1C:Enterprise 8.3.27.1859 x64 distribution** and the native VERITY ALISA AI configuration. It is private; do not upload it to GitHub or redistribute it. Nothing here activates or bypasses a license.

## Profiles
- **Runtime**: `Install.ps1` with an already installed stock platform (`-UseExistingPlatform`, or `-PlatformExe <path>`), or run `Installer\setup.exe` first and then `Install.ps1`.
- **Development/Maintenance**: the complete stock distribution remains in the ZIP, including `1cv8.exe`, `1cv8s.exe` designer tools, MSI/CAB and documentation.

## Install
```
powershell -ExecutionPolicy Bypass -File Install.ps1 -UseExistingPlatform
```
Options: `-InstallDir`, `-InfobaseDir`, `-PlatformExe`, `-ShortcutPath`, `-SkipChecksums`, `-SkipShortcut`, `-SkipDiagnostics`.

Stage 052 installer behavior:
- Verifies every entry of `Checksums\SHA256SUMS.txt` before deploying.
- Discovers an installed 8.3.27.x platform from standard Windows locations only (no hardcoded machine paths); `-PlatformExe` overrides discovery.
- Deploys `Configuration\src\1c` and the shortcut icon, then verifies the deployed configuration tree hash equals the bundle.
- Launches each stock platform step (`CREATEINFOBASE`, `LoadConfigFromFiles`, `CheckConfig`, `UpdateDBCfg`) with `Start-Process -Wait -PassThru` and requires exit code 0. (Previously `& 1cv8.exe` returned immediately because `1cv8.exe` is a GUI-subsystem executable, so configuration steps never actually completed before "install complete".)
- **Never overwrites an existing infobase**: conversations and preferences are preserved on reinstall/upgrade.
- Creates at most one backup `<InstallDir>.previous` and only when the installed configuration actually differs from the bundle; an identical reinstall creates no backup.
- Run log goes to `%TEMP%\verity-install-*.log`; the extracted bundle directory is never written to.
- Writes `install-report.txt` with `LicenseState`, `BSLBridge` and `InstallLog` fields.
- `-ShortcutPath` redirects shortcut creation/removal (used by disposable lifecycle tests).

## Uninstall
```
powershell -ExecutionPolicy Bypass -File Uninstall.ps1
```
- The user infobase is **moved** to `%LOCALAPPDATA%\VERITY-ALISA-AI-Infobase-preserved-<timestamp>` (or `-PreservedRoot`). `-ConfirmRemoveInfobase` moves it to a recoverable `.removed-<timestamp>` folder instead. Permanent deletion is never performed automatically.
- Removes only a shortcut whose target is a stock `1cv8.exe`/`1cv8c.exe` **and** whose arguments reference this installation's infobase (Stage 052 fix: previously only `1cv8c.exe` was matched while the installer created an `1cv8.exe` shortcut).
- Deletes the app directory only when VERITY markers (`src\1c\Configuration.xml` or `install-report.txt`) are present; a single `<InstallDir>.previous` backup is preserved.
- Shared 1C platform files, other versions, other installations and license state are untouched.

## Licensing (owner action required)
The installer only diagnoses and reports. It never embeds keys, PINs, activation responses, license-server secrets or modified protection DLLs. No `techsys.dll` replacement or `hosts` redirection is included.

Supported official paths (1C 8.3.27 Administrator Guide): hardware protection key, software license obtained through the standard 1C license acquisition wizard, or an eligible Developer/Community license (software-only, non-commercial, one week, auto-renewable with internet, account eligibility conditions apply). The platform must be licensed by the owner before commercial use. See `Diagnostics\license-state.txt`.

`Diagnose-License.ps1` writes a machine-readable `license-state.json` (default: `<bundle>\Diagnostics\license-state.txt`) without credentials or activation actions, and reports `owner-action-required` in an unactivated environment. It scans only standard platform locations unless `-PlatformExe` is supplied.

## Verification status

- Stage 052 bundle verification: 14/14 checks PASS (`reports\runtime-verification\stage052\bundle-verification.json`).
- Stage 052 disposable installer lifecycle: 19 PASS, 0 FAIL, 3 BLOCKED, 1 NOT RUN (`reports\runtime-verification\stage052\installer-lifecycle.json`).
- Unified runner: 102 PASS, 4 FAIL (GUI input), 5 BLOCKED, 1 NOT RUN — same as the Stage 051 baseline. GUI text interaction remains FAIL/BLOCKED and is not implied by COM BSL PASS.
- BLOCKED gates: clean-machine isolated install/uninstall, second authenticated 1C user isolation, genuine license activation.
