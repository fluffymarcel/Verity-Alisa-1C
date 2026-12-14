# 1C Installation Profiles (Stage 042)

## MSI feature audit (read-only, verified)

The original `1CEnterprise 8 (x86-64).msi` exposes 331 features. Relevant top-level features:

- `FileVersion` — 1C:Enterprise 8 (thick client / Designer host).
- `MCFileVersion` — file infobase components.
- `MCVersion` — thin client with managed client file-IB components.
- `MCWFileVersion` — thin client.
- `Advanced` — Designer / development tools.
- `AdminFunc`, `AdmUpdate` — administrative functions.
- `CSServer`, `CSClient`, `DepotServer`, `WebServices`, `Convertor` — server/repository/conversion tools.
- `Languages` with `RU` (Russian) and `UK` (Ukrainian) among many language features.

VERITY runtime uses the genuine stock client and file infobase components. The Russian and Ukrainian language features are required for the intended UI. Designer/Administration are needed only for maintenance.

## Profiles

**VERITY Runtime (default):** original stock installer with client/file-IB components and RU/UK languages; VERITY configuration, expression assets, desktop shortcut, logs. No Designer/admin tools are deployed beyond what the original installer installs.

**VERITY Development / Maintenance:** adds `Advanced`, `AdminFunc`/`AdmUpdate` and supported administration utilities. Can be added later without removing the runtime.

**Important:** MSIs CAB payload is shared across features. Omitting features was **not proven safe**, and the original MSI/CAB are never modified. The private bundle therefore keeps the complete original distribution as the recovery source in both profiles. Measured package saving: 0 MB — no critical component omitted.

No stock executables, DLLs or licensing mechanisms are modified.
