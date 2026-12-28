# VERITY Companion Expressions - v0.3.0 Provenance

- **Date:** 2026-12-24 (Stage 059, AI Content Studio mascot redesign)
- **Asset set:** friendly yellow spherical AI companion, exactly 12 expressions
- **Masters:** `assets/verity_expressions/v0.3.0/*.png`, 512x512 PNG, 32-bit ARGB, transparent background
- **Active 1C resources:** `src/1c/CommonPictures/VerityMood<Expression>/Ext/Picture/Picture.png`, 128x128 PNG
- **Default companion picture:** `src/1c/CommonPictures/VerityMascotCompanion` (Idle)

## Provenance

Produced for Stage 059 inside the VERITY ALISA repository. Masters are 512x512 PNG; active 1C CommonPicture resources are 128x128 PNG derived from the masters. The asset set was generated specifically for this redesign; no third-party stock artwork is known to be included. The exact generator tool/model trace was not recorded in the repository, so no external provenance claim is made.

Historical artwork remains preserved unchanged at `assets/verity_expressions/v0.2.0/`. Legacy `VerityExpression*` and `VerityMascot` pictures stay registered for stored data compatibility but are not referenced by active UI code paths. `VerityMascotCatalog` maps the historical expression names to the closest friendly expression.

## Terms status

**UNRESOLVED.** Redistribution rights for the artwork have not been verified or authorized. Owner decision **B (artwork/icon rights)** remains open. Public source packaging excludes artwork and icon binaries pending review. Do not publish, redistribute or relicense these assets until the owner records terms and authorization.

## Design prompt (recorded)

```text
Friendly yellow spherical AI companion for VERITY ALISA: warm golden gradient, one soft highlight, simple expressive dark eyes, small mouth, clean rounded vector-like style, centered, transparent background. Twelve expressions: Idle, Happy, Excited, Curious, Thinking, Confused, Smug, Laughing, Sleepy, Surprised, Mischievous, Sad. Cute and safe for work; no fangs, no claws, no weapons, no horror imagery, no unsettling details; consistent character identity across all twelve images.
```

## Safety and compliance

- Friendly yellow sphere; no fangs, no claws, no weapons, no horror imagery.
- 12 coherent expressions: Idle, Happy, Excited, Curious, Thinking, Confused, Smug, Laughing, Sleepy, Surprised, Mischievous, Sad.
- Artwork-free fallback: form picture dispatch is guarded; if a picture resource fails the native placeholder is shown and the app remains usable.

## Expression inventory and SHA-256

| Expression | Master (512x512) | Master SHA-256 | Active (128x128) | Active SHA-256 |
|---|---|---|---|---|
| Idle | `assets/verity_expressions/v0.3.0/Idle.png` | `9758916f8a6ce619734af2d7e0af60cd4ccb49b63d8b47e7c09a143981f05198` | `src/1c/CommonPictures/VerityMoodIdle/Ext/Picture/Picture.png` | `0b9c370a173b8748c9072247ed9533586cc6c062d2794a0b2a00d79c22daf354` |
| Happy | `assets/verity_expressions/v0.3.0/Happy.png` | `a431e57b3589d57270abfc473a5c347aa83b398734d768225d36d7898449413b` | `src/1c/CommonPictures/VerityMoodHappy/Ext/Picture/Picture.png` | `ce64ce9d1bcf71d893b6486681a3770564c791c736b5d1760fbecd3e7e33a222` |
| Excited | `assets/verity_expressions/v0.3.0/Excited.png` | `0b113426c06365af1a4b8e4606b73817d99ef705e2f2e812e025b9cb0eb776c9` | `src/1c/CommonPictures/VerityMoodExcited/Ext/Picture/Picture.png` | `cfdc06eb2862c3dad4e240c3e340525d57315c6fcc77fa1349362840964fbf75` |
| Curious | `assets/verity_expressions/v0.3.0/Curious.png` | `d09a36c81e835666cda3a8a6e54a946a3b1760ea07f1b13781bb56e20f263192` | `src/1c/CommonPictures/VerityMoodCurious/Ext/Picture/Picture.png` | `1073e443e3e7e8ddad3da5d07f306e0bdca1c4606779750e7f4325c42116b013` |
| Thinking | `assets/verity_expressions/v0.3.0/Thinking.png` | `70c75c050c1070a6d50a412c066e93601105c954cd28d750233fb92363e07ee3` | `src/1c/CommonPictures/VerityMoodThinking/Ext/Picture/Picture.png` | `5d41f361cac9758502e0369a0be129816d306fa8f63e899918b5129a74013c37` |
| Confused | `assets/verity_expressions/v0.3.0/Confused.png` | `33bfdd3ee48f884f04f67a50c7f4e1d99769fd5e72642237e046a2b4a56d752c` | `src/1c/CommonPictures/VerityMoodConfused/Ext/Picture/Picture.png` | `e85825e1f83b23d56f902b1eebdd1858d38332b93a4b2e272d37a6a22b7d677d` |
| Smug | `assets/verity_expressions/v0.3.0/Smug.png` | `273cd3ffb90ee9cec203b53086b18561c0ab3bd8c219c28734fd4c19dc5606ba` | `src/1c/CommonPictures/VerityMoodSmug/Ext/Picture/Picture.png` | `8fcf1ca0685a848633947f85954cea5224569800c01cf4a80cb16d50f3250561` |
| Laughing | `assets/verity_expressions/v0.3.0/Laughing.png` | `c373183fc33c48e88ec0ba977eeaddeb5620247a2f4026d8ea980af854beca54` | `src/1c/CommonPictures/VerityMoodLaughing/Ext/Picture/Picture.png` | `4b85dde13d8d0e73fa00391ecbab9a18ff060845642185ea3a433edfbb8b6c99` |
| Sleepy | `assets/verity_expressions/v0.3.0/Sleepy.png` | `744ed27328e7934f785c0c17749f1ca9bd3552322372606c062899907a22ebeb` | `src/1c/CommonPictures/VerityMoodSleepy/Ext/Picture/Picture.png` | `3742ffff6861d580e423fc885655e90d2454803d4901de5e094e2a27c844e983` |
| Surprised | `assets/verity_expressions/v0.3.0/Surprised.png` | `28e57cb0b8bd47b8199ff898946b2b3516d80bc0f00a679696326dbfd6b1ccd3` | `src/1c/CommonPictures/VerityMoodSurprised/Ext/Picture/Picture.png` | `c292aa12a1792004afd5a08ceec09dff2e26f8902e11e7756b35191ec9a1bf50` |
| Mischievous | `assets/verity_expressions/v0.3.0/Mischievous.png` | `49f055a2ab8fd04fb244e1820e1ff80cc3f7460f9695e057d0cb0a9cd55f7b9b` | `src/1c/CommonPictures/VerityMoodMischievous/Ext/Picture/Picture.png` | `f5e497e518cb9cc3e50660625a55a2d09f8e5d842519094ba7b9f51941741ad9` |
| Sad | `assets/verity_expressions/v0.3.0/Sad.png` | `378e781ab8864466d0f53b779c6894e6649690dc0b809539d6df438f90393e82` | `src/1c/CommonPictures/VerityMoodSad/Ext/Picture/Picture.png` | `71e570565be5ebd1ae84635b92951ee0e483ef8595f96b573176dae63ec3c1a9` |

Machine-readable copy: `manifest.json` (schemaVersion 2).
