# Stage 058 Preview Readiness Checklist

This checklist records technical preparation separately from legal authorization. It is not a release authorization. Final status and evidence mapping are in the repository-only `reports/STAGE_058_FINAL_RELEASE_READINESS.md`, `reports/STAGE_058_OWNER_APPROVAL.md` and `reports/runtime-verification/stage058/`.

## Technical preparation

- [x] Source package is source-only; no stock 1C platform/installer payload.
- [x] Artwork and icon binaries excluded; no replacement images generated (archive verifier confirms zero image/icon files and zero `CommonPictures/*/Ext/Picture*` payloads).
- [x] No-artwork native fallback and guarded expression switching implemented and verified.
- [x] Optional asset-pack schema/validator and negative fixtures present; no installation/download path enabled.
- [x] Installation, build, distribution and platform requirements documented for the user's own licensed 1C:Enterprise 8.3.27.x platform.
- [x] Package manifest and SHA-256 generated; final candidate archive built independently from a clean clone and verified for reproducibility (Stage 058 evidence).
- [x] Final package verification passes all 26 distribution checks; manifests/checksums cover every included file.
- [x] Native regression baseline: **109 PASS / 0 FAIL / 3 BLOCKED / 0 NOT RUN** (Stage 057; layers: static, BSL, persistence, native, GUI, visual, deployment, packaging). Final Stage 058 verification evidence is recorded in the repository-only report.
- [x] Native GUI path verified end-to-end in the project test environment: real thin-client Edit/Button controls, verified-foreground Unicode input, 5/5 chat submissions, history rendering/update, Edit value round-trip, new conversation/restoration and preference checks; standalone keyboard lifecycle test 14/14 PASS (Stages 055-057). Intermittent historical `SendInput=0` was not reproduced and remains unclassified.
- [x] Disposable installer lifecycle from the extracted source archive: **22 PASS / 0 FAIL** (Stage 057; fresh auto-discovery, identical reinstall/no-backup, changed-package upgrade backup, uninstall preservation/refusal/recovery, reinstall, checksum-tamper rejection, missing-platform exit code 2, license diagnostics, package non-modification). Wired into the unified runner.
- [x] Copyright/artwork/branding exclusions and Preview limitations remain visible in README, DISTRIBUTION, installation docs and release notes.
- [ ] Clean-machine isolated install/uninstall acceptance (BLOCKED: no isolated Windows/1C environment available).
- [ ] Second authenticated 1C user isolation (BLOCKED: no safe provisioning mechanism; not simulated).
- [ ] Genuine 1C platform license activation owner action (BLOCKED: owner/environment action; no credentials or bypass).
- [ ] Default real-user Desktop shortcut path (NOT RUN; lifecycle uses a disposable shortcut path; no real user desktop was modified).

## Mandatory owner/legal gates - currently BLOCKED / OWNER DECISION REQUIRED

- [ ] A. Code license: owner authorizes project license and exact copyright holder text.
- [ ] B. Artwork/icons: documented redistribution permissions, explicit permanent artwork-free scope/repository disposition, or independently licensed replacements later.
- [ ] C. Project name/branding: ownership, name/trademark and character/parody review, public-use scope and third-party reference wording.
- [ ] D. Public Preview authorization: explicit written approval of version/tag, source snapshot, release notes, installation docs and exact archive SHA-256.
- [ ] E. Remaining environmental acceptance: clean-machine acceptance and second authenticated 1C user isolation require owner/environment action; genuine 1C activation requires owner action through supported 1C channels; real default Desktop shortcut path needs a safe disposable profile or explicit limitation acceptance.
- [ ] Full dependency-license notice review appropriate to the chosen license and distribution form (source-only vs compiled binaries).

**Release decision: DO NOT PUBLISH.** `reports/STAGE_058_OWNER_APPROVAL.md` records no owner input; mandatory rights gates are unresolved and the environment gates above remain BLOCKED/NOT RUN. Repository visibility does not grant reuse or redistribution permission. No GitHub Release, tag or asset upload was created.
