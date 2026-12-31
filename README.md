# state-keel

[![CI](https://github.com/Micah-Zheng/state-keel/actions/workflows/ci.yml/badge.svg)](https://github.com/Micah-Zheng/state-keel/actions/workflows/ci.yml)

**A zero-dependency Markdown state layer and Agent Skill for long-running, multi-repo AI engineering projects.**

[English](README.md) | [中文文档](README_CN.md)

---

## Why `state-keel`?

Most AI coding workflows focus on **single-repository feature development** (spec -> TDD -> PR). That works well for isolated codebases, but real-world **composite long-running projects** face a different failure mode:

- Multiple code repositories combined with live server, container, bastion, and incident operations
- Multi-week sessions that compact dozens of times and gradually lose operational truth
- Routine switching across models and clients (**Gemini / Antigravity <-> Claude Code <-> Codex <-> OpenCode**)

When you switch tools next month, your live topology, rejected approaches, design docs, and half-finished tasks remain locked inside the previous client's private memory directory (`brain/`, `.claude/projects/.../memory/`).

`state-keel` solves the **state layer**, orthogonal to whichever coding workflow or orchestrator you prefer:
> **Models and orchestrators are replaceable engines. Your project's keel is a plain-text ledger you own.**

---

## Where It Fits

| Layer | Responsibility | Relationship with `state-keel` |
|---|---|---|
| **Single-repo dev workflows** | Enforce spec, TDD, and PR discipline inside one code repo | Complementary — use inside individual code repos when needed |
| **Multi-agent orchestrators** | Dispatch parallel agents, worktrees, and task boards | Complementary — `state-keel` gives every worker the same source of truth |
| **`state-keel` (State Layer)** | **Model-agnostic state sovereignty & lossless cross-tool handoff** | Zero-dependency foundation that survives any model or tool switch |

---

## Architecture

```text
<project-hub>/
├── AGENTS.md              # Static charter (<=150 lines; read natively by OpenAI Codex / ChatGPT / OpenCode / Cursor)
├── CLAUDE.md              # Thin wrapper (@AGENTS.md + Claude-only notes, <=25 lines)
├── GEMINI.md              # Thin wrapper (points to AGENTS.md + Gemini notes, <=25 lines)
├── STATE.md               # L1 live dashboard (<=150 lines): current truth + L2 links
├── DECISIONS.md           # Append-only ADR/ops trade-off ledger
├── state/                 # L2 domain inventories (infra.md, customers.md, services.md)
├── tasks/
│   ├── active/            # Open tasks & handoffs (read on takeover)
│   └── archive/YYYY-MM/   # Archived tasks by month
└── docs/                  # Durable specs, designs, acceptance & incident reports
```

### Four Design Principles

1. **Single Master + Thin Wrappers**: Put 95% of rules in `AGENTS.md` (natively read by OpenAI Codex / ChatGPT, OpenCode, and Cursor, so no wrapper is needed for them). Keep `CLAUDE.md` (`@AGENTS.md`) and `GEMINI.md` under 25 lines so rules never drift and clients that scan both `AGENTS.md` and `GEMINI.md` do not double-load tokens.
2. **L1/L2 Progressive State Loading**: Cap `STATE.md` at 150 lines so every fresh session gets an accurate 30-second briefing without attention dilution. Offload bulky inventories (host lists, port tables, tenant matrices) to `state/<domain>.md` and link them from `STATE.md`.
3. **`[StateSync]` Self-Check Footer**: Require milestone replies to end with `[StateSync: updated <files>]` or `[StateSync: no state change]` to prevent silent doc drift during intense debugging sessions.
4. **5-Step `checkpoint` Handoff**: One command before switching models or resetting a bloated session rescues private `brain/`/`memory/` docs into `docs/`, refreshes L1/L2 state, archives closed tasks, audits stale Git worktrees, and commits a local docs snapshot.

---

## Quick Start

### 1. CLI Usage (Zero Dependencies — Pure Bash)

```bash
git clone https://github.com/Micah-Zheng/state-keel.git
export PATH="$PWD/state-keel/bin:$PATH"

# Initialize a new or existing multi-repo project hub (English or Chinese)
state-keel init --lang en --git ~/my-ops-hub "My Ops Hub"
state-keel init --lang zh --git ~/my-ops-hub "我的项目总控"

# Run deterministic hygiene checks (line caps, wrappers, secret scan, STATE.md links, active tasks, worktrees)
state-keel check ~/my-ops-hub
```

Example output of `state-keel check`:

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

### 2. Agent Skill Usage (Claude Code / Antigravity / Codex / OpenCode)

Install the bundled standard skill (`skills/state-keel/SKILL.md`):

```bash
# Install for all supported clients (claude, gemini, codex, opencode)
state-keel install-skill --target all

# Or target a single client / custom skills directory
state-keel install-skill --target opencode
state-keel install-skill --dir ~/.agents/skills
```

Then talk to any AI client naturally:
- **Bootstrap**: `"Use state-keel to set up a project hub for this directory."`
- **Before switching models / resetting a long session**: `"checkpoint"`
- **Takeover in a new tool or session**: `"Read AGENTS.md, STATE.md, and tasks/active/ to take over this project."`

---

## Example

See [examples/multi-repo-ops/](examples/multi-repo-ops/) for a complete sanitized hub layout.

## License

[MIT](LICENSE)
