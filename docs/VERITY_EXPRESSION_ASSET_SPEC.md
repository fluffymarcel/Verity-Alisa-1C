# VERITY Expression Asset Production Specification (v0.2.0)

**Status: ARTWORK PRODUCED (locally drawn), runtime visual verification still open.** Twelve image-generation jobs previously failed because the OpenCode API balance is empty; the assets were instead drawn locally from a shared yellow-sphere master and integrated. See `assets/verity_expressions/v0.2.0/MANIFEST.md` for actual hashes — the "pending/BLOCKED" table below is the original production plan and is superseded by that manifest.

## Authoritative visual reference

- File: `src/1c/CommonPictures/VerityMascot/Ext/Picture/Picture.png`
- Observed: 1254×1254 PNG, 32-bit ARGB, transparent background.
- Character: glossy bright-yellow spherical smiley, near-circular silhouette filling the canvas.
- Face: two tall solid-black vertical oval eyes; oversized black-outlined grin with individually separated white teeth; small dark upturned mouth corners.
- Lighting: soft studio highlights upper-left and right, white sparkle glints; subtle texture on the yellow body.
- Camera: straight-on, no perspective tilt.

## Required expression set (12)

All images must keep the **same yellow sphere, silhouette, camera angle, lighting, texture, transparent background and face placement**. Only the facial expression changes. No text, captions, watermarks, extra characters or background scenery. Target: 512×512 RGBA PNG, optimized.

| ID | Asset | Expression |
|---|---|---|
| 01 | `VerityExpressionIdle` | Neutral friendly closed-mouth smile |
| 02 | `VerityExpressionHappy` | Huge cheerful open smile, bright eyes |
| 03 | `VerityExpressionSmug` | Self-satisfied sideways sigma smirk, one eyebrow raised |
| 04 | `VerityExpressionConfused` | Puzzled uneven eyes, crooked questioning mouth |
| 05 | `VerityExpressionSuspicious` | Narrowed eyes, mysterious knowing half-smile |
| 06 | `VerityExpressionOffended` | Dramatically offended, squinting eyes, exaggerated downturned mouth |
| 07 | `VerityExpressionEvilGrin` | Mischievous wide professional-troll grin, raised brows |
| 08 | `VerityExpressionWholesome` | Warm gentle affectionate smile, soft eyes |
| 09 | `VerityExpressionSleepy` | Half-closed sleepy eyes, small relaxed mouth |
| 10 | `VerityExpressionChaos` | Completely unhinged, mismatched wild eyes, jagged chaotic grin |
| 11 | `VerityExpressionGenius` | Ridiculously confident intellectual, raised chin, knowing grin |
| 12 | `VerityExpressionShocked` | Exaggerated surprise, wide round eyes, open mouth |

## Target paths

`src/1c/CommonPictures/VerityExpression<Name>/Ext/Picture/Picture.png`

Existing UUIDs and `Picture.xml` references must be preserved; replace only the PNG payload.

## Production & QA procedure

1. Generate each image from the authoritative reference (style + subject reference, expression-only edit).
2. Resize/export to 512×512 RGBA PNG with transparency.
3. Verify 12 **distinct** SHA-256 hashes; reject any duplicates.
4. Build a 4×3 contact sheet and inspect character consistency, expression readability, body geometry, transparency and quality.
5. Copy payloads into the 12 existing CommonPicture directories; do not touch `VerityMascot`.
6. Load `src/1c`, run `CheckConfig`, `UpdateDBCfg`, then verify each state in the thin client via the existing client-side mapping `Items.MascotPicture.Picture = PictureLib.VerityExpression<State>`.

## Asset manifest (pending production)

| Asset ID | Target path | Dimensions | Status | SHA-256 |
|---|---|---|---|---|
| VerityExpressionIdle | `…/VerityExpressionIdle/Ext/Picture/Picture.png` | 512×512 target | BLOCKED | pending |
| VerityExpressionHappy | `…/VerityExpressionHappy/Ext/Picture/Picture.png` | 512×512 target | BLOCKED | pending |
| VerityExpressionSmug | `…/VerityExpressionSmug/Ext/Picture/Picture.png` | 512×512 target | BLOCKED | pending |
| VerityExpressionConfused | `…/VerityExpressionConfused/Ext/Picture/Picture.png` | 512×512 target | BLOCKED | pending |
| VerityExpressionSuspicious | `…/VerityExpressionSuspicious/Ext/Picture/Picture.png` | 512×512 target | BLOCKED | pending |
| VerityExpressionOffended | `…/VerityExpressionOffended/Ext/Picture/Picture.png` | 512×512 target | BLOCKED | pending |
| VerityExpressionEvilGrin | `…/VerityExpressionEvilGrin/Ext/Picture/Picture.png` | 512×512 target | BLOCKED | pending |
| VerityExpressionWholesome | `…/VerityExpressionWholesome/Ext/Picture/Picture.png` | 512×512 target | BLOCKED | pending |
| VerityExpressionSleepy | `…/VerityExpressionSleepy/Ext/Picture/Picture.png` | 512×512 target | BLOCKED | pending |
| VerityExpressionChaos | `…/VerityExpressionChaos/Ext/Picture/Picture.png` | 512×512 target | BLOCKED | pending |
| VerityExpressionGenius | `…/VerityExpressionGenius/Ext/Picture/Picture.png` | 512×512 target | BLOCKED | pending |
| VerityExpressionShocked | `…/VerityExpressionShocked/Ext/Picture/Picture.png` | 512×512 target | BLOCKED | pending |

**Current payload state:** all 12 existing PNGs remain byte-identical to the original mascot (1254×1254 ARGB, SHA-256 `5EABEF6B3A49…`), i.e. **1 unique image**.
