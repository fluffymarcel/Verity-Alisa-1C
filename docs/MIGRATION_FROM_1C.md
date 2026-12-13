# Migration Inventory — 1C to Standalone

Status of each item describes the standalone implementation, not the existing 1C build.

| Existing 1C capability | Source | Standalone target | Status |
|---|---|---|---|
| Procedural response composition (7 paths, grammar validation) | `src/1c/CommonModules/VerityVerityEngine/Ext/Module.bsl` | `crates/verity-core/src/dialogue.rs` | Planned; minimal seed implemented |
| Intent detection and personality states | same | `crates/verity-core/src/intent.rs` | Planned |
| Session memory, topic callbacks, anti-repetition | same | `crates/verity-core/src/memory.rs` | Initial bounded turn window implemented |
| Yandere / Tsundere / brainrot / crude humor | same | `crates/verity-core/src/personality.rs` | Planned |
| Mood + 12 expression mapping | MainForm module + CommonPictures | `crates/verity-core/src/expression.rs` | Enum skeleton to be verified against assets |
| Chat UI with messages, input, Send, Say Something | `src/1c/DataProcessors/VerityShell/Forms/MainForm` | `ui/src/App.svelte` | Planned |
| Native Home page entry | `src/1c/Ext/HomePageWorkArea.xml` | desktop window startup | Replaced by app shell |
| 12 expression PNGs + manifest | `src/1c/CommonPictures/VerityExpression*/Ext/Picture/Picture.png`, `assets/verity_expressions/v0.2.0/` | bundled app resources | Assets preserved; integration planned |
| Visual/accessibility settings | form attributes + constants | `crates/verity-storage` + settings page | Planned |
| Prompt 0357 RandomNumber fix | engine `RandomNumber()` | Rust deterministic RNG with explicit seed | Must be preserved; never restore the invalid formatted-string conversion |
| Offline operation | architectural rule | core has no network dependencies | Verified by crate dependency graph |
| v0.1.0 release | `release/VERITY-ALISA-AI-v0.1.0.zip` | historical artifact | Preserved unchanged |

## Migration rules

- Do not delete `src/1c/` until standalone feature parity is verified.
- Do not regenerate or edit the 12 expression images.
- Do not move legacy 1C metadata into the standalone runtime path.
- Legacy compatibility mode may discover installed 1C platforms but must never bundle or copy their binaries.
