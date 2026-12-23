# Artwork Rights Register — Stage 054

**Status:** artwork-free public distribution remains the only cleared technical path. Every artwork group below is `UNVERIFIED` or `EXCLUDED`; no permission is inferred from repository presence or prior use.

Permission to use an asset inside a local/private application is a separate question from permission to publish the original file in a public repository or redistribute it in a downloadable archive. No asset below is included in the Stage 054 public source archive.

## Inventory

| Group / files | Format and dimensions | SHA-256 | Known provenance / permission evidence | Public source | Downloadable redistribution | Status |
|---|---|---|---|---|---|---|
| `assets/generated/verity_mascot_master.png` | PNG, 1254×1254, 1,665,723 bytes | `5eabef6b3a490d0e79dbef07378e889d43e0ab848021c294ef1c1b46f6b3e603` | `assets/generated/manifest.csv` records OpenAI ImageGen and a project prompt. No signed/explicit redistribution grant or trademark/parody clearance found. | Not cleared; excluded | Not cleared; excluded | **UNVERIFIED / EXCLUDED** |
| `assets/verity_expressions/v0.2.0/{Idle,Happy,Smug,Confused,Suspicious,Offended,EvilGrin,Wholesome,Sleepy,Chaos,Genius,Shocked}.png` | PNG, 512×512; 12 files; manifest records bytes/hashes | Individual hashes are in `assets/verity_expressions/v0.2.0/MANIFEST.md` | Manifest says locally generated from a shared yellow-sphere master. No owner authorization, contributor assignment, source-file license or redistribution grant found. | Not cleared; excluded | Not cleared; excluded | **UNVERIFIED / EXCLUDED** |
| `assets/verity_expressions/v0.2.0/contact_sheet.png` | PNG, 1024×768, 171,830 bytes; SHA-256 `b5bff0a283704dd2cbcbfd130ebdff125dcbf9764a99b0f2feb115bd58a71b20` | Same expression manifest; no separate permission evidence | Not cleared; excluded | Not cleared; excluded | **UNVERIFIED / EXCLUDED** |
| `apps/desktop/icons/icon.png` | PNG, 256×256, 28,967 bytes; SHA-256 `68602375fbd76c58f94b0a602ee57b99d56da4821085da6daf383a1b25d72e6a` | Provenance/author/permission not documented | Not cleared; excluded | Not cleared; excluded | **UNVERIFIED / EXCLUDED** |
| `apps/desktop/icons/icon.ico` | ICO, 28,989 bytes; SHA-256 `76e306da9c9df8d9053f6f11cfa08c831da006e7f6b5b8bda50bec09f08b29df` | Provenance/author/permission not documented | Not cleared; excluded | Not cleared; excluded | **UNVERIFIED / EXCLUDED** |
| `src/1c/CommonPictures/VerityMascot/Ext/Picture/Picture.png` | PNG, 128×128, 12,446 bytes; SHA-256 `6f56c19a3f89601d28ce3ca3e27778863871e0ce3b2ff21631205e58aa32afce` | Derived/copy of mascot artwork; no separate permission | Excluded from public package | Excluded | **UNVERIFIED / EXCLUDED** |
| `src/1c/CommonPictures/VerityExpression*/Ext/Picture/Picture.png` (12) | PNG, 128×128; individual hashes are in repository manifests/static evidence | Downsampled expression payloads; no separate permission | Excluded from public package | Excluded | **UNVERIFIED / EXCLUDED** |
| `src/1c/CommonPictures/*/Ext/Picture.xml` and `Ext/Picture/*` layer | 13 metadata payload XML files + 14 image files, 27 files total | Per-file hashes available from Git/package manifests | Configuration payload generated from the above artwork; no separate license | Excluded from public package | Excluded | **EXCLUDED** |
| Runtime screenshots under `reports/runtime-verification/**` | PNG screenshots, 1150×596 in earlier stages; machine evidence | Per-file hashes in Git/evidence | Test captures, not product artwork; contain environment-specific UI evidence | Excluded from public package | Excluded | **EXCLUDED** |

> Stage 056 clarification: the ICO SHA-256 was independently recomputed as `76e306da9c9df8d9053f6f11cfa08c831da006e7f6b5b8bda50bec09f08b29df` and matches `apps/desktop/icons/icon.ico`, `assets/verity_expressions/verity.ico` and the local `tools/install/Assets/verity_expressions/verity.ico` copy. The earlier garbled footnote is superseded. Rights status remains **UNVERIFIED / EXCLUDED**; a hash is provenance evidence, not a permission grant.

## Rights decisions required

1. Identify the copyright holder(s) and obtain explicit permission covering public GitHub source publication and downloadable redistribution, or remove/keep the files excluded.
2. Separately review generated/reference artwork terms, trademark/character-name risk, parody/commercial use and third-party likeness/reference issues.
3. Record written permission evidence and exact scope in this register before marking any asset `VERIFIED`.
4. Do not use a future code license as proof of artwork permission. Artwork may require a different license or a proprietary permission grant.
5. Do not create an asset package or add artwork to the public archive until all included files are `VERIFIED`.

## Runtime policy

The artwork-free native configuration retains `CommonPictures` metadata but omits image payloads. The managed form now catches missing-picture errors during expression switching and shows a neutral native label, `VERITY · artwork not installed`, while preserving conversations, history, preferences and session behavior. No replacement artwork or unlicensed icon is generated or substituted.
