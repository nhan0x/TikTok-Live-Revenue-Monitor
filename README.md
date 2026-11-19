# TikTok LIVE Revenue Monitor

TikTok Shop Open API → backend (Node/TS) → PostgreSQL → n8n → Telegram.

## Status
| Phase | State |
|---|---|
| 1. API feasibility | Done: [docs/API_FEASIBILITY.md](docs/API_FEASIBILITY.md) |
| 2. Infrastructure | Written; must be verified on the VPS: [docs/INSTALLATION.md](docs/INSTALLATION.md) |
| 3–7 | Not started |

## Layout
```
backend/          Node.js + TypeScript service (OAuth, signing, normalization)
database/         SQL migrations (Phase 4)
n8n/workflows/    Importable workflow JSON (Phase 5)
infrastructure/   docker-compose.yml, Caddyfile, Postgres init
scripts/          Operational scripts (healthcheck)
docs/             Feasibility report and guides
```

## Branch workflow
- `main` is production. The VPS runs this branch.
- `staging` is where every new feature lands first.
- Feature flow:
  1. Create a branch from `staging` (`feat/<name>`).
  2. Merge it into `staging` and test on staging.
  3. When it is verified, merge `staging` into `main`.
