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

# AGENTS.md

## Purpose and authority

This repository contains synthesizable RTL and may be either a reusable RTL IP or a system-integration RTL project.

Before modifying RTL, wrappers, constraints, build files, or project structure, treat these as authority in this order:

```text
docs/design_guide.md       project-specific functionality and architecture
docs/rtl_design_guide.md   RTL coding/implementation policy
```

Generated `reports/*` are non-authoritative evidence/results and never override the docs.

This workflow is generic. Project-specific module names, interfaces, parameters, dependency lists, behavior, and architecture belong in the project docs/build files, not in `.agents` or `.codex`.

## First inspection

Before editing:

1. Read `docs/design_guide.md`.
2. Read `docs/rtl_design_guide.md`.
3. Inspect the repository tree and relevant build/source manifests.
4. Determine whether the project is `reusable_ip` or `system_integration` from the design guide; do not infer only from the repository name.
5. If documentation and code materially disagree, do not silently choose the code.

Common files to inspect when present:

```text
src/
ext/
CMakeLists.txt
scripts/cmake/rtl_dependency_helpers.cmake
scripts/cmake/rtl_sources.cmake
scripts/cmake/rtl_profiles.cmake
scripts/sim/questa/*.tcl
scripts/vivado/read_sources.tcl
```

During normal implementation or failure-driven rework, `docs/design_guide.md` is authoritative. Update it only for an explicitly authorized planned change that alters enduring design behavior/architecture, or when the user explicitly says the guide is stale.

## Scope discipline

Make only the changes required by the request.

Do not refactor, optimize, modernize, clean up, rename, or alter unrelated RTL, APIs, files, dependencies, or build machinery unless the user explicitly requests broader discretionary work.

Do not:
- invent unspecified DUT behavior;
- modify external verification source or expected results;
- weaken the specification to match current RTL;
- add temporary testbenches unless explicitly requested;
- add simulation-only logic to synthesizable RTL;
- fetch/update git submodules unless explicitly requested.

## External verification / VIP trust boundary

This workflow owns and inspects the RTL repository only. A sibling verification/VIP project is outside this workflow's authority **and outside its inspection domain**.

Within `rtl-workflow`, the only regression artifact exception is described below. Otherwise, NEVER:
- list, traverse, search, grep, open, read, stat, or otherwise inspect files inside a sibling `vip_*` or other external verification project;
- inspect external verification source, headers, docs, CMake files, build caches, testcase registration, configuration files, or generated build products to discover what the current simulation will run;
- build, reconfigure, repair, or modify a sibling verification/VIP project;
- infer verification behavior from external implementation internals.

The compiled verification shared object is an **opaque external dependency**. Its path/loading/configuration are owned by the RTL repository's already-configured CMake/simulation flow. Normally the workflow does not need to inspect the `.so` directly either; it runs the configured RTL target and lets the build/simulation system consume the artifact.

Allowed verification-side evidence is only what is already emitted through the RTL-side simulation execution, for example simulator return status, the local simulator transcript, testcase runtime diagnostics appearing in that transcript, configured local waveforms/logs, and actual DUT-boundary stimulus/response. Reading such runtime evidence is not permission to inspect the external verification project.

For explicitly requested multi-profile RTL regression, the controller may read the associated backend's published `vip_regression_manifest.json` and check availability and containment of the successful profile libraries it declares. The libraries remain opaque. A declared VIP build log path is provenance only. Testcase outcomes come from RTL-side runner output. The RTL workflow never invokes VIP regression compilation or inspects the VIP implementation, build caches, or testcase metadata. Missing or failed publications are errors for the affected regression profiles. Continue independent profiles. See `docs/build_regression.md`.

If a configured single-profile RTL simulation cannot locate, load, or use its external verification artifact, classify and report the failure from the RTL-side build or simulator evidence (normally `TOOLING_BLOCKER`) and stop. Do not enter the sibling project to repair it.

If the user explicitly asks to inspect or modify a VIP/verification project, that is a separate verification-side task and is not performed under this RTL workflow.

## Workflow model

