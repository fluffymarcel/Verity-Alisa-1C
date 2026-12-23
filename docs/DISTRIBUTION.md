# Distribution Status and Rights Gates

**Status: public source package candidate v0.1.3-preview prepared for review - NOT published as a GitHub Release.** This is a Preview / experimental native 1C companion, not production-ready software.

No public Release URL exists at this stage. The repository's source files are publicly visible on GitHub, but visibility is not a license grant and does not clear third-party artwork rights.

## 1. Current distribution model

VERITY ALISA AI is distributed as a **source-only native 1C configuration package** plus public documentation and source-only installer/verification tools.

The package contains the tracked source/documentation files listed in `PUBLIC_PACKAGE_MANIFEST.json` plus generated manifest/checksum files. It excludes GitHub/agent metadata, internal planning and prompts, local/runtime evidence, machine-bound tests other than the artwork-free and asset-pack validation scripts, local infobases/logs and all image/icon binaries. No unverified visual assets are included.

Excluded from the package:

- Any 1C:Enterprise platform executable, installer, MSI/CAB, library or documentation payload.
- Private offline bundles, historical runtime evidence/logs and local infobases.
- Credentials, activation data, license files and machine-specific files/paths.
- Mascot, expression, contact-sheet, screenshot and icon binaries.
- The 1C `CommonPictures/*/Ext/Picture.xml` + `Ext/Picture/*` artwork payload layer.
- Internal planning, prompts, agent instructions and environment-bound test harness scripts.

## 2. Rights gate: project code license

**BLOCKED - OWNER DECISION REQUIRED.** The repository has no `LICENSE`, `COPYING` or equivalent project license grant and GitHub repository license metadata remains empty. No license has been chosen or authorized by the project owner. A public GitHub repository does not automatically grant permission to copy, modify or redistribute the code. The current decision package and exact owner confirmations are in `reports/PROJECT_LICENSE_DECISION.md` and repository-only `reports/STAGE_058_OWNER_APPROVAL.md`.

Before a public Release:

1. The owner must choose and authorize the actual project license (MIT, Apache-2.0, GPL-3.0 or Proprietary/all-rights-reserved terms).
2. Add the authentic license text as `LICENSE` (and any copyright/NOTICE requirements).
3. Update this document, `README.md`, `PUBLIC_PACKAGE_MANIFEST.json` and package verification expectations.
4. Rebuild and re-verify the source package.

No license was invented during any stage.

## 3. Rights gate: artwork and brand materials

**BLOCKED for artwork inclusion - OWNER DECISION REQUIRED; artwork excluded from this package.** Stage 056 independently reconfirmed the ICO hash (`76e306da9c9df8d9053f6f11cfa08c831da006e7f6b5b8bda50bec09f08b29df`), which is provenance evidence only and not a permission grant. Every artwork group remains `UNVERIFIED / EXCLUDED`; the owner must confirm documented redistribution rights, permanent artwork-free scope/repository disposition, or plan independently licensed replacements later. See `reports/ARTWORK_RIGHTS_REGISTER.md` and repository-only `reports/STAGE_058_OWNER_APPROVAL.md`.

Audited artwork includes:

- Mascot master `assets/generated/verity_mascot_master.png` - manifest records OpenAI ImageGen provenance; status requires reference-master review.
- 12 expression PNGs `assets/verity_expressions/v0.2.0/*.png` plus contact sheet - manifest states locally generated from a shared yellow-sphere master.
- 1C `CommonPictures` payloads (13 `Picture.png` files plus mascot master copy at 128×128 layouts).
- Application/installer icons `apps/desktop/icons/icon.png`, `apps/desktop/icons/icon.ico`, and untracked local copies.

Redistribution permission, third-party reference/trademark/parody risk and commercial clearance have not been established by human/legal review. Presence of a file in the repository is not evidence of redistribution permission. The public package therefore omits artwork and icons rather than substituting new assets.

Verified no-artwork behavior: removing the entire `CommonPictures/*/Ext/Picture*` layer (27 files) leaves the configuration loadable. `LoadConfigFromFiles`, `CheckConfig` and `UpdateDBCfg` exit `0`; the COM bridge responds; the native shell starts and renders controls. Removing only PNGs while keeping `Ext/Picture.xml` causes `LoadConfigFromFiles` to fail, so the package omits the same full picture payload layer that was validated. The runtime catches missing-picture failures during every mood/expression switch and shows a neutral native label; conversation and settings code paths remain independent of image content.

Future asset-pack architecture: `docs/OPTIONAL_ARTWORK_PACK.md`. The local validator `tools/assets/Validate-OptionalAssetPack.ps1` requires a manifest, written verified-rights evidence, exact expected payload paths, SHA-256, valid XML/PNG and 128×128 dimensions. It validates but does not install or download a pack. No real artwork pack is created or published while rights are unresolved.

## 4. Third-party dependencies

The source package includes lockfiles and `THIRD_PARTY_NOTICES.md`, but does not vendor dependency source or compiled dependency binaries. The license decision package recommends that an owner-chosen project license be checked against the complete resolved dependency inventory; no compatibility determination is claimed until that review is complete.

Before distributing any compiled desktop binary, the owner must produce complete third-party license notices/source-offer materials required by the resolved dependency licenses. This does not block a source-only package, but it blocks compiled binary distribution.

