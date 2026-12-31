# Owner handoff — VERITY ALISA 0.2.0 Preview (blocked)

**Repository:** `D:\Windows-Lib\1C\Verity_alisa`, branch `main`, `HEAD == origin/main == 0cbca6d`, 0 tags, no GitHub Release or asset upload. 88 pre-existing dirty/untracked files preserved. `dist/VERITY-ALISA-AI-v0.1.3-preview-source.zip` unchanged (SHA-256 `8b1f5dc7d7ff5a73a0b104e4b7687bbeb776a7239e9e04747814326cfbb04815`).

## Current technical evidence
- Configuration: `LoadConfigFromFiles`, `CheckConfig`, `UpdateDBCfg` exit 0.
- Non-GUI regression (no foreground tests launched; CS2 focus guard `caa3adb` intact): static 58/58, BSL 54/54, Stage 059 COM 43/43, Stage 060 COM 8/8, Stage 061 COM 17/17 — all PASS.
- Stage 061 commit `0cbca6d` repaired 28 double-encoded RU/UA factory literals and added localization + character-variation tests.
- **Stale candidate archive:** `dist/VERITY-ALISA-AI-v0.2.0-preview-source.zip` SHA-256 `7503b4371ac09efc83cadbf63db26bb308133193e17cafac2769baaf94cc99ab` was built from commit `0cc9871` and **does not match current source** (`0cbca6d`). Previous 26/26 package verification, 22/22 installer lifecycle and 6/6 artwork-free checks apply only to that archived build. **Do not publish this checksum.**

## Exact decisions needed (fill in `reports/STAGE_058_OWNER_APPROVAL.md`, Stage 062 form; currently 0 selected / 37 unselected)
- **A. Code license and authority:** choose `MIT` / `Apache-2.0` / `GPL-3.0` / `Proprietary / all-rights-reserved` / Defer; provide exact copyright holder line(s), terms and authority confirmation covering first-party code (including experimental Rust/Tauri prototype). Selecting a license changes package files → new build/checksum required.
- **B. Artwork and icons:** confirm documented redistribution rights per asset group/channel, OR confirm permanent artwork-free public distribution and disposition of existing repository art (including new v0.3.0 mascot `assets/verity_expressions/v0.3.0/` provenance, terms UNRESOLVED), OR defer to licensed replacements later.
- **C. Project name and branding:** provide ownership/authority evidence, trademark/parody clearance or written risk acceptance, permitted public-use scope (repository / archive / running UI / promo), and decision on `POWERED BY 1C ? DEEPSEEK ? KIMI` wording.
- **D. Explicit 0.2.0 Preview authorization:** authorize (or refuse/defer) publishing after a freshly rebuilt/re-verified archive from the owner-authorized commit; provide owner name/role, date, scope/exclusions and signature/record. Current stale checksum `7503b437…` is **not** authorized or valid.
- **E. Environmental acceptance:** clean-machine gate M7 (provide isolated clean Windows + licensed 1C 8.3.27.x, written resolution, or defer); second authenticated 1C user isolation (provision + authorize run, or accept disclosed single-user Preview limitation); genuine 1C license activation (license through supported channels, or acknowledge user-supplied licensed platform disclosure); real default Desktop shortcut (provide disposable interactive profile, or accept disclosed limitation).

## Next action after owner responds
1. Verify written A–E decisions and explicit authorization in `reports/STAGE_058_OWNER_APPROVAL.md`; confirm no option was inferred.
2. Only if authorized: rebuild a fresh `0.2.0-preview` source package from the authorized commit, run `Verify-PublicSourcePackage.ps1`, `Invoke-InstallerLifecycleTests.ps1`, artwork-free runtime check and non-GUI regression; record the new SHA-256 and seek explicit checksum authorization if required.
3. Publish only after all mandatory gates and explicit authorization are recorded. Until then: **DO NOT PUBLISH**.