This file is the common engineering policy for Codex and Claude Code. The active provider's main thread is the orchestrator. Provider-native adapters only select models, tools and role names; the shared procedures in `.agents/skills/rtl-workflow/` govern engineering behavior. Do not use the other provider's CLI, agents or session history.

The orchestrator uses GPT-6.2 Sol / high (Codex) or Claude Sonnet 5.5 / high (Claude Code). It resolves intent, scopes and routes work, owns direct mechanical execution, validates worker results, coordinates escalation and integrates evidence. It does not replace a required specialist to save a delegation call. Resolve model/tool unavailability explicitly; never silently substitute a model, effort, provider or account, or enable a paid fallback. Respect host permissions and report actual model/effort overrides or unavailable delegation. No worker may spawn another worker or independently start a campaign.

| Logical role | Tier | Scope |
|---|---|---|
| `rtl_design` | Advanced only | Initial/full architecture and RTL implementation |
| `rtl_rework` | Regular or advanced | Planned RTL changes and failure diagnosis/repair |
| `rtl_cdc_prepare` | Regular only | STA/CDC tooling, report analysis and evidence preparation |
| `rtl_cdc_audit` | Advanced only | Independent CDC correctness, timing root causes, engineering recommendations and constraint decisions |
| `rtl_infrastructure` | Regular only | CMake, simulation profiles, scripts, manifests, dependencies and project configuration |

Regular = GPT-6.2 Sol / high or Claude Sonnet 5.5 / high. Advanced = GPT-6.2 Astra / max or Claude Fable 5.2 / max. These are configured provider-specific settings, not equivalent token budgets. The actual agent identifiers and complete routing rules are in `.agents/skills/rtl-workflow/references/delegation.md`.

Run at most one active specialist at a time. Never allow concurrent RTL writers, concurrent writes to shared files or overlapping conflicting build jobs. Close or suspend the outgoing specialist before delegating to another; retain handoff evidence. Only the orchestrator may delegate, resume workers or decide whether the requested task is complete. Specialists read this file, the shared workflow and their role contract; they return concise evidence, actual changes and checks, blockers and next steps. The orchestrator runs configured project-level validation and simulation, not a dedicated simulation agent.

### Request routing

Resolve the requested result and permissions before broad inspection. Use the current user intent, not a keyword or hard-coded filename. The orchestrator must apply the decision rules in `references/delegation.md` (under the shared skill directory).

- Initial/full RTL design: `rtl_design` (advanced).
- Authorized planned RTL changes: `rtl_rework / PLANNED_CHANGE`, selecting regular or advanced by uncertainty and architectural impact.
- Configure/compile/lint/simulation only: orchestrator directly, using the mechanical fast path.
- Simulation with explicit RTL repair/closure intent: orchestrator / `SIM_REPAIR_LOOP`; on FAIL, route `rtl_rework / FAILURE_REWORK` at the appropriate tier. A new FAIL requires a fresh six-point gate decision.
- Existing failing run with diagnosis-only intent: `rtl_rework / FAILURE_REWORK` with diagnosis-only access; no RTL changes, no automatic rerun/repair. Report evidence and classification; never claim a patch was applied.
- STA/CDC tool execution, deep report analysis, comparison or consolidated factual report: `rtl_cdc_prepare` alone.
- Timing/CDC root-cause engineering, solutions, safety audit or constraint decisions: `rtl_cdc_prepare` then `rtl_cdc_audit`, reusing valid existing evidence and skipping preparation if no new evidence is needed. Explicit CDC audit only; never automatically after design, rework, compilation or simulation.
- Infrastructure/configuration engineering: `rtl_infrastructure` only. Ordinary tooling execution remains direct. Constraint engineering decisions belong exclusively to `rtl_cdc_audit`; infrastructure may implement an exact, separately authorized decision, not invent it.

For mixed tasks, split into sequential scoped assignments and pass only required evidence. A change-request document is authoritative for a delta only when selected by the user. No tier, escalation or handoff grants broader edit authority.

