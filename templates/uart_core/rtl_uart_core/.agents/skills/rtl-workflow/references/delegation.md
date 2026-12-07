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

# Delegation and model routing — v1

This is the single shared routing policy. Read root `AGENTS.md` first. The provider adapters select the equivalent native named agent; they do not duplicate engineering policies.

## Native configurations

| Logical role | Codex agent | Claude Code agent | Tier |
|---|---|---|---|
| Orchestrator | Main thread | Main conversation | Regular/high |
| `rtl_design` | `rtl_design` | `rtl-design` | Advanced/max |
| `rtl_rework` | `rtl_rework_regular` | `rtl-rework-regular` | Regular/high |
| `rtl_rework` | `rtl_rework_advanced` | `rtl-rework-advanced` | Advanced/max |
| `rtl_cdc_prepare` | `rtl_cdc_prepare` | `rtl-cdc-prepare` | Regular/high |
| `rtl_cdc_audit` | `rtl_cdc_audit` | `rtl-cdc-audit` | Advanced/max |
| `rtl_infrastructure` | `rtl_infrastructure` | `rtl-infrastructure` | Regular/high |

Regular: `gpt-6.2-sol` / `claude-sonnet-5-5`, effort `high`. Advanced: `gpt-6.2-astra` / `claude-fable-5-2`, effort `max`. Use the named agent, not a built-in/default worker with guessed model settings. Do not start a regular or advanced agent merely to run a mechanical build or simulation. Do not override configured models/efforts or use a different provider unless expressly authorized. If an assigned tier is unavailable or substituted, disclose it and do not claim required specialist work has completed; continue independent authorized work where possible.

## Intent selection

| Request / required result | Routing |
|---|---|
| New/full RTL design, full implementation from spec | `rtl_design` |
| Existing RTL requested change | Appropriate `rtl_rework` tier, `PLANNED_CHANGE` |
| Configure, compile, lint, run configured simulation, regression | Orchestrator, no delegate |
| Simulation plus RTL repair | Orchestrator `SIM_REPAIR_LOOP`; route rework on FAIL only |
| Diagnose an existing failing simulation, no repair requested | Appropriate `rtl_rework` tier, `FAILURE_REWORK`, diagnosis-only |
| Repair an existing failing simulation | Appropriate `rtl_rework` tier, `FAILURE_REWORK`, explicit repair authorization and six-point gate |
| Change CMake, Tcl/Python/Bash scripts, profiles, source manifests, dependencies, tool configuration | `rtl_infrastructure` |
| Run STA/CDC, dig through existing timing reports, consolidate main timing issues, compare builds | `rtl_cdc_prepare` alone; deliver factual report |
| Analyze and propose best timing solutions; assess CDC safety, existing timing exceptions, root causes or architectural corrections | `rtl_cdc_prepare` if evidence is needed, followed by `rtl_cdc_audit` |
| Propose solutions to a previous valid evidence package | `rtl_cdc_audit` only; reuse evidence |
| Apply authorized timing constraints | `rtl_cdc_audit` owns decision; `rtl_infrastructure` applies exact authorized edits; `rtl_cdc_prepare` regenerates affected evidence; `rtl_cdc_audit` verifies |
| Apply authorized RTL CDC/timing corrections | `rtl_cdc_audit` specifies intent; appropriate `rtl_rework` implements; orchestrator validates; preparation/audit verify affected timing/CDC |

Report-only analysis can be a deep examination of large reports, not just a shallow summary. The dividing line is objective evidence vs engineering judgment. No automatic CDC/timing engineering audit after unrelated tasks. A direct structural audit can reuse existing sufficient source/clock evidence without a new tool run.

## Rework tier selection

Use regular directly for demonstrably bounded, well-defined, low-risk changes preserving the architecture, with an established or readily identifiable root cause and a clear validation path. Examples: signal/parameter renames, localized syntax/width/counter defects, debug outputs, simple configuration additions or exactly specified localized behavior changes.

Use advanced directly when the request/evidence indicates material architectural impact, unknown or ambiguous root cause, coupled module/FSM behavior, difficult intermittent failures, protocol/handshake/backpressure/ordering changes, clock/reset or crossing architecture, complex buffering/FIFO or substantial functional risk. A small diff can be high risk; size alone never determines the tier. If uncertainty is itself substantial, select advanced. Do not require an unsuccessful regular attempt first.

A user can explicitly select the regular or advanced rework tier for a task. This changes routing only, never the authority to change behavior or the six-point gate. If the user explicitly restricts work to regular only and escalation becomes necessary, report the need and stop rather than silently use advanced. Advanced-only design/audit and regular-only preparation/infrastructure retain their locked tiers unless the user explicitly revises the workflow.

### Early escalation

When a regular rework assignment turns out to require advanced reasoning, stop speculative edits and return `ROUTING_STATUS: ESCALATE_TO_ADVANCED` before issuing a terminal engineering classification. Reasons include uncertain root cause, newly discovered architectural impact or blast radius, multiple plausible remedies with different consequences, unexplained validation failure, or task exceeding original scope. This routing status is not a new failure classification and never authorizes a patch. Do not escalate merely to override an already established specification question, required user architecture decision, external test issue or tooling blocker; these remain terminal for the current repair loop.

Return the observed failing-run identity if applicable, user intent/access mode, exact requirement(s), gate findings, relevant files/symbols, current diff and ownership of any edits, attempted corrections, checks and results, unverified risks, evidence paths and a focused advanced question. Do not discard or revert unrelated edits. Do not leave a speculative patch applied; if the state contains a previously authorized patch, identify it and its validation state rather than pretending it passed. Escalation remains inside the same rework decision until a final classification is made. The orchestrator ends/suspends the regular worker before launching advanced; no concurrent writers. The advanced worker evaluates actual current state and evidence, independently checks all six gates before further failure-driven edits, and issues the final result. If a regular worker already returned a terminal classification, the existing terminal-stop policy applies; do not continue an automatic repair loop on that classification.

For `SIM_REPAIR_LOOP`, only an actual final `RTL_AUTO_REWORK_APPLIED` with a bounded applied correction triggers configured validation/rerun. A new FAIL is a new decision. No arbitrary retry cap and no unchanged-state retry loops.

## Handoff and completion

The orchestrator supplies repository root, exact user intent/mode and permissions (including diagnosis-only), selected tier/role, scope and allowed paths, authoritative docs and relevant selected delta, existing evidence/diff and expected result. Workers do not spawn delegates. They return concise current evidence, changed paths, actual checks and results, remaining issues and any owned live command. The orchestrator releases the worker slot before the next worker, retains disk evidence and resumes a previous specialist when supported and appropriate (same model/effort, evidence and scope). If resume is unavailable, use the same named agent with the compact handoff. For Codex, close inactive threads as needed to free its one-thread slot. No mandatory per-command journals.

For long-running operations, reuse handles; use native completion notifications or sensible waits. Follow the strict quiet simulation waiter contract in `AGENTS.md` for non-GUI simulation. Keep raw logs on disk, use focused reads, and do not repeat successful unchanged checks. On interruption preserve edits and evidence, inspect owned process state before rerunning, and stop only identified owned activity. A silent command is not necessarily hung. Do not bypass permissions, change account/provider or purchase credits.
