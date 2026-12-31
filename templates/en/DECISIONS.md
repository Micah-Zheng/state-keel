# {{PROJECT_NAME}} — Architectural & Ops Decision Log (DECISIONS.md)

> Rule: Append-only. Record **Date | Decision | Rationale | Rejected Alternatives** so future models do not re-propose already-rejected designs.

## {{TODAY}} | Adopt state-keel Cross-Model State Protocol
- **Decision**: Maintain a zero-dependency Markdown state layer (`AGENTS.md` + thin `CLAUDE.md`/`GEMINI.md` + L1 `STATE.md` / L2 `state/` + `DECISIONS.md` + `tasks/`).
- **Rationale**: Preserve full operational context across long horizons, multiple repositories, and frequent switches between Gemini, Claude, and Codex without framework lock-in.
- **Rejected**: Single-repo TDD/agile heavy frameworks for multi-repo ops coordination, and relying on client-private session memory.
