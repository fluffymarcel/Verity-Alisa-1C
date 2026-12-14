# VERITY ALISA AI — B2B SaaS Roadmap

The B2B SaaS domain model is foundational from Phase 0. A local test tenant may be used for early manual development, but architecture and authorization must be tenant-aware from the beginning. Execute one prompt at a time.

## Progress snapshot - 2026-12-07

- Phase 0 / Prompt 001: completed. Starter package integrated, repository safeguards and evidence reports created.
- Prompt 002 architecture gate: ADR-002 accepted; intended platform baseline is 1C:Enterprise 8.3.27.1859. Thin Client registration is verified; full Designer development components and a supported installation path are not. EDT 2025.2.6 is version-compatible with baseline 8.3.27.1859 but is not installed in the checked locations. EDT 2026.1/2026.2 require newer 8.3.27 builds.
- Native 1C Chat Persistence Vertical Slice: design completed in `docs/CHAT_VERTICAL_SLICE.md` (native UI mapping, persistence plan, server-side authorization, privacy rules and manual acceptance criteria). Implementation remains blocked by the same development-tool gate; no metadata or BSL was created.
- Phase 4 personality design: completed in `docs/PERSONALITY_ENGINE.md` (five presets, control precedence, layered prompt assembly, serious-mode rules, token budget and manual acceptance). Design only; implementation stays in Phase 10.
- Phase 2/3 B2B domain and tenant architecture: consolidated in `docs/B2B_DOMAIN_ARCHITECTURE.md` (entity catalogue, ownership and authorization matrices, lifecycles, settings inheritance, provider/financial boundaries, audit and retention, native 1C mapping, dependency ordering). Design only; implementation remains blocked by the development-tool gate and the open decisions below.
- Phase 6 provider gateway contract: designed in `docs/PROVIDER_GATEWAY_CONTRACT.md` (adapter boundary, normalized request/response schemas, error taxonomy, capability model, request lifecycle, credential and usage boundaries, 1C mapping, manual acceptance). Design only; no BSL or provider call.
- Phase 7 DeepSeek adapter design: documented in `docs/DEEPSEEK_ADAPTER_DESIGN.md` (Chat Completions versus Responses API, verified endpoint/auth/request/response/usage mapping, model and capability snapshot, error and retry mapping, security boundaries, 1C requirements, manual acceptance). Research snapshot 2026-12-04; no BSL or provider call.
- Phase 11 AI Artifact Studio: designed in `docs/AI_ARTIFACT_STUDIO.md` (artifact lifecycle, type allow-list, authorized conversation derivation, preview/copy/export/rename/versioning/deletion, permissions, safety limits, native 1C mapping, provider-neutral Refine path, manual acceptance). Design only; free-first, no billing or provider call. Open decisions `ART-001`–`ART-007`.
- Phase 12 user memory: designed in `docs/USER_MEMORY_DESIGN.md` (memory item lifecycle, conversation-versus-memory separation, layered consent and first-use explanation, proposal-only capture, inspect/edit/approve/reject/delete/clear-all, categories and provenance, user/workspace/organization ownership, sensitive exclusions, deterministic retrieval and token budget, expiry and retention, policy interaction, prompt-injection controls, export/deletion/recovery/audit, native 1C mapping, manual acceptance). Design only; free-first, no billing or provider call. Open decisions `MEM-001`–`MEM-010`.
- Phase 12.5 safe tools: designed in `docs/SAFE_TOOLS_DESIGN.md` (allow-listed catalogue, neutral proposal/decision/execution model, three action classes and confirmation matrix, per-tool schemas and permissions, prompt-injection and replay controls, loop and resource caps, provider-neutral translation, local DEMO path, native 1C mapping, failure, audit and manual acceptance). Design only; free-first, no tool execution, no provider call. Open decisions `TOOL-001`–`TOOL-010`.
- Free-first usage governance: designed in `docs/FREE_FIRST_USAGE_GOVERNANCE.md` (three separated quota systems, dated provider quota evidence and unknown handling, layered effective limits, concurrency reservations, fair scheduling, bounded queues, cooldown, cost-free failure behavior, DEMO fallback, native 1C mapping, manual acceptance). Design only, no monetization and no provider call. Open decisions `FU-001`–`FU-010`.
- Phase 13 safety, consent and privacy: designed in `docs/SAFETY_CONSENT_PRIVACY_ARCHITECTURE.md` (policy hierarchy and precedence, versioned acceptance, one consent register, provider disclosure workflow, age and feature eligibility, ten-stage safety pipeline, reporting, moderation, appeals, export and deletion semantics, retention and backup boundaries, native 1C mapping, manual acceptance). Design only; legal drafts remain drafts. Open decisions `SAFE-001`–`SAFE-010`.
- Conversation context and token budget: designed in `docs/CONVERSATION_CONTEXT_DESIGN.md` (deterministic assembly order with trust boundaries, rolling whole-turn window, summary lifecycle with coverage and staleness, token budget allocation and eviction, free-first summarization, persistence and native 1C mapping, failure recovery, manual acceptance). Design only; local summarization is the default, so no provider request is spent in the background. Open decisions `CTX-001`–`CTX-008`.
- `CTX-001`–`CTX-008` accepted on 2026-12-06 and applied: local extractive summaries by default, local-only opt-in automatic summarization, token-budget-first window, conservative versioned per-model estimator, orthogonal message and run states, digest-plus-coverage staleness, no persistent prompt cache, and draft-until-approved provider summaries. Message persistence (`Stored`/`SoftDeleted`/`Purged`) is now separate from `GenerationRun` lifecycle.
- Phase 14 onboarding: designed in `docs/ORGANIZATION_ONBOARDING_DESIGN.md` (organization creation and initial Owner, derived first-run checklist, invitation lifecycle with hashed single-use tokens, membership and role lifecycle, explicit workspace grants, ownership transfer and last-Owner protection, closure handoff, empty and abandoned states, error catalogue, audit, native mapping, manual acceptance). `TEN-001` resolved as explicit `WorkspaceGrants`. Design only; no email delivery, credential storage or provider call. Open decisions `ONB-001`–`ONB-008`.
- Accessibility, localization and error UX: designed in `docs/ACCESSIBILITY_LOCALIZATION_ERROR_UX.md` (mandatory and optional accessibility requirements, keyboard and focus model, announcement and scaling rules, Calm/Reduced Motion/Serious separation, separate UI and content locales with fail-closed consent, stable translation keys and catalog versioning, one shared error presentation record with nine classes, domain mappings that reuse the gateway, onboarding, quota and safety codes, nine reusable component contracts, native mapping, manual acceptance). Design only; no resource, form, BSL or external call. Open decisions `UX-001`–`UX-010`.
- Conversation history and in-tenant search: designed in `docs/CONVERSATION_HISTORY_SEARCH_DESIGN.md` (conversation list and workspace navigation, stable ordering and keyset pagination, title/preview boundaries, rename/archive/restore and soft-delete, deterministic lexical search with a candidate-only index, explicit workspace grant intersection, visibility behavior under unresolved `VIS-001`/`VIS-002`, `CTX-005` message states, summary exclusion, bounded queries, accessibility, audit and native mapping). Design only; no index, no external search service and no provider call. Open decisions `SRC-001`–`SRC-009`; implementation is blocked by `VIS-001`/`VIS-002`.
- Canonical data model and metadata allocation registry: created in `docs/DATA_MODEL_METADATA_REGISTRY.md` (35 allocated entities, intentional `E17`/`E24`/`E37` gaps, `E39` proposed, `E40`+ reserved, 42 unallocated candidates, proposed native kinds and names, uniqueness/idempotency/sequence/lifecycle/concurrency conventions, relationship and cross-tenant integrity rules, open-decision impacts). Design only; no BSL, XML, metadata, form, index or database object. Open decision `DATA-004`.
- Data lifecycle, retention, purge and legal hold: designed in `docs/DATA_LIFECYCLE_RETENTION_DESIGN.md` (shared record-lifecycle vocabulary separated from operational state, entity lifecycle matrix across all allocated entities and material candidates, ten deletion flows with cascade/tombstone/detach/block/retain/evidence classes, retention ownership and eligibility, bounded idempotent purge and verification, legal-hold candidate with two-person authorization, export manifest and dependency order, tombstone precedence and backup-restore reconciliation, concurrency and cross-tenant isolation, native mapping, 80 manual acceptance criteria). No numeric period is defined; `RET-001` remains the sole owner of durations. Design only; no BSL, XML, metadata, form, job or database object. Open decisions `DATA-004`, proposed `DATA-005`.
- Authorization predicate matrix and tenant isolation: designed in `docs/AUTHORIZATION_PREDICATE_MATRIX.md` (verified count of 35 allocated entities, 1 proposed `E39`, 42 registry candidates and 2 lifecycle candidates = 80 logical records; `PurgeExecution` classified as an unallocated operational-state candidate; one server-side decision function with twelve inputs, six outputs and a fixed evaluation order; sixteen principal profiles; per-entity predicates for all 80 records; derived-record inheritance rules; seven conditional variants for `VIS-001`/`VIS-002`; fifteen special flows with reauthorization points; fifteen tenant-isolation threats; 132 manual isolation cases; native module mapping). Design only; no BSL, XML, metadata, role, form or database object. Open decisions `VIS-001`/`VIS-002`, `AUTH-001`, `SEC-001`; proposed `AUTH-002`-`AUTH-004`.
- `AUTH-001` identity, authentication and session dossier: prepared in `docs/IDENTITY_AUTHENTICATION_DECISION.md` (three identity alternatives and three authentication alternatives, platform versus application identity, four-layer identity model, six session states with revocation propagation, step-up for seven operation classes, identity-membership interaction, eleven identity threats, eleven unverified platform capabilities with fail-closed responses, eight separately approvable subquestions and 66 manual cases). Design only; no BSL, XML, metadata, role or form; no capability claimed verified. `AUTH-001` remains open.
- `AUTH-001` platform verification plan: prepared in `docs/AUTHENTICATION_PLATFORM_VERIFICATION_PLAN.md` (procedures `P1`-`P8` with hypotheses, security properties, environment and deployment mode, synthetic fixtures, step-by-step procedure, expected results, negative cases, evidence standards, failure interpretation, fail-closed behaviour and decision gates; disposable infobase, redaction and cleanup rules; pass/fail/inconclusive/blocked definitions). Plan only; no experiment, configuration, metadata or database action performed.
- Prompt-driven 1C development workflow: designed in `docs/VIBE_CODED_1C_WORKFLOW.md` (automated native 1C pipeline using 8.3.27.1859 Designer CLI, XML configuration export/import, database updates, enterprise launch, and prompt-driven BSL/metadata generation into `src/1c/` for local file-mode infobase `D:\1C-Infobases\VERITY-ALISA-DEV`). Design only; no tool execution without owner approval.
- Prompt 002 Native 1C Bootstrap: prepared in `src/1c/` (`Configuration.xml`, `ManagedApplication.xml`, `ManagedApplicationModule.bsl`, constants `AppTitle`, `BrandLockup`, `UIThemeMode`, `ReducedMotion`, subsystem `VerityCore`, and data processor `VerityShell` with `MainForm`), plus safe PowerShell synchronization script `tools/Sync-Verity1C.ps1`.
- Prompt 003 First Controlled Import Readiness: verified all generated XML metadata structures, namespaces, UUIDs, data processor child objects, subsystem content bindings, and safe BSL try/except startup guards in `ManagedApplicationModule.bsl`. Validated `tools/Sync-Verity1C.ps1` argument handling, path checks, version validation, and timestamped `.1CD` snapshot backup logic. Verified that synchronization must be performed against a disposable copy (e.g. `D:\1C-Infobases\VERITY-ALISA-DEV-DISPOSABLE`) rather than the original development base to ensure 100% original data safety.
- `AUTH-001` `P1`/`P2` authorization request: prepared in `docs/AUTHENTICATION_P1_P2_AUTHORIZATION_REQUEST.md` (exact authorised scope and explicit `P3`-`P8` exclusions, mandatory prerequisites `M1`-`M10` and optional conveniences, client/server 8.3.27.1859 test infobase, synthetic fixtures, licensing and operator/reviewer duties, `P1` and `P2` procedure summaries with substitution and rename cases, evidence and redaction rules, stop conditions, decision impact and an unsigned owner approval boundary). Request only; no approval granted, no environment created and no experiment run.
- Provider configuration boundary: designed in `docs/PROVIDER_CONNECTION_DESIGN.md` (seven separated concepts, provider and model catalogue, dated capability records with staleness, organization policy and workspace narrowing, deterministic effective resolution with no silent substitution, platform-managed shared capacity, future tenant-managed boundary, connection metadata where `Draft` is never usable, availability states, capacity disclosure, audit, onboarding integration, native mapping, implementation order). Design only; no credential, secret, API key or provider call. Open decisions `PCS-001`–`PCS-010`.
- Prompts 003–016: not started.

