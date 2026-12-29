# VERITY ALISA AI — Roadmap

The primary product is genuine 1C:Enterprise 8.3.27.1859 with native VERITY ALISA AI integration. Tauri/Svelte is a preserved prototype, not the product interface.

## Completed

**Stage 037 — Tauri Desktop Prototype**
- Rust Core desktop adapter, Svelte chat prototype, Windows NSIS build. Preserved as prototype.

**Stage 038 — Private 1C Offline Bundle**
- Stock 1C x64 8.3.27.1859 distribution, native VERITY configuration, ZIP installer, initial deployment scripts.

**Stage 039 — Installer Audit and Real 1C Integration**
- Installer reliability fixes; configuration load/update exit 0; native VERITY CHAT form opened in real 1C client. No clean-machine acceptance claimed.

**Stage 040 — Bundle Optimization**
- 2.3 MB reduction; duplicate asset removal; original stock installer hashes verified; optimized ZIP checksums verified.

## Completed - Stage 041 (mascot rendering verified)

**1C reverse engineering and VERITY refinement**
- Platform inventory and dependency classification: read-only inspection completed for stock installer and installed platform.
- Native configuration metadata, form XML, BSL modules and picture resources inspected; no platform binaries modified.
- Mascot rendering root cause identified: oversized 1254×1254 payload clipped the PictureDecoration. A same-artwork 128×128 payload for `CommonPicture.VerityMascot` was deployed; original master retained in assets.
- Visual verification passed: real 1C thin-client screenshot shows the yellow VERITY face (`reports/runtime-verification/stage041_mascot.png`), foreground PID verified.
- Normal VERITY vs advanced 1C mode separation: planned, not implemented.
- UI clutter removal: investigated only; no standard 1C elements removed.
- Lean installation profile: planned as Stage 042; no installer components removed.

## Completed - Stage 042 (component audit and initial native test automation)

MSI features inspected read-only; runtime/maintenance profiles documented; native test harness added; chat text injection remained blocked by input limitations.

## Completed - Stage 043 (native test harness investigation and machine-readable reporting)

Mascot verified in real 1C client; multiple native input mechanisms tested and failed to reach the form attribute; failures retained honestly; JSON results added.

## Completed - Stage 044 (BSL conversation core and persistence implementation)

Conversation logic separated into VerityConversationCore with CommonSettingsStorage persistence; form wired to the core; static checks pass. Durable persistence across restart was NOT verified at that stage.

## Completed - Stage 045 (COMConnector investigation)

Initial ProgID investigation used wrong names; no execution path found at the time. Static and native-startup tests retained; GUI failures remained visible.

## Completed - Stage 045.1 (COMConnector recovery)

`V83.COMConnector` was already registered to the genuine stock 8.3.27.1859 `comcntr.dll`. Object creation and connection to an isolated disposable infobase pass. Direct access to a common module as a connection-object property returns null and is not the documented entry point; no fabricated execution was reported.

## Completed - Stage 045.2 (ExternalConnectionModule facade and production BSL execution)

A narrow `ExternalConnectionModule` facade delegates to the existing `VerityConversationCore` and returns delimited strings over COM. Verified through `V83.COMConnector`: Ping identity and Core delegation, SendMessage/GetHistory/GetState/SaySomething/ResetSession, six consecutive Russian/Ukrainian messages, input validation, and history persistence across same connection, new connection and new process. GUI chat automation remains a separate FAIL category. Session isolation is BLOCKED because the production Core uses one global `CommonSettingsStorage` key.

## Current - Stage 046 (final private bundle, session isolation and deployment acceptance)

Implemented: per-user conversation isolation in `VerityConversationCore` using `SystemSettingsStorage` (per authenticated 1C user), internally generated validated conversation IDs, active-session restore, safe legacy migration (legacy data preserved, never reassigned), and session-aware exports through the `ExternalConnectionModule` facade. Hardened tracked installer/uninstaller sources in `tools/install/` with idempotency and user-data preservation.

