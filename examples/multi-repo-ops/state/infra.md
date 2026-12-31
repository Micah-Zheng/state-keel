# Infrastructure Inventory (L2 Detail)

| Host Alias | Role | Region | Status | Notes |
|---|---|---|---|---|
| `sg-gw-01` | Primary API Gateway | SG-1 | Active | Caddy + Go service |
| `sg-pool-01` | Worker Pool Node | SG-1 | Active | Docker Compose |
| `eu-legacy-01` | Pre-migration Host | EU-1 | Draining | Retain until backup verification closes |
