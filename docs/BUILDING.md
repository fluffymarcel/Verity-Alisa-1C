# Building VERITY ALISA AI

## Prerequisites

- Rust toolchain (cargo/rustc), Node.js with pnpm, Windows x64 with WebView2 Runtime.
- No 1C installation is required by the standalone desktop application.

## Development

```
cd ui
pnpm install --allow-build=esbuild
pnpm check
pnpm build
cd ..
cargo test --workspace
cargo fmt --all -- --check
cargo clippy --workspace --all-targets -- -D warnings
```

## Windows release

From `apps/desktop`:

```
..\..\ui\node_modules\.bin\tauri.cmd build
```

Artifacts:

- `target/release/verity-desktop.exe` (portable executable; app data location is OS-specific).
- `target/release/bundle/nsis/VERITY ALISA AI_0.1.0_x64-setup.exe` (NSIS installer).

Verified 2026-12-13: installer 2,686,088 bytes, SHA-256 `4CBF7AB3B1E319469AEB8B5C22A35C6B1B22D499100E3603743498B9D21B9811`; release exe launched with window title `VERITY ALISA AI` and responded.

## Not yet available

- Portable ZIP distribution, MSI, Linux packages, macOS DMG, GitHub Release automation.
