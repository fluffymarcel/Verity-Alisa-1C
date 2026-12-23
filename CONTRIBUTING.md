# Contributing to VERITY ALISA AI

## Source conventions

- Canonical 1C source lives in `src/1c/`. Do not edit generated dumps or release archives.
- BSL uses tab indentation, UTF-8 text and English script variant.
- Keep client/server directives explicit (`&AtClient`, `&AtServer`). Never move secrets or credentials into forms.
- Preserve metadata UUIDs, the 12 `VerityExpression*` CommonPictures and the Home page work area.

## Workflow

1. Create a feature branch for substantial work (`feat/…`, `fix/…`, `docs/…`).
2. Make small, coherent changes; back up files before risky edits.
3. Validate the canonical configuration on `VERITY-ALISA-LOADTEST-003`:
   - `LoadConfigFromFiles`
   - `CheckConfig`
   - `UpdateDBCfg`
4. Run `pwsh tools/validate-repo.ps1` for static repository checks.
5. Use conventional commit messages, e.g. `feat(engine): improve procedural generation`.
6. Push only to the confirmed `origin` branch; never force-push.

## Reporting defects

Open a GitHub issue using the bug template. Include:

- Build/version and platform (1C:Enterprise 8.3.27.1859).
- Exact reproduction steps.
- Observed vs expected behavior.
- Error reports, with credentials and personal data removed.
- Screenshots from the actual thin client where relevant.

Never attach infobases, logs containing secrets, or API keys.

## Testing policy

- CI runs static checks only; GitHub-hosted runners cannot execute the licensed local 1C platform.
- Native configuration validation is performed locally against the user's licensed 1C platform.
- The verified native GUI keyboard-path harness under `tests/native/` may be used in a disposable environment; manual acceptance testing is still required per machine. Synthetic key injection is unreliable outside the verified foreground/session conditions.
- Do not claim runtime behavior that was not actually observed.
