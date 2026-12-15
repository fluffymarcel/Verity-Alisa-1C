# VERITY ALISA AI — private offline installation (Stage 046)

This bundle contains the **original stock 1C:Enterprise 8.3.27.1859 x64 distribution** and the native VERITY ALISA AI configuration. It is private; do not upload it to GitHub. Nothing here activates or bypasses a license.

## Profiles
- **Runtime**: `Install.ps1` with an already installed stock platform (`-UseExistingPlatform`), or run `Installer\setup.exe` first and then `Install.ps1`.
- **Development/Maintenance**: the complete stock distribution remains in the ZIP, including `1cv8.exe`, `1cv8s.exe`, MSI/CAB and documentation.

## Install
```
powershell -ExecutionPolicy Bypass -File Install.ps1 -UseExistingPlatform
```
Options: `-InstallDir`, `-InfobaseDir`, `-PlatformExe`, `-SkipChecksums`, `-SkipShortcut`, `-SkipDiagnostics`.

The installer verifies `SHA256SUMS.txt`, detects x64 and platform 8.3.27.x, deploys configuration and all 13 pictures, **never overwrites an existing infobase**, loads/checks/updates the configuration, optionally runs the BSL bridge suite against a disposable copy, and writes `install-report.txt` with separate `LicenseState` and `BSLBridge` fields. Running it twice does not duplicate configuration, shortcuts or user history.

## Uninstall
```
powershell -ExecutionPolicy Bypass -File Uninstall.ps1
```
By default the user infobase is **moved** to a preserved location. `-ConfirmRemoveInfobase` also moves it to a recoverable `.removed-<timestamp>` folder; permanent deletion is never performed automatically. Shared 1C platform files, other versions and license state are untouched. Only a shortcut that actually points at this installation is removed.

## Licensing (owner action required)
The installer only diagnoses and reports. It never embeds keys, PINs, activation responses, license-server secrets or modified protection DLLs. No `techsys.dll` replacement or `hosts` redirection is included.

Supported official paths (1C 8.3.27 Administrator Guide): hardware protection key, software license obtained through the standard 1C license acquisition wizard, or an eligible Developer/Community license (software-only, non-commercial, one week, auto-renewable with internet, account eligibility conditions apply). The platform must be licensed by the owner before commercial use. See `Diagnostics\license-state.txt`.

## Acceptance status (Stage 047)
Production BSL execution: PASS. Russian/Ukrainian/Surzhyk dialogue: PASS. Cross-connection/process persistence: PASS. Same-user session isolation: PASS. Migration safety: PASS. Native GUI startup and mascot: PASS. GUI text interaction: FAIL/BLOCKED — the managed-form edit has no child HWND, cannot receive UIA focus, rejects TextPattern and the automation session cannot verify the 1C window as foreground; no input was sent to any other application. Multi-user isolation: BLOCKED (no second authenticated account safely provisioned). Clean-machine install/uninstall: BLOCKED (no usable isolated environment). License activation: BLOCKED (owner action).

`Diagnose-License.ps1` writes a machine-readable `license-state.json` without credentials or activation actions. `tests\native\Run-AllNativeTests.ps1` reports every category as PASS / FAIL / BLOCKED / NOT RUN and exits non-zero only on FAIL.