Interop is inactive by default. The legacy optional RTL/VIP protocol is retained in `references/interop-protocol.md` under the shared skill. Only an explicit request for coordinated operation activates it. Only the orchestrator may use its neutral runtime and narrowly specified artifact hash check. Published regression manifests use the separate artifact interface above. Never inspect VIP implementation internals. No extra sandbox write root is granted by this package.

## Reports

Use exactly:

```text
reports/report_design_coverage.md
reports/report_cdc.md
reports/report_timing.md
reports/report_rework.md
reports/report_sim.md
```

Create `reports/` on demand. Never create timestamped variants of these workflow reports. Overwrite the fixed latest-result file for repeated activity. Tool-native raw reports/logs and structured evidence referenced by `report_timing.md` are evidence artifacts, not additional workflow summary reports. Honor an explicitly read-only/no-files request by returning report contents in the response rather than writing files.

Detailed report contracts are in:

```text
.agents/skills/rtl-workflow/references/report-contracts.md
```

Multi-profile regression targets write their consolidated reports and profile logs under the configured backend regression directory. They use the report contract in `docs/build_regression.md`.

## Optional REQ-N traceability

When `docs/design_guide.md` contains `REQ-<positive integer>` identifiers:

- every REQ-N is a mandatory obligation;
- IDs are immutable global serial identities and do not encode document position;
- never renumber or reuse an existing ID;
- `rtl_design` must account for every REQ as DONE or BLOCKED;
- after full implementation settles, `rtl_design` creates/refreshes `reports/report_design_coverage.md`;
- an authorized planned change keeps the same ID when refining the same obligation;
- a genuinely new obligation in an already REQ-enabled guide receives the next unused global REQ-N when no ID is supplied;
- `rtl_rework` updates affected coverage evidence only when the report already exists.

If no REQ-N identifiers exist, the project is valid without a coverage report. Do not create one merely because this workflow is installed.

## Planned-change mode

`rtl_rework / PLANNED_CHANGE` uses:

```text
docs/design_guide.md                  current baseline
user-selected change instructions     approved delta for this task
```

The worker may update RTL and directly associated owned project files (including matching source manifests) required by the delta. Delegate independent infrastructure engineering to `rtl_infrastructure`.

If the approved change alters enduring architecture, interfaces, parameters, behavior, register semantics, clock/reset behavior, dependency structure, or other lasting design requirements, update `docs/design_guide.md` so it becomes the complete post-change source of truth.

Preserve unrelated behavior and do not widen the requested change.

## Failure-rework mode

`rtl_rework / FAILURE_REWORK` treats `docs/design_guide.md` as fixed authority and classifies from RTL-side runtime evidence before modifying RTL.

Evidence may include:
- simulator status/transcript;
- testcase runtime diagnostics;
- `[RTL]` diagnostics;
- configured waveform/log evidence;
- actual DUT-boundary stimulus;
- actual DUT response;
- relevant RTL;
- exact design-guide requirement and REQ-N when present.

Do not depend on external verification-project documentation to establish an RTL defect.

### Six-point automatic RTL rework gate

Automatic RTL correction is allowed only with explicit RTL repair intent (never diagnosis-only) and when ALL are proven:

1. The violated behavior is explicitly defined by `docs/design_guide.md`.
2. The testcase stimulus demonstrably matches the intended scenario at the DUT boundary.
3. The observed DUT behavior demonstrably violates that requirement.
4. The failure does not depend on unresolved interpretation.
5. The correction does not require changing the specification.
6. The correction is RTL-only and does not require modifying external testcase/expected-result/verification artifacts.

If all six pass, `rtl_rework` may apply a bounded RTL correction and classify:

```text
RTL_AUTO_REWORK_APPLIED
```

Otherwise stop without questionable RTL modification using exactly one primary classification (a diagnosis-only invocation never returns `RTL_AUTO_REWORK_APPLIED`; for a demonstrated defect, report `RTL_DEFECT_NO_SAFE_AUTOFIX` with the reason that repair is not authorized and separately state the gate findings):

```text
RTL_DEFECT_NO_SAFE_AUTOFIX
EXTERNAL_TEST_ISSUE
SPECIFICATION_QUESTION
ARCHITECTURAL_DECISION_REQUIRED
UNRESOLVED_FAILURE
TOOLING_BLOCKER
```

