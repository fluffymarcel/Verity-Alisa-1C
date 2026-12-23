# Platform Matrix

Honest status: a platform is supported only after a real build, install and runtime test.

| Platform | Component | Status | Notes |
|---|---|---|---|
| Windows x64 | Native 1C:Enterprise configuration and source-only installer | **Preview / experimental** | Primary verified target. Requires a locally installed and properly licensed 1C:Enterprise 8.3.27.x platform (Designer + Thin Client) supplied by the user. Verified on Windows 11 with 1C:Enterprise 8.3.27.1859 in the project test environment; per-machine acceptance testing is still required. |
| Linux / macOS | Native 1C configuration | Not verified | No install or runtime acceptance evidence. Do not claim support. |
| Windows / Linux / macOS | Experimental Rust/Tauri desktop shell (`apps/desktop/`, `ui/`) | Source only / not built | Not part of the verified 1C runtime, not released, and not buildable into an icon-complete installer while artwork is excluded. Complete third-party notices are not assembled for compiled binaries. |

## Distribution rules

- The Preview is distributed as a source-only ZIP archive, not compiled binaries.
- The package never bundles, downloads, activates or bypasses the 1C platform or its licensing.
- Release assets would live in GitHub Releases with SHA-256 checksums, not in the source tree; no release has been published.
- No public release before mandatory owner rights decisions and acceptance gates are resolved.
- The native 1C Preview does not require Python, Rust or Node.js; those toolchains apply only to the optional experimental desktop shell.
