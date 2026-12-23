# Installing VERITY ALISA AI from Source

This guide covers the **public source-only package**. It does not contain a 1C:Enterprise platform installer or any stock 1C binaries. You must install and license 1C:Enterprise 8.3.27.x yourself.

## Requirements

- Windows x64 with at least 2 GB free space on the install target drive.
- A locally installed, properly licensed **1C:Enterprise 8.3.27.x** platform with Designer (`1cv8.exe`) and Thin Client (`1cv8c.exe`).
- A local file-mode infobase (the installer creates one if it does not exist).
- No internet connection is required for installation or runtime.

## Automatic installation

Extract the source package to any folder, open PowerShell in the extracted package root, and run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\install\Install.ps1
```

Defaults:

- Application files: `%LOCALAPPDATA%\VERITY ALISA AI`
- Infobase: `%LOCALAPPDATA%\VERITY ALISA AI\Infobase`
- Shortcut: `%USERPROFILE%\Desktop\VERITY ALISA AI.lnk`

Useful options:

```powershell
# Choose a specific licensed platform executable
powershell -NoProfile -ExecutionPolicy Bypass -File tools\install\Install.ps1 `
  -PlatformExe "C:\Program Files\1cv8\8.3.27.1859\bin\1cv8.exe"

# Choose custom install/infobase locations and skip shortcut creation
powershell -NoProfile -ExecutionPolicy Bypass -File tools\install\Install.ps1 `
  -InstallDir "$env:LOCALAPPDATA\VERITY-Preview" `
  -InfobaseDir "$env:LOCALAPPDATA\VERITY-Preview-Infobase" `
  -SkipShortcut
```

Options: `-InstallDir`, `-InfobaseDir`, `-PlatformExe`, `-ShortcutPath`, `-UseExistingPlatform`, `-SkipChecksums`, `-SkipShortcut`, `-SkipDiagnostics`. `-UseExistingPlatform` is retained for compatibility; automatic discovery is now the default.

### Platform discovery and error behavior

- `-PlatformExe` takes priority. Point it at a locally installed `1cv8.exe` (or `1cv8c.exe`, if `1cv8.exe` exists in the same folder) from an 8.3.27.x installation.
- Without `-PlatformExe`, the installer performs read-only discovery in standard Windows install roots and in standard uninstall registry entries. It never scans user data or modifies the platform or license state.
- If no supported 8.3.27.x platform is found, installation stops with exit code `2` and actionable instructions. It does not attempt to download or install 1C software and does not attempt license activation.

### What the installer does

1. Verifies `SHA256SUMS.txt` at the package root, if present.
2. Resolves the installed licensed 1C platform.
3. Deploys `src/1c/` to `<InstallDir>\src\1c` and verifies the deployed tree hash matches the package.
4. Deploys an optional icon only if an icon asset is present; the public source package has none, so the shortcut uses the platform default icon.
5. Creates an infobase only if `<InfobaseDir>\1Cv8.1CD` is absent. Existing infobases are never overwritten.
6. Runs `LoadConfigFromFiles`, `CheckConfig` and `UpdateDBCfg` with the real platform and requires exit code `0` for each step.
7. Creates the shortcut unless `-SkipShortcut` is set.
8. Writes `<InstallDir>\install-report.txt` and a run log under `%TEMP%\verity-install-*.log`.

The public package omits the 1C picture payload layer. The configuration loads and runs in **no-artwork mode**: `CommonPictures` metadata objects remain, image payloads are absent, and no replacement artwork is installed. See [docs/DISTRIBUTION.md](docs/DISTRIBUTION.md).

## Manual installation in 1C Designer

1. Create a local file-mode infobase in your licensed 1C platform.
2. Open the infobase in Designer.
3. Open the configuration and choose **Configuration → XML files → Load configuration from files…**, then select the package's `src/1c/` directory.
4. Choose **Configuration → Database configuration → Update database configuration**.
5. Launch the infobase in 1C:Enterprise mode.

Verify with `CheckConfig` that there are no configuration errors. Because artwork is excluded, mascot/expression pictures are not rendered.

## Uninstall

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\install\Uninstall.ps1
```

- Removes only a desktop shortcut that targets a 1C executable and references this installation's infobase.
- Preserves the user infobase by moving it to `%LOCALAPPDATA%\VERITY-ALISA-AI-Infobase-preserved-<timestamp>` unless `-ConfirmRemoveInfobase` is used (which still moves it to a recoverable `.removed-<timestamp>` location).
- Deletes the application directory only when VERITY markers are present; retains a `<InstallDir>.previous` backup if one exists.
- Never modifies shared 1C platform files, other installations or license state.

## License diagnostics

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\install\Diagnose-License.ps1 `
  -OutFile "$env:TEMP\verity-license-state.json"
```

The diagnostic reports installed platform/license-file presence and `owner-action-required` state without collecting credentials or activating a license. You must license the 1C platform through supported 1C channels.

## Known limitations

- Native GUI chat input is verified in the repository test environment (verified-foreground Unicode keyboard input and keyboard Send activation; see `reports/STAGE_055_GUI_RELIABILITY.md` in the repository). Clean-machine, second-user and genuine-license acceptance remain separate environment gates.
- No persistent artwork rendering in this package (artwork excluded).
- Provider/LLM integrations, TTS and speech recognition are not implemented in this Preview.
- See [docs/RELEASE_NOTES_0.1.3_PREVIEW.md](docs/RELEASE_NOTES_0.1.3_PREVIEW.md) and [docs/DISTRIBUTION.md](docs/DISTRIBUTION.md) for the full status and publication blockers.
