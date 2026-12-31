# Migrate Tenant C Alerts to `alert-sentinel`

- **Owner**: Ops / Sentinel subagent
- **Status**: In progress
- **Goal**: Replace legacy polling alerts with unified webhook delivery and parity-check missing rules.
- **Done criteria**:
  - Feature parity diff confirmed with operator
  - Dry-run webhook verified
  - `STATE.md` updated and old cron disabled