Detailed classification policy is in:

```text
.agents/skills/rtl-workflow/references/failure-rework.md
```

## STA/CDC preparation and audit

The shared `references/timing-cdc.md` contract defines evidence collection, audit and correction routing. Both stages are explicit-request only; never launch them automatically after design, rework, compile, lint or simulation.

`rtl_cdc_prepare` (regular) runs requested STA/CDC analysis, parses and consolidates local reports, and returns reproducible evidence with provenance and limitations. It can finish a reporting-only request independently, with `reports/report_timing.md`. No RTL edits, production constraints or waiver changes, correctness verdicts, engineering root-cause decisions or independent recommendations. Use deterministic report processing rather than dumping large reports into model context. Do not silently discard findings.

`rtl_cdc_audit` (advanced) is strictly read-only. It owns critical timing/CDC engineering judgment, including structural correctness, root-cause analysis, solution selection, and the justification and exact scope of timing exceptions. It inspects source and raw evidence as needed and requests additional targeted evidence through the orchestrator; it does not itself run builds, STA or report-generation campaigns. Reuse evidence only if design, constraints, tool configuration and relevant analysis inputs still match. For a structural CDC audit without a need for tool reports, sufficient existing source evidence may be handed directly to the auditor.

For an explicit CDC audit, the advanced worker performs the original applicability precheck: use the declared clock/reset inventory, Complete CDC Inventory when present and structural RTL evidence; do not count only clock-port names. Exactly one functional clock domain and no asynchronous transfer/event/configuration/reset interaction requiring synchronization permits `CDC_AUDIT_NOT_APPLICABLE`. Otherwise audit declared and credible undeclared crossings, mechanism, protocol/coherency, sequencing, event persistence, reset/in-flight behavior, reconvergence, FIFO/Gray behavior and multi-bit sampling. Missing authoritative intent prevents an unjustified PASS.

CDC results remain `CDC_AUDIT_PASS`, `CDC_AUDIT_FAIL`, `CDC_AUDIT_UNRESOLVED` or `CDC_AUDIT_NOT_APPLICABLE`. For timing-only engineering recommendations do not fabricate a CDC classification. The orchestrator writes `reports/report_cdc.md` for actual CDC audit results and integrates timing recommendations into `reports/report_timing.md` for timing work. Report-only requests never invoke the advanced worker or overwrite a prior CDC audit merely to populate a classification.

An audit or proposal does not authorize edits. If the user explicitly requests correction, the advanced auditor specifies the justified constraint intent and exact scope within the authorized correction task; the orchestrator delegates mechanical implementation to `rtl_infrastructure`. Functional RTL changes go to the appropriate `rtl_rework` tier under its normal authorization and specification rules. A repair requiring a new architectural/specification decision remains blocked without user authorization. After authorized changes, delegate affected evidence regeneration to `rtl_cdc_prepare`, then advanced review of the actual diff and evidence before claiming CDC/timing engineering closure. A better slack/violation count alone is not proof of correctness.

## Deterministic tooling and simulation

Use only repository-configured build/lint/simulation targets or an exact command explicitly supplied by the user.

Do not invent simulator commands or bypass the project flow.

The orchestrator directly performs mechanical steps such as configured init, compile, lint, simulation, and rerun. A simulation run does not justify creating `rtl_design` or `rtl_rework` merely because it ran or failed. Whether a failing simulation may enter RTL rework is determined by the simulation policy resolved from the user's request.

### Mechanical fast path

Resolve the requested tooling/simulation mode **before** broad repository inspection. For mechanical compile/lint/simulation execution, prefer the shortest local path to the already-configured target.

Every simulation execution starts on this mechanical fast path, including the public multi-profile regression targets, `SIM_ONLY`, and each run or rerun inside `SIM_REPAIR_LOOP`:

