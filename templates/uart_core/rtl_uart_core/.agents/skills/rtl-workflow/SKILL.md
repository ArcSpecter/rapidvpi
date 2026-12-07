---
name: rtl-workflow
description: Coordinate reusable RTL design, tiered rework, deterministic simulation, explicit STA/CDC evidence and audit, and infrastructure engineering in rtl_* repositories.
---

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

# RTL workflow v1

Apply root `AGENTS.md` and the current provider's native adapter. The common engineering authority is the local `docs/design_guide.md` and `docs/rtl_design_guide.md`; reports are evidence. Keep sibling VIP projects outside inspection scope except for the published regression artifact interface in root `AGENTS.md`. The verification libraries remain opaque.

## Procedure

1. Resolve intent and allowed edits before discovery. For mechanical configure, compile, lint, simulation or regression, follow the fast path in root `AGENTS.md` directly as orchestrator. Run the configured target and use the quiet waiter for non-GUI runs. For multi-profile regression, read the generated `regression_summary.md` and report the outcome. On failure, inspect only the relevant affected logs. Execution alone grants no repair authority.
2. For engineering, read applicable authoritative docs and local evidence. Route according to [delegation.md](references/delegation.md). Use the native named agent with its assigned model/effort. The orchestrator alone delegates, one active specialist at a time. Pass precise scope, edit permissions, mode, relevant contracts and expected result.
3. For initial implementation, use advanced design. For planned/failure rework, choose the tier by uncertainty/risk, with direct advanced routing or early escalation as specified. Both tiers use the same [failure-rework.md](references/failure-rework.md) gate and classifications. A report/diagnosis-only request is not repair permission.
4. For `SIM_ONLY`, stop on PASS or FAIL. For explicitly authorized `SIM_REPAIR_LOOP`, route rework after actual FAIL; rerun only after an authorized gate-permitted patch. Each new FAIL requires fresh gate evidence. Honor terminal classifications; do not retry unchanged state. Use `.agents/tools/rtl_sim_wait.sh -- <configured command>` and retain its handle; no generic wall-clock timeout or progress-transcript polling.
5. For explicit timing/CDC requests, apply [timing-cdc.md](references/timing-cdc.md). Regular preparation independently completes report-only tasks. Advanced audit owns root causes, solutions, CDC safety and exact constraints, using existing valid evidence or requesting targeted evidence via the orchestrator. It is read-only. Authorized corrections are delegated and rechecked; no implicit implementation permission.
6. Route project infrastructure changes to regular `rtl_infrastructure`; normal execution remains with the orchestrator. Honor immutable shared dependency helpers and synchronized reusable source manifests. Apply any advanced-authorized timing constraint edit exactly, not as independent engineering judgment.
7. Inspect actual changes and run required configured affected validation. Use [report-contracts.md](references/report-contracts.md) for fixed latest-result reports, including optional REQ-N coverage. Honor read-only/no-file-write scope. Report actual results and any blockers. For explicitly requested optional coordinated operation only, use [interop-protocol.md](references/interop-protocol.md); standalone flow remains independent.

## Shared role contracts

- [rtl_design](references/roles/rtl_design.md)
- [rtl_rework](references/roles/rtl_rework.md) — shared by both tiers
- [rtl_cdc_prepare](references/roles/rtl_cdc_prepare.md)
- [rtl_cdc_audit](references/roles/rtl_cdc_audit.md)
- [rtl_infrastructure](references/roles/rtl_infrastructure.md)

Use root rules for engineering authority, REQ-N, scope, simulation quiet waiting, reports and completion. Provider-specific instructions are only adapters, not a second copy of the engineering policy.
