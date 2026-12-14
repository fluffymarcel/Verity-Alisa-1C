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

## Current - Stage 045 (BSL integration testing and deployment acceptance)

COMConnector and /Execute unavailable; no supported non-GUI BSL execution path found. Static and native-startup tests retained; GUI failures remain visible. Clean-machine acceptance blocked.

## Planned

**Stage 046 - Final Private Production Bundle** — verify minimum stock components; separate runtime from development; preserve full recovery source.

**Stage 043 — VERITY Character Experience** — finalize native presentation, complete expression/state mapping, reliable animations only if supported, user preferences.

**Stage 044 — Local Persistence and Runtime Reliability** — conversation persistence, restoration, migrations, error handling, backup/recovery.

**Stage 045 — Deployment Acceptance** — isolated Windows install/reinstall/uninstall, platform detection, licensing procedure, manual acceptance.

**Stage 046 — Private Production Bundle** — final offline ZIP, integrity verification, installation and recovery docs, final private acceptance.

## Known blockers

Manual chat interaction, Russian/Ukrainian reply verification, expression switching, session reset, clean-machine installation and real license activation remain unverified. No public release.
