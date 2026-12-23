# VERITY ALISA AI

**Preview / experimental native 1C:Enterprise character companion.**

VERITY ALISA AI is an independent, parody-inspired character concept implemented as a native 1C:Enterprise configuration with BSL modules and a managed-form chat shell. It is a **native 1C companion, not a standalone replacement** for 1C:Enterprise or for a general-purpose AI assistant. No public GitHub Release has been published yet.

> **Publication status:** source-only package candidate `v0.1.3-preview` prepared for review; **not published**. The project has no code license yet and the mascot/expression/icon artwork has not passed redistribution-rights review. See [docs/DISTRIBUTION.md](docs/DISTRIBUTION.md).

## What is included in the public source package

- Native 1C:Enterprise configuration source in `src/1c/` with BSL conversation, persistence and COM-bridge modules.
- Native managed-form chat interface and local procedural dialogue generator.
- Source-only installer, uninstaller and license diagnostic scripts in `tools/install/`.
- Public build, installation, distribution and third-party documentation.
- Reproducible source-package build and verification tools in `tools/package/`.

**Deliberately not included:** stock 1C:Enterprise platform binaries/installers, private offline bundles, local infobases/logs, credentials, machine-specific files, and mascot/expression/icon artwork or other unverified third-party materials. No replacement artwork has been generated.

## Current capabilities

- Fully offline procedural dialogue generation using local BSL rules and bounded lexical fragments.
- Session-aware conversation memory, per-authenticated-user persistence, history navigation and persistent character preferences in the native 1C shell.
- Native managed-form chat window with Send and "Скажи ещё что-нибудь" actions.
- COM-callable BSL facade (`VerityBridge_*`) verified through `V83.COMConnector` for dialogue, persistence and session isolation tests.
- Native 1C configuration loads, validates and updates the database configuration in no-artwork mode.
- Documented installer lifecycle on disposable directories (fresh install, idempotent reinstall, upgrade backup, uninstall preservation, license diagnostic).

## Current limitations and known gaps

- The dialogue engine is deterministic and rule-based. It is **not** a neural network or large language model and has no semantic understanding.
- Mascot/expression/icon artwork is excluded from the public source package. The 1C configuration keeps `CommonPictures` metadata objects but no image payload; the shell runs with its normal text/controls and platform default icons. Expressions and mascot are not rendered in this package.
- Native GUI chat input is verified end-to-end in the project test environment (Stage 055-057 regression on Windows 11 with 1C:Enterprise 8.3.27.1859): real thin-client `Edit` and `Button` controls, verified-foreground Unicode keyboard input and keyboard Send activation, 5/5 message submissions, history updates and a 14/14 keyboard lifecycle test. The harness is environment-specific and does not replace per-machine acceptance testing.
- Clean-machine isolated install/uninstall, second authenticated 1C user isolation and genuine license activation remain BLOCKED owner/environment gates.
- No voice, microphone, audio or speech recognition.
- The Rust/Tauri desktop shell in `apps/desktop/` and `ui/` is experimental source only, not a published release and not buildable into an installer from this package while icon artwork is excluded. It is not a replacement for the native 1C companion.
- Provider integrations described in design documents are not part of this Preview runtime; the Preview does not call external LLM APIs.

## Requirements

- Windows x64.
- A locally installed and properly licensed **1C:Enterprise 8.3.27.x** platform with Designer and Thin Client, supplied by you from your own licensed 1C distribution.
- A local file-mode infobase directory (created automatically by `Install.ps1` if absent).
- At least 2 GB free space on the install target drive.

The public package never bundles, downloads, activates or bypasses the 1C platform or its licensing. You must have your own valid 1C license.

## Installation

Extract the public source package and run from its root:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\install\Install.ps1
```

The installer discovers a supported locally installed 1C 8.3.27.x platform from standard install locations/registered installations, or accepts `-PlatformExe <path-to-1cv8.exe>`. It deploys `src/1c/`, loads the configuration into a local file infobase, validates and updates the database configuration, and creates a desktop shortcut unless `-SkipShortcut` is used. Existing infobases are preserved.

See [INSTALL.md](INSTALL.md), [docs/INSTALLATION.md](docs/INSTALLATION.md) and [tools/install/README.md](tools/install/README.md). Manual Designer installation steps are also documented.

## Documentation

- [Installation guide](docs/INSTALLATION.md)
- [Building and verifying](docs/BUILDING.md)
- [Distribution status and rights gates](docs/DISTRIBUTION.md)
- [Preview release checklist](docs/PREVIEW_READINESS_CHECKLIST.md)
- [Optional artwork pack architecture](docs/OPTIONAL_ARTWORK_PACK.md)
- [Project license decision package](reports/PROJECT_LICENSE_DECISION.md)
- [Artwork rights register](reports/ARTWORK_RIGHTS_REGISTER.md)
- [Third-party notices](THIRD_PARTY_NOTICES.md)
- [Release notes (0.1.3-preview candidate)](docs/RELEASE_NOTES_0.1.3_PREVIEW.md)
- [Historical 0.1.2-preview notes](docs/RELEASE_NOTES_0.1.2_PREVIEW.md) · [historical 0.1.0-preview notes](docs/RELEASE_NOTES_0.1.0_PREVIEW.md)
- [Public distribution audit](reports/PUBLIC_DISTRIBUTION_AUDIT.md)
- [Roadmap](docs/ROADMAP.md)
- [Contributing](CONTRIBUTING.md) · [Security](SECURITY.md) · [Changelog](CHANGELOG.md)

## Defect reporting

Use the GitHub issue tracker: <https://github.com/fluffymarcel/Verity-Alisa-1C/issues>. Include the package version, Windows version, installed 1C platform version, exact command/steps, expected and actual result, and relevant `%TEMP%\verity-install-*.log` excerpts with personal data, credentials and license material removed. Do not post license files, activation data, API keys or private conversation contents.

## License

No project license has been selected or granted. The repository currently has no `LICENSE` file, and the absence of a license means no permission is granted to copy, modify or redistribute the project code or assets beyond rights provided by applicable law or GitHub's terms. The owner must choose and authorize an actual license before any public Release. See [docs/DISTRIBUTION.md](docs/DISTRIBUTION.md).
