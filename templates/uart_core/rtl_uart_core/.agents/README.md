<!--
MIT License

Copyright (c) 2024 Rovshan Rustamov

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
-->

# RTL flow — Codex and Claude Code

Generic replacement of the previous RTL delegation infrastructure. Extract at the root of a reusable `rtl_*` IP or a system-integration RTL project. No enclosing directory and no installer. Preserve project source/docs/builds and user-specific settings outside this package. For a clean migration back up/remove the old `.agents/`, `.codex/`, root `AGENTS.md` and any previous workflow-owned `.claude/` and `CLAUDE.md`; do not delete unrelated local permissions or settings without preserving them. Start a fresh native Codex or Claude Code session from the project root so configuration is reloaded. The archive contains no project-specific RTL, VIP or CMake/profile changes.

## Architecture

```mermaid
flowchart TD
    O["Orchestrator<br/>Sol 6.2 High / Sonnet 5.5 High"]
    O --> M["Direct configured tooling<br/>Configure / compile / lint / simulate / regress"]
    O --> D["rtl_design<br/>Advanced only"]
    O --> R{"rtl_rework<br/>complexity and risk"}
    R --> RR["Regular rework<br/>routine and bounded"]
    R --> RA["Advanced rework<br/>complex / architectural"]
    RR -. "Early escalation via orchestrator" .-> RA
    O --> P["rtl_cdc_prepare<br/>Regular: tool reports and factual consolidation"]
    P --> F["Factual report only: complete"]
    P -->|"Engineering judgment requested, via orchestrator"| A["rtl_cdc_audit<br/>Advanced: read-only decisions"]
    O -->|"Current evidence already sufficient"| A
    A -. "Targeted new evidence via orchestrator" .-> P
    O --> I["rtl_infrastructure<br/>Regular only"]
    classDef coordinator fill:#283c60,color:#fff,stroke:#283c60;
    classDef regular fill:#244b40,color:#fff,stroke:#244b40;
    classDef advanced fill:#4d3963,color:#fff,stroke:#4d3963;
    class O,M coordinator;
    class RR,P,I regular;
    class D,RA,A advanced;
```

Two model tiers, five logical specialist roles, six native agent configurations per provider and one main orchestrator. Both providers share `AGENTS.md`, the common workflow skill and the role/engineering contracts. See `skills/rtl-workflow/references/delegation.md` for the exact routing table and native identifiers.

| Role | Tier | Codex model / effort | Claude Code model / effort |
|---|---|---|---|
| Orchestrator | Regular | gpt-6.2-sol / high | claude-sonnet-5-5 / high |
| rtl_design | Advanced | gpt-6.2-astra / max | claude-fable-5-2 / max |
| rtl_rework_regular | Regular | gpt-6.2-sol / high | claude-sonnet-5-5 / high |
| rtl_rework_advanced | Advanced | gpt-6.2-astra / max | claude-fable-5-2 / max |
| rtl_cdc_prepare | Regular | gpt-6.2-sol / high | claude-sonnet-5-5 / high |
| rtl_cdc_audit | Advanced | gpt-6.2-astra / max | claude-fable-5-2 / max |
| rtl_infrastructure | Regular | gpt-6.2-sol / high | claude-sonnet-5-5 / high |

One active specialist at a time; no concurrent writers or nested delegation. Codex uses the one-thread limit; Claude sets the native one-subagent limit and project rules prohibit overlap (including resumes). Main-thread mechanical execution does not need a worker. Do not force all Claude subagents to a single model or set global effort env overrides. Root model settings and per-agent assignments are explicit; higher-priority settings and client availability may override them. Start fresh and verify effective assignments in the client, e.g. Claude `/status` and `/tasks`. This package cannot guarantee provider model availability or runtime enforcement by an untested client version.

## What remains unchanged

- Authoritative design/coding guides; RTL/VIP trust boundary and opaque verification artifact.
- `SIM_ONLY` versus explicitly authorized `SIM_REPAIR_LOOP`; all six automatic repair gates, original terminal classifications and no arbitrary retry limit.
- Strict mechanical fast path and original `.agents/tools/rtl_sim_wait.sh` (no generic wall-clock timeout, silent liveness polling).
- REQ-N semantics, fixed existing report paths, CDC applicability rules and four CDC classifications; the advanced auditor remains read-only.
- Optional legacy RTL/VIP interop protocol is retained, inactive by default; no extra sandbox permission automatically granted.

## New or clarified behavior

- Regular/direct-advanced rework selection by architectural impact, uncertainty and risk; early escalation before a final classification; same shared contract and repair gate for both. Explicit diagnosis-only access never grants RTL edits.
- Regular `rtl_cdc_prepare` independently handles deep report analysis, comparisons and consolidated factual deliverables; advanced `rtl_cdc_audit` owns actual timing/CDC engineering decisions. `reports/report_timing.md` is a new fixed summary separate from `reports/report_cdc.md`, preserving the latter's original classification contract. Raw evidence remains accessible, with provenance. Only authorized correction tasks delegate exact constraint implementation to infrastructure or functional RTL changes to rework; the advanced auditor rechecks evidence.
- Regular-only `rtl_infrastructure` (full spelling); no advanced infrastructure configuration. The common CMake build/profile policy in `AGENTS.md` is mandatory for reusable IPs and system integration projects: use the standardized source/profile manifests, root configuration and locked shared infrastructure. Do not expand the script layout or bypass configured targets without explicit user approval.

## File map

- Root `AGENTS.md`: common authority and engineering rules; root `CLAUDE.md`: imports common policy and native adapter guidance.
- `.agents/skills/rtl-workflow/SKILL.md`: common orchestrator procedure; `references/delegation.md`, `timing-cdc.md`, `failure-rework.md`, `report-contracts.md`, `interop-protocol.md`, and `references/roles/`: shared contracts.
- `.codex/config.toml` and `.codex/agents/`: Codex model settings and six named agent adapters.
- `.claude/settings.json`, `.claude/agents/`, `.claude/skills/rtl-workflow/SKILL.md`: mirrored Claude Code settings, six agents and native skill adapter.
- `.agents/tools/rtl_sim_wait.sh`: preserved original simulation wrapper (executable).

Provider-specific adapters select models and tools, and read the same shared engineering role contracts instead of duplicating policies. Keep all project-specific names, interfaces, architecture and current progress in the project's own documentation/build files. A complete workflow distribution replaces obsolete workflow-owned definitions. For an incremental update, overlay only the supplied paths and preserve all other files.

Configuration references (for compatibility checks): https://learn.chatgpt.com/docs/agent-configuration/subagents ; https://learn.chatgpt.com/docs/config-file/config-reference ; https://code.claude.com/docs/en/sub-agents ; https://code.claude.com/docs/en/settings ; https://platform.claude.com/docs/en/models/overview . The model IDs for Astra/Fable follow the supplied EMScene configuration; Sol and Sonnet IDs also match the documented provider model IDs. Native client startup and real specialist invocation require the user's installed clients and account access.