## Phase 0 — Environment and repository foundation

Audit Windows, Git, installed 1C platform/EDT, source paths and existing repo. Create reports and folders. Read-only system inspection; no install, build, tests or service operations.

## Phase 1 — Native 1C project bootstrap

Use 1C:Enterprise 8.3.27.1859 as the development baseline. Prefer the native Designer workflow if the full development components and a supported installation/workflow for that exact platform are verified. EDT 2025.2.6 is a compatible optional candidate (the 2025.2 minimum is 8.3.27.1805); verify its actual installation before use. Do not use newer EDT 2026.1/2026.2 with baseline 8.3.27.1859. Native Designer remains the preferred alternative when full `client_full` components are available. If prerequisites are absent, record the exact blocker and stop without installing, upgrading, creating an EDT project, or fabricating configuration metadata.

## Phase 2 — SaaS domain and tenant isolation design

Design organization, workspace, membership, roles, tenant context, data separation, support access and deployment patterns. Record unresolved choices before implementing tenant-owned objects. Consolidated model, ownership matrix, authorization matrix, lifecycles and 1C mapping: `docs/B2B_DOMAIN_ARCHITECTURE.md`. Entity identity and proposed metadata allocation: `docs/DATA_MODEL_METADATA_REGISTRY.md`. Deletion, retention, purge and legal hold: `docs/DATA_LIFECYCLE_RETENTION_DESIGN.md` (no numeric periods; `RET-001`). Server-side authorization and tenant isolation: `docs/AUTHORIZATION_PREDICATE_MATRIX.md` (`VIS-001`/`VIS-002` open).

