#!/bin/sh
# Runs once, on first start of an empty Postgres volume.
# Creates a separate database + least-privilege user for the monitor app,
# so n8n's internal tables and our business data stay apart.
set -eu

psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" \
  -v app_user="$APP_DB_USER" -v app_pass="$APP_DB_PASSWORD" -v app_db="$APP_DB_NAME" <<'SQL'
CREATE USER :"app_user" WITH PASSWORD :'app_pass';
CREATE DATABASE :"app_db" OWNER :"app_user";
REVOKE ALL ON DATABASE :"app_db" FROM PUBLIC;
SQL
