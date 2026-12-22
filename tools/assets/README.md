# Optional artwork-pack validator

`Validate-OptionalAssetPack.ps1` validates a local ZIP or extracted package and makes no changes. It never downloads assets, updates a configuration or touches an infobase.

The expected future schema and rights policy are documented in `docs/OPTIONAL_ARTWORK_PACK.md`. The validator requires an exact 26-file payload (13 CommonPicture XML files and 13 128×128 PNGs), `manifest.json`, `SHA256SUMS.txt`, per-file SHA-256/size records, and `rightsStatus: VERIFIED` with written permission evidence. A valid test fixture only proves validator behavior; it does not clear repository artwork rights.

Example, once an owner-approved package exists:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\assets\Validate-OptionalAssetPack.ps1 `
  -PackagePath C:\path\to\owner-approved-artwork.zip
```

No approved artwork package is currently created or distributed. Normal uninstall preserves user-provided artwork; installation/removal integration remains disabled pending rights clearance.