## Phase 3 — Core 1C metadata foundation

Create only validated catalogs, registers and enums for organizations, workspaces, memberships, roles, policy versions, provider metadata and state. Verify metadata properties in installed EDT. Do not allocate metadata until the entity and storage decisions in `docs/DATA_MODEL_METADATA_REGISTRY.md` are reviewed.

## Phase 4 — VERITY ALISA AI shell and brainrot UX

Build the managed main form: yellow mascot, greeting, navigation, workspace switcher, admin surfaces, Full Brainrot/Balanced/Calm modes. Keep the mascot identity and access controls clear. Personality presets and prompt assembly are specified in `docs/PERSONALITY_ENGINE.md`; implementation is scheduled in Phase 10. The cross-cutting accessibility, localization and error-presentation contract is specified in `docs/ACCESSIBILITY_LOCALIZATION_ERROR_UX.md` and applies to every form in every later phase.

## Phase 5 — Tenant-safe chat and persistence

Create conversations/messages with tenant/workspace/owner scope, ordering, status, archive/delete/export and deduplication. First-slice design and manual acceptance: `docs/CHAT_VERTICAL_SLICE.md`. Message status semantics used by history selection (`Completed`, `Cancelled`, `Unknown`) are refined in `docs/CONVERSATION_CONTEXT_DESIGN.md` §3.2. History navigation, pagination and in-tenant search are designed in `docs/CONVERSATION_HISTORY_SEARCH_DESIGN.md`.

