# Building VERITY ALISA AI

## Current state

Only the pure Rust core is implemented. The desktop shell, Svelte UI and installers are planned but not built.

## Rust core

Requirements: Rust toolchain (cargo/rustc), no external crates used.

```
cargo test --workspace
```

This runs unit tests for intent detection, bounded session memory, safe arithmetic, text utilities and response composition.

## Not yet available

- `cargo tauri dev` — desktop shell not implemented.
- Windows NSIS/MSI/portable ZIP — not implemented.
- Linux packages and macOS DMG — not implemented.

See `docs/ADR/0001-standalone-desktop-architecture.md` and `docs/PLATFORM_MATRIX.md` before attempting packaging.
