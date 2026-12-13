# ADR 0002 — Private 1C-primary offline deployment

Status: Accepted for private personal deployment. Date: 2026-12-13.

## Decision

The primary user application is **1C:Enterprise 8.3.27.1859** with VERITY ALISA AI loaded as a native configuration. Tauri/Svelte remains an optional prototype, not the production interface.

## Audit findings

- `D:\Windows-Lib\1C` already contains a complete stock Windows x64 distribution: `1CEnterprise 8 (x86-64).msi` (5.5 MB), `Data1.cab` (1,001,322,677 bytes), `setup.exe`, language `.mst` files, `Setup.ini` and `vc_redist.x64.exe` — about 980 MB total.
- Installed platform `install\8.3.27.1859\bin` contains stock `1cv8.exe`, `1cv8c.exe`, `1cv8s.exe` and full DLL set.
- Downloads contain eight x64 RAR distributions (800 MB–2.26 GB). The already-extracted distribution above is the preferred bundle source; no giant RAR extraction is needed.
- Supplied Mimo `techsys.dll` x64 hash equals the installed stock `techsys.dll` (`4C69CABCA52B776B…`). Replacement is unnecessary.
- Supplied Mimo instructions describe replacing `techsys.dll` and adding `hosts` redirects for 1C update/licensing endpoints. This is license-bypass guidance and is **excluded** from the bundle.

## Integration architecture

- Primary dialogue logic: existing native BSL `VerityVerityEngine` (already verified with `CheckConfig` 0). No Rust sidecar in the first private bundle: it would add process lifecycle and local-service attack surface without benefit, because the native engine already implements the character.
- Rust Core stays as a reusable prototype/reference (`crates/verity-core`); optional loopback sidecar integration is deferred and must be separately justified.
- Native form `DataProcessor.VerityShell.Form.MainForm` already contains Home page routing, chat bubbles, input, Send and Say Something, 12 expression CommonPictures and the VerityEngine seed fix. It is the production UI.
- Deployment: private ZIP installer containing the **original stock installer files unchanged**, the `src/1c` configuration, assets and documented install/uninstall scripts. It is a ZIP-based installer bundle, not a portable application: 1C requires machine installation (registry/components/services).

## Licensing

No activation is bundled or bypassed. The real platform license (hardware/software) must be supplied and activated by the user. Licensing status must be reported honestly.

## Security boundaries

No `techsys.dll` replacement, no `hosts` edits, no license spoofing, no bundled private distribution in GitHub, no internet dependency for normal operation.
