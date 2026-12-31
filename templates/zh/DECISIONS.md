# {{PROJECT_NAME}} — 关键决策账本（DECISIONS.md）

> 规则：只追加不删改。每条写清 **日期 / 结论 / 原因 / 否决方案**，防止换模型后反复重提已否决方案。

## {{TODAY}} | 启用 state-keel 跨模型状态协议
- **结论**：采用零依赖 Markdown 状态层（`AGENTS.md` + 薄壳 `CLAUDE.md`/`GEMINI.md` + L1 `STATE.md`/L2 `state/` + `DECISIONS.md` + `tasks/`）。
- **原因**：适配多仓库、运维与交付复合型长周期项目，并保证 Gemini / Claude / Codex 之间无损切换。
- **否决方案**：引入单仓重型 TDD/敏捷研发框架，或依赖各客户端私有会话记忆。
