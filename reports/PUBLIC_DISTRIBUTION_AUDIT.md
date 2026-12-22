# Public Distribution Audit — Stage 053

**Audit date:** 2026-12-17
**Repository:** `fluffymarcel/Verity-Alisa-1C` (branch `main`)
**Starting commit:** `fcb124324efc48bfa3201ef24f21238d2b6c6491`
**Publication decision:** **DO NOT PUBLISH. No GitHub Release, tag or asset upload was created.**

This audit covers the first public GitHub Release preparation for VERITY ALISA AI. It distinguishes the public source repository (already public) from a GitHub Release (not created). It records rights, packaging, installer and verification evidence; it is not legal advice.

## 1. Public repository and release state

Read-only checks against GitHub at audit time:

- Repository is public; default branch `main`; starting `HEAD` equals `origin/main` = `fcb124324efc48bfa3201ef24f21238d2b6c6491`.
- Tags: none (`[]`).
- Releases: none (`[]`).
- Repository license metadata: `null`; no public Release URL exists.
- All audited commits are authored by `marcel322gg-png <marcel322gg@gmail.com>`.

Because no prior tag/release exists, a future release would not be a duplicate. Publication nevertheless stopped at the rights gates in sections 3–4.

## 2. License and copyright evidence

- Tracked tree contains no `LICENSE`, `COPYING`, `NOTICE` or project `THIRD_PARTY_NOTICES` file at audit start and none in history.
- No project license grant or owner selection was found. A public repository alone does not grant redistribution/modification permission.
- **Gate BLOCKED:** only the owner can choose/authorize the project code license. Stage 053 did not invent a license or add a `LICENSE` file.

## 3. Artwork, icon and brand provenance audit

Tracked files at audit start: 259 files, including **33 PNG** and **1 ICO** assets.

| Asset group | Path(s) | Provenance / status | Redistribution decision |
|---|---|---|---|
| Mascot master | `assets/generated/verity_mascot_master.png` (1,254×1,254; SHA-256 `5eabef6b3a490d0e79dbef07378e889d43e0ab848021c294ef1c1b46f6b3e603`) | `assets/generated/manifest.csv` records OpenAI ImageGen; status reference-master review required | Exclude; rights review required |
| Expression set | `assets/verity_expressions/v0.2.0/*.png` (12 expressions + contact sheet) | Manifest says generated locally with a shared yellow-sphere master; review still required | Exclude; rights review required |
| 1C picture payloads | `src/1c/CommonPictures/*/Ext/Picture.xml` (13) and `Ext/Picture/*` (14 files including 13 `Picture.png` + mascot master copy); 27 files total | Derived from the above artwork; no independent clearance | Exclude entire payload layer; keep `CommonPictures/*.xml` metadata |
| Application icons | `apps/desktop/icons/icon.png` (256×256; SHA-256 `68602375fbd76c58f94b0a602ee57b99d56da4821085da6daf383a1b25d72e6a`) and `icon.ico` (SHA-256 `76e306da9c9df8d9053f6f11cfa08c831da006e7f6b5b8bda50bec09f08b29df`) | Provenance not documented to release standard; untracked local icon copies also exist outside the tracked tree | Exclude icon binaries |
| Runtime screenshots | `reports/runtime-verification/**/*.png` | Machine-generated test screenshots, not source assets | Exclude runtime evidence directory from package |
| Verity character/name concept | docs and metadata references | Independent parody-inspired concept; trademark/parody/commercial clearance is an owner/legal review item | No affiliation/endorsement claim; no artwork package inclusion |

No replacement artwork was generated. Artwork/name rights remain **BLOCKED** for redistribution until owner/legal review is documented.

## 4. Dependency and third-party notice audit

