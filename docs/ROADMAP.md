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

Final private bundle: `.private-build\VERITY-ALISA-1C-Offline-v0.1-stage046-final-private.zip` (local, git-ignored). Stage 046 is **not** fully accepted while deployment/licensing gates remain blocked. No public release.

## Completed - Stage 048 (native VERITY shell, controller and UI refinement)

Introduced `VerityConversationController` common module for shared workflow orchestration across native MainForm and COM bridge; added persistent character preferences (`VerityPreferences` in SystemSettingsStorage); added "New Conversation" navigation command; configuration validates successfully with CheckConfig 0 / UpdateDBCfg 0.
Unified test runner reports 46 PASS, 4 GUI FAIL, 5 BLOCKED, 1 NOT RUN. Private bundle: `.private-build\VERITY-ALISA-1C-Offline-v0.1-stage048-shell.zip`. No public release.

## Current - Stage 049 (advanced character experience and customization)

Refined character preferences, conversation history navigation, mood/expression mapping presentation, and automated test coverage across preferences and conversation persistence.
Unified test runner reports 46 PASS, 4 GUI FAIL, 5 BLOCKED, 1 NOT RUN. Private bundle: `.private-build\VERITY-ALISA-1C-Offline-v0.1-stage049-character-experience.zip`. No public release.

## Planned

**Stage 050 — Final Automated Deployment Acceptance** — isolated Windows install/reinstall/uninstall, platform detection, licensing procedure, manual acceptance.
