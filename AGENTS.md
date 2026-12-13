# AGENTS.md — VERITY ALISA AI Project Rules

## Identity and product scope
- Product name everywhere: **VERITY ALISA AI**.
- Positioning everywhere: **B2B SaaS startup**.
- Official project lockup: `VERITY ALISA AI — B2B SAAS STARTUP`.
- Powered-by line: `POWERED BY 1C × DEEPSEEK × KIMI`.
- Preserve the bright-yellow spherical smiley with oval dark eyes and an oversized toothy grin as the central mascot. Never replace it with a robot, cat, or generic orb.
- Tone: Clippy-like, aggressively cheerful, childlike brainrot, glossy toy-like chaos, absurd microcopy and emoji overload. Keep essential controls clear; always provide Calm/Reduced Motion mode.
- This is an independent parody-inspired startup. Never imply a third-party affiliation, sponsorship or endorsement.

## Absolute 1C-only runtime rule
- Build the entire application on 1C:Enterprise: configuration metadata, managed forms, 1C web client, BSL, catalogs, documents, information registers, roles, scheduled jobs and native 1C HTTP services.
- No React, Next.js, Vue, Angular, Electron, Python, Node.js, PHP, Java application backend, separate frontend or microservices.
- DeepSeek and Moonshot Kimi are external model APIs called from server-side BSL. They do not change the 1C-only runtime rule.
- PowerShell is allowed only for local project setup, prompt management, inspection and developer workflow.

## B2B SaaS from day one
- Tenant isolation, organization/workspace ownership, memberships, roles, plan entitlements, quotas, usage ledger, provider connection ownership, audit, retention and support access are foundational.
- A single local infobase and developer account are acceptable development fixtures only. They do not permit a single-user or single-tenant product schema. Model organizations, memberships, roles, workspaces, tenant-owned settings, entitlements, quotas, usage, support audit and customer API keys as tenant-aware from the beginning.
- Resolve tenant scope from authenticated server-side membership; never trust a client-supplied tenant ID alone.
- No public multi-tenant pilot before a documented isolation design and security review.

## Source of truth
- Start with `docs/INDEX.md`.
- Read only the documents directly referenced by the active prompt, plus `reports/PROJECT_STATE.md` when available.
- If specifications conflict, record the issue in `reports/OPEN_DECISIONS.md`. Do not silently choose.

## 1C engineering
- Intended development baseline: 1C:Enterprise 8.3.27.1859. Do not require upgrading to 8.5.x or to proceed with the newest platform build.
- Prefer the native 1C Designer workflow when the full development components and an officially supported installation/workflow for the baseline are verified. A registered Thin Client alone is not Designer.
- 1C:EDT is optional. Official 1C release notes establish that EDT 2025.2 requires platform 8.3.27.1805 or newer, so baseline 8.3.27.1859 is version-compatible with EDT 2025.2. EDT 2025.2.6 is an optional IDE candidate, not an installed tool. Do not use EDT 2026.1/2026.2 with this baseline; their documented 8.3.27 requirements are newer. Verify software availability separately from version compatibility.
- Stop safely if required Designer components or a supported workflow are unavailable. Do not manually copy platform binaries or fabricate project/configuration metadata.
- Inspect actual installed 1C and 1C:EDT versions before selecting project format, metadata serialization or CLI commands.
- Verify syntax and capabilities using installed help and official 1C documentation. Never guess BSL methods or EDT flags.
- BSL is the only application programming language. Use managed forms and native 1C controls; no embedded HTML/JS frontend.
- Provider requests run on the 1C server. Never expose credentials to the client.
- Start with non-streaming provider calls. Claim SSE/streaming only after verification on the actual platform/deployment.
- Keep provider adapters separate behind one normalized gateway contract.
- Do not hardcode current model IDs/prices. Verify official model catalog, endpoint, usage fields, limits, region, retention and pricing at implementation time.
- Select secret storage only after verifying platform/deployment capabilities. Never place plaintext credentials in source, metadata exports, screenshots or logs.

