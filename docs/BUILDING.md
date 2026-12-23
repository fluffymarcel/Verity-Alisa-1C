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

From a clean clone of the intended committed tree (so unrelated working-tree edits are not packaged):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\package\New-PublicSourcePackage.ps1
```

Output defaults to `dist\VERITY-ALISA-AI-v0.1.3-preview-source.zip`. The builder uses sorted entries, one top-level folder and a fixed timestamp. For reproducibility, build from two separate clean clones of the same commit and compare the SHA-256; both must match.

### Verify package

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\package\Verify-PublicSourcePackage.ps1 `
  -Package dist\VERITY-ALISA-AI-v0.1.3-preview-source.zip `
  -OutFile reports\runtime-verification\stage058\public-package-verification.json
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
  -OutDir reports\runtime-verification\stage058
```

The unified runner invokes the disposable installer lifecycle test against the candidate archive and records both unified and lifecycle evidence. `tools\validate-repo.ps1` expects the artwork payload files present in the repository tree. In the no-artwork public package, use `Verify-PublicSourcePackage.ps1` instead.

Stage 057 regression baseline: **109 PASS, 0 FAIL, 3 BLOCKED, 0 NOT RUN**; disposable installer lifecycle **22 PASS / 0 FAIL**. Native GUI keyboard input is verified end-to-end by the verified-foreground `SendInput` harness; COM/BSL PASS alone is still not treated as GUI proof. The installer lifecycle test runs only on disposable directories and infobases. Final Stage 058 candidate verification evidence is recorded in the repository-only `reports/STAGE_058_FINAL_RELEASE_READINESS.md` and `reports/runtime-verification/stage058/`.

## Documentation and rights gates

- Installation: `docs/INSTALLATION.md`
- Distribution/licensing blockers: `docs/DISTRIBUTION.md`
- Preview release readiness checklist: `docs/PREVIEW_READINESS_CHECKLIST.md`
- Optional artwork pack architecture: `docs/OPTIONAL_ARTWORK_PACK.md`
- Project license decision: `reports/PROJECT_LICENSE_DECISION.md`
- Artwork rights register: `reports/ARTWORK_RIGHTS_REGISTER.md`
- Third-party dependency notes: `THIRD_PARTY_NOTICES.md`
- Audit evidence: `reports/PUBLIC_DISTRIBUTION_AUDIT.md`
- Current release notes: `docs/RELEASE_NOTES_0.1.3_PREVIEW.md`
- Historical release notes: `docs/RELEASE_NOTES_0.1.2_PREVIEW.md`, `docs/RELEASE_NOTES_0.1.0_PREVIEW.md`
