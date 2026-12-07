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

# Delegation and engineering role contract

The root `AGENTS.md` and shared `SKILL.md` are normative. This reference is common to both providers. All work remains in the current VIP repository; no sibling RTL access, simulation, automatic model escalation or unrelated edits.

## Routing

| Role | Codex native name | Claude native name | Model/effort |
| --- | --- | --- | --- |
| Orchestrator | main session | main session | `gpt-6.2-sol` / `claude-sonnet-5-5`, high |
| VIP engineering | `vip_engineering` | `vip-engineering` | `gpt-6.2-sol` / `claude-sonnet-5-5`, high |

The orchestrator alone starts the named native specialist, without overriding model or effort. Do not use a generic agent or launch either provider from the other provider's shell. No parallel or nested work; do not inherit/fork the main conversation instead of using a fresh worker for a new testcase. Use one worker for a single testcase or one explicitly bounded shared-support assignment (including standalone engineering diagnosis). A compile correction belongs to the current assignment. A resumed worker must have the same scope/model/effort. Release or close the previous worker slot before spawning another. Keep local repository state; never revert unrelated or earlier accepted changes.

If a worker is unavailable, the model/effort differs, the work is blocked, or an advanced engineering decision is needed, return the issue to the user. No automatic higher tier, repeated speculative attempts, payment or provider change. The user may supply an improved plan/guide, or separately arrange upstream advanced analysis; that does not add an advanced worker to this flow.

## Compact assignment handoff

Supply the following facts, using explicit `not applicable` where appropriate. Paths are relative to the authorized repository root unless absolute paths are required for the local build.

- `PROJECT_ROOT`, `INTENT` (implementation, repair, shared support or diagnosis), `ACCESS_MODE` (edit or read-only).
- `ACTIVE_MODE` and relevant documented configuration, `TC_NAME` or `SUPPORT_SCOPE` (one assignment, not a batch of unrelated cases).
- Exact task objectives, allowed scope/paths, relevant `docs/user_guide.md` sections, `docs/vip_design_guide.md`, `docs/testcases/coverage_matrix.md` and relevant `tc_*.md` (or existing legacy plans), and any user-supplied evidence. Include permitted new files or authorized exceptions and existing reuse points/shared extension scope where relevant. Give document references and focused excerpts, not the full previous conversation.
- `SELECTION_FILE`, `BUILD_DIR`, `BUILD_TARGET`, `ARTIFACT_PATH` as context only; orchestrator owns these operations. Include existing changes/constraints relevant to the assignment.
- For compile-driven repair, actual command/configuration, focused compiler/linker diagnostics and relevant changed state; distinguish observed evidence from suspected cause.

## Specialist instructions

1. Establish scope from the handoff and read root policy, shared skill and this reference. Read the current VIP user guide, design guide and relevant testcase plans/common requirements. For existing dependencies read only local relevant API/code and nested policy. Never inspect RTL, another project, installed RapidVPI headers for design knowledge, or unrelated repositories. Do not use external information to fill DUT contract gaps. If requirements are missing or inconsistent, return a blocker with the specific document/section and question.
2. Own actual verification engineering: testcase logic, scenario-specific expectations, reference models, scoreboard use/implementation, protocol agents, monitors, coroutine helpers, reset/cleanup and bounded support changes. Prefer established local APIs. Apply the root source-organization and API compatibility rules before writing: keep testcase-local helpers in their own pair, shared testcase helpers in `tc_utils`, and genuine local support in the appropriate support subtree. No auxiliary testcase files or new top-level `src/` files without explicit authorization. Use existing protocol agents/checkers first. Existing `ext/vip_*` changes are allowed only when genuinely required and authorized; use the smallest additive extension, preserving existing public calls, defaults and behavior, with opt-in new behavior. Check local consumers, report API/default impact and unverified external compatibility, and stop for authorization before a breaking change or layout exception. Do not change `vip_common`/reusable code speculatively or upgrade dependencies.
3. Apply the design guide, in particular its current no-argument `getCoRead()`/`getCoWrite()` phase factories, explicit time units for delays, RO causality, setup capture/paired sample edge, first legal retirement, bit-mask status polling, one physical writer and one logical completion/expectation/terminal observer, bounded waits and cleanup, configure/arm/enqueue before waiting, actual event-relative stress, non-vacuity and scoreboard ownership. Do not use obsolete implicit-unit awaiter APIs, invent API signatures, assume callback order, add unexplained barriers, weaken witnesses, or introduce simulator-dependent workarounds. Do not duplicate protocol mechanics inside a testcase when an agent owns them. Use the established logger/scoreboard check APIs and diagnostic style; do not invent a testcase-specific reporting mechanism, private verdict counters or final summaries. Leave run-level verdicts, PASS/FAIL/N/A filtering and summary formatting to the existing Runner. In profiled projects declare explicit qualified profile names in the testcase registration header, not capability predicates or coroutine-level applicability branches.
4. Preserve declared DUT semantics and testcase intent. Never adapt expected data or success conditions just to match a DUT. Do not change unrelated testcase source, runner plan, CMake configuration, central registration wiring, simulator finish/completion logic or flow settings. Testcase-local registration function implementation is part of engineering; identify any central include/registration/source-list integration the orchestrator needs to make. Do not execute build commands or simulations. A read-only assignment permits no file modifications.
5. Review your changes against the required plan/guide and root source-organization rules, including all new/untracked files, helper placement, dependency direction, required testcase documentation and profile applicability consistency, and reuse of established logging/verdict APIs. Check relevant local API signatures/call sites, defaults and ownership, and report compile/functional and cross-project compatibility validation still required. For an attributed compiler correction, use the actual diagnostic and smallest justified fix; do not broaden scope or claim a build succeeded. Stop rather than invent solutions to unresolved specification or engineering questions.

## Worker handoff result

Return a compact evidence-based result to the orchestrator; no workflow report files unless explicitly requested. Use one of:

- `ENGINEERING_READY: <TC_NAME or SUPPORT_SCOPE>` — requested engineering changes complete for orchestrator review/integration/build; not a compile or simulation claim.
- `DIAGNOSIS_READY: <scope>` — requested read-only findings with evidence and proposed next action; no edits.
- `ENGINEERING_BLOCKED: <scope> — <specific reason>` — cannot finish safely within current instructions/model/scope.

Include changed/new files (or none), implemented behavior and relevant plan/guide references, required routine integration, checks actually performed, any approved layout exceptions and shared API/default compatibility impact, unresolved risks and proposed next step when useful. For a blocker, include exact requirement/diagnostic and what clarification or upstream work is needed; identify any partial edits and their validation state. Do not hide failures, leave speculative changes presented as accepted, or discard another author's edits. The orchestrator decides compile readiness after actual build/validation.
