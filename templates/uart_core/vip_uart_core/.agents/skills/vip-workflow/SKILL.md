---
name: vip-workflow
description: Develop or repair RapidVPI VIP with one regular named specialist at a time, or directly compile/select existing cases. Produces a local VIP shared library; never runs simulation or accesses RTL.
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

# VIP workflow — v1

Apply repository-root `AGENTS.md`. It contains the common policy for both providers. Read [delegation and role contract](references/delegation.md) for named-agent routing and handoff. All engineering uses the current VIP repository's own docs and code. The workflow has two execution paths; discussion, planning and explicit read-only requests are not execution authorization.

## 1. Resolve the request once

Determine only the task-relevant facts from local documentation/code and existing build configuration:

- User intent, access mode (read-only versus authorized edits), and whether a retained final selection/build is requested.
- Active DUT mode/profile/generics/defines; honor an explicitly named mode. Do not inspect RTL to infer mode, parameters or nets. Stop on ambiguity that changes requirements.
- Exact requested `tc_*` names, documented full-plan membership and active-profile applicability, relevant `docs/testcases/coverage_matrix.md` and `tc_*.md` plans (or existing legacy plans), and shared prerequisites. Preserve documented ordering. Do not invent coverage or change requested testcase scope.
- For edits, apply root source-organization and shared-API rules: identify intended files and reuse points, whether any new file is permitted, and any required additive dependency extension. Use existing locations; obtain approval for exceptions before editing. Identify existing scoreboard, logger and Runner conventions; reuse them rather than design a new reporting mechanism.
- Existing selection file/mechanism (normally `src/test.cpp`), registration/source membership, normal CMake build directory, target and expected `.so` path. Resolve the backend-specific artifact when relevant. Use the local cache/target configuration; never guess an artifact or use a sibling RTL build.
- Confirm the intended build target and configure actions are VIP C++ build-only and do not invoke a simulator or access RTL. If an existing build directory is missing/invalid, configure only the established normal project build location using documented options when authorized. Otherwise report the missing configuration; never create ad hoc per-case trees or change toolchain/profile silently.

Classify semantically:

- **COMPILE_ONLY:** existing tests; build, compile-check, select, package, prepare a regression `.so`, or routine build/registration integration of already existing code. No testcase/shared behavior edits. A selection-only request does not imply a build unless requested or needed for the requested artifact.
- **DEVELOPMENT:** implement, add, repair or rework testcase/shared VIP behavior, or explicitly requested substantive engineering diagnosis. A pure discussion or read-only diagnosis stays read-only; delegate a bounded engineering diagnosis only if requested and useful. A mixed request uses DEVELOPMENT followed by direct final integration. A complex infrastructure redesign outside routine VIP work requires separate user direction, not a new automatic specialist.

## 2A. COMPILE_ONLY — orchestrator only

Do not delegate. Confirm requested cases are present in the normal compile/registration set for the active build configuration. Perform requested routine integration within scope. If a retained execution plan is requested, set exactly the requested entries (one case, exact subset or full plan) in established order. In profile-aware projects a full plan includes all registered cases; profile-incompatible selected cases remain for N/A reporting. In legacy projects preserve the existing mode-specific plan semantics. Otherwise leave the runner plan untouched.

For VIP regression libraries, invoke only the requested existing `vip_questa_regression` or `vip_verilator_regression` CMake target. Let the target discover profiles and handle child configuration, parallel compilation, logs and manifests. Keep profiles, testcase selection and verification behavior intact. Check the build summary and exit status, open individual logs only to diagnose failures, and report the outcome in the conversation.

For compile checking, run the normal complete build once for the resolved configuration after required mechanical changes. Even if the user says “compile-check each tc_*”, all included testcase translation units belong to that build: do not isolate them by selection or rerun unchanged builds per testcase. If the user explicitly requests separate build configurations or a specialized source-exclusion build, treat them as distinct authorized configurations, not runner selections. Explain the difference if needed.

Use the established command form `cmake --build <BUILD_DIR> --target <BUILD_TARGET> --parallel` with existing required configuration flags. Validate build exit status and the exact expected artifact; see section 4. Routine integration errors may be corrected only within the authorized mechanical scope. A behavioral source defect, missing requirement or non-routine infrastructure issue is a blocker unless separately authorized for engineering. Never silently convert compile-only to development.

## 2B. DEVELOPMENT — sequential engineering

For every requested testcase needing engineering:

