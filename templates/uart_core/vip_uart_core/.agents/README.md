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

# VIP AI Workflow v1

Single-tier, mirrored Codex and Claude Code workflow for independent RapidVPI/C++ verification development and build-only integration. The main session orchestrates; one named engineering specialist handles substantive work. All shared rules are in root `AGENTS.md`, [the shared skill](skills/vip-workflow/SKILL.md), and [the role contract](skills/vip-workflow/references/delegation.md). Provider-specific files are thin adapters, not separate engineering policies.

## Architecture

| Role | Codex | Claude Code |
| --- | --- | --- |
| Orchestrator | Sol 6.2 High (`gpt-6.2-sol`) | Sonnet 5.5 High (`claude-sonnet-5-5`) |
| `vip_engineering` | `vip_engineering`, Sol 6.2 High | `vip-engineering`, Sonnet 5.5 High |

```mermaid
flowchart TD
    U["User + upstream planning<br/>DUT contract and detailed testcase plans"] --> D["Local VIP documentation<br/>user_guide.md · vip_design_guide.md · tc_*.md"]
    D --> O["Orchestrator<br/>Sol 6.2 High / Sonnet 5.5 High<br/>Resolve · Delegate · Validate · Report"]
    O --> R{"Authorized execution path?"}
    R -->|COMPILE_ONLY| C["Direct routine integration<br/>Requested plan only · Complete build"]
    R -->|DEVELOPMENT| N["Fresh named vip_engineering worker<br/>Sol 6.2 High / Sonnet 5.5 High<br/>One testcase or bounded support task"]
    N --> H{"Engineering handoff ready?"}
    H -->|Yes| B["Orchestrator reviews, integrates,<br/>builds complete normal .so"]
    H -->|No| X["Report blocker to user<br/>No automatic model escalation"]
    B --> P{"Build successful?"}
    P -->|Attributed engineering error| F["Same bounded assignment<br/>Repair with actual diagnostics"]
    F --> H
    P -->|Mechanical error| B
    P -->|Unresolved or outside scope| X
    P -->|Yes| M{"More engineering assignments?"}
    M -->|Yes| N
    M -->|No| I["Orchestrator applies requested final plan<br/>Build only if needed for final artifact"]
    C --> V{"Requested work validated?"}
    I --> V
    V -->|Yes| Z["Compile / selection / artifact ready<br/>No simulation claim"]
    V -->|No| X
```

The diagram covers authorized execution; discussion and read-only requests do not trigger edits/builds. A repair loop requires a justified changed-state correction; unchanged or unresolved failures stop. Exactly one active specialist at a time, no other specialist roles, no automatic advanced tier. The orchestrator is the sole routine build/integration owner, including all CMake adjustments, central testcase registration, plan selection, final `.so` and artifact checks. Workers implement and review engineering only; the orchestrator validates actual builds.

## Independence and engineering inputs

The user/upstream planning process prepares the DUT contract and testcase plans. The VIP workflow never reads the sibling RTL project (including its documentation); it relies on local `docs/user_guide.md`, `docs/vip_design_guide.md`, verification plans, explicit user instructions, and local reusable agents in `ext/`. Missing or contradictory behavior is a specification finding, not an invitation to inspect RTL. Native clock controls are mapped from the local user guide only. Neither provider runs any simulation. Cross-simulator qualification remains external and cannot be inferred from compilation.

## Source organization and compatibility

The root `AGENTS.md` defines the binding file-placement and additive shared-API policy for both providers. Testcase implementations are confined to their own `.hpp/.cpp` pairs; common testcase operations go in `tc_utils.hpp/.cpp`. Do not create auxiliary testcase files or new top-level `src/` files without user authorization. Use focused project-specific agents/common/scoreboard support only when justified, and prefer existing reusable protocol agents/checkers. Any authorized shared dependency extension must preserve existing API calls, defaults and behavior. Workers check these rules before handoff; the orchestrator checks changed paths and compatibility before accepting/building. For the established profiled layout, `docs/testcases/coverage_matrix.md` and individual `tc_*.md` files document the verification plan and explicit profile applicability. Reuse existing logger/scoreboard APIs and Runner-owned PASS/FAIL/N/A reporting, including the existing final summary and stable `[RUNNER][TOTAL]` record where present; new testcases must not introduce independent verdicts or reporting styles. The root policy defines the full reporting contract.

## Execution semantics

- **COMPILE_ONLY:** zero workers. All included testcase sources and registrations remain in the normal build. One complete build per requested configuration is sufficient for compile checking; no selection/build loop per testcase. A requested execution plan selects cases, not CMake source membership. In profile-aware projects a full plan includes all registered testcases; selected incompatible cases report N/A, omitted cases are absent from reporting. Preserve legacy selection semantics where applicable. Selection-only work need not build.
- **DEVELOPMENT:** fresh sequential worker per testcase; bounded standalone shared work is supported. The orchestrator reviews changes, integrates sources/registrations and builds the complete normal `.so` after each accepted assignment; send attributable compiler diagnostics back for a scoped repair. Do not isolate each case in the runner plan. Leave existing selection untouched unless the user asks for a specific final plan. Reuse the final successful artifact if the requested state is already built.
- **Blockers:** stop dependent work on unresolved engineering, specification, tool/configuration or out-of-scope failures. No advanced worker or integration worker. The user may revise instructions after independent analysis. Do not manufacture simulation PASS, coverage or qualification.

## Install and launch

Extract the archive at the root of an existing `vip_*` repository (the archive contains root-relative paths, including hidden directories). For a complete flow installation, replace the previous workflow directories rather than merging obsolete agent definitions. For a changed-files-only update to this flow, overlay the supplied paths and retain all other installed files; do not delete the workflow directories. Remove any obsolete local `CLAUDE.md`/`.claude` workflow only after preserving unrelated user configuration. This archive does not replace `docs/`, `src/`, `ext/` or the project's CMake files. Do not copy it into a sibling RTL project.

From that root, start a new `codex` or `claude` session with a CLI release supporting project-defined subagents and the configured model IDs/efforts. Approve project trust if the CLI requests it. Do not set conflicting launch flags, local settings or environment model/effort overrides. Check the effective main model and worker model/effort using native status/task information when available. Codex limits open subagent threads to one; Claude limits concurrent agents and nesting to one and omits Agent from the worker tools. Both enforce sequential named delegation in shared policy. Claude requires a version supporting the supplied concurrency/depth and effort settings (see current provider docs); don't use a mode that bypasses those limits. These are configuration and instruction controls, not an OS-level read-isolation guarantee. Existing managed permissions/settings can override defaults; stop and report conflicts rather than silently change models or broaden access.

Provider docs used for configuration:

- Codex config reference: https://learn.chatgpt.com/docs/config-file/config-reference
- Codex custom agents: https://learn.chatgpt.com/docs/agent-configuration/subagents
- Claude Code subagents: https://code.claude.com/docs/en/sub-agents
- Claude Code model configuration: https://code.claude.com/docs/en/model-config

## File layout

```text
AGENTS.md
CLAUDE.md
.agents/README.md
.agents/skills/vip-workflow/SKILL.md
.agents/skills/vip-workflow/references/delegation.md
.codex/config.toml
.codex/agents/vip_engineering.toml
.claude/settings.json
.claude/agents/vip-engineering.md
.claude/skills/vip-workflow/SKILL.md
```

No helper services, worktree copies, simulation launchers, per-case build trees, or persistent workflow reports are required.
