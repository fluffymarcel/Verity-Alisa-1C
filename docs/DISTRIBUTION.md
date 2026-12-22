# Distribution Status and Rights Gates

**Status: public source package prepared for review — NOT published as a GitHub Release.**

No public Release URL exists at this stage. The repository's source files are publicly visible on GitHub, but visibility is not a license grant and does not clear third-party artwork rights.

## 1. Current distribution model

VERITY ALISA AI is distributed as a **source-only native 1C configuration package** plus public documentation and source-only installer/verification tools.

The package contains 128 tracked source/documentation files plus generated manifest/checksum files. It excludes GitHub/agent metadata, internal planning and prompts, local/runtime evidence, machine-bound test harness, local infobases/logs and all image/icon binaries. No unverified visual assets are included.

Excluded from the package:

- Any 1C:Enterprise platform executable, installer, MSI/CAB, library or documentation payload.
- Private offline bundles, historical runtime evidence/logs and local infobases.
- Credentials, activation data, license files and machine-specific files/paths.
- Mascot, expression, contact-sheet, screenshot and icon binaries.
- The 1C `CommonPictures/*/Ext/Picture.xml` + `Ext/Picture/*` artwork payload layer.
- Internal planning, prompts, agent instructions and environment-bound test harness scripts.

## 2. Rights gate: project code license

**BLOCKED.** The repository has no `LICENSE`, `COPYING` or equivalent project license grant. No license has been chosen or authorized by the project owner. A public GitHub repository does not automatically grant permission to copy, modify or redistribute the code.

Before a public Release:

1. The owner must choose and authorize the actual project license.
2. Add the authentic license text as `LICENSE` (and any copyright/NOTICE requirements).
3. Update this document, `README.md`, `PUBLIC_PACKAGE_MANIFEST.json` and package verification expectations.
4. Rebuild and re-verify the source package.

No license was invented during Stage 053.

## 3. Rights gate: artwork and brand materials

**BLOCKED for artwork inclusion; artwork excluded from this package.**

Audited artwork includes:

- Mascot master `assets/generated/verity_mascot_master.png` — manifest records OpenAI ImageGen provenance; status requires reference-master review.
- 12 expression PNGs `assets/verity_expressions/v0.2.0/*.png` plus contact sheet — manifest states locally generated from a shared yellow-sphere master.
- 1C `CommonPictures` payloads (13 `Picture.png` files plus mascot master copy at 128×128 layouts).
- Application/installer icons `apps/desktop/icons/icon.png`, `apps/desktop/icons/icon.ico`, and untracked local copies.

Redistribution permission, third-party reference/trademark/parody risk and commercial clearance have not been established by human/legal review. Presence of a file in the repository is not evidence of redistribution permission. The public package therefore omits artwork and icons rather than substituting new assets.

Verified no-artwork behavior: removing the entire `CommonPictures/*/Ext/Picture*` layer (27 files) leaves the configuration loadable. `LoadConfigFromFiles`, `CheckConfig` and `UpdateDBCfg` exit `0`; the COM bridge responds; the native shell starts and renders controls. Removing only PNGs while keeping `Ext/Picture.xml` causes `LoadConfigFromFiles` to fail, so the package omits the same full payload layer that was validated.

## 4. Third-party dependencies

The source package includes lockfiles (`Cargo.lock`, `pnpm-lock.yaml`, `ui/pnpm-lock.yaml`) and desktop-shell source that resolve third-party packages. It does not vendor dependency source or include compiled third-party binaries. Direct dependency licenses and the need for a complete binary-distribution notice bundle are recorded in `THIRD_PARTY_NOTICES.md`.

Before distributing any compiled desktop binary, the owner must produce complete third-party license notices/source-offer materials required by the resolved dependency licenses. This does not block a source-only package, but it blocks compiled binary distribution.

## 5. Native 1C platform licensing

The package contains no 1C platform files. Users must supply their own properly licensed 1C:Enterprise 8.3.27.x installation. Installer scripts never download platform binaries, never activate or bypass licensing, and never modify protection DLLs or hosts files. `Diagnose-License.ps1` only reports state; `owner-action-required` is expected until the owner licenses the platform.

## 6. GitHub Release gate checklist

| Gate | Status | Evidence |
|---|---|---|
| Code distribution license established | BLOCKED | no `LICENSE`/license grant; owner decision needed |
| Artwork redistribution rights cleared | BLOCKED | provenance/review status unresolved; artwork excluded |
| No stock platform/installer payload | PASS | package verifier + manifest |
| No private bundles, local bases, logs, credentials or machine paths | PASS | package verifier |
| No-artwork configuration loads/runs | PASS | `reports/PUBLIC_DISTRIBUTION_AUDIT.md` |
| Public docs/limitations complete | PASS | README, INSTALLATION, BUILDING, DISTRIBUTION, release notes |
| Reproducible package + checksums | PASS | package verifier + Stage 053 evidence |
| Native regression vs Stage 052 baseline | Recorded in Stage 053 audit/evidence | 102 PASS / 4 FAIL / 5 BLOCKED / 1 NOT RUN unless changed |
| Clean-machine install, second authenticated user, genuine license activation | BLOCKED | owner/environment gates |
| GitHub release/tag duplicate check | PASS | no existing tags/releases at audit time |

Because mandatory legal gates (code license and artwork rights) are unmet, **no GitHub Release, tag or package upload was created**.

## 7. Forward-only publication procedure

After the owner resolves the legal gates:

1. Obtain owner authorization for project code license text and commit `LICENSE`.
2. Obtain documented legal review/clearance for any artwork/icons intended for redistribution, or keep the no-artwork mode permanently and state that in the license/docs.
3. If compiled binaries will be published, add complete third-party notices/source materials.
4. Update docs, manifest expectations, release notes and checksum/verification scripts.
5. Rebuild the source package from the final commit; build twice and compare SHA-256.
6. Run package verification, `tools\validate-repo.ps1` in the repository, and `tests\native\Run-AllNativeTests.ps1`; record evidence honestly.
7. Check GitHub tags/releases for duplicates, then publish a Preview Release only when every mandatory gate passes.
8. Never rewrite history or force-push to fix historical rights issues; remediate forward only.

## 8. No endorsement

VERITY ALISA AI is an independent project and is not affiliated with, sponsored by or endorsed by 1C, DeepSeek, Moonshot/Kimi, OpenAI or any other third party. Product names and trademarks belong to their respective owners.