## Phase 6 — Provider gateway contract

Design normalized provider request/response/error/usage contract in BSL. Keep credentials server-side. No paid live requests. Contract: `docs/PROVIDER_GATEWAY_CONTRACT.md`. The tenant-facing configuration boundary — catalogue, capability records, organization policy, workspace defaults, effective resolution and connection metadata — is designed in `docs/PROVIDER_CONNECTION_DESIGN.md`.

## Phase 7 — DeepSeek adapter

Design and implement from current official DeepSeek docs. Verify endpoint, model ID, auth, usage fields, limits and cost metadata. First call only after explicit user approval.

Design complete: `docs/DEEPSEEK_ADAPTER_DESIGN.md` — Chat Completions chosen over Responses for the MVP, verified request/response/usage/error mapping, model and capability snapshot, open decisions `DS-001`–`DS-005`, `GW-007`, `GW-008`. Implementation remains blocked by `SEC-001`, platform HTTP verification and re-verification of the provider documentation.

## Phase 8 — Kimi adapter

Implement from current official Kimi API docs. Verify endpoint, models, auth, usage, context limits, SSE behavior and pricing. Do not assume all options match DeepSeek.

## Phase 9 — Usage, credits, quotas and budgets

Provider token ledger, price snapshots, Verity credit ledger, tenant quotas, budget alerts, spend caps, idempotency and admin reporting. The free-first product has no credits or billing; the operational quota, fairness, queue and cooldown design is in `docs/FREE_FIRST_USAGE_GOVERNANCE.md`.

