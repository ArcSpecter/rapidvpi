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

# Claude Code integration — RTL flow v1

The imported root AGENTS.md is the common policy. Use native Claude Code tools and permissions; do not invoke Codex CLI or depend on its session history. Start from the RTL repository root. The `.claude/skills/rtl-workflow/SKILL.md` native adapter points to the shared procedure in `.agents/skills/rtl-workflow/`.

The main conversation is the orchestrator, Claude Sonnet 5.5/high. Select the project-native named agents exactly as mapped in `.agents/skills/rtl-workflow/references/delegation.md`. Native names use hyphens while shared role identities and Codex names use underscores. Per-agent `model` and `effort` define the two tiers. Do not pass overriding model/effort, enable forced subagent model or set a global `CLAUDE_CODE_EFFORT_LEVEL` that overrides agent effort. Project settings use `effortLevel` for the orchestrator. Higher-priority user/local/managed settings, environment or launch flags may override defaults; report conflicts and stop the affected delegation rather than silently substitute. Check `/status`, `/tasks` and the active model/effort when exposed if configuration is uncertain. Do not claim a substituted model ran as the requested one.

Only the main conversation delegates. Use one active named specialist at a time; no parallel workers, agent teams, nested workers or concurrent resumes. Wait for completion or explicitly stop/suspend prior work before another delegation; use native task handles and completion notifications. Worker tools are scoped; the CDC auditor is read-only and has no Bash/Edit/Write/Agent access. Do not broaden its permissions or use built-in agents to bypass required roles. If delegation/model is unavailable, report the gap and continue only independent authorized direct work.

For work in subdirectories, inspect applicable nested `AGENTS.override.md` and `AGENTS.md` along the local repository path when first entering that scope; prefer a nonempty override over AGENTS.md in the same directory. Respect applicable Claude-specific instructions. Do not assume importing root AGENTS.md automatically loads nested policy. Never traverse a sibling VIP/verification repository.

Preserve the Codex and shared infrastructure unless specifically requested to change it. Keep handoff facts and engineering state in the established local project documentation/evidence, not permanent provider-specific policy. Honor native permissions, task scope and explicit read-only/pause instructions. No account/provider changes, paid API fallback, or usage-credit authorization without the user's express permission.
