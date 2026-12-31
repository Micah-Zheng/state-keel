# state-keel

[![CI](https://github.com/Micah-Zheng/state-keel/actions/workflows/ci.yml/badge.svg)](https://github.com/Micah-Zheng/state-keel/actions/workflows/ci.yml)

**面向多仓库、运维与长周期复合型工程的零依赖 Markdown 状态层与通用 Agent Skill。**

[English](README.md) | [中文文档](README_CN.md)

---

## 为什么要做 `state-keel`？

大多数 AI 编程工作流专注于**单一代码仓的研发闭环**（需求规范 -> TDD -> PR），在纯开发场景很有效；但真实世界里的**复合型长期大工程**面临的是另一类痛点：

- 同时横跨多个代码仓、生产服务器/容器/堡垒机运维、监控告警与客户交付
- 单个会话跑满数周、经历十几次上下文压缩后，现网真相逐渐漂移
- 按月或按额度在 **Gemini (Antigravity) / Claude Code / Codex / OpenCode** 之间频繁切换

一旦换工具，过去几周积累的现网拓扑、架构取舍、设计稿和未完事项全被锁死在旧客户端的私有目录（`brain/`、`.claude/projects/.../memory/`）里，新模型只能从头摸黑。

`state-keel` 只解决最底层的**状态主权**，与你喜欢用的任何代码工作流或编排器正交互补：
> **模型和编排器只是可替换的发动机；项目的龙骨必须是一本牢牢攥在自己手里的纯文本账本。**

---

## 分层定位

| 层级 | 核心职责 | 与 `state-keel` 的关系 |
|---|---|---|
| **单仓研发工作流** | 约束单一代码仓内的规范、TDD 与 PR 纪律 | 互补——可在具体纯代码子仓内按需使用 |
| **多 Agent 编排引擎** | 负责多会话并发调度、看板派单与 Worktree 隔离 | 互补——`state-keel` 为所有并发 Agent 提供统一真相 |
| **`state-keel`（状态层）** | **跨模型无锁定、防失忆、30 秒无损交接** | 零依赖地基，换任何模型或工具都不丢上下文 |

---

## 目录骨架

```text
<project-hub>/
├── AGENTS.md              # 静态宪章（<=150 行；OpenAI Codex / ChatGPT / OpenCode / Cursor 原生直读）
├── CLAUDE.md              # 薄壳入口（@AGENTS.md + Claude 专属 3 行，<=25 行）
├── GEMINI.md              # 薄壳入口（指向 AGENTS.md + Gemini 专属 3 行，<=25 行）
├── STATE.md               # L1 现网总览面板（<=150 行）：此刻真相 + L2 明细指针
├── DECISIONS.md           # 只追加的架构与运维决策账本（防止换模后重提已否决方案）
├── state/                 # L2 子域明细（infra.md、customers.md、services.md 等，不限行数）
├── tasks/
│   ├── active/            # 当前未结项任务单（新会话接管必扫）
│   └── archive/YYYY-MM/   # 按月归档的历史任务
└── docs/                  # 持久化方案、设计稿、验收报告与故障复盘
```

### 四条核心设计原则

1. **单主文件 + 薄壳入口**：95% 公共规范只维护在 `AGENTS.md`（OpenAI Codex / ChatGPT、OpenCode、Cursor 均原生直读，无需额外薄壳）；`CLAUDE.md`（`@AGENTS.md`）与 `GEMINI.md` 控制在 25 行以内，既杜绝双份维护烂尾，也避免同时扫描 `AGENTS.md` 与 `GEMINI.md` 的客户端重复消耗 Token。
2. **L1 / L2 两级渐进加载**：`STATE.md` 严格压在 150 行以内充当“塔台大屏”，保证每次冷启动注意力不稀释；几十台机器、端口矩阵、客户清单拆入 `state/<子域>.md`，按需下钻读取。
3. **`[StateSync]` 末尾强制自检行**：要求里程碑级变更的回复末尾必须带一行 `[StateSync: 已更新 <文件>]` 或 `[StateSync: 无状态变更]`，显著降低长会话干活忘刷文档的概率。
4. **5 步 `checkpoint` 换模协议**：准备切模型或重开会话前发一句 `checkpoint`，固定完成：私有 `brain/memory` 资产迁出 -> 刷新 L1/L2 状态 -> 结项任务归档 -> 关联仓库 Worktree 体检 -> 本地文档 Git 快照提交。

---

## 快速上手

### 1. CLI 用法（零依赖纯 Bash）

```bash
git clone https://github.com/Micah-Zheng/state-keel.git
export PATH="$PWD/state-keel/bin:$PATH"

# 初始化新项目或老项目总控骨架（支持 --lang zh 或 en；--git 自动建纯文档本地仓并忽略嵌套子仓）
state-keel init --lang zh --git ~/my-ops-hub "我的运维与交付总控"

# 运行确定性体检（检查骨架、薄壳纪律、<=150 行上限、明文密钥扫描、STATE.md 断链、活跃任务数、残留 worktree）
state-keel check ~/my-ops-hub
```

`state-keel check` 运行效果示例：

```text
Checking state-keel hub: /path/to/examples/multi-repo-ops
------------------------------------------------------------
[PASS] Found AGENTS.md
[PASS] Found CLAUDE.md
[PASS] Found GEMINI.md
[PASS] Found STATE.md
[PASS] Found DECISIONS.md
[PASS] Found directory docs/
[PASS] Found directory tasks/active/
[PASS] CLAUDE.md is a valid thin wrapper (4 lines)
[PASS] GEMINI.md is a valid thin wrapper (5 lines)
[PASS] AGENTS.md within L1 cap (27/150 lines)
[PASS] STATE.md within L1 cap (17/150 lines)
[PASS] Secret hygiene scan clean (0 high-confidence secret patterns)
[PASS] STATE.md relative links valid (2 link(s) checked)
[PASS] tasks/active/ count healthy (1 active item(s))
[PASS] Nested repo worktree hygiene clean (0 extra worktree(s))
------------------------------------------------------------
Summary: 0 failure(s), 0 warning(s)
```

### 2. Agent Skill 用法（兼容 Claude Code / Antigravity / Codex / OpenCode）

一键软链安装内置的标准 Skill（`skills/state-keel/SKILL.md`）：

```bash
# 安装到全部已支持客户端（claude / gemini / codex / opencode）
state-keel install-skill --target all

# 或仅安装到指定客户端 / 自定义 skills 目录
state-keel install-skill --target opencode
state-keel install-skill --dir ~/.agents/skills
```

安装后在任意 AI 客户端中直接用自然语言触发：
- **给老项目装龙骨**：`用 state-keel 给当前目录建立跨模型总控层`
- **换模型 / 重开会话前收尾**：`checkpoint`
- **新会话 / 新模型冷启动接管**：`读 AGENTS.md、STATE.md 和 tasks/active/ 接管项目`

---

## 示例

完整脱敏的多仓库运维示范见 [examples/multi-repo-ops/](examples/multi-repo-ops/)。

## 协议

[MIT](LICENSE)