## Phase 10 — Personality and mascot behavior

Implement the presets and controls specified in `docs/PERSONALITY_ENGINE.md`: Helper Friend, BRAINROT_MAX, Flirty Friend (adult-only/non-explicit), Corporate Slop and Uncanny Easter Egg (opt-in). Versioned prompt fragments, emoji and meme copy, serious-mode de-escalation, dismissible Clippy-like interruptions, no emotional manipulation. Sections 8.5 and 9 of the prompt (memory and conversation context), the rolling window and the token budget allocator are specified in `docs/CONVERSATION_CONTEXT_DESIGN.md`.

## Phase 11 — AI-generated artifacts

User-confirmed Markdown/TXT artifacts first. Add AI-generated image/document assets via approved providers only after cost, data and rights review. Store provenance. Artifact lifecycle, types, permissions, safety and native mapping: `docs/AI_ARTIFACT_STUDIO.md`.

## Phase 12 — User-controlled memory

Organization/user scoped memory, inspect/edit/delete/disable, retention, consent, and isolation. Never infer sensitive traits. Memory lifecycle, consent model, ownership and permissions, deterministic retrieval, prompt integration, sensitive exclusions, native mapping and manual acceptance: `docs/USER_MEMORY_DESIGN.md`.

## Phase 12.5 — Safe tools ("Ask Me Anything")

Allow-listed tool proposals with server-side authorization and explicit user confirmation. The model proposes; the trusted 1C layer validates, authorizes and executes. No arbitrary BSL, SQL, shell, file or network access. Catalogue, schemas, action classes, confirmation matrix, security controls and native mapping: `docs/SAFE_TOOLS_DESIGN.md`. Inserted as a sub-phase so Phases 13–16 keep their existing numbering. Design only; `CreateReminder` deferred.

## Phase 13 — Terms, privacy, consent and safety enforcement

Versioned acceptance, provider disclosures, age gate, adult-only features, user report/appeal, export/deletion, retention and B2B DPA. Legal review required. Consolidated policy hierarchy, consent, enforcement pipeline, moderation, appeals and deletion semantics: `docs/SAFETY_CONSENT_PRIVACY_ARCHITECTURE.md`.