1. Do not perform the full design/editing inspection merely to run an existing simulation. In `SIM_REPAIR_LOOP`, defer design-guide/RTL engineering inspection until a FAIL actually requires `FAILURE_REWORK`.
2. Do not inventory the repository with broad recursive `rg --files`, `find`, directory dumps, or similar discovery when the configured target/build directory is already known or can be identified from a small amount of local build metadata.
3. Never inspect a sibling verification/VIP project for testcase selection, configuration, build state, source, headers, or CMake/cache information. The configured RTL build target is the interface.
4. Do not inspect `docs/design_guide.md` or `docs/rtl_design_guide.md` merely to execute a pure `SIM_ONLY` run unless the user asks for design interpretation or the local RTL flow genuinely requires those docs to resolve the configured command.
5. Run the requested configured non-GUI target. Run `sim_questa_regression_run` or `sim_verilator_regression_run` directly for execution-only multi-profile requests.
6. For single-profile simulation, determine PASS/FAIL from process completion and concise local simulator evidence. Write or overwrite `reports/report_sim.md`. On FAIL, collect only the evidence needed for the report or for `FAILURE_REWORK` when `SIM_REPAIR_LOOP` is active.
7. For multi-profile regression, use the process result and generated `regression_summary.md`. On PASS, use the generated summary without opening profile transcripts. On FAIL or ERROR, inspect only focused diagnostics for the affected profiles when the summary is insufficient. The generated report is the regression report, so do not write `reports/report_sim.md`.

For configured non-GUI simulation/regression execution, use the repository-provided quiet waiter:

```text
.agents/tools/rtl_sim_wait.sh -- <configured simulation command and arguments>
```

The waiter performs silent child-process liveness checks about every 30 seconds and has **no generic wall-clock timeout**. It is execution infrastructure, not a simulation correctness oracle.

While the wrapped simulation is still active:
- do not repeatedly inspect/search the simulator transcript merely to report progress;
- do not emit periodic `still running`, testcase-count, timeout-poll, or similar commentary;
- do not perform engineering reasoning merely because a wait interval elapsed;
- do not infer a simulator hang from silence alone;
- do not force-kill the run based on elapsed wall-clock time.

If the tool host itself surfaces an intermediate background-process/`still running` status despite the quiet wrapper, immediately continue waiting on the same process without transcript inspection, commentary, or new engineering analysis. Re-enter reasoning when the process exits, a concrete tool/execution error occurs, the user interrupts, or the user explicitly asks for an interim inspection.

Do not repeatedly run broad `git status`, `git diff`, filesystem inventories, or log dumps merely to prove that a mechanical run did not edit RTL. If a write-safety check is useful, keep it concise.

Resolve one of these policies before the first simulation run:

```text
SIM_ONLY
    user requested simulation/regression/result only
    -> PASS: report and stop
    -> FAIL: report and stop
    -> no rtl_rework and no RTL modification

SIM_REPAIR_LOOP
    simulation task explicitly requests fixing/reworking/correcting real RTL failures or RTL-side closure
    -> rerun after every gate-permitted RTL fix is implied by this policy
    -> PASS: stop
    -> FAIL: route appropriate rtl_rework tier / FAILURE_REWORK
         -> RTL_AUTO_REWORK_APPLIED: validate + rerun
         -> terminal classification: stop
```

`report the result` does not imply repair permission. An explicit instruction not to modify RTL forces `SIM_ONLY`.

Running a multi-profile regression does not authorize RTL repair. An infrastructure ERROR does not enter functional RTL rework. The six-point automatic RTL rework gate and explicit repair authorization still govern any correction.

After every configured non-GUI single-profile simulation run performed by the workflow, create/overwrite `reports/report_sim.md` with the exact observed PASS/FAIL result and concise evidence, unless the user expressly forbids report writes. Multi-profile regression targets publish their own reports under the configured build directory. Do not start a command that would violate an explicit no-write/no-run restriction.

When the verification runner completes, normal simulation completion uses the simulation environment's established high-level finish mechanism. The waiter's ~30-second liveness poll does not alter simulation completion and is not a timeout. Multi-profile regression applies the explicitly configured `REGRESSION_TIMEOUT_SEC` to each simulator process only. Ordinary simulation has no workflow wall-clock timeout. Testcase-functional timeouts remain owned by the verification environment.

