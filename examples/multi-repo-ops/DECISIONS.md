# Acme Cloud Ops — Decision Log

## 2026-12-15 | Centralize SSH Access Behind Warpgate Bastion
- **Decision**: Route all operator and agent SSH access through `bastion.example.internal:2222`.
- **Rationale**: Unified audit logs, instant key revocation, zero shared root keys.
- **Rejected**: Distributing per-host root SSH keys to local developer machines.
