#!/usr/bin/env bash
# Verify the stack after `up -d`. Run from the repo root on the VPS.
set -uo pipefail
cd "$(dirname "$0")/.."
command -v docker >/dev/null || { echo "Docker is not installed. Run this on the VPS after installing Docker (docs/INSTALLATION.md step 2)."; exit 1; }
[ -f .env ] || { echo "No .env in $(pwd). Run: cp .env.example .env  and fill it in (docs/INSTALLATION.md step 4)."; exit 1; }
COMPOSE="docker compose -f infrastructure/docker-compose.yml --env-file .env"
set -a; . ./.env; set +a
fail=0

echo "== Container status =="
$COMPOSE ps

check() { # name, command
  if eval "$2" >/dev/null 2>&1; then echo "OK   $1"; else echo "FAIL $1"; fail=1; fi
}

echo "== Checks =="
check "postgres ready"          "$COMPOSE exec -T postgres pg_isready -U \"$POSTGRES_USER\""
check "app database exists"     "$COMPOSE exec -T postgres psql -U \"$POSTGRES_USER\" -lqt | cut -d'|' -f1 | grep -qw \"$APP_DB_NAME\""
check "backend /health (inner)" "$COMPOSE exec -T backend wget -qO- http://localhost:3000/health"
check "n8n /healthz (inner)"    "$COMPOSE exec -T n8n wget -qO- http://localhost:5678/healthz"
check "https n8n"               "curl -fsS https://$N8N_DOMAIN/healthz"
check "https api /health"       "curl -fsS https://$API_DOMAIN/health"
check "/internal blocked"       "[ \"\$(curl -s -o /dev/null -w '%{http_code}' https://$API_DOMAIN/internal/x)\" = 404 ]"

echo "== Memory =="
docker stats --no-stream --format 'table {{.Name}}\t{{.MemUsage}}\t{{.CPUPerc}}'

exit $fail
