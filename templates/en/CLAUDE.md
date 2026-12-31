@AGENTS.md

## Claude Code Specifics
- Treat `~/.claude/projects/.../memory/` as ephemeral session cache only; during `checkpoint`, promote durable artifacts and conclusions into `docs/` and `STATE.md`.
- Prefer isolated subagents and Git worktrees for parallel tasks instead of switching branches in the primary checkout.
