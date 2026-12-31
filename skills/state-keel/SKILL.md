---
name: state-keel
description: >-
  Model-agnostic state layer and handoff protocol for long-running, multi-repo,
  and ops+delivery engineering projects. Use when bootstrapping a project hub
  (AGENTS.md + thin CLAUDE.md/GEMINI.md + L1 STATE.md / L2 state/ + DECISIONS.md
  + tasks/), taking over a project in a new session or after switching models
  (Gemini / Claude / Codex), enforcing [StateSync] updates, or executing a
  5-step checkpoint handoff before switching tools or resetting a long session.
---

# state-keel — Cross-Model State Layer Protocol

`state-keel` is a zero-dependency Markdown state layer designed for long-running,
multi-repo, ops + delivery projects where you routinely switch between models and
clients (Antigravity / Gemini, Claude Code, Codex, OpenCode) or run multi-agent
swarms.

Core rule: **Engines (models & orchestrators) are replaceable; the ledger lives
in plain Markdown under the project hub.**

## Architecture

```text
<project-hub>/
├── AGENTS.md           # Static charter (<=150 lines): map, redlines, protocol
├── CLAUDE.md           # Thin wrapper (@AGENTS.md + Claude-only notes, <=25 lines)
├── GEMINI.md           # Thin wrapper (points to AGENTS.md + Gemini notes, <=25 lines)
├── STATE.md            # L1 live dashboard (<=150 lines): current truth + L2 links
├── DECISIONS.md        # Append-only decision log (date, choice, rationale, rejected)
├── state/              # L2 domain details (infra.md, customers.md, services.md, ...)
├── tasks/
│   ├── active/         # Open tasks / handoffs (read on takeover)
│   └── archive/YYYY-MM/# Closed tasks (moved out immediately when done)
└── docs/               # Durable specs, designs, postmortems, acceptance reports
```

---

## Workflow 1: Bootstrap a New or Legacy Project Hub

When the user asks to set up `state-keel` on a project:

1. **Audit first (read-only)**:
   - Identify the hub root and all linked sub-repositories / external project paths.
   - Check existing AI entry files (`AGENTS.md`, `CLAUDE.md`, `GEMINI.md`). Never discard existing operational redlines.
   - Check client-private directories for stranded deliverables (e.g., `~/.gemini/antigravity/brain/<cid>/`, `~/.claude/projects/<slug>/memory/`).
2. **Initialize the skeleton**:
   - Run `state-keel init [--lang en|zh] [--git] <hub-dir> "<Project Name>"` if the CLI is installed, or create the directory layout directly.
3. **Rescue stranded assets (non-destructive)**:
   - Copy durable design docs, proposals, handover boards, and reports from client-private directories into `<hub-dir>/docs/`. Never delete originals automatically.
4. **Separate static rules from dynamic state**:
   - Put unchanging directory maps, security/ops redlines, lock/deploy conventions, and the `checkpoint` protocol into `AGENTS.md` (<= 150 lines).
   - Reduce `CLAUDE.md` and `GEMINI.md` to thin wrappers (<= 25 lines) so rules never diverge and clients that read both `AGENTS.md` and `GEMINI.md` do not double-load tokens.
   - Populate `STATE.md` (<= 150 lines) with live truth; offload bulky tables (server lists, port matrices, customer lists) into `state/<domain>.md` and link them from `STATE.md`.
5. **Verify**:
   - Run `state-keel check <hub-dir>` (or verify manually: line caps, thin wrappers, zero plaintext secrets).

---

## Workflow 2: Cold-Start Takeover (New Session or Model Switch)

When taking over a `state-keel` project in a fresh session or different model:

1. Read **only three locations first** to minimize context noise:
   - `AGENTS.md`
   - `STATE.md`
   - `tasks/active/`
2. Follow links from `STATE.md` into specific `state/<domain>.md`, `DECISIONS.md`, or `docs/` **only as needed for the current task**.
3. Never write plaintext passwords, API keys, or private keys into any hub file.

---

## Workflow 3: Daily Operations & `[StateSync]` Self-Check

- Routine read-only queries, log checks, or tiny local fixes do **not** require touching `STATE.md`.
- Any milestone that changes infrastructure topology, live services, alert routing, architecture, or closes a task **must** update `STATE.md` (and relevant `state/<domain>.md`) and append key trade-offs to `DECISIONS.md` before reporting completion.
- End every milestone / state-affecting reply with a single self-check line:
  - `[StateSync: updated STATE.md, state/infra.md]`
  - or `[StateSync: no state change]`

---

## Workflow 4: 5-Step `checkpoint` Protocol (Before Model Switch or Session Reset)

When the user says `checkpoint` (or asks to hand off / wrap up a long session), execute all 5 steps strictly without writing any plaintext secrets:

1. **Asset rescue**: Inspect client-private directories (`brain/`, `memory/`) for unsaved durable deliverables and copy them into `docs/`.
2. **L1/L2 state refresh**: Overwrite `STATE.md` with current live truth (<= 150 lines). Push detailed inventories to `state/<domain>.md` and link them from `STATE.md`. Append major decisions/rejections to `DECISIONS.md`.
3. **Task lifecycle hygiene**: Move closed items from `tasks/active/` to `tasks/archive/YYYY-MM/`. Create concise task cards in `tasks/active/` for remaining open work.
4. **Worktree audit**: Check linked Git repos for merged or stale worktrees (`git worktree list`) and report cleanup candidates (do not force-delete dirty worktrees without confirmation).
5. **Local snapshot**: If the hub root is a Git repo, run a state snapshot commit (`git add -A && git commit -m "checkpoint: <short summary>"`) and return a <= 5-line verification summary.
