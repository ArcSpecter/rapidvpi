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

# STA/CDC evidence and engineering decisions

Read root `AGENTS.md`, `delegation.md` and the applicable role contract. This is an explicit-request workflow for timing and CDC, not a mandatory post-build or post-RTL activity.

## Stage 1 — `rtl_cdc_prepare` (regular)

This role may be the entire task. For example, “I have completed the whole build; go deep into the reports and consolidate the main timing issues” routes here only. It can run requested configured Questa STA or Vivado timing/CDC reports, gather data from already completed builds, prepare and run bounded analysis-only scripts, and objectively analyze/report findings. Prefer existing results when valid. Do not force new synthesis/implementation if the user asked only for existing reports.

Collect relevant local report inventory and coverage, build/analysis identity, design snapshot/dirty changes, constraint/source and tool configuration identity, actual tool commands/settings/status, clock/reset domains and relationships reported by the tools, and report provenance. Record what is unknown. Use hashes or equivalent reproducible identity where practical; avoid hashing unrelated massive outputs or traversing external VIP. Source/design docs are authority; generated tool results are evidence. Preserve raw results or reference existing stable files. If a required rerun is authorized and useful, use the established flow or a bounded analysis-only script; never rewrite active constraints, disable checks or waive issues to improve output. Analysis-only temporary scripts must not be sourced as production constraints or modify design inputs. Honor explicit no-write/no-run requests; return data in the response when file creation is prohibited.

Use deterministic Tcl/Python or tool queries to aggregate high-volume data; preserve counts and categories, unmapped paths, unclassified items and extraction limitations. For timing reports when available, capture setup/hold (WNS/TNS/WHS/THS or tool equivalents), units, corners/modes, failing endpoints, unconstrained paths, disabled/exception coverage, clock interactions, recovery/removal and other relevant checks, worst groups and representative exact startpoint/endpoint paths, hierarchy, relevant report line/table references, and existing constraints affecting findings. Do not invent metrics or compare incompatible corners/analysis modes without qualification. For CDC reports, preserve tool classifications and crossings with source/destination clocks/resets, reported mechanism/status, relevant RTL references and exceptions; do not turn a tool's classification into an independent safety verdict. Rank and group by objective tool metrics and observable facts; distinguish tool-reported causes from verified engineering causes. Missing, truncated, stale or inconsistent reports are explicit limitations, never silently dropped. Retain enough mapping to let the auditor inspect original findings and drill down independently.

The worker writes/overwrites `reports/report_timing.md` with the factual consolidation when file writes are allowed. Tool-native logs may remain in their normal paths; if new structured evidence or analysis-only scripts need persistent storage, use a scoped RTL-local location (e.g. `reports/timing_evidence/`) and reference exact paths in the report. Do not create timestamped workflow summaries or overwrite unrelated user evidence. Record input identity and whether the evidence is current; if overwriting an existing fixed report, do not misrepresent old audit findings as current. Return a concise package index and key findings rather than flooding the orchestrator with raw logs.

Do not independently choose timing exceptions, classify a crossing as safe, decide architectural root causes or propose engineering remedies. Do not alter RTL, authoritative specs, functional timing constraints, production waivers or implementation settings. If an analysis needs such a decision, return the missing decision and evidence to the orchestrator.

## Stage 2 — `rtl_cdc_audit` (advanced, read-only)

Use this stage for user-requested critical engineering analysis: actual root causes, solution trade-offs, CDC correctness, timing constraints and recommendations. If an existing evidence package matches the current source/build/constraints, reuse it. No mandatory tool run for a purely structural CDC review with sufficient existing evidence. Check provenance and completeness; inspect relevant source, raw reports and actual constraints rather than trusting summaries blindly. If new data is needed, return a focused request (specific tool/report, clocks, path filters, corners/modes, required fields and rationale) to the orchestrator, which delegates preparation and then resumes/reinvokes the auditor. Do not run report-generation/build/simulation commands yourself. No file changes.

For timing engineering, distinguish genuine synchronous timing violations from incorrectly described clocks/exceptions, asynchronous crossings, analysis artifacts and missing evidence. Evaluate competing fixes and side effects on protocols, latency, throughput, reset, resource/timing behavior and other required paths as appropriate. For any proposed exception (false path, clock groups, multicycle, max/min delay, bus skew or similar), explain the actual transfer/protocol assumptions, exact scope and endpoints, applicable tool semantics and why the exception is justified. Include exact proposed constraint file/command or precise edit instructions, expected coverage and a validation plan. Check that selectors resolve as intended (not zero matches, unexpectedly broad matches or masked critical paths); consider exception precedence and relevant setup/hold/other checks. Never use a timing exception as a substitute for a safe CDC architecture. Mark unresolved questions and evidence gaps. Do not claim implementation/closure based on a proposal or improved slack.

For an explicit CDC audit, apply the applicability test and full crossing inventory protocol in `roles/rtl_cdc_audit.md`. Use only the original four CDC classifications. For timing engineering without CDC audit intent, provide engineering findings/recommendations and verification gaps; no fabricated CDC PASS/FAIL.

## Stage 3 — optional implementation and recheck

Analysis/reporting and solution proposals are read-only as to design inputs. Neither grants implementation permission. When the user actually requests correction, the orchestrator passes exact advanced-auditor decisions to `rtl_infrastructure` for bounded mechanical constraint application and/or `rtl_rework` for authorized RTL corrections. The infrastructure worker may not select a different exception, broaden a pattern or independently change timing semantics. If a mapping or decision is unclear, return it to the auditor via the orchestrator. Spec or architecture decisions not authorized by current task must be resolved by the user. Infrastructure work is not an alternative way around the repair gate.

After each authorized correction affecting timing/CDC, regenerate affected evidence with `rtl_cdc_prepare`, then have `rtl_cdc_audit` review the actual changes, exception coverage, remaining paths and correctness. Use configured validation; distinguish report generation, STA results and structural CDC correctness. The auditor remains read-only, and only the orchestrator publishes the final audit/recommendation report. No concurrent workers. Repeat only for meaningful new evidence or authorized changes, not unchanged state.
