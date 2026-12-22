# VERITY ALISA AI — Source-Only Installer Tools

These scripts support the **public source-only Preview model**: the user supplies their own licensed 1C:Enterprise 8.3.27.x platform. No stock 1C binaries, installers, activation data or license keys are included or downloaded. These tools are also compatible with the repository's private/internal packaging where an explicit `-PlatformExe` is supplied.

## Files

- `Install.ps1` — verifies package checksums, resolves a locally installed licensed platform, deploys `src/1c/`, manages safe backup/idempotency, loads/checks/updates the infobase configuration, optionally creates a shortcut, and writes an install report.
- `Uninstall.ps1` — removes only VERITY-owned files/shortcut and preserves the user infobase recoverably.
- `Diagnose-License.ps1` — writes a machine-readable license/platform diagnostic without credentials or activation actions.

## Public source installation

From the extracted package root:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\install\Install.ps1
```

Options: `-InstallDir`, `-InfobaseDir`, `-PlatformExe`, `-ShortcutPath`, `-UseExistingPlatform` (compatibility; discovery is default), `-SkipChecksums`, `-SkipShortcut`, `-SkipDiagnostics`.

### Stage 053 public-model behavior

- **Platform discovery:** if `-PlatformExe` is omitted, checks standard Windows 1C install roots and standard uninstall registry entries read-only. Accepts only 8.3.27.x `1cv8.exe` (or resolves sibling `1cv8.exe` for `1cv8c.exe`).
- **Actionable failure:** missing or incompatible platform logs the requirement and exits with code `2`; no files are installed and no license activation is attempted. Message directs the user to install/license 1C:Enterprise 8.3.27.x themselves or pass `-PlatformExe`.
- **Source path:** loads `src/1c/` relative to the extracted package/repository root. No `Configuration\src\1c` bundle layout is required.
- **Optional icon:** deploys/uses a shortcut icon only if an icon asset exists. Public source packages omit artwork/icons, so no icon is required and the shortcut uses the platform default icon.
- **No-artwork configuration:** the installer does not require 13 `Picture.png` files; the package ships metadata without picture payloads so `LoadConfigFromFiles` succeeds.
- **Checksums:** verifies `SHA256SUMS.txt` at the source root when present; development source trees without it continue with a logged notice unless `-SkipChecksums` is set.
- **Safety preserved from Stage 052:** real `Start-Process -Wait -PassThru` exit-code checks; never overwrites an existing infobase; at most one `<InstallDir>.previous` backup and only when the deployed configuration differs; log in `%TEMP%`; no hardcoded owner-machine paths; optional diagnostics skip when the repository-only harness is absent.
- **Failure semantics:** `CREATEINFOBASE`, `LoadConfigFromFiles`, `CheckConfig` and `UpdateDBCfg` must all exit `0`; otherwise the script fails non-zero.

## Uninstall

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\install\Uninstall.ps1
```

- Moves the user infobase to `%LOCALAPPDATA%\VERITY-ALISA-AI-Infobase-preserved-<timestamp>` (or `-PreservedRoot`); `-ConfirmRemoveInfobase` moves it to a recoverable `.removed-<timestamp>` folder instead of permanent deletion.
- Removes a shortcut only when its target is a 1C executable and its arguments reference this infobase.
- Deletes the install directory only with VERITY markers (`src\1c\Configuration.xml` or `install-report.txt`); preserves `<InstallDir>.previous`.
- Does not touch shared 1C platform files, other installations or license state.

## License diagnostics

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\install\Diagnose-License.ps1 `
  -OutFile "$env:TEMP\verity-license-state.json"
```

No credentials, activation responses, protection DLL changes or hosts redirects are collected. `owner-action-required` is the expected state until the user licenses 1C through supported channels.

See `docs/INSTALLATION.md` and `docs/DISTRIBUTION.md` for the public model and rights blockers.
