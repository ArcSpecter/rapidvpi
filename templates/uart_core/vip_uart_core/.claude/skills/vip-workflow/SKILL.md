---
name: vip-workflow
description: Route RapidVPI VIP engineering and build-only requests through the shared single-tier VIP workflow.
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

# VIP workflow — Claude Code adapter

Apply repository-root `AGENTS.md` (imported by `CLAUDE.md`) and the provider integration in `CLAUDE.md`. Read `.agents/skills/vip-workflow/SKILL.md` as the shared procedure and its `references/delegation.md` role contract; resolve links relative to the shared skill directory. Use only the native `vip-engineering` agent, Sonnet 5.5/high, for bounded engineering assignments. The main session performs direct integration and builds; no worker for compile-only. Never delegate in parallel or nested form, use Codex CLI, inspect RTL, or run simulation. Report actual evidence and blockers according to the shared contract.
