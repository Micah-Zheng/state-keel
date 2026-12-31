# Unified Webhook Alert Pipeline Design

- **Date**: 2026-12-30
- **Status**: Approved (Tenant A & B live; Tenant C migrating)
- **Owner**: Ops / Sentinel team

## Architecture

1. Producers emit structured JSON events to `alert-sentinel` over internal TLS.
2. `alert-sentinel` deduplicates by `(tenant_id, rule_id, resource_id)` within a 5-minute window.
3. Delivery channels pull webhook signing secrets from environment variables injected via `op` at service boot (never committed to Markdown or Git).

## Rollback Plan

If Tenant C webhook delivery errors exceed 1% over 10 minutes, re-enable the legacy polling cron on `sg1-ops-01` and revert Tenant C routing flag in `alert-sentinel`.
