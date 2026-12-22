# Optional Artwork Pack Architecture

**Status: design and validator only. No artwork pack is produced or published.**

The public source archive remains artwork-free. This document defines a future owner-controlled path for installing artwork only after every included file has verified redistribution permission.

## Package layout

A future approved ZIP must contain no installer, executable, infobase or configuration replacement:

```text
VERITY-ALISA-artwork-v<version>.zip
├── manifest.json
├── SHA256SUMS.txt
└── payload/
    └── src/1c/CommonPictures/<Name>/Ext/Picture.xml
    └── src/1c/CommonPictures/<Name>/Ext/Picture/Picture.png
```

The validator expects exactly 13 CommonPicture objects, each with one `Picture.xml` and one `Picture.png` (26 payload files). `manifest.json` must include:

- `schema: 1`
- `packageType: "verity-artwork"`
- `rightsStatus: "VERIFIED"`
- non-empty `permissionEvidence` identifying the written permission/license record
- per-file `path`, `bytes` and lowercase SHA-256
- expected format/dimensions (`PNG`, 128×128) for each PNG

`SHA256SUMS.txt` must cover `manifest.json` and every payload file.

## Validation and installation rules

`tools/assets/Validate-OptionalAssetPack.ps1` validates a ZIP or extracted directory without changing a configuration or infobase. It rejects:

- missing/invalid manifest or checksums;
- rights status other than `VERIFIED` or missing permission evidence;
- path traversal, directory entries and unexpected files;
- missing/extra payload files;
- hash/size mismatch;
- invalid XML or PNG data;
- PNG dimensions other than 128×128.

A future installer integration must validate the pack completely in a temporary directory before copying anything. It must copy only the validated `payload/src/1c/CommonPictures/` tree, preserve existing configuration and infobase data, retain a backup when configuration changes, and fail closed without partial replacement. It must accept a local file path supplied by the user or owner-controlled distribution only; it must not download from unknown locations.

## Uninstall and rollback

Artwork installed by the user is separate from the public source package. Normal application uninstall must preserve user-provided artwork unless the user explicitly selects an asset removal option. If removal is explicitly selected, move the asset directory to a timestamped recoverable location before deletion. A failed installation must restore the previous asset directory and leave the infobase untouched.

No production installer hook is enabled in Stage 054 because rights are unresolved. The validator uses only repository artwork as documented safe fixtures during development; it does not authorize their redistribution.
