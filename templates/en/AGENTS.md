# {{PROJECT_NAME}} — Project Hub Charter (AGENTS.md)

> Single static entry point across all models and clients (`CLAUDE.md` and `GEMINI.md` are thin wrappers pointing here).
> Rule of separation: **Static rules live in `AGENTS.md`, live operational truth lives in `STATE.md` (+ `state/`), key trade-offs append to `DECISIONS.md`**. Keep this file under 150 lines.

## 1. Directory & Repository Map

| Path | Responsibility | Notes |
|---|---|---|
| `./` | Hub root (charter, state, decisions, tasks) | Start all coordinator sessions here |
| `docs/` | Durable specs, design docs, acceptance & incident reports | Never leave deliverables only in private tool memory |
| `state/` | L2 domain state details (`infra.md`, `services.md`, etc.) | Loaded on demand from `STATE.md` links |
| `tasks/active/` | Open tasks and active handoffs | Read on session takeover |
| `tasks/archive/` | Completed tasks archived by `YYYY-MM/` | Move here immediately upon closure |

## 2. Production & Security Redlines

- **Zero plaintext secrets**: Never write passwords, private keys, API tokens, or webhook secrets into Markdown files or Git. Fetch via secret managers (e.g., 1Password CLI `op`) or scoped environment variables.
- **Change gates**: Before modifying production configs, restarting live services, migrating databases, or changing DNS/firewall/alert routing, state blast radius + rollback path and obtain explicit operator approval.
- **Worktree isolation**: Use isolated Git worktrees for concurrent work in the same repository; prune merged/stale worktrees promptly.

## 3. Cross-Model Anti-Amnesia Rules (Mandatory)

1. **Close-the-loop state sync + self-check footer**: Any task that changes infrastructure topology, live services, alert rules, architecture, or task closure must update `STATE.md` (and relevant `state/<domain>.md`) before reporting completion, and append major trade-offs to `DECISIONS.md`. End such replies with `[StateSync: updated <files>]` or `[StateSync: no state change]`.
2. **No stranded deliverables**: Durable specs, designs, postmortems, and handover boards must be saved under `docs/` — never left solely inside client-private directories (`~/.gemini/antigravity/brain/`, `~/.claude/projects/.../memory/`, etc.).
3. **`checkpoint` handoff protocol**: When the operator sends `checkpoint` (before switching models or resetting a bloated session), execute all 5 steps and output a concise summary:
   1. Sync unsaved durable artifacts from client-private directories into `docs/`;
   2. Overwrite `STATE.md` to current live truth (<= 150 lines; push bulky details to `state/<domain>.md` with links);
   3. Move closed items from `tasks/active/` to `tasks/archive/YYYY-MM/`;
   4. Audit linked repos for stale/merged Git worktrees and report cleanup candidates;
   5. If the hub root is a Git repo, commit a local state snapshot (`git add -A && git commit -m "checkpoint: <summary>"`).

## 4. Cold-Start Takeover Order

When switching models (Gemini / Claude / Codex) or starting a fresh session, read only three places first:
1. `AGENTS.md` (this file)
2. `STATE.md` (live L1 overview)
3. `tasks/active/` (open work)
Drill into `state/<domain>.md`, `DECISIONS.md`, and `docs/` only on demand.
