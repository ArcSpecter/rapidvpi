---
name: rtl-workflow
description: Route RTL implementation, tiered rework, simulation, STA/CDC evidence and audit, and infrastructure using the shared RTL workflow.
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

# RTL workflow — Claude Code adapter

Apply root `AGENTS.md` (imported by `CLAUDE.md`) and the provider integration in `CLAUDE.md`. Read `.agents/skills/rtl-workflow/SKILL.md` as shared repository documentation and follow its procedure; resolve its links relative to its own directory. Use native Claude Code agents according to `.agents/skills/rtl-workflow/references/delegation.md`, with the configured per-agent model and effort. Do not spawn parallel/nested workers or use Codex commands. Honor the common RTL/VIP trust boundary, intent-based permissions and six-point repair gate. Return actual evidence and verification, not agent completion labels.