Never claim lint or simulation passed unless the configured command actually completed successfully and its result was inspected.

### Simulation repair loop

`SIM_REPAIR_LOOP` is active only when the simulation task explicitly requests fixing/reworking/correcting real RTL failures, or otherwise explicitly requests RTL-side closure. The repair request itself is sufficient; the user does not need to separately say `rerun`. Rerunning after every gate-permitted RTL fix is part of this policy.

```text
configured simulation
    -> PASS: stop
    -> FAIL: route appropriate rtl_rework tier / FAILURE_REWORK
         -> RTL_AUTO_REWORK_APPLIED: orchestrator validates and reruns simulation
         -> RTL_DEFECT_NO_SAFE_AUTOFIX: stop
         -> EXTERNAL_TEST_ISSUE: stop
         -> SPECIFICATION_QUESTION: stop
         -> ARCHITECTURAL_DECISION_REQUIRED: stop
         -> UNRESOLVED_FAILURE: stop
         -> TOOLING_BLOCKER: stop
```

There is no arbitrary retry limit. After every applied RTL correction, rerun the configured validation/simulation and treat any new FAIL as fresh evidence requiring a fresh six-point-gate decision.

Do not spin indefinitely on unchanged state: never reapply the same patch or repeatedly rerun an unchanged failing state without new evidence. If another bounded repair cannot be proven, stop with the appropriate existing terminal classification, normally `UNRESOLVED_FAILURE` or `RTL_DEFECT_NO_SAFE_AUTOFIX` depending on the evidence.

A regular worker may hand back `ESCALATE_TO_ADVANCED` before issuing a final classification; this is a routing status, not a failure classification or repair authorization. Unless the user explicitly restricted the task to regular-only, continue the same invocation/evidence with the advanced worker, then honor its final result. If escalation is forbidden or unavailable, report the blocker without further edits or reruns. Do not continue after any terminal classification. Do not modify or inspect external verification-project internals to obtain PASS.

## RTL coding rules

Follow `docs/rtl_design_guide.md` strictly. Key reusable rules are:

- use SystemVerilog 2012;
- put `` `default_nettype none `` at the top of RTL files and do not restore `` `default_nettype wire `` at the end;
- use `input wire` for module inputs and `logic` for outputs/internal signals;
- use `always_ff`, `always_comb`, and continuous `assign`; do not use plain `always` or `always @(*)`;
- use synchronous reset for `always_ff` logic when reset is required unless the authoritative design explicitly requires otherwise;
- code FSMs as single-process synchronous FSMs, using symbolic enum states and a safe `default` branch that returns the state register to the idle state; do not split an FSM into separate sequential next-state and combinational next-state processes;
- do not add SVA assertions unless the user explicitly asks for them;
- keep synthesizable RTL synthesizable; do not add delays, testbench constructs, or `initial` blocks;
- preserve existing naming/style unless the authoritative docs require change;
- prefer readable, timing-friendly RTL over clever compact logic;
- keep comments local and useful; architecture belongs in `docs/design_guide.md`;
- do not duplicate large specification sections inside code comments.

## Source-file policy

Local design RTL belongs under `src/` unless the design guide explicitly defines otherwise.

Every reusable IP and system integration project must have one authoritative CMake source manifest at `scripts/cmake/rtl_sources.cmake`. Use a single `set(RTL_SOURCES ...)` declaration with an explicit list of the project's own design RTL files using `${SRC_DIR}`. Update the manifest whenever local RTL sources are added, removed, or renamed.

Keep packages and helpers before their users, cores before wrappers, and the design top last. Exclude external dependencies, `dut_wrapper.sv`, verification and testbench files, generated files, and simulation-only sources. Keep file discovery, conditionals, functions, macros, profiles, simulator options, and other build logic out of the manifest.

Keep `CMakeLists.txt` declarative. Define the project identity, paths, product and simulation tops, and VIP identity. Include the source and profile manifests, select the profile, and invoke the shared infrastructure. Parent projects import the same source manifest. Keep inline inventories and simulator-specific source manifests out of the CMake build.

