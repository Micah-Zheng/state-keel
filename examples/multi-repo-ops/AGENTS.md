# Acme Cloud Ops — Project Hub Charter (AGENTS.md)

> Single static entry point across Gemini, Claude Code, and Codex.
> Static rules stay here; live truth goes to `STATE.md` (+ `state/`); trade-offs append to `DECISIONS.md`.

## 1. Repository & Directory Map

| Path | Responsibility | Notes |
|---|---|---|
| `./` | Ops & Delivery Hub | Start all coordinator sessions here |
| `state/` | L2 live details (`infra.md`, `customers.md`) | Linked from `STATE.md` |
| `tasks/active/` | Current open tasks | Read on session takeover |
| `docs/` | Architecture proposals, runbooks, postmortems | Never leave only in private tool memory |
| `../repos/gateway-api/` | Core API gateway service (Go) | Production deploys require approval |
| `../repos/alert-sentinel/` | Monitoring & webhook alert engine (TS) | Covers all production tenants |

## 2. Production Redlines

- All production SSH goes through the bastion (`bastion.example.internal:2222`) with `-o BatchMode=yes`.
- Never write credentials, API keys, or webhook secrets into Markdown or Git; fetch via secret manager (`op`).
- Backup production config files (`.bak-YYYYMMDD`) and confirm rollback steps before live changes.

## 3. Anti-Amnesia Rules

1. Update `STATE.md` (+ `state/<domain>.md`) on every topology, service, alert, or task-closure milestone; end replies with `[StateSync: updated <files>]` or `[StateSync: no state change]`.
2. Mirror every durable design/report into `docs/` (never strand in client `brain/` or `memory/`).
3. On `checkpoint`: rescue private docs -> refresh L1 `STATE.md` (<=150 lines) & L2 `state/` -> archive closed tasks -> audit worktrees -> local git commit.
