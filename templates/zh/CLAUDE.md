@AGENTS.md

## Claude Code 专属说明
- `~/.claude/projects/.../memory/` 仅作会话内缓存；执行 `checkpoint` 时必须将关键文档与结论同步回 `docs/` 与 `STATE.md`。
- 多任务并发优先使用独立 Subagent + Git Worktree，避免在主目录切分支。