## Phase 14 — B2B administration and customer API

Tenant admin, member invites, roles, workspace policies, hashed customer API keys, scopes, rotation, revocation, rate limiting and native 1C HTTP service. Public availability only after security review. The onboarding slice — organization creation, first-run checklist, invitation and membership lifecycle, workspace grants, ownership transfer and closure handoff — is designed in `docs/ORGANIZATION_ONBOARDING_DESIGN.md`; the customer API boundary remains separate.

## Phase 15 — Plans, billing and operations

Plan entitlements, subscriptions, credit purchases, invoices and payment adapter only after provider/jurisdiction/legal approval. Monitoring, backups, restore, incident response, support and rollback.

## Phase 16 — Controlled beta and release

Manual acceptance, tenant isolation evidence, privacy/legal review, provider contract review, cost and capacity limits, release notes, upgrade/rollback and support operations.

## Definition of done for every phase

- Scope and non-goals recorded.
- 1C platform/EDT versions recorded.
- Changed files and metadata listed.
- Manual verification evidence or explicit reason not verified.
- Security, privacy, accessibility, tenant and cost impacts recorded.
- Rollback path recorded.
- `reports/PROJECT_STATE.md` updated.
- Next prompt ID named but not started.


## v0.2.0 expression artwork — BLOCKED 2026-12-11

Twelve distinct Verity expression PNGs are required to complete dynamic mascot switching. All 12 image-generation jobs failed: "This model is from OpenCode API, which is billed from your balance. Your balance is empty." No credits were added and no provider/model was changed. The client-side PictureLib mapping and CheckConfig are already validated; only the artwork payloads remain. Production specification: docs/VERITY_EXPRESSION_ASSET_SPEC.md.

## v0.2.0 expression artwork - produced 2026-12-11

Twelve locally drawn, distinct expression PNGs are integrated into the existing CommonPicture resources. Static validation passes (CheckConfig 0, UpdateDBCfg 0). Visual runtime verification remains open because screen capture could not reliably target the thin client.

## Prompt 035.4 - chat interface restored 2026-12-12

MainForm now contains native chat controls and Send / Say something buttons bound to VerityVerityEngine. Load/CheckConfig/UpdateDBCfg all exit 0. End-to-end message send still requires manual GUI verification (automation could not inject text into the form attribute).

## Prompt 0359 - procedural character generator 2026-12-12

VerityVerityEngine now composes replies procedurally from RU/UK/EN fragments instead of retrieving full catalogue strings. Validation load/check/update all exit 0. Manual runtime acceptance pending.

## Prompt 03510 - grammar-aware generator (partial) 2026-12-12

Grammar-aware composition implemented and validated (load/check/update 0). Fresh BSL diagnostic corpus blocked by unstable thin-client window on active desktop; 036.0 held pending this outcome.

## GitHub publication baseline 2026-12-13

Pushed 10cf566 (artwork), 413ef20 (tools), 8756198 (workflow), 202aa3a (docs), e0f64b4 (Rust core). Rust tests/fmt/clippy clean. Desktop shell, Svelte UI and packages remain planned.

## Stage 037 - desktop shell and chat UI 2026-12-13

Windows Tauri+Svelte app builds and launches; NSIS installer produced. Manual acceptance pending. Portable ZIP/Linux/macOS/releases planned.

## Stage 038 - private 1C offline bundle 2026-12-13

Private ZIP installer bundle built from original stock distribution; no license bypass included. Clean-machine install and manual chat acceptance pending.

## Stage 039 - installer audit and runtime verification 2026-12-13

Corrected installer issues, rebuilt private ZIP, verified real 1C client startup and chat form. Manual GUI acceptance still pending.

## Stage 040 - bundle optimization 2026-12-14

Private ZIP reduced from 977.7 MB to 975.4 MB by removing duplicate artwork and a development-only master; stock installer untouched. Visual mascot fix applied but not visually verified.