- `Cargo.lock`: 379 package entries; 372 resolved package metadata directories were available in the local cargo cache for license inspection and 5 source entries were not cached locally. Dominant declared license families in cached metadata: `MIT OR Apache-2.0` (166), `MIT` (90), `Apache-2.0 OR MIT` (34), `Unicode-3.0` (18), `Zlib OR Apache-2.0 OR MIT` (15), with smaller MPL-2.0/BSD/ISC/Unlicense/CC0 groups. This is an inventory, not a legal clearance.
- Direct Rust dependencies: `serde 1.0.230` (MIT OR Apache-2.0), `tauri 2.13.1` (Apache-2.0 OR MIT), `tauri-build 2.8.1` (Apache-2.0 OR MIT).
- UI dependency metadata observed locally: `@tauri-apps/api` 2.13.0 and `@tauri-apps/cli` 2.13.0 (Apache-2.0 OR MIT); `svelte` 5.60.2, `@sveltejs/vite-plugin-svelte` 6.2.4, `svelte-check` 4.8.0 and `vite` 7.3.8 (MIT); `typescript` 5.9.3 (Apache-2.0). Lockfiles are included in the source repository/package; dependency source/binaries are not vendored.
- `THIRD_PARTY_NOTICES.md` was added with direct dependency records and an explicit note that complete transitive/binary notices must be generated before any compiled binary distribution.

## 5. Public source package model and exclusions

The public package is a deterministic source-only ZIP, not the Stage 052 private offline bundle.

| Category | Package treatment | Reason |
|---|---|---|
| Native configuration `src/1c/` | Included, except `CommonPictures/*/Ext/Picture.xml` and `Ext/Picture/*` (27 files) | Required source; full picture layer excluded for no-artwork mode |
| Mascot/expression/icon/screenshot binaries | Excluded | Redistribution rights unverified |
| Stock 1C platform/installer payload | Never present | User must supply own licensed platform |
| Private bundle/`.private-build`, `release/`, local bases, logs, temp files | Excluded | Private/local artifacts; never commit or publish |
| Runtime verification evidence | Excluded | Machine logs/screenshots not part of source package |
| Machine-specific bootstrap/test/report files | Excluded | Contain owner-machine paths; repository-only harness remains in repo |
| Internal planning/prompt/agent metadata | Excluded | Not required for public source distribution |
| Public docs, installer scripts, package tools, lockfiles and manifests | Included | Required for use, audit and reproducible verification |

Packaging tool: `tools/package/New-PublicSourcePackage.ps1`. Verification tool: `tools/package/Verify-PublicSourcePackage.ps1`. The package builder uses sorted entries, a single top-level folder, no directory entries and a fixed timestamp; repeated builds from identical tracked content are compared for identical SHA-256. Its manifest records `status: prepared-not-published`, no code license and artwork exclusion.

The verifier checks archive safety/order/timestamps, required docs, manifest/checksum coverage, absence of license files, artwork/Picture payloads, stock/binary payloads, private directories, machine-specific path patterns and secret patterns, XML well-formedness and PowerShell syntax.

## 6. No-artwork configuration behavior (validated before packaging)

Disposable tests used copies of `src/1c` and temporary file infobases; canonical repository/runtime data was not modified.

1. **PNG-only removal (rejected design):** removing only 14 PNG files while leaving `Ext/Picture.xml` caused `LoadConfigFromFiles` to exit `1` with missing-picture errors. The configuration did not load (COM bridge object unknown).
2. **Full picture-layer removal (adopted design):** removing 27 files (`CommonPictures\*\Ext\Picture.xml` plus `Ext\Picture\*`, including PNGs and `verity_mascot_master.png`) and keeping `CommonPictures\*.xml` metadata:
   - `CREATEINFOBASE` exit `0`
   - `LoadConfigFromFiles` exit `0`
   - `CheckConfig` exit `0` (no errors)
   - `UpdateDBCfg` exit `0`
   - COM `VerityBridge_Ping` returned `bridge=verity-external-bridge-v1|configuration=VerityAlisaAI|platform=8.3.27.1859|coreAvailable=true|coreMood=Idle|coreExpression=Idle`
   - COM `VerityBridge_NewConversation` returned a conversation ID with empty error
   - Native GUI smoke on the no-artwork base: platform version, window title, foreground PID, visual capture, UI controls, history navigation (5/5), preference controls (4/4) and expression bindings (12) passed; `chat_submissions` (0/5) and `history_nonempty` failed with the same UI Automation limitations as the Stage 052 baseline. The harness's `expression_resources` check reads the repository tree, not the no-artwork copy; artwork is intentionally absent in the copy.

Therefore the public package excludes the complete picture payload layer. The app remains a native 1C companion without mascot/expression images; no replacement assets are provided.

