# Building and Verifying VERITY ALISA AI

## Native 1C configuration (primary Preview target)

The native companion is a 1C:Enterprise configuration stored as XML and BSL under `src/1c/`. The public package excludes the 1C picture payload layer (`CommonPictures/*/Ext/Picture*`); the configuration is verified in this no-artwork mode.

### Prerequisites

- Windows x64.
- A locally installed, properly licensed 1C:Enterprise 8.3.27.x platform (Designer and Thin Client).
- PowerShell 5.1 or later.

### Build/load without Designer UI

The convenience installer deploys and loads the source configuration:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\install\Install.ps1 `
  -InstallDir "$env:TEMP\verity-build-check\App" `
  -InfobaseDir "$env:TEMP\verity-build-check\Base" `
  -SkipShortcut
```

It locates a licensed local platform automatically or accepts `-PlatformExe <path-to-1cv8.exe>`, verifies package checksums if present, deploys `src/1c/`, and runs:

1. `CREATEINFOBASE` (only if no `1Cv8.1CD` exists),
2. `LoadConfigFromFiles`,
3. `CheckConfig`,
4. `UpdateDBCfg`.

Each platform invocation is waited on and must exit `0`. Use disposable directories for checks; never point tests at a user's real infobase.

Manual Designer path: load `src/1c/` through **Configuration → XML files → Load configuration from files…**, then update the database configuration.

## Public source package

### Build reproducibly

From the repository root, with all intended files tracked by Git:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\package\New-PublicSourcePackage.ps1
```

Output defaults to `dist\VERITY-ALISA-AI-v0.1.2-preview-source.zip`. The builder uses sorted entries, one top-level folder and a fixed timestamp. Two builds from identical tracked content must have the same SHA-256.

### Verify package

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\package\Verify-PublicSourcePackage.ps1 `
  -Package dist\VERITY-ALISA-AI-v0.1.2-preview-source.zip `
  -OutFile reports\runtime-verification\stage056\public-package-verification.json
```

Verification checks required docs, manifest/checksums, archive order/timestamp, absence of artwork/picture payloads/platform binaries/private artifacts/machine paths/secrets, XML well-formedness and PowerShell syntax.

### Artwork and desktop shell caveat

The public package excludes mascot/expression PNGs, 1C picture payloads and icon binaries. `apps/desktop/tauri.conf.json` and `apps/desktop/build.rs` reference icon assets for the experimental Rust/Tauri shell; therefore a full desktop-shell build/installer is **not** expected to succeed from the no-artwork package until the owner clears artwork rights or chooses a documented asset-free build arrangement. The Rust and Svelte source remains in the package for review only and is not a published desktop release.

## Repository-only native test harness

The canonical regression harness lives in the source repository under `tests/native/` and uses environment-bound defaults (installed platform path, canonical test base and repository root). Those machine-bound harness scripts and runtime evidence are intentionally excluded from the public source package.

Repository commands (owner environment):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\validate-repo.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File tests\native\Run-AllNativeTests.ps1 `
  -OutDir reports\runtime-verification\stage056
powershell -NoProfile -ExecutionPolicy Bypass -File tests\native\Invoke-InstallerLifecycleTests.ps1 `
  -Package dist\VERITY-ALISA-AI-v0.1.2-preview-source.zip `
  -PlatformExe <path-to-1cv8.exe> `
  -OutFile reports\runtime-verification\stage056\installer-lifecycle.json
```

`tools\validate-repo.ps1` expects the artwork payload files present in the repository tree. In the no-artwork public package, use `Verify-PublicSourcePackage.ps1` instead.

Stage 055/056 regression baseline: **108 PASS, 0 FAIL, 3 BLOCKED, 1 NOT RUN**. Native GUI keyboard input is verified end-to-end by the Stage 055 verified-foreground `SendInput` harness; COM/BSL PASS alone is still not treated as GUI proof. The installer lifecycle test runs only on disposable directories and infobases.

## Documentation and rights gates

- Installation: `docs/INSTALLATION.md`
- Distribution/licensing blockers: `docs/DISTRIBUTION.md`
- Preview release readiness checklist: `docs/PREVIEW_READINESS_CHECKLIST.md`
- Optional artwork pack architecture: `docs/OPTIONAL_ARTWORK_PACK.md`
- Project license decision: `reports/PROJECT_LICENSE_DECISION.md`
- Artwork rights register: `reports/ARTWORK_RIGHTS_REGISTER.md`
- Third-party dependency notes: `THIRD_PARTY_NOTICES.md`
- Audit evidence: `reports/PUBLIC_DISTRIBUTION_AUDIT.md`
- Release notes: `docs/RELEASE_NOTES_0.1.0_PREVIEW.md`
