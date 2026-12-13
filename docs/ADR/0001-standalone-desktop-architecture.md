# ADR 0001 — Standalone VERITY ALISA AI Desktop Architecture

Status: Accepted (implementation staged; not yet a released product)
Date: 2026-12-12

## Context

The current product is a native 1C:Enterprise 8.3.27.1859 configuration. It requires a licensed 1C platform and Designer workflow to install and run. The goal is an independently installable desktop application for Windows x64, then Linux, with macOS evaluated separately.

## Options compared

| Option | Windows | Linux | macOS | Size | Startup | Dependencies | Maintainability | Verdict |
|---|---|---|---|---|---|---|---|---|
| Rust + Tauri + Svelte | Excellent (WebView2/NSIS/MSI) | Good (deb/rpm/AppImage) | Good but signing required | Small (~10–20 MB) | Fast | OS webview only | Strong typed core, modern UI | **Selected** |
| Rust + native UI (e.g. egui/slint) | Good | Good | Good | Small | Fast | Few | Mature but less web-like styling | Alternative if Tauri webview becomes a constraint |
| Python + PySide6 | Good | Good | Good | Large (~80–150 MB) | Slower | Python runtime bundled | Easier prototyping | Rejected as mandatory runtime; acceptable for dev tools |
| Hybrid Python/Rust | Good | Good | Good | Large | Mixed | Two runtimes | Extra complexity | Rejected without demonstrated need |
| Keep 1C as primary runtime | Windows/Linux via 1C only | Limited | Limited | Large | Slow | Requires 1C license | Tied to platform | Rejected for standalone; preserved as optional compatibility mode |

## Decision

Use a Rust workspace:

- `crates/verity-core` — pure domain, dialogue engine, memory, calculator, text utilities. No OS or UI dependencies.
- `crates/verity-platform` — OS integration and 1C compatibility discovery.
- `crates/verity-storage` — versioned local persistence.
- `ui/` — Svelte frontend.
- `apps/desktop/` — Tauri shell and packaging.

1C remains in `src/1c/` as a preserved legacy reference and optional compatibility path. No 1C binaries are bundled.

## Consequences

- The core can be unit-tested without a GUI or licensed platform.
- UI work can proceed independently of the dialogue engine.
- Tauri bundles use OS webviews; Windows includes WebView2 handling through official Tauri mechanisms.
- macOS requires signing/notarization credentials before release claims.
- No external LLM, cloud inference, telemetry or network-based generation.