Acceptance statuses (see `reports/runtime-verification/stage046/aggregate_results.json`):
- Production BSL execution: **PASS** (35 aggregate PASS).
- Russian/Ukrainian/Surzhyk dialogue and extended inputs: **PASS**.
- Same-user conversation isolation and reset isolation: **PASS**.
- Cross-connection and cross-process persistence: **PASS**.
- Migration safety: **PASS** (legacy preserved, ownership ambiguity never assigned).
- Native GUI startup, mascot and expression resources: **PASS**.
- GUI text interaction: **FAIL** (unchanged UIA/clipboard limitation).
- Multi-user isolation: **BLOCKED** (no second authorized account; storage is per-user by platform design, never simulated).
- Clean-machine install/uninstall: **BLOCKED** (no usable isolated environment: Windows Sandbox absent, Hyper-V query denied, one inaccessible VirtualBox VM).
- License activation: **BLOCKED** (owner action required; no credentials bundled).

Final private bundle was produced locally (git-ignored, not distributed). Stage 046 is **not** fully accepted while deployment/licensing gates remain blocked. No public release.

## Completed - Stage 048 (native VERITY shell, controller and UI refinement)

Introduced `VerityConversationController` common module for shared workflow orchestration across native MainForm and COM bridge; added persistent character preferences (`VerityPreferences` in SystemSettingsStorage); added "New Conversation" navigation command; configuration validates successfully with CheckConfig 0 / UpdateDBCfg 0.
Unified test runner reports 46 PASS, 4 GUI FAIL, 5 BLOCKED, 1 NOT RUN. A private local bundle was produced (not distributed). No public release.

## Completed - Stage 049.1 (persistent character preferences and conversation history)

Published commits `892fbe3` and `6536570`. Full preference set (theme, reduced motion, mascot visibility, Auto/Russian language, timestamps, status) persisted in `VerityPreferences`; detailed conversation list, open/continue, delete with confirmation, newest-first summaries, 13 expression resources and client-side expression mapping. Unified runner reported 100 PASS with unchanged GUI BLOCKED/FAIL gates.

## Completed - Stage 050 (Final Deployment Acceptance & Release Engineering)

Published commit `ed03c53`. Full production regression repeated (100 PASS, 4 GUI FAIL, 5 BLOCKED, 1 NOT RUN), installer idempotency and license diagnostics retained. Clean-machine install, second authenticated 1C user, and license activation remained separate blocked gates; no production-readiness claim was made.

## Completed - Stage 051 (Product Polish, Runtime Reliability & Release Hardening)

Published commits `dc05ff7`, `69df6e4`, `0644123` (starting HEAD `ed03c53`). Reconciled history rather than replaying completed stages. Fixed a demonstrated visual defect: Stage 049 assigned 512×512 expression artwork to a 128×128 mascot slot, producing a cropped/oversized mascot; expression artwork was downsampled from the existing canonical images to 128×128 (originals kept in `assets\verity_expressions\v0.2.0`), with a real static size assertion (`expression_artwork_size`). Removed duplicated client-side history rendering in favour of one authoritative `ApplyViewAtClient(GetConversationViewServer())` refresh (`form_single_view_refresh`). Unified runner: 102 PASS, 4 GUI FAIL, 5 BLOCKED, 1 NOT RUN. **No Stage 051 ZIP was produced**; the earlier roadmap line referencing one was corrected in Stage 052.

## Completed - Stage 052 (Release Bundle Rebuild, Installer Lifecycle & Distribution Integrity)

Starting HEAD `0644123`. Rebuilt a private offline bundle locally from the actual Stage 051 sources (1,026,121,484 bytes, SHA-256 `2fafeb87a941f09860b86ceecf86f9416e4316670dd43772f1df1d9d015afbf0`, 153 entries, 152 manifest files; not distributed); archive/content verification 14/14 PASS (12 expressions + mascot = 13 pictures at 128×128, configuration 81/81 identical to repo, 45/45 stock installer files unchanged, no local artifacts). Fixed a critical installer defect: `& 1cv8.exe` did not wait for the GUI-subsystem platform, so configuration steps were skipped while reporting success; now `Start-Process -Wait -PassThru` with real exit-code checks. Also removed bundle-root `install.log`, hardcoded machine paths, per-run backup accumulation, uninstall shortcut mismatch and unsafe directory deletion. Disposable installer lifecycle: 19 PASS, 0 FAIL, 3 BLOCKED (clean machine, second authenticated user, license activation), 1 NOT RUN (real Desktop shortcut path). Unified runner unchanged vs Stage 051: 102 PASS, 4 FAIL (GUI input), 5 BLOCKED, 1 NOT RUN. Private release candidate for packaging; **public redistribution and production-readiness remain BLOCKED.**