## 7. Installer adaptations for the source-only public model

`tools/install/Install.ps1` now:

- Discovers a locally installed 8.3.27.x platform from standard Windows install roots and read-only uninstall registry entries when `-PlatformExe` is not provided.
- Resolves `1cv8c.exe` to sibling `1cv8.exe`; honors explicit `-PlatformExe`; retains `-UseExistingPlatform` compatibility.
- Fails with exit code `2` and actionable instructions when no supported platform is found or the explicit path/version is unusable; never downloads/installs platform binaries or activates licensing.
- Resolves source from `src/1c/` relative to the package root; checks `SHA256SUMS.txt` when present.
- Treats icon deployment and the 13 `Picture.png` checks as optional/absent in no-artwork public packages; creates a shortcut with the platform default icon.
- Preserves Stage 052 safety behavior: `Start-Process -Wait -PassThru` exit-code checks, infobase preservation, single backup only on configuration change, deployed-tree hash verification, `%TEMP%` install log, no hardcoded owner paths, and uninstall shortcut/ownership protections.

Disposable installer lifecycle tests from the extracted public package are recorded in `reports/runtime-verification/stage053/installer-lifecycle.json` (summary in Section 8).

## 8. Verification evidence and regression comparison

- **Repository native regression:** `tests/native/Run-AllNativeTests.ps1` output in `reports/runtime-verification/stage053/unified_results.json`.
- **Stage 052 baseline:** 102 PASS / 4 FAIL (GUI text input) / 5 BLOCKED / 1 NOT RUN.
- **Stage 053 result:** 102 PASS / 4 FAIL / 5 BLOCKED / 1 NOT RUN, identical to the Stage 052 baseline; FAIL/BLOCKED categories remain honestly reported, not converted to PASS.
- **Package reproducibility and verification:** 26/26 distribution checks PASS; two final builds produced identical SHA-256 `3d29dcd083f7978d2ab6a6deb960b8bcd9721c2e74509acf699dee606a3bddfc` (253,618 bytes, 130 ZIP entries, 128 source files and 139 omitted repository files).
- **Public package installer lifecycle:** 6/6 PASS on disposable directories: automatic registry discovery, explicit `-PlatformExe`, missing-platform exit code 2, idempotent reinstall, backup-on-change, recoverable uninstall preservation and no-artwork package load.

Exact machine-readable outputs are stored under `reports/runtime-verification/stage053/` (runtime evidence excluded from the public package).

## 9. Release gate decision

Mandatory gates failed:

1. **Code distribution license — BLOCKED:** no license exists or has been authorized.
2. **Artwork redistribution rights — BLOCKED:** mascot/expression/icon provenance and trademark/parody/commercial clearance are unresolved; excluded package mitigates the package but does not grant rights to repository artwork.
3. **Compiled binary notices — NOT APPLICABLE to source-only package; BLOCKED for any binary release:** complete transitive notices not yet assembled.
4. **Publication rights/owner approval — BLOCKED:** owner has not authorized a public Release.

Technical/product gates still open (honest status):

- Automated GUI text input remains FAIL/BLOCKED (managed form UI Automation limitation).
- Clean-machine isolated install/uninstall, second authenticated 1C user and genuine license activation remain BLOCKED by environment/owner.
- Real Desktop shortcut path test remains NOT RUN intentionally (disposable `-SkipShortcut`/custom shortcut tests used).
- Experimental desktop shell is not release-ready and lacks included icon artwork.

**Decision:** publish nothing. No GitHub Release, tag, asset or release URL exists.

## 10. Forward-only remediation plan

1. Owner selects/authorizes actual code license and commits authentic `LICENSE`.
2. Owner/legal completes or permanently declines artwork inclusion; if included, document clearance and add assets; if declined, keep no-artwork model and update manifest/license docs.
3. For any compiled binary release, generate complete third-party notices/licenses/source offers.
4. Resolve/record environment gates (clean machine, second user, genuine license) and GUI input limitation.
5. Rebuild package from final commit, verify twice for reproducible SHA-256, run package verifier and repository regression, check duplicate tags/releases.
6. Publish a GitHub Preview Release only after all mandatory gates pass; never rewrite history or force-push.