## 5. Native 1C platform licensing

The package contains no 1C platform files. Users must supply their own properly licensed 1C:Enterprise 8.3.27.x installation. Installer scripts never download platform binaries, never activate or bypass licensing, and never modify protection DLLs or hosts files. `Diagnose-License.ps1` only reports state; `owner-action-required` is expected until the user/owner licenses the platform.

## 6. GitHub Release gate checklist

| Gate | Status | Evidence |
|---|---|---|
| Code distribution license established | BLOCKED / OWNER DECISION REQUIRED | no `LICENSE`/license grant (`reports/PROJECT_LICENSE_DECISION.md`, `reports/STAGE_058_OWNER_APPROVAL.md` repository-only) |
| Artwork redistribution rights cleared | BLOCKED for repository assets / OWNER DECISION REQUIRED; archive excludes all artwork/icons | `reports/ARTWORK_RIGHTS_REGISTER.md`; artwork-free archive passes package verifier |
| Brand/name clearance | OWNER DECISION REQUIRED | no trademark/clearance/ownership evidence recorded; see `reports/STAGE_058_OWNER_APPROVAL.md` |
| Explicit owner publication authorization | OWNER DECISION REQUIRED | no authorization recorded; repository visibility is not consent |
| No stock platform/installer payload | PASS | package verifier + manifest |
| No private bundles, local bases, logs, credentials or machine paths | PASS | package verifier |
| No-artwork configuration loads/runs | PASS | runtime fallback evidence; installer/COM lifecycle on artwork-free package |
| Public docs/limitations complete | PASS | README/INSTALL/INSTALLATION/DISTRIBUTION/BUILDING/release-notes/checklist refreshed for Stage 058 |
| Reproducible package + checksums | PASS | Stage 058 independent rebuild evidence in repository-only `reports/runtime-verification/stage058/` |
| Native regression | PASS | Stage 057 baseline 109 PASS / 0 FAIL / 3 BLOCKED / 0 NOT RUN; Stage 058 final verification in repository-only `reports/STAGE_058_FINAL_RELEASE_READINESS.md` |
| Installer lifecycle on candidate package | PASS | Stage 057 22 PASS / 0 FAIL; Stage 058 lifecycle rerun in repository-only `reports/runtime-verification/stage058/` |
| Clean-machine install, second authenticated user, genuine license activation | BLOCKED | owner/environment gates; see repository-only `reports/STAGE_058_FINAL_RELEASE_READINESS.md` |
| Real default Desktop shortcut path | NOT RUN | lifecycle uses disposable shortcut paths; no real user Desktop was modified |
| GitHub release/tag duplicate check | PASS | no existing tags or releases at Stage 058 audit time |

- `docs/OPTIONAL_ARTWORK_PACK.md` describes a future owner-controlled optional pack validation; no installer/download path or real asset package is enabled.
- Repository-only Stage 058 records: `reports/STAGE_058_OWNER_APPROVAL.md`, `reports/STAGE_058_FINAL_RELEASE_READINESS.md`, `reports/STAGE_058_DISTRIBUTION_AUDIT.md` and `reports/STAGE_058_PROPOSED_RELEASE.md`.
- Earlier candidate verification evidence remains preserved under `reports/runtime-verification/stage053/`, `stage054/`, `stage056/` and `stage057/`. Preserved archives: `v0.1.0-preview-source` SHA-256 `3d29dcd083f7978d2ab6a6deb960b8bcd9721c2e74509acf699dee606a3bddfc`; `v0.1.1-preview-source` SHA-256 `ae5874f201537112f85bb5dffb2a5319b432bfdf9c681b347abab6de7e8cb4e9`; `v0.1.2-preview-source` SHA-256 `1d57af9fe92401201fbf5eb035be6682522ce0417ce353860e5c867284032f69`. The `v0.1.3-preview-source` checksum, bytes and entry count are recorded in repository-only `reports/runtime-verification/stage058/reproducibility.json` and `reports/STAGE_058_FINAL_RELEASE_READINESS.md` (the archive cannot contain its own checksum).
- No GitHub Release, tag or asset upload was created. Mandatory rights gates and environment gates remain unresolved; access to repository source is not a release authorization.

## 7. Forward-only publication procedure

After the owner resolves the legal gates:

1. Obtain owner authorization for project code license text and commit `LICENSE`.
2. Obtain documented legal review/clearance for any artwork/icons intended for redistribution, or explicitly approve permanent no-artwork scope and repository disposition.
3. If compiled binaries will be published, add complete third-party notices/source materials.
4. Update docs, manifest expectations, release notes and checksum/verification scripts.
5. Rebuild the source package from the final commit; build twice and compare SHA-256.
6. Run package verification, `tools\validate-repo.ps1` in the repository, and `tests\native\Run-AllNativeTests.ps1`; record evidence honestly.
7. Check GitHub tags/releases for duplicates, then publish a Preview Release only when every mandatory gate passes and the owner gives explicit release authorization.
8. Never rewrite history or force-push to fix historical rights issues; remediate forward only.

## 8. No endorsement

VERITY ALISA AI is an independent project and is not affiliated with, sponsored by or endorsed by 1C, DeepSeek, Moonshot/Kimi, OpenAI or any other third party. Product names and trademarks belong to their respective owners.