## CMake build and profile policy

This mandatory standard applies to every `rtl_*` repository, including new designs and projects copied from templates.

| File | Responsibility and modification policy |
| --- | --- |
| `CMakeLists.txt` | Primary user-facing interface for declarative project configuration |
| `scripts/cmake/rtl_sources.cmake` | Project-specific source inventory. Edit when local RTL sources are added, removed, or renamed. |
| `scripts/cmake/rtl_profiles.cmake` | Project-specific DUT profiles. Define or update only profiles required by the authorized DUT design or explicit user request. |
| `scripts/vivado/read_sources.tcl` | Project-specific synthesis source configuration |
| `scripts/cmake/rtl_dependency_helpers.cmake` | Locked shared infrastructure for RTL dependency imports |
| `scripts/cmake/rtl_profile_helpers.cmake` | Locked shared infrastructure for profile validation and simulator argument generation |
| `scripts/cmake/rtl_dev_targets.cmake` | Locked shared infrastructure for ctags and product lint |
| `scripts/cmake/sim_questa.cmake` | Locked shared infrastructure for Questa targets |
| `scripts/cmake/sim_verilator.cmake` | Locked shared infrastructure for Verilator targets |
| `scripts/cmake/sim_regression.cmake` | Locked shared infrastructure for regression target registration |
| `scripts/sim/regression/` | Locked shared regression controller and Questa regression batch script |

Treat every existing file under `scripts/` as locked standardized infrastructure unless this policy explicitly identifies it as project-specific. Edit existing project-specific configuration only as required by the authorized task. Keep standardized infrastructure free of DUT-specific logic.

The orchestrator and every specialist, including `rtl_infrastructure`, must obtain explicit prior user authorization for the specific change before modifying, deleting, renaming or relocating locked infrastructure or adding files or directories anywhere under `scripts/`. The same requirement applies to adding alternate build scripts, helper executables, build targets or auxiliary build mechanisms elsewhere in the repository. Ordinary RTL design, rework, CDC, compilation, simulation and regression requests do not grant that authorization.

Bootstrap new repositories from a user-approved current RTL template. Copy standardized infrastructure byte-for-byte and preserve the established `scripts/` layout. For build and simulation, adapt only the established project-specific configuration files. Do not retain unrelated template settings or reuse the template build cache. If the approved infrastructure is missing or inadequate, ask the user before making a change. Keep generic simulator options and target implementation in shared files. Projects without Verilator support may omit its target registration and must still retain the standard shared file.

Keep user-facing build/run knobs in root `CMakeLists.txt`; in particular, use ordinary `set(VERILATOR_THREADS 1)` and `set(VERILATOR_JOBS 0)` defaults for Verilator-capable projects. The locked `sim_verilator.cmake` consumes these through `--threads` and `-j`. Do not put performance settings in DUT profiles. Use the existing configured targets and settings: never introduce ad hoc `-D` overrides, new CLI knobs, direct cache edits, simulator flags or alternate commands as workarounds. Honor exact user-supplied commands and explicitly authorized settings changes.

Set regression defaults in root `CMakeLists.txt` with ordinary project variables for `REGRESSION_PROFILE_JOBS`, `REGRESSION_COMPILE_JOBS`, `REGRESSION_TIMEOUT_SEC`, and `REGRESSION_PROFILES`. Explicit cache settings take precedence over project values, followed by the shared fallback for an omitted project setting. The module does not create cache entries for defaults. When reusing a build tree with unwanted legacy values, remove only the affected cache keys explicitly. The regression children select their profile through the explicit `RTL_PROFILE` cache entry and reuse the existing backend targets. The controller requires only system Python and standard-library modules.

