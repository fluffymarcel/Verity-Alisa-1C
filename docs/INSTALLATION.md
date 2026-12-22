# Installation Guide

This document describes installing VERITY ALISA AI from the **source-only public package**. The package is prepared for review and is **not yet a published GitHub Release**.

## 1. Before you install

You need:

- Windows x64 and at least 2 GB free space on the install target drive.
- A validly licensed, locally installed 1C:Enterprise 8.3.27.x platform (Designer and Thin Client).
- Permission to create the selected install and infobase directories.
- No internet connection; the package makes no network calls during install or runtime.

The package does not contain 1C:Enterprise. Obtain and license the platform through your own 1C agreement/channels. VERITY ALISA AI does not activate, bypass, modify or redistribute 1C licensing.

## 2. Package verification

From the extracted package root:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\package\Verify-PublicSourcePackage.ps1 `
  -Package ..\VERITY-ALISA-AI-v0.1.0-preview-source.zip
```

Or verify individual files listed in `SHA256SUMS.txt`. `Install.ps1` also verifies `SHA256SUMS.txt` before deployment unless `-SkipChecksums` is supplied.

## 3. Automated install

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\install\Install.ps1
```

| Option | Default | Purpose |
|---|---|---|
| `-InstallDir` | `%LOCALAPPDATA%\VERITY ALISA AI` | Application files location |
| `-InfobaseDir` | `%LOCALAPPDATA%\VERITY ALISA AI\Infobase` | Local file-mode infobase |
| `-PlatformExe` | auto-discover | Path to licensed `1cv8.exe` (8.3.27.x) |
| `-ShortcutPath` | Desktop `.lnk` | Shortcut location |
| `-UseExistingPlatform` | off | Compatibility flag; discovery is default |
| `-SkipChecksums` | off | Skip package checksum verification |
| `-SkipShortcut` | off | Do not create shortcut |
| `-SkipDiagnostics` | off | Skip optional diagnostics if a harness exists |

### Platform discovery

The installer checks, read-only:

1. `-PlatformExe` when supplied.
2. Standard 1C install roots under Program Files and `%LOCALAPPDATA%\Programs`.
3. Standard Windows uninstall registry entries for 1C:Enterprise installations and their `InstallLocation`/`DisplayIcon` paths.

Only `1cv8.exe` or `1cv8c.exe` (mapped to sibling `1cv8.exe`) reporting file version `8.3.27.*` is accepted. If none is found, the installer logs an actionable error and exits with code `2`; it never downloads or installs platform binaries.

### Lifecycle and data safety

- **Fresh install:** creates the destination configuration and a clean infobase, then loads/checks/updates the configuration.
- **Reinstall with identical configuration:** no backup created; infobase preserved.
- **Upgrade with changed configuration:** one backup at `<InstallDir>.previous`; infobase preserved.
- **Uninstall:** preserves the infobase and platform, removes only VERITY-owned files and matching shortcut.

The run log is written under `%TEMP%\verity-install-*.log`; the extracted package is not modified. `install-report.txt` records platform, version, infobase, license state, diagnostics state, timestamp and log path.

## 4. No-artwork mode

The public package omits all mascot, expression and icon artwork because redistribution rights are not yet verified. The configuration retains its 13 `CommonPictures` metadata objects, but excludes:

- `src/1c/CommonPictures/*/Ext/Picture.xml`
- `src/1c/CommonPictures/*/Ext/Picture/*`
- `assets/` image payloads and `apps/desktop/icons/` binaries

Removing only PNG files breaks `LoadConfigFromFiles`; removing the whole `Ext/Picture*` artwork layer allows the configuration to load, validate and run. The chat controls and BSL logic work normally; pictures simply have no image payload. No replacement artwork is generated.

## 5. Manual Designer installation

1. Create a local file-mode infobase in your licensed platform.
2. Open it in Designer.
3. **Configuration → XML files → Load configuration from files…** and select `src/1c/` from the extracted package.
4. **Configuration → Database configuration → Update database configuration**.
5. Run `CheckConfig` and confirm no errors.
6. Launch the infobase in 1C:Enterprise mode.

## 6. Post-install checks

- Application starts in the native 1C client with a window whose title contains `VERITY ALISA AI`.
- Chat input, Send and the short say-something command are visible and can be used manually.
- Check `<InstallDir>\install-report.txt` and the `%TEMP%` log for platform version and exit codes.
- Run `Diagnose-License.ps1 -OutFile <json>` to record platform/license diagnostics without credentials.
- Do not treat COM/BSL test passes as automated GUI text-input verification; UI Automation text input remains a known limitation.

## 7. Uninstall

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\install\Uninstall.ps1
```

The user infobase is moved to a recoverable preserved location. `-ConfirmRemoveInfobase` still moves rather than permanently deletes. Shared 1C platform files and license state are untouched.

## 8. Troubleshooting

| Symptom | Action |
|---|---|
| Exit code `2`, no supported platform | Install/license 1C:Enterprise 8.3.27.x, or pass `-PlatformExe` pointing at `1cv8.exe` |
| Incompatible platform version | Use an 8.3.27.x platform; older/newer versions are not verified |
| Checksum mismatch | Re-extract the package; do not run a modified archive |
| `LoadConfigFromFiles` failure | Ensure no files were removed selectively; use the package as shipped (no-artwork mode) |
| Shortcut has no custom icon | Expected: artwork/icons are excluded from the public package |

See [DISTRIBUTION.md](DISTRIBUTION.md) for rights/publication blockers and [BUILDING.md](BUILDING.md) for package verification commands.
