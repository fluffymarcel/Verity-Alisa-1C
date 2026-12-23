# Public source package tooling

These scripts build and verify the **source-only** VERITY ALISA AI package for public distribution review.

The package deliberately contains **no** stock 1C:Enterprise platform files, installers, private offline bundles, local infobases, runtime logs, machine-specific paths, credentials, or artwork/icon binaries. The 1C CommonPicture payload layer (`CommonPictures/*/Ext/Picture*`) is omitted because the mascot/expression/icon artwork has not passed redistribution-rights review. The configuration metadata remains, and the no-artwork configuration loads and runs in the native 1C shell (see `reports/PUBLIC_DISTRIBUTION_AUDIT.md`).

The package is **prepared, not published**. No project license is granted by the package. See `docs/DISTRIBUTION.md`.

## Build

From the repository root, after the intended files are tracked by Git:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\package\New-PublicSourcePackage.ps1
```

Default Stage 058 output:

```text
dist\VERITY-ALISA-AI-v0.1.3-preview-source.zip
```

Stage 053 archive `dist\VERITY-ALISA-AI-v0.1.0-preview-source.zip`, Stage 054 archive `dist\VERITY-ALISA-AI-v0.1.1-preview-source.zip` and Stage 056 archive `dist\VERITY-ALISA-AI-v0.1.2-preview-source.zip` are intentionally preserved unchanged. Stage 057 wired the standalone installer lifecycle test into the unified runner. Stage 058 refreshes public docs and release notes for the Preview review candidate; readiness/decision reports and machine-bound tests are not included in the archive. The archive remains prepared-not-published with no project license and artwork excluded.

The builder uses a fixed entry timestamp, sorted archive entries and one top-level directory. Building twice from identical tracked content must produce the same SHA-256. For a clean reproducibility check, build from separate clean clones of the committed tree. The builder refuses to build if an included text file contains a known owner-machine path or a probable secret pattern.

## Verify

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\package\Verify-PublicSourcePackage.ps1 `
  -Package dist\VERITY-ALISA-AI-v0.1.3-preview-source.zip `
  -OutFile reports\runtime-verification\stage058\public-package-verification.json
```

Verification checks archive safety and determinism, required documentation, absence of artwork and platform payloads, manifest/checksum integrity, XML and PowerShell syntax, secret/machine-path hygiene, and installer safety.

## Distribution status

Do not upload the ZIP or publish a GitHub Release until the owner has:

1. chosen and authorized an actual project code license;
2. resolved artwork/icon rights or explicitly approved permanent artwork-free scope and repository disposition;
3. documented name/branding ownership, clearance and third-party reference usage;
4. explicitly authorized the public Preview version/tag, docs and archive checksum;
5. resolved the remaining environmental acceptance gates or documented an owner decision;
6. reviewed third-party dependency notices for any binary distribution.
