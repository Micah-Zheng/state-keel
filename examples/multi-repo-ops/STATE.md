# Acme Cloud Ops — Live Truth (STATE.md)

> Last refreshed: 2026-12-31

## 1. Infrastructure Overview (details: [state/infra.md](state/infra.md))
- Bastion: `bastion.example.internal` (healthy, Ed25519 self-onboard active).
- Primary region: SG-1 (3 production nodes) + EU-1 failover (1 node, migration cleanup pending).

## 2. Services & Alerts
- `gateway-api`: `v2.4.1` running across SG-1; latency nominal.
- `alert-sentinel`: covering Tenant A and Tenant B; Tenant C webhook migration in progress.

## 3. Active Tasks (`tasks/active/`)
- [2026-12-31-webhook-alert-migration.md](tasks/active/2026-12-31-webhook-alert-migration.md): Migrate Tenant C alerts to unified webhook pipeline.

## 4. Open Risks
- Legacy EU-1 node still holds deprecated cron backups pending verification before decommission.