## Security, privacy, inclusion and safety
- Enforce server-side authorization on every tenant-owned object, operation, artifact, export, API request, usage record and support action.
- Hash customer Verity API tokens at rest, show them once, and support scopes, rotation and revocation.
- Minimize data collection; do not log raw prompts/chat text by default.
- Disclose that user prompts/files may be sent to the selected LLM provider. Never promise provider retention/training behavior without current contract/account evidence.
- Initial beta target is adults 18+ because Flirty persona is planned. This is a proposal requiring legal review. Flirty mode is non-explicit and adult-only; no sexualization of minors, grooming, exploitation or underage sexual roleplay.
- Respect LGBTQ+ people and disabled people. No discrimination, hateful targeting, demeaning stereotypes, sensitive-trait inference/scoring or exclusion. Provide accessible controls and Reduced Motion.
- Do not design emotional dependency, guilt loops, or affection/paywall manipulation.
- Brainrot visuals must not flash/strobe or obscure safety, billing, navigation and chat controls.
- Treat model outputs as fallible; do not represent Verity as a licensed professional.
- Use OpenAI Usage Policies as a public safety benchmark only. Verity is not an OpenAI product; DeepSeek and Kimi policies/contracts must also be followed independently.

## Token and resource discipline
- Execute only the active prompt; never advance automatically.
- Prefer targeted reads, focused diffs and concise reports. Do not re-summarize the entire repo.
- One vertical slice and one provider at a time. Avoid unnecessary dependencies, large fixtures and repeated provider calls.
- Separate provider tokens, Verity billable credits, customer API quotas and costs. Never invent missing usage values.

## Standing user engineering preference
- Do not run automated tests, builds, linters, 1C Designer/EDT headless commands, database creation/upgrades, publication, service start/stop or paid provider calls unless the user explicitly authorizes the exact action.
- Do not install software, change PATH/registry/services, alter Windows settings, or modify installed 1C binaries without explicit approval.
- Never patch licensing, replace `techsys.dll`, bypass HASP or alter installed platform files.

## Communication and Workflow Rules

## Communicate all reviews, feedback, technical findings, recommendations, decisions, blockers, and next steps directly in the Codex conversation.

The user should not have to repeatedly open Markdown files, copy their contents, upload reports, or manually transfer information between documents and chat.

Rules:
1. Put the complete review and conclusions directly in the chat response.
2. Read repository files yourself whenever needed.
3. Do not create separate reports or Markdown files for routine feedback, reviews, or small findings.
4. Modify project documentation only when the task requires a durable change to the project's source of truth.
5. Do not ask the user to inspect files that you can inspect yourself.
6. Keep progress updates short and useful.
7. At task completion, provide:
   - What you found.
   - What you changed.
   - What remains blocked.
   - Your technical recommendation.
   - The exact next action.
8. Clearly distinguish verified facts from assumptions.
9. Commit and push validated work automatically according to the Mandatory GitHub Synchronization section below; never leave completed, validated changes unpublished locally.
10. Prefer completing safe repository work autonomously instead of giving the user manual file-management tasks.

The Codex conversation is the primary communication channel. Repository documentation is the project's source of truth, not a substitute for communicating with the user.

## Mandatory GitHub Synchronization

GitHub is the canonical development history of VERITY ALISA AI. Remote: `https://github.com/fluffymarcel/Verity-Alisa-1C.git`; default branch `main` with upstream `origin/main`.

1. After every meaningful completed and validated change, inspect the diff, update documentation, create a logical commit and immediately push it.
2. Do not accumulate completed changes locally for later publication.
3. Every commit must represent one coherent change. If a change set contains multiple independent concerns, split it into separate commits.
4. Use descriptive Conventional Commit messages with prefixes: `feat:`, `fix:`, `refactor:`, `docs:`, `assets:`, `test:`, `build:`, `ci:`.
5. After pushing, verify the remote branch contains the commit (for example `git log origin/main -1`).
6. Report the commit hash and push result in the task summary.
7. For a new feature branch, publish it with `git push -u origin HEAD` on first publication; use ordinary `git push` afterwards.
8. Never force-push, rewrite published history, change the default branch silently, or use `git reset --hard` / `git clean` / discard user work.
9. Before staging, inspect modified and untracked files; exclude credentials, local infobases, logs, temporary files and private configuration. Never stage the whole repository blindly.
10. Never commit broken, unvalidated intermediate work merely to maintain commit frequency.

## Completion report
Update `reports/PROJECT_STATE.md` after each prompt. Report objective, changed files, evidence, commands run/not run, decisions/blockers, security/privacy/cost impact, manual next action and exact next prompt ID. Do not start the next prompt.