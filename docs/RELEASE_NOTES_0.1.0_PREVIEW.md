# VERITY ALISA AI 0.1.0-preview - Source Release Notes

> **Historical document (Stage 053).** This describes the earlier `0.1.0-preview` candidate snapshot and is superseded by `docs/RELEASE_NOTES_0.1.3_PREVIEW.md`. Statements below about GUI limitations, package checksums and lifecycle results describe that historical stage only. It remains here for audit history.

**Status: PREPARED FOR REVIEW - NOT PUBLISHED.** No GitHub Release, tag or download URL exists.

## Summary

This Preview candidate packages VERITY ALISA AI as a **source-only native 1C:Enterprise companion**. The user supplies their own licensed 1C:Enterprise 8.3.27.x platform. The package contains no stock 1C platform/installer binaries, no private offline bundles, no local infobases/logs and no artwork/icon binaries.

## Highlights

- Native 1C configuration (`src/1c/`) with BSL conversation engine, per-user persistence, preferences/history navigation and COM bridge.
- Source-only installer with automatic read-only discovery of a locally installed licensed 1C 8.3.27.x platform, explicit `-PlatformExe` support, and actionable non-zero failure when no supported platform is available.
- Reproducible deterministic source package builder and verifier under `tools/package/`.
- **No-artwork mode:** `CommonPictures` metadata remains, but the picture payload layer (`CommonPictures/*/Ext/Picture*`), mascot/expression PNGs and icon binaries are excluded pending rights review. No replacement artwork is included; the native shell loads and runs without picture payloads.
- Public installation, distribution, third-party notices, audit and defect-reporting documentation.

## Installation

Requirements: Windows x64, a locally installed and properly licensed 1C:Enterprise 8.3.27.x platform (Designer + Thin Client), and a local file-mode infobase.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\install\Install.ps1
```

See `INSTALL.md` and `docs/INSTALLATION.md`. The installer never bundles, downloads, activates or bypasses 1C licensing.

## Excluded from this package

- Stock 1C platform/installer files, libraries and documentation.
- Private offline bundles, runtime verification logs/screenshots, local infobases and machine-specific files/paths.
- Mascot, expression, contact-sheet, screenshot and icon binaries; 1C `CommonPictures/*/Ext/Picture*` payload layer.
- Internal planning/prompt/agent files and machine-bound native test harness scripts.
- Project `LICENSE`/`COPYING`/`NOTICE` — no project license has been granted yet.

## Verification snapshot

- Public package reproducibility and distribution verification: 26/26 checks PASS; ZIP SHA-256 `3d29dcd083f7978d2ab6a6deb960b8bcd9721c2e74509acf699dee606a3bddfc` (253,618 bytes, 130 entries). Installer lifecycle from the extracted package: 6/6 PASS on disposable directories.
- Repository native regression compared honestly to Stage 052 baseline (102 PASS / 4 FAIL / 5 BLOCKED / 1 NOT RUN): see `reports/PUBLIC_DISTRIBUTION_AUDIT.md` and Stage 053 evidence.
- No-artwork configuration load (`LoadConfigFromFiles`, `CheckConfig`, `UpdateDBCfg` exit 0), COM bridge and native GUI smoke validated on disposable directories.

## Known limitations and blockers

- **Not published:** project code license missing; artwork redistribution rights unresolved; owner release authorization absent.
- Artwork-free runtime uses guarded picture switching and a native text fallback. The optional-pack validator uses test fixtures only; no approved asset package is distributed.
- Native GUI screenshot shows the neutral fallback; UIA chat-submission/history-value failures remain.
- Installer lifecycle on the extracted Stage 054 package: 5/5 PASS; clean-machine, second-user and genuine-license gates are still blocked.

## Defect reporting and license

Report defects at <https://github.com/fluffymarcel/Verity-Alisa-1C/issues> without credentials, license material or private conversations. No project license is granted; see `docs/DISTRIBUTION.md` and `THIRD_PARTY_NOTICES.md`.
