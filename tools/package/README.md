# Public source package tooling

These scripts build and verify the **source-only** VERITY ALISA AI package for public distribution review.

The package deliberately contains **no** stock 1C:Enterprise platform files, installers, private offline bundles, local infobases, runtime logs, machine-specific paths, credentials, or artwork/icon binaries. The 1C CommonPicture payload layer (`CommonPictures/*/Ext/Picture*`) is omitted because the mascot/expression/icon artwork has not passed redistribution-rights review. The configuration metadata remains, and the no-artwork configuration loads and runs in the native 1C shell (see `reports/PUBLIC_DISTRIBUTION_AUDIT.md`).

The package is **prepared, not published**. No project license is granted by the package. See `docs/DISTRIBUTION.md`.

## Build

From the repository root, after the intended files are tracked by Git:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\package\New-PublicSourcePackage.ps1
```

Default Stage 056 output:

```text
dist\VERITY-ALISA-AI-v0.1.2-preview-source.zip
```

Stage 053 archive `dist\VERITY-ALISA-AI-v0.1.0-preview-source.zip` and Stage 054 archive `dist\VERITY-ALISA-AI-v0.1.1-preview-source.zip` are intentionally preserved. Stage 056 updates public documentation for the verified GUI input path and installer lifecycle, and adds owner decision/readiness records and the standalone installer lifecycle test in the repository (the readiness/decision records and machine-bound tests are not included in the archive). The archive remains prepared-not-published with no project license and artwork excluded.

The builder uses a fixed entry timestamp, sorted archive entries and one top-level directory. Building twice from identical tracked content must produce the same SHA-256. It refuses to build if an included text file contains a known owner-machine path or a probable secret pattern.

## Verify

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\package\Verify-PublicSourcePackage.ps1 `
  -Package dist\VERITY-ALISA-AI-v0.1.2-preview-source.zip `
  -OutFile reports\runtime-verification\stage056\public-package-verification.json
```

Verification checks archive safety and determinism, required documentation, absence of artwork and platform payloads, manifest/checksum integrity, XML and PowerShell syntax, secret/machine-path hygiene, and installer safety.

## Distribution status

Do not upload the ZIP or publish a GitHub Release until the owner has:

1. chosen and authorized an actual project code license;
2. completed legal/trademark/parody/commercial review for the mascot, expression and icon artwork (or approved permanent omission);
3. reviewed third-party dependency notices for any binary distribution;
4. repeated the package verification and native regression tests.
