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

@AGENTS.md

# Claude Code integration — VIP flow v1

Root `AGENTS.md` is the shared authoritative workflow policy. Start from the current VIP repository root. `.claude/skills/vip-workflow/SKILL.md` is a native adapter to the same procedure and role contract under `.agents/skills/vip-workflow/`; resolve references from that shared directory. Do not maintain an independent Claude engineering policy.

The main conversation is the orchestrator, Claude Sonnet 5.5/high. The sole named native specialist is `vip-engineering` (shared role `vip_engineering`); its frontmatter pins the same model/effort. Only the main session delegates. Use native named agents, one active at a time, no forks, agent teams, nested agents, parallel or concurrent resumes. Wait for completion and release the prior worker before the next assignment. Use fresh worker context per new testcase. Do not call Codex CLI or depend on its session state. Follow the shared handoff/validation procedure, not a separate integration worker.

Use native Claude Code permissions and tools. Do not override the worker's model/effort, force a different subagent model, enable ultracode or other concurrency bypass, or set an environment effort override that changes the pinned effort. The project `model` and `effortLevel` set the orchestrator defaults; user/local/managed settings, environment variables, saved model-specific settings or launch flags may override them. Check `/status`, `/model`, `/effort` and `/tasks` as available when configuration is uncertain. If the effective model or effort is wrong, the named worker is unavailable, or a provider fallback occurs, report it and stop affected work rather than silently substitute. Do not authorize a fallback, new provider or paid usage on the user's behalf.

When entering a local subdirectory, read applicable nested `AGENTS.override.md` (if nonempty, preferred) or `AGENTS.md` along the repository path and honor applicable local Claude rules. Importing the root file does not automatically guarantee nested Codex-style instructions are loaded. Never traverse a sibling RTL repository, including its documentation, even to resolve a testcase plan. The shared repository boundary and compile-only simulation policy apply to every worker and the main session.

Preserve shared policy and the Codex adapter unless the user requests workflow changes. If acting as the named specialist, use its role contract rather than the main-session orchestration instructions.
