# Third-Party Notices

This file summarizes third-party components referenced by VERITY ALISA AI source and build metadata. It is **not** a project license and does not grant rights to VERITY ALISA AI code or artwork. The project itself currently has no license (see `docs/DISTRIBUTION.md`).

## 1. 1C:Enterprise platform

VERITY ALISA AI runs on the user's own licensed 1C:Enterprise 8.3.27.x platform. No 1C:Enterprise binaries, installers, libraries, documentation or license files are included in this package. 1C:Enterprise is a product of 1C and is governed by the user's own 1C license agreement. This project is independent and is not endorsed by 1C.

## 2. Rust workspace dependencies

Resolved versions are recorded in `Cargo.lock` (379 package entries at the Stage 053 audit). Direct dependencies declared by workspace manifests:

| Component | Declared / resolved | License(s) declared by package metadata |
|---|---|---|
| `serde` | 1.0.230 | MIT OR Apache-2.0 |
| `tauri` | 2.x (resolved 2.13.1) | Apache-2.0 OR MIT |
| `tauri-build` | 2.x (resolved 2.8.1) | Apache-2.0 OR MIT |

The resolved transitive dependency inventory spans permissive and conditional licenses (MIT, Apache-2.0, Unicode-3.0, Zlib, BSD, MPL-2.0, ISC, Unlicense, CC0 and combinations). A complete transitive notice bundle was not generated at Stage 053. Before distributing compiled Rust/Tauri binaries, regenerate the complete dependency license inventory from `Cargo.lock`, include required license texts/attributions and satisfy any source-offer or notice conditions.

## 3. JavaScript / Tauri UI dependencies

Resolved versions are recorded in `pnpm-lock.yaml` and `ui/pnpm-lock.yaml`. Direct UI manifest entries and installed package metadata observed during audit:

| Component | Declared / installed | License declared by package metadata |
|---|---|---|
| `@tauri-apps/api` | `^2.9.0` / 2.13.0 | Apache-2.0 OR MIT |
| `@tauri-apps/cli` | `^2.13.0` / 2.13.0 | Apache-2.0 OR MIT |
| `@sveltejs/vite-plugin-svelte` | `^6.2.1` / 6.2.4 | MIT |
| `svelte` | `^5.39.6` / 5.60.2 | MIT |
| `svelte-check` | `^4.3.3` / 4.8.0 | MIT |
| `typescript` | `^5.9.3` / 5.9.3 | Apache-2.0 |
| `vite` | `^7.1.7` / 7.3.8 | MIT |

Transitive UI dependencies are recorded in the lockfiles. Confirm exact notices against the lockfile versions before distributing any compiled UI/desktop artifact. Package names and licenses belong to their respective authors.

## 4. Artwork, icons and brand materials

Mascot, expression, contact-sheet, screenshot and icon assets are **not included** in the public source package. Their provenance and redistribution rights are unresolved pending human/legal review (see `reports/PUBLIC_DISTRIBUTION_AUDIT.md` and `reports/ASSET_REGISTER.md`). No third-party or replacement artwork is bundled. Name/brand references do not imply affiliation or endorsement.

## 5. No bundled third-party source or binaries

This source-only package contains no vendored third-party source trees, stock 1C platform/installer payloads, model weights, API keys or provider binaries. Build tools fetch dependencies according to the lockfiles only when a developer chooses to build the experimental desktop shell.
