# {{PROJECT_NAME}} — 项目总控宪章（AGENTS.md）

> 本文件是跨模型、跨客户端的**唯一静态入口**（`CLAUDE.md` / `GEMINI.md` 均为薄壳指向这里）。
> 分层原则：**静态规矩写 `AGENTS.md`，此刻真相写 `STATE.md`（+ `state/`），关键取舍追加到 `DECISIONS.md`**。总长度尽量控制在 150 行以内。

## 1. 目录与关联仓库地图

| 路径 | 职责 | 备注 |
|---|---|---|
| `./` | 总控中枢（宪章、状态、决策、任务） | 所有总 Agent 会话一律从此目录启动 |
| `docs/` | 架构方案、设计稿、交付验收、排障报告 | 严禁把交付物只留在工具私有目录 |
| `state/` | L2 子域状态明细（如 `infra.md`、`services.md`） | 由 `STATE.md` 链接按需下钻读取 |
| `tasks/active/` | 当前未结项任务与交接单 | 新会话接管必扫 |
| `tasks/archive/` | 按 `YYYY-MM/` 归档的历史任务 | 结项即移入，不平铺堆积 |

## 2. 生产安全与工程红线

- **凭证纪律**：密码、私钥、API Token、Webhook Secret 严禁明文写入 Markdown 文档或提交 Git，统一通过 1Password（`op`）或受控环境变量获取。
- **生产变更门禁**：涉及线上配置修改、服务重启、数据迁移、防火墙/DNS/告警切换前，先说明影响面与回滚步骤并获用户明确确认。
- **工作副本隔离**：同一代码仓多任务并发时使用独立 Git Worktree，合并后及时清理。

## 3. 跨模型防失忆铁律（所有模型强制执行）

1. **变更闭环必刷 `STATE.md` + 强制自检行**：凡涉及节点迁移、服务上线、告警调整、架构变更或任务结项，汇报“完成”前必须同步刷新 `STATE.md`（及对应 `state/<子域>.md`），涉及架构拍板时追加到 `DECISIONS.md`；并在回复末尾附一行 `[StateSync: 已更新 <文件列表>]` 或 `[StateSync: 无状态变更]`。
2. **禁止资产滞留工具私有目录**：所有方案、设计稿、验收报告、排障复盘必须落盘到 `docs/`，严禁只保存在 `~/.gemini/antigravity/brain/` 或 `~/.claude/projects/.../memory/`。
3. **`checkpoint` 换模 / 换会话 5 步协议**：收到用户 `checkpoint` 指令时固定执行 5 步并输出简报：
   1. 扫描当前工具私有目录（`brain/` 或 `memory/`），将未落盘的有价值文档同步进 `docs/`；
   2. 覆盖刷新 `STATE.md` 至此刻最新总览（L1 面板 <= 150 行；超长明细拆入 `state/<子域>.md` 并留指针）；
   3. 把 `tasks/active/` 中已结项条目移入 `tasks/archive/YYYY-MM/`；
   4. 检查关联仓库残留的已合并/废弃 Git Worktree 并列出清理清单；
   5. 若本总控目录为 Git 仓库，执行一次本地快照提交（`git add -A && git commit -m "checkpoint: <简述>"`）。

## 4. 新会话 / 换工具接管起手式

切换模型（Gemini / Claude / Codex）或重开会话时，按顺序先读 3 处即可恢复全局上下文：
1. `AGENTS.md`（本文件）
2. `STATE.md`（L1 现网总览）
3. `tasks/active/`（当前未完事项）
需要细节时再按指针下钻 `state/<子域>.md`、`DECISIONS.md` 与 `docs/`。