## Completed - Stage 054 (Artwork-free runtime and Preview readiness)

Implemented a native 1C neutral fallback for missing character artwork and guarded expression changes; conversations, history and preferences remain independent of images. Added a local optional asset-pack validator (no install/download path), an owner license decision package without a selection, and an artwork rights register distinguishing local use from public redistribution. Stage 053 archive remains unchanged. Stage 054 package artifact, SHA-256 and reproducibility evidence are recorded in `reports/runtime-verification/stage054/reproducibility.json`; package verification passed 26/26. No-artwork native form and fallback are visually confirmed; GUI text submission/history-value automation retain known limitations. Extracted-package installer lifecycle passed 5/5 disposable checks. Public Release remains blocked pending owner code-license and artwork-rights decisions. See `reports/PROJECT_LICENSE_DECISION.md`, `reports/ARTWORK_RIGHTS_REGISTER.md`, `docs/OPTIONAL_ARTWORK_PACK.md` and `docs/PREVIEW_READINESS_CHECKLIST.md.

## Completed - Stage 055 (Native GUI input reliability)

Replaced the failing Stage 054 automation path with a shared verified-foreground GUI input helper (`tests/native/VerityGuiInput.ps1`): control-type-filtered UIA Edit/Button selection, Unicode `SendInput`, keyboard SPACE activation on the focused 1C button, before/after diagnostic capture for every call, and no automatic retry. Confirmed the four Stage 054 failures (`chat_submissions`, `history_nonempty`, `edit_value_after_insert`, `history_changed`) were harness/automation defects rather than product failures: real GUI submission, history rendering and Edit input all pass end-to-end. Also handled the 1C decimal `ConversationNumber` field (empty renders as `0`) with a single `Ctrl+A` chord before typing. Instrumented investigation recorded 994/994 `SendInput` calls returning the requested count with matching Medium integrity, session 1, Default desktop, 40-byte INPUT/cbSize, foreground/focus/active match and clean modifiers; the earlier intermittent `SendInput=0` was not reproduced and its cause remains unclassified (not claimed as UIPI). Unified runner: **108 PASS / 0 FAIL / 3 BLOCKED / 1 NOT RUN** (Stage 054 baseline 102/4/5/1). Standalone keyboard lifecycle test: 14/14 PASS. Clean-machine, second-user and genuine-license gates remain BLOCKED; no release was produced. Evidence: `reports/STAGE_055_GUI_RELIABILITY.md` and `reports/runtime-verification/stage055/`.

## Completed - Stage 056 (Owner decisions, final acceptance and candidate archive)

Re-ran the unified native suite on 2026-12-22: **108 PASS / 0 FAIL / 3 BLOCKED / 1 NOT RUN**, matching Stage 055; only non-passes are second-user/multi-user isolation (BLOCKED), genuine license activation (BLOCKED) and the unified runner's separate installer check (NOT RUN). Real GUI evidence was re-confirmed (5/5 chat submissions, history rendering 790 chars and update 790 -> 972, Edit input round-trip 46/46, session/desktop/input integrity diagnostics). Added a standalone disposable installer lifecycle test and ran it against the extracted candidate archive; evidence in `reports/runtime-verification/stage056/`. Wrote `reports/STAGE_056_OWNER_DECISIONS.md` (groups A/B/C, no owner decision received or inferred; no `LICENSE` created), `reports/STAGE_056_RELEASE_READINESS.md`, and the new deterministic candidate archive `dist/VERITY-ALISA-AI-v0.1.2-preview-source.zip` with matching two-build SHA-256, full manifest/checksums and 26/26 package verification checks. Updated public docs for verified GUI/lifecycle status and added `docs/RELEASE_NOTES_0.1.2_PREVIEW.md`; Stage 053/054 archives preserved. Second authenticated user, clean-machine acceptance and genuine license activation remain BLOCKED; code license, artwork rights and name/branding ownership remain OWNER DECISION REQUIRED. **Publication decision: DO NOT PUBLISH; no tag, Release or asset upload created.**

## Completed - Stage 057 (Install unified installer lifecycle and close last NOT RUN)

Wired the existing disposable installer lifecycle test into `tests/native/Run-AllNativeTests.ps1` against the preserved candidate archive and ran the unified regression: **109 PASS / 0 FAIL / 3 BLOCKED / 0 NOT RUN** (Stage 056 baseline 108/0/3/1); `idempotent_install_uninstall` moved from NOT RUN to PASS. Installer lifecycle: **22 PASS / 0 FAIL**; GUI regression 5/5 messages, history update and Edit probe 46/46; package verification 26/0. Remaining BLOCKED: `user_isolation`, `multi_user_isolation`, genuine `license_activation`. Environment audit confirmed no safe clean-machine/multi-user/Desktop environment. Wrote `reports/STAGE_057_OWNER_APPROVAL.md` and `reports/STAGE_057_RELEASE_READINESS.md`; no owner decisions received. **Publication decision: DO NOT PUBLISH; no tag, Release or asset created.**

## Completed - Stage 058 (Final Preview release preparation and owner approval gate)

Audited actual repository, rights documents and archives; no new owner approvals or permission documents found. Refreshed public release materials and prepared a new reproducible `v0.1.3-preview-source` candidate while preserving all earlier archives unchanged. Created `reports/STAGE_058_OWNER_APPROVAL.md` (decision groups A-E, no selections inferred), `reports/STAGE_058_DISTRIBUTION_AUDIT.md`, `reports/STAGE_058_PROPOSED_RELEASE.md` (unpublished) and `reports/STAGE_058_FINAL_RELEASE_READINESS.md`; final verification evidence is under `reports/runtime-verification/stage058/`. Mandatory owner rights decisions, explicit release authorization and environment acceptance remain unresolved. **Publication decision: DO NOT PUBLISH; no GitHub Release, tag or asset published.**


## Completed - Stage 059 (AI Content Studio pivot and friendly mascot)

Product direction changed to **VERITY ALISA - AI Content Factory** while preserving native 1C:Enterprise as the primary application (BSL common modules, managed MainForm, conversation engine, preferences, COM bridge, installer and diagnostics). The native MainForm now exposes ten wired Content Studio workspaces: Quick Slop, Image Generator, Meme Factory, Social Media Factory, Character Studio, Story Generator, Random Chaos, Content Library, Verity Chat and Settings and AI Providers; Quick Slop is the default workspace and all non-default groups are hidden until navigation.

Added server/ExternalConnection common modules `VerityMascotCatalog`, `VerityContentStudioCore`, `VerityImageProviderServer` and `VerityContentStudioService`, with `VeritySecretStoreServer`, `VerityHttpTransportServer` and `VerityJson` supporting secure operator-provisioned credentials and HTTPS transport. Content metadata is per authenticated 1C user under `SystemSettingsStorage` object `VerityContentStudio`; image assets are managed files under `C:\ProgramData\VERITY\content-assets`; exports are written with unique timestamped names under `C:\ProgramData\VERITY\content-exports`.

Provider-neutral image adapter targets the documented OpenAI `/v1/images/generations` endpoint (`dall-e-3`, `gpt-image-1`, `b64_json`) using secret reference `openai.images` -> `C:\ProgramData\VERITY\secrets\openai.key`, plus a deterministic isolated Mock provider (`verity-mock-v1`, fixed 16x16 PNG). Classification is explicit: OpenAI `REAL - NOT CONFIGURED - NOT VERIFIED` (no credential present; no live real generation claimed), Mock `MOCK ONLY - deterministic test provider`, unsupported providers `NOT IMPLEMENTED`. Structured error codes cover missing/invalid credentials, transport failure, timeout, rate limit, invalid response, cancellation, unsupported provider and empty prompt; bounded retries apply only to transient errors.

Quick Slop produces an elaborated idea, visual prompt, funny caption and optional provider image, displays combined text and status, supports variation seeds and regeneration, and saves the text and image records to the local Content Library. Content Library supports search, category/favorite filters, preview, copy (selectable-output fallback), regenerate, delete with asset cleanup, TXT/Markdown/JSON/IMAGE/COMBINED/ZIP export without overwrites, usage tracking and non-destructive migration status.

The active mascot was redesigned as a friendly golden-yellow spherical companion with 12 cohesive expressions (`assets/verity_expressions/v0.3.0`, active `CommonPictures/VerityMood*` at 128x128 and `VerityMascotCompanion`), recorded in `manifest.json` (schemaVersion 2) and `PROVENANCE.md` (created 2026-12-24 for Stage 059; terms UNRESOLVED pending owner decision B). Historical `v0.2.0` artwork and `VerityExpression*` resources remain preserved in the repository but are not referenced by the active form; artwork-free fallback remains wired.

Verification: `tests/native/Run-AllNativeTests.ps1` in `reports/runtime-verification/stage059/` reported **214 PASS / 0 FAIL / 3 BLOCKED / 0 NOT RUN** (Stage 058 baseline 109/0/3/0 preserved). Three BLOCKED gates remain second-authenticated-user isolation, clean-machine acceptance and genuine license activation. Thin-client rendering of arbitrary local image files and platform clipboard API remain NOT VERIFIED; copy uses an honest selectable-output fallback and image preview assignment is guarded with the companion fallback. No GitHub Release, tag or asset was published; `dist/VERITY-ALISA-AI-v0.1.3-preview-source.zip` is unchanged. Next target: **VERITY ALISA 0.2.0 Preview - AI Content Studio**.

## Completed - Stage 060 (Real image generation hardening, Quick Slop and Content Library)

Stage 060 hardened the provider-neutral image pipeline with official documented OpenAI quality/style/output_format options, strict PNG/JPEG signature/dimension/size validation, explicit paid-request confirmation, duplicate-request SHA-256 fingerprinting, no automatic retry after uncertain paid transport/timeout outcomes, content-pack relationships with pack ZIP export and full-pack deletion, a configurable safe export directory and quality/style settings. Added `docs/IMAGE_GENERATION.md`, `docs/CONTENT_LIBRARY.md`, `docs/AI_PROVIDER_SETUP.md`, `docs/QUICK_SLOP.md` and focused Stage 060 static/COM tests; unified regression **227 PASS / 0 FAIL / 3 BLOCKED / 0 NOT RUN**. Real provider verification remains gated on operator credentials; status stays `REAL - NOT CONFIGURED - NOT VERIFIED` and no live paid call is claimed. Next: **VERITY ALISA 0.2.0 Preview - AI Content Studio**.

## Completed - Stage 061 (AI Content Factories, native gallery and UX completion)

All five factory workspaces now use shared pack orchestration, validation and persistence: Meme Studio (7 humor styles, concept variations, editable captions), Social Studio (6 platforms × 6 tones, structured post/caption/description/hashtags/visual), Character Studio (persistent profiles and portrait/expression/pose/outfit variations), Story Studio (1-6 ordered scenes with dialogue and scene prompts, explicit illustration confirmation) and Random Chaos (deterministic seeded components, variations, reroll). Added Verity workspace-aware idea suggestions, gallery selection metadata and Previous/Next navigation, copy-button placement improvement and numeric ID/count formatting fixes above 999. Thin-client local thumbnail rendering and clipboard API remain documented platform limitations with honest native fallbacks. YandexGPT/DeepSeek/Alice remain design-doc concepts with no runtime adapter. Unified regression **253 PASS / 0 FAIL / 3 BLOCKED / 0 NOT RUN** (Stage 060 baseline 227 PASS), with 1920x1080 native GUI screenshots for every workspace. Next: **Stage 062 - Final regression, packaging and Preview preparation**.


## Completed - Stage 062 (Final regression, packaging and 0.2.0 Preview preparation)

Final unified regression in `reports/runtime-verification/stage062/unified_results.json`: **253 PASS / 0 FAIL / 3 BLOCKED / 0 NOT RUN** (matches Stage 061 baseline; no regressions). Repaired the package-included `Verify-ArtworkFreeRuntime.ps1` static check for the Stage 059-061 active mascot (`VerityMood*` and guarded local preview) so it passes 6/6 on the extracted no-artwork package. Built deterministic source-only candidate `dist/VERITY-ALISA-AI-v0.2.0-preview-source.zip` with 26/26 distribution checks PASS, 22/22 disposable installer lifecycle checks PASS, clean no-artwork configuration load/check/update and two identical independent builds. Added `docs/RELEASE_NOTES_0.2.0_PREVIEW.md` and `reports/STAGE_062_FINAL_REGRESSION_AND_PACKAGING.md`. Publication remains **DO NOT PUBLISH** pending owner decisions A-E and explicit Preview authorization; no tag, GitHub Release or asset upload. Next: owner-gated Preview publication.

## Planned

**Owner-authorized Preview publication** - only after the owner records decisions A-E in `reports/STAGE_058_OWNER_APPROVAL.md`, resolves mandatory rights and environmental gates, and explicitly authorizes the verified archive checksum. Do not publish until all mandatory distribution checks pass and publication is authorized.
