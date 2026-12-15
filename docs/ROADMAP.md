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

## Planned

**Stage 046 — Final Private Production Bundle** — only after real execution and reliability results are accepted: verify minimum stock components, separate runtime from development, preserve full recovery source, complete clean-machine installation and license activation, final private acceptance. NOT complete.

## Known blockers

GUI chat text injection/visual update still fails; session-scoped persistence is not implemented; clean-machine installation and real license activation remain unverified. No public release.
