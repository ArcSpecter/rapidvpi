---
name: vip-workflow
description: Route RapidVPI VIP engineering and build-only requests through the shared single-tier VIP workflow.
---

# VIP workflow — Claude Code adapter

Apply repository-root `AGENTS.md` (imported by `CLAUDE.md`) and the provider integration in `CLAUDE.md`. Read `.agents/skills/vip-workflow/SKILL.md` as the shared procedure and its `references/delegation.md` role contract; resolve links relative to the shared skill directory. Use only the native `vip-engineering` agent, Sonnet 5.5/high, for bounded engineering assignments. The main session performs direct integration and builds; no worker for compile-only. Never delegate in parallel or nested form, use Codex CLI, inspect RTL, or run simulation. Report actual evidence and blockers according to the shared contract.