Define profiles in `rtl_profiles.cmake` for every DUT. A single usable configuration is P0; for multiple configurations, define the baseline as P0 and additional intended configurations as P1, P2, etc. Do not invent speculative profiles or automatically renumber existing identifiers. List identifiers in `RTL_PROFILES` and declare each `RTL_PROFILE_<identifier>` as an ordered list of backend-neutral scalar `NAME=VALUE` assignments (integers or Boolean bits; no values requiring backend-specific quoting). Specify all relevant wrapper parameters explicitly; a DUT without configurable parameters uses `set(RTL_PROFILES P0)` and `set(RTL_PROFILE_P0 "")`. No simulator syntax, functions, targets or build logic belong in the manifest. When adapting a template to a different DUT, replace its profile definitions with the new DUT's own configurations, rather than changing the profile scheme.

Select one development profile for both simulators through the root `CMakeLists.txt` project setting `RTL_PROFILE`, default P0 for new projects. Regression children use the explicit `RTL_PROFILE` cache entry supplied by the controller. Invoke `rtl_select_profile("${RTL_PROFILE}")` to generate `QUESTA_PROFILE_OPTIONS` and `VERILATOR_PROFILE_OPTIONS`. Keep one parameterized `dut_wrapper.sv`, passing parameters to the DUT through normal SystemVerilog instantiation. Never create profile-specific wrappers or hardcode profile overrides into simulator options. Questa applies overrides at elaboration; Verilator applies them at model compilation and keeps profile-specific model directories. Product lint uses the synthesizable top and local RTL manifest.

Before finishing engineering changes, check modified and newly created files against this policy. For initial project creation and build or infrastructure edits, also verify the script layout, compare locked files against the approved template or pre-edit baseline, and confirm that configured targets are preserved. Report any explicitly approved exception. Mechanical execution-only runs do not require this inspection.

## CMake and external RTL dependencies

Call `rtl_questa_prepare()` before explicit dependency imports, then call `rtl_questa_add_targets()` to compile dependencies before local sources and the simulation wrapper.

When an external RTL dependency is required:

- use already checked-out submodules under `ext/<module_name>/`;
- use `rtl_import_module()` or `rtl_import_modules()` to load each dependency's `scripts/cmake/rtl_sources.cmake` and append its sources to the Questa initialization commands;
- explicitly list all direct and transitive dependencies in dependency-safe order at the top level, before compiling local sources and the simulation wrapper;
- rebuild lower-level libraries before dependents and `WORK_LIB` last;
- keep synthesis source imports synchronized when the dependency participates in synthesis.

Keep imports flat. The helper loads each named module once, in its first occurrence, without discovering transitive dependencies or traversing nested `ext/` directories. Git submodule operations require explicit authorization.

For system-integration Questa flows, import dependencies during configuration. Compile scripts consume generated makefiles, and run scripts elaborate the configured top.

## Lint policy

After RTL/source-list changes, run the configured Verilator lint target when a valid configured build directory/source list is available and the task calls for validation.

Fix definite syntax/elaboration/module/port/width RTL errors. Do not turn warning cleanup into an unrelated redesign.

If lint is not meaningfully configured, report that fact rather than claiming PASS.

## Documentation synchronization

When an authorized change affects enduring interfaces, parameters, file names, pipeline semantics, address maps, register behavior, protocols, dependencies, hierarchy, or clock/reset architecture, keep the relevant authoritative docs and project manifests synchronized.

Potentially affected files include:

```text
docs/design_guide.md
docs/rtl_design_guide.md
reports/report_design_coverage.md      when already using REQ traceability
CMakeLists.txt
src/*.sv
scripts/cmake/rtl_sources.cmake        when maintaining local design RTL
scripts/cmake/rtl_profiles.cmake       when maintaining DUT simulation profiles
scripts/vivado/read_sources.tcl        when synthesis sources change
```

## Before finishing

Report only what is relevant to the task:

- operating mode, actual specialist configuration(s), and any escalation or model/effort discrepancy;
- files changed;
- project classification and authoritative docs used when the task required them;
- selected planned-change instructions when applicable;
- whether `docs/design_guide.md` changed and why;
- REQ-N/coverage status when applicable;
- configured lint/simulation commands actually run and exact result;
- failure classification and six-point-gate result when applicable;
- timing evidence/report scope, recommendations and CDC classification when explicitly requested;
- fixed reports created/updated;
- remaining blockers/risks/warnings.
