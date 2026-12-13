# Platform Matrix

Honest status — a platform is supported only after a real build, install and runtime test.

| Platform | Build target | Status | Notes |
|---|---|---|---|
| Windows x64 | NSIS setup + portable ZIP (+ optional MSI) | Planned; not built | Primary target. WebView2 handling via official Tauri mechanism. |
| Linux x86-64 | deb, rpm, AppImage | Planned; not built | Test only on named distributions; publish compatibility matrix after tests. |
| macOS | DMG | Feasibility only | Requires macOS runner, signing and notarization. No support claim without them. |
| 1C legacy compatibility | optional external runtime discovery | Planned | Windows registry/metadata + Linux package paths; never bundle 1C binaries. |

## Distribution rules

- Release assets live in GitHub Releases, not in the source tree.
- Each artifact has SHA-256 checksums.
- No public release before manual acceptance testing.
- Standalone mode must not require 1C, Python, Rust or Node.js installed by the user.