1. Resolve applicable local policy, authoritative DUT requirements and relevant detailed testcase plan; do not rewrite the plan to fit the code. Supply exact scope, permitted file locations and a compact handoff as defined in the role contract. Identify existing reusable code and any authorized shared extension; do not prescribe extra files or abstractions unnecessarily. If there is an explicitly requested shared-only engineering prerequisite, delegate it as one bounded shared assignment and validate it before dependent cases.
2. Start a fresh native `vip_engineering` (Codex) / `vip-engineering` (Claude) worker for that assignment. It works in the same project directory. No alternate clone, worktree, checkout or separate build tree. Wait for its final handoff; never start another while it is active. Workers do not select cases or compile.
3. Review changed paths, key behavior, specification/plan traceability, guide compliance and reported integration needs using targeted reads/diffs. Enforce the root source-organization policy on all changed/new paths, helper placement, lean file responsibilities and dependency direction. Review additive shared API changes against existing local callers, defaults and checker semantics; block unauthorized file/API exceptions. Verify explicit profile metadata and documentation, existing diagnostic APIs and failure propagation; reject testcase-local verdicts, duplicate summaries or unauthorized changes to Runner reporting. Ensure no unrelated changes, plan weakening or cross-repository access. Keep existing user/prior-worker changes. If the result is `ENGINEERING_BLOCKED`, stop the dependent work and report the blocker. If read-only diagnosis, stop with evidence; no edits/build unless authorized.
4. For an accepted implementation, integrate the required sources/includes/registration and other routine CMake wiring directly. Do not alter the runner plan simply to build the case. Keep all existing testcase implementations and registrations in the normal profiled build (preserve legacy build semantics where applicable). For support-only work, preserve test registration/selection unless the user explicitly requests change.
5. Build the complete normal `.so` in the resolved build tree. If build succeeds and expected artifact is valid, the assignment is `TC_READY` (or `SUPPORT_READY` for a shared assignment). Only now proceed to a dependent/new testcase. No separate per-case artifact retention.
6. If compilation/linking fails, classify from actual diagnostics. Correct mechanical integration defects directly within scope. For attributable engineering defects, return concise diagnostics and actual changed-file state to the same named worker in a bounded follow-up (resume the same assignment if available; otherwise start a fresh context for that same assignment after the previous one is inactive). Rebuild after a justified correction. Never edit unrelated engineering to make a build pass. Stop on pre-existing/unrelated errors outside scope, lack of a justified next correction, repeated unchanged failures, unclear requirements, or worker blocker. No automatic model upgrade, speculative retries or fixed-number retry requirement.

The repository and build state persist across assignments; fresh context is required for each new testcase, not each compiler correction. Record progress in the conversation; no mandatory report files. Keep orchestration concise, avoid repeated large log reads and unnecessary duplicate validation commands. Wait using native task/command completion; do not mistake a quiet build for failure. Inspect owned process state before retrying interrupted operations.

## 3. Final requested artifact/selection — orchestrator only

After all required engineering succeeds, the orchestrator applies exactly the requested retained plan for the resolved mode, if any. If no plan change is requested, preserve existing selection; newly implemented cases are registered, not implicitly enabled. Build once after final source/configuration/plan changes. If the current successful build already includes the final requested state and exact artifact, reuse that result; do not rebuild unchanged state merely for finalization. If only a selection edit without a build was requested, report that edit and distinguish the previous artifact from the new source plan.

For one case, select exactly it; for a subset, select exactly the requested list; for an explicitly requested full runner plan in a profile-aware project, select all registered cases in documented order, including N/A cases. For legacy projects retain documented existing mode-specific selection semantics. Never run a simulation regression. No separate integration agent. If final integration encounters an engineering failure, use section 2B only within already authorized engineering scope; otherwise stop and report it.

## 4. Validation and result

Validate that the normal target completed successfully for the requested configuration, that the expected `.so` exists at the exact documented output path, and that it corresponds to the current relevant source/build state (successful target build; check target/artifact provenance and stale-output evidence when needed). A pre-existing file alone is insufficient. Do not claim individual translation-unit isolation when the build contains all cases. Do not claim an unrequested backend artifact is current. An incremental no-op build is valid when the actual target is up to date.

Return concise results: requested mode/configuration; implemented/registered cases or support; selection actually retained; changed paths (including new files); shared API/default changes and compatibility findings if any; build command and outcome; artifact path; blockers and unverified items. Confirm source-organization compliance and disclose any approved exceptions without creating a separate report file. Use `COMPILE_READY` for compile checks, `TC_READY`/`SUPPORT_READY` for validated development assignments, `FINAL_SO_READY` for the requested retained artifact, and `COMPILE_BLOCKED`, `TC_BLOCKED`, `SUPPORT_BLOCKED` or `FINAL_SO_BLOCKED` as applicable. For selection-only work report `SELECTION_READY` and whether a build was performed. A worker's `ENGINEERING_READY` is not a successful build. Do not use readiness labels for work not performed.

This workflow ends at compilation and artifact production (or an explicitly requested lesser scope). Functional correctness, semantic event ledgers, non-vacuity evidence from simulation and cross-simulator qualification must be obtained outside it. Never claim simulation PASS from source inspection, compilation, or artifact existence.
