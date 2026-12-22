# Project License Decision Package

**Status: owner decision required. No license is selected or granted by this report.** This is an engineering comparison, not legal advice. It covers first-party source code only; artwork, trademarks, third-party components and 1C platform materials can have separate rights and terms.

## Current evidence

- Project repository has no `LICENSE`, `COPYING` or other project-wide license grant.
- Git authorship and file presence are not a substitute for an explicit grant or proof of ownership/authority.
- First-party BSL/configuration, installer/test scripts and documentation have no explicit public reuse permission identified in the audit.
- Artwork is tracked separately in `reports/ARTWORK_RIGHTS_REGISTER.md` and remains excluded/unverified. Any code license decision does not clear artwork or brand rights.
- `Cargo.lock` contains 379 package entries, including package metadata with permissive and conditional licenses. `THIRD_PARTY_NOTICES.md` records direct dependencies and incomplete transitive notice work for binaries.
- Declared direct Rust dependencies include serde (MIT OR Apache-2.0), Tauri and tauri-build (Apache-2.0 OR MIT). UI dependencies include MIT and Apache-2.0 packages. This is not a complete compatibility conclusion; exact resolved licenses and all transitive obligations must be audited for a chosen license and distribution form.

## Options

| Option | Permissions and obligations | Reuse / modification / redistribution | Fit and compatibility notes |
|---|---|---|---|
| **MIT** | Broad permission to use, copy, modify, merge, publish, distribute, sublicense and sell copies, subject to including copyright and permission notice. No express patent grant. | Permissive; downstream proprietary forks are possible if required notice is retained. | Commonly workable for source and a native 1C application if the owner has authority to grant rights. Must not imply that MIT covers third-party code, artwork, trademarks, or the user's 1C platform. Review dependency notices and any third-party source separately. |
| **Apache-2.0** | Permissive use/modification/distribution with license copy, notices of changes, preservation of NOTICE if present, and patent-license/termination provisions. Includes an express patent license from contributors subject to terms. | Permissive, including proprietary derivatives, while satisfying attribution/notice and patent provisions. | Can suit a source-based 1C app. Confirm that the owner can make required patent-related grants and that dependencies with other permissive/conditional terms remain properly noticed. No automatic artwork or trademark license beyond the license's limited terms. |
| **GPL-3.0** | Copyleft; distribution of covered modified/combined works generally requires GPL-3.0 licensing and corresponding source, notices and other conditions. Additional terms and anti-tivoization provisions apply in relevant contexts. | Allows use, modification and redistribution, but downstream distribution of covered derivatives must preserve GPL freedoms and obligations. | Could apply to BSL/configuration as source, but whether a particular 1C configuration combined with proprietary platform interfaces forms a covered combined work is a legal question, not assumed here. Review all dependencies and deployment packaging; do not claim compatibility without a complete license and linking/combination analysis. |
| **Proprietary / all-rights-reserved** | Owner retains rights and grants only specific permissions in a separate license/EULA; terms, scope, territory, duration, warranty/liability and redistribution rules need to be drafted. | Reuse/modification/redistribution only as expressly authorized; public source visibility itself grants no broad rights. | Can suit a native 1C product if the owner controls the code and drafts clear terms. Requires proof of ownership/authority and careful treatment of third-party dependencies and separately licensed platform materials. A proprietary code choice does not prevent publishing source text if the owner grants that specific access, but a release still needs a defined grant. |

## Dependency compatibility checklist

No option is declared compatible solely from the current inventory. Before the owner authorizes a choice:

1. Generate a complete resolved dependency/license inventory for Cargo and pnpm locks, including all transitive license texts and notices.
2. Check any selected project license against each dependency license and distribution method (source-only versus compiled binary); identify reciprocal/copyleft obligations and source-offer requirements.
3. Keep third-party components under their own licenses; do not relicense them as first-party code.
4. Review the 1C platform's separate user license and any APIs/docs included; the public source package must not redistribute platform payloads.
5. Keep artwork, character/brand/trademark and source-code permissions as distinct decisions.
6. Obtain qualified legal advice where GPL combination, trademark/parody, patent or commercial distribution questions are material.

## Owner decision (not preselected)

Owner: ______________________________  Date: ______________

Choose one or defer:

- [ ] MIT — authorize inclusion of the unmodified official MIT text and identify the correct copyright holder(s).
- [ ] Apache-2.0 — authorize official text, copyright holder(s), and required NOTICE/change-notice treatment.
- [ ] GPL-3.0 — authorize official text and confirm source/combination/dependency obligations after legal review.
- [ ] Proprietary/all-rights-reserved — provide owner-approved terms and specify exactly what public source/release use is permitted.
- [ ] Defer — no project code license grant; no downloadable public Release.

Additional scope/exclusions or required notices: ______________________________

This section records a decision only when completed by an authorized owner. Until then, the status remains **BLOCKED / no license granted**.
