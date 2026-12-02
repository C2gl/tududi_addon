#!/usr/bin/with-contenv bashio
set -e

# Enhanced error handling
set -o pipefail  # Catch errors in pipes
# Note: set -u is not used because bashio environment may have unset variables

# Logging functions
log_info() {
    bashio::log.info "$1"
}

log_error() {
    bashio::log.error "$1"
}

log_warning() {
    bashio::log.warning "$1"
}

log_fatal() {
    bashio::log.fatal "$1"
    exit 1
}

log_info "Starting Tududi add-on..."

# Read configuration from options.json
CONFIG_PATH=/data/options.json

# Validate config file exists and is readable
if [ ! -f "$CONFIG_PATH" ]; then
    log_fatal "Configuration file not found at ${CONFIG_PATH}"
fi

if [ ! -r "$CONFIG_PATH" ]; then
    log_fatal "Configuration file at ${CONFIG_PATH} is not readable"
fi

# Validate jq is available
if ! command -v jq &> /dev/null; then
    log_fatal "jq command not found - required for configuration parsing"
fi

# Port handling:
# The port must match ingress_port (3002) in config.yaml. If they don't match,
# HA ingress will forward traffic to the wrong port and the addon won't be
# accessible. The port option is hidden from the UI (int?, no default in
# options) so users don't accidentally change it. Default is 3002.
PORT=$(jq --raw-output '.port // 3002' "$CONFIG_PATH")
if ! [[ "$PORT" =~ ^[0-9]+$ ]] || [ "$PORT" -lt 1 ] || [ "$PORT" -gt 65535 ]; then
    log_fatal "Invalid port number: ${PORT}. Must be between 1 and 65535"
fi
if [ "$PORT" -ne 3002 ]; then
    log_warning "Port is set to ${PORT} but the addon definition requires port 3002 (ingress_port and ports mapping are hardcoded) - ingress access will not work"
fi
export PORT
log_info "Tududi will run on port ${PORT}"

# Export optional add-on options if set (do not log secrets)
TUDUDI_USER_EMAIL=$(jq --raw-output '.tududi_user_email // ""' "$CONFIG_PATH")
if [ -n "$TUDUDI_USER_EMAIL" ]; then
    # Basic email validation
    if [[ ! "$TUDUDI_USER_EMAIL" =~ ^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$ ]]; then
        log_warning "TUDUDI_USER_EMAIL format appears invalid: ${TUDUDI_USER_EMAIL}"
    fi
    export TUDUDI_USER_EMAIL
    log_info "TUDUDI_USER_EMAIL configured"
fi

TUDUDI_USER_PASSWORD=$(jq --raw-output '.tududi_user_password // ""' "$CONFIG_PATH")
if [ -n "$TUDUDI_USER_PASSWORD" ]; then
    if [ ${#TUDUDI_USER_PASSWORD} -lt 8 ]; then
        log_warning "TUDUDI_USER_PASSWORD is shorter than 8 characters - consider using a stronger password"
    fi
    export TUDUDI_USER_PASSWORD
    log_info "TUDUDI_USER_PASSWORD configured"
fi

# Session secret handling:
# The session secret is used to sign browser session cookies. Without a stable
# secret, all user sessions are invalidated every time the addon restarts.
#
# Priority:
#   1. If tududi_session_secret is set in addon options, use that (manual override).
#   2. Otherwise, auto-generate a cryptographically strong 64-byte hex secret
#      on first start and persist it to /data/.session_secret (chmod 600).
#      On subsequent starts, the persisted secret is reused.
#
# The config field is optional (str?) and omitted from default options, so most
# users never need to think about it — auto-generation handles everything.
#
# Uses Node.js crypto (always available) instead of openssl (not in Alpine base).
TUDUDI_SESSION_SECRET=$(jq --raw-output '.tududi_session_secret // ""' "$CONFIG_PATH")
if [ -n "$TUDUDI_SESSION_SECRET" ]; then
    if [ ${#TUDUDI_SESSION_SECRET} -lt 16 ]; then
        log_warning "TUDUDI_SESSION_SECRET is shorter than 16 characters - security may be compromised"
    fi
    export TUDUDI_SESSION_SECRET
    log_info "TUDUDI_SESSION_SECRET configured (from addon options)"
else
    SECRET_FILE="/data/.session_secret"
    if [ ! -f "$SECRET_FILE" ]; then
        if ! ( umask 077 && node -e "process.stdout.write(require('crypto').randomBytes(64).toString('hex'))" > "$SECRET_FILE" ); then
            log_fatal "Failed to generate session secret"
        fi
        log_info "Generated new persistent session secret"
    else
        # Ensure existing secret file has correct permissions
        chmod 600 "$SECRET_FILE" 2>/dev/null || true
    fi
    if ! TUDUDI_SESSION_SECRET=$(cat "$SECRET_FILE"); then
        log_fatal "Failed to read session secret file ${SECRET_FILE} - check file permissions and disk health"
    fi
    if [ -z "$TUDUDI_SESSION_SECRET" ]; then
        log_fatal "Session secret file ${SECRET_FILE} is empty - delete it and restart to regenerate"
    fi
    # Validate persisted secret (same checks as manual secret above)
    if [ ${#TUDUDI_SESSION_SECRET} -lt 16 ]; then
        log_warning "Persistent session secret in ${SECRET_FILE} is shorter than 16 characters - security may be compromised"
    fi
    if ! [[ "$TUDUDI_SESSION_SECRET" =~ ^[0-9a-fA-F]+$ ]]; then
        log_warning "Persistent session secret in ${SECRET_FILE} contains non-hex characters; this may indicate a legacy or custom secret"
    fi
    export TUDUDI_SESSION_SECRET
    log_info "TUDUDI_SESSION_SECRET loaded from persistent storage"
fi

DISABLE_TELEGRAM=$(jq --raw-output '.disable_telegram // false' "$CONFIG_PATH")
if [ "$DISABLE_TELEGRAM" = "true" ]; then
    export DISABLE_TELEGRAM=true
    log_info "Telegram integration disabled"
fi

DISABLE_SCHEDULER=$(jq --raw-output '.disable_scheduler // false' "$CONFIG_PATH")
if [ "$DISABLE_SCHEDULER" = "true" ]; then
    export DISABLE_SCHEDULER=true
    log_info "Scheduler disabled"
fi

# Use /data for persistent storage (Home Assistant managed)
UPLOAD_PATH=$(jq --raw-output '.upload_path // "/data/uploads"' "$CONFIG_PATH")
export TUDUDI_UPLOAD_PATH="$UPLOAD_PATH"
log_info "Upload path set to ${TUDUDI_UPLOAD_PATH}"

# Per-user backup exports (Profile > Backup). Upstream defaults to a path
# inside the image, which is lost on every addon update, so keep them in /data
# where they persist and are included in Home Assistant backups.
export TUDUDI_BACKUP_PATH="/data/backups"
log_info "Backup path set to ${TUDUDI_BACKUP_PATH}"

# db_file: location of the tududi 1.x SQLite database. tududi 2.x runs on the
# bundled PostgreSQL; this path is only used to find 1.x data to move.
LEGACY_DB=$(jq --raw-output '.db_file // "/data/production.sqlite3"' "$CONFIG_PATH")

# Set NODE_ENV to production
export NODE_ENV=production

# Trust proxy - required because HA ingress is a reverse proxy in front of
# the addon. Without this, Express ignores X-Forwarded-* headers, so:
#   * req.secure is false even though the client connection is HTTPS
#   * the secure-flagged session cookie set on /api/login is not honored
#     on the round-trip -> every subsequent /api/* returns 401
# This regression became visible in tududi v1.0.0+ after upstream #1008
# tied cookie.secure to NODE_ENV (now true here). Defaulting trust proxy on
# is safe because HA ingress is always the reverse proxy in front of an
# addon. Disable only in advanced non-ingress setups where the upstream
# proxy is not trusted. Upstream context: chrisvel/tududi#1023.
TUDUDI_TRUST_PROXY=$(jq --raw-output '.tududi_trust_proxy // true' "$CONFIG_PATH")
if [ "$TUDUDI_TRUST_PROXY" = "true" ]; then
    export TUDUDI_TRUST_PROXY=true
    log_info "Trust proxy enabled for HA ingress"
else
    export TUDUDI_TRUST_PROXY=false
    log_warning "Trust proxy disabled - login will fail behind HA ingress. Only use this for advanced non-ingress setups."
fi

# MCP server: always available since upstream v1.6.0 (chrisvel/tududi#1632
# dropped the FF_ENABLE_MCP gate). The /api/mcp/* endpoints stay protected by
# a Bearer API token generated in Profile > API Keys.

# Set CORS allowed origins for Home Assistant ingress
# Use wildcard to allow all origins when behind ingress proxy
# Home Assistant's ingress handles the actual security
export TUDUDI_ALLOWED_ORIGINS="*"

# Ensure upload and backup directories exist
if ! mkdir -p "$TUDUDI_UPLOAD_PATH" "$TUDUDI_BACKUP_PATH"; then
    log_fatal "Failed to create directories for uploads or backups"
fi
if [ ! -w "$TUDUDI_UPLOAD_PATH" ]; then
    log_fatal "Upload directory ${TUDUDI_UPLOAD_PATH} is not writable"
fi
if [ ! -w "$TUDUDI_BACKUP_PATH" ]; then
    log_fatal "Backup directory ${TUDUDI_BACKUP_PATH} is not writable"
fi

# ---------------------------------------------------------------------------
# Bundled PostgreSQL (tududi 2.x runs on PostgreSQL only).
# Data in /data/postgres, reachable on 127.0.0.1 inside the container only.
# ---------------------------------------------------------------------------
PGDATA=/data/postgres
PG_SOCKET_DIR=/run/postgresql
PG_PASSWORD_FILE=/data/.postgres_password
PG_DB=tududi
PG_USER=tududi

PG_BIN=""
for d in /usr/libexec/postgresql17 /usr/lib/postgresql/*/bin /usr/bin; do
    if [ -x "$d/pg_ctl" ] && [ -x "$d/initdb" ]; then PG_BIN="$d"; break; fi
done
[ -n "$PG_BIN" ] || log_fatal "PostgreSQL binaries not found"

as_postgres() { su-exec postgres "$@"; }
psql_admin() { as_postgres "$PG_BIN/psql" -h "$PG_SOCKET_DIR" -U postgres -v ON_ERROR_STOP=1 -qAt "$@"; }

stop_postgres() {
    if as_postgres "$PG_BIN/pg_ctl" -D "$PGDATA" status >/dev/null 2>&1; then
        log_info "Stopping PostgreSQL..."
        as_postgres "$PG_BIN/pg_ctl" -D "$PGDATA" -m fast -w stop >/dev/null || true
    fi
}

start_postgres() {
    mkdir -p "$PG_SOCKET_DIR" "$PGDATA"
    chown postgres:postgres "$PG_SOCKET_DIR" "$PGDATA"
    chmod 700 "$PGDATA"

    if [ ! -s "$PGDATA/PG_VERSION" ]; then
        log_info "Initializing the bundled PostgreSQL database..."
        as_postgres "$PG_BIN/initdb" -D "$PGDATA" -U postgres -E UTF8 --locale=C \
            --auth-local=trust --auth-host=scram-sha-256 >/dev/null \
            || log_fatal "PostgreSQL initdb failed"
    fi
    if [ ! -s "$PG_PASSWORD_FILE" ]; then
        ( umask 077 && node -e "process.stdout.write(require('crypto').randomBytes(24).toString('hex'))" > "$PG_PASSWORD_FILE" ) \
            || log_fatal "Failed to generate the PostgreSQL password"
    fi
    PG_PASSWORD=$(cat "$PG_PASSWORD_FILE")

    # A stale pid file after a hard stop is cleaned up by pg_ctl itself
    log_info "Starting PostgreSQL..."
    if ! as_postgres "$PG_BIN/pg_ctl" -D "$PGDATA" -w -t 60 \
        -o "-c listen_addresses=127.0.0.1 -c port=5432 -k $PG_SOCKET_DIR" start; then
        log_fatal "PostgreSQL failed to start"
    fi

    if [ "$(psql_admin -c "SELECT 1 FROM pg_roles WHERE rolname='$PG_USER'")" != "1" ]; then
        psql_admin -c "CREATE ROLE $PG_USER LOGIN PASSWORD '$PG_PASSWORD'" || log_fatal "Failed to create the PostgreSQL role"
    else
        psql_admin -c "ALTER ROLE $PG_USER PASSWORD '$PG_PASSWORD'" >/dev/null || log_fatal "Failed to set the PostgreSQL password"
    fi
    if [ "$(psql_admin -c "SELECT 1 FROM pg_database WHERE datname='$PG_DB'")" != "1" ]; then
        psql_admin -c "CREATE DATABASE $PG_DB OWNER $PG_USER" || log_fatal "Failed to create the PostgreSQL database"
    fi
}

# Connection settings for tududi 2.x (backend/config/database-settings.js)
pg_env() {
    env DB_HOST=127.0.0.1 DB_PORT=5432 DB_NAME="$PG_DB" DB_USER="$PG_USER" DB_PASSWORD="$PG_PASSWORD" "$@"
}

start_postgres

# ---------------------------------------------------------------------------
# One-time move of tududi 1.x data (SQLite) to PostgreSQL.
# The 1.x bridge (/opt/tududi-1x: v1.15.1 backend on the 2.x node_modules)
# brings a COPY of the SQLite database up to 1.15.1 and exports it; tududi
# 2.x imports the export. The original SQLite files are only renamed (to
# *.pre-2.0) after the import has been verified. On any failure the add-on
# stops and the SQLite files stay untouched; the next start begins again
# from an empty PostgreSQL database.
# ---------------------------------------------------------------------------
MARKER=/data/.migrated-to-postgres
WORK=/data/migration-tmp
SHARE_DIR="${TUDUDI_SHARE_DIR:-/share/tududi}"
BRIDGE=/opt/tududi-1x/backend
# Content tables compared after the import: PostgreSQL must have at least as
# many rows as the 1.x database (2.x may add its own rows, never lose any).
VERIFY_TABLES="users tasks projects notes areas tags inbox_items goals people views comments task_relations daily_plans daily_plan_items task_attachments note_attachments project_attachments inbox_item_attachments webhooks calendar_feeds user_groups group_shares tasks_tags notes_tags projects_tags"

migration_failed() {
    log_error "$1"
    log_error "Your 1.x data has NOT been changed (still in ${LEGACY_DB})."
    log_error "Fix the cause and start the add-on again to retry, or restore the backup made before the update to go back to 1.x."
    stop_postgres
    exit 1
}

rename_legacy_files() {
    local f
    for f in "$LEGACY_DB" "$LEGACY_DB-wal" "$LEGACY_DB-shm"; do
        if [ -e "$f" ]; then mv -f "$f" "$f.pre-2.0" || return 1; fi
    done
}

migrate_from_sqlite() {
    log_warning "Found tududi 1.x data in ${LEGACY_DB}: moving it to PostgreSQL (one-time)..."
    rm -rf "$WORK" && mkdir -p "$WORK" && chmod 700 "$WORK" || migration_failed "Cannot create ${WORK}"

    # Start every attempt from an empty database (a failed import can leave
    # half of the data behind)
    psql_admin -c "DROP DATABASE IF EXISTS $PG_DB WITH (FORCE)" -c "CREATE DATABASE $PG_DB OWNER $PG_USER" \
        || migration_failed "Could not reset the PostgreSQL database"

    # Work on a copy, including the WAL files (recent changes may live there)
    local f
    for f in "$LEGACY_DB" "$LEGACY_DB-wal" "$LEGACY_DB-shm"; do
        if [ -e "$f" ]; then cp -p "$f" "$WORK/legacy.sqlite3${f#"$LEGACY_DB"}" || migration_failed "Cannot copy $f"; fi
    done

    local bridge_env=(env -u DB_HOST -u DB_PORT -u DB_NAME -u DB_USER -u DB_PASSWORD -u DATABASE_URL -u DB_DIALECT
        NODE_ENV=production DB_FILE="$WORK/legacy.sqlite3" TUDUDI_UPLOAD_PATH="$TUDUDI_UPLOAD_PATH"
        TUDUDI_SESSION_SECRET="$TUDUDI_SESSION_SECRET")

    log_info "Bringing the copy up to tududi 1.15.1..."
    ( cd "$BRIDGE" && "${bridge_env[@]}" node /app/node_modules/sequelize-cli/lib/sequelize db:migrate --config config/database.js ) \
        > "$WORK/bridge-migrate.log" 2>&1 \
        || { tail -n 20 "$WORK/bridge-migrate.log"; migration_failed "Upgrading the copy of the 1.x database failed"; }

    log_info "Exporting the 1.x data..."
    local rc=0
    ( cd "$BRIDGE" && "${bridge_env[@]}" node scripts/tududi-bridge-export.js "$WORK/export.json.gz" "$WORK/admin.json" ) \
        > "$WORK/export.log" 2>&1 || rc=$?
    if [ "$rc" = 3 ]; then
        log_info "The 1.x database has no users, nothing to move"
        rename_legacy_files || migration_failed "Could not rename the 1.x database files"
        echo "migrated_at=$(date -u +%Y-%m-%dT%H:%M:%SZ) (empty 1.x database)" > "$MARKER"
        rm -rf "$WORK"
        return 0
    elif [ "$rc" != 0 ]; then
        tail -n 20 "$WORK/export.log"
        migration_failed "Exporting the 1.x data failed"
    fi
    log_info "Export: $(tail -n 1 "$WORK/export.log")"

    # Keep the export: in /data/backups (part of HA backups) and in /share
    local stamp; stamp=$(date -u +%Y%m%d-%H%M%S)
    cp "$WORK/export.json.gz" "$TUDUDI_BACKUP_PATH/pre-2.0-export-$stamp.json.gz" || true
    if mkdir -p "$SHARE_DIR" 2>/dev/null && cp "$WORK/export.json.gz" "$SHARE_DIR/pre-2.0-export-$stamp.json.gz" 2>/dev/null; then
        log_info "A copy of the export is in ${SHARE_DIR}"
    else
        log_warning "Could not copy the export to ${SHARE_DIR}"
    fi

    log_info "Creating the tududi 2.x database schema..."
    ( cd /app/backend && pg_env node scripts/with-db-lock.js node scripts/db-prepare.js \
        && pg_env node scripts/with-db-lock.js node /app/node_modules/sequelize-cli/lib/sequelize db:migrate --config config/database.js ) \
        > "$WORK/schema.log" 2>&1 \
        || { tail -n 20 "$WORK/schema.log"; migration_failed "Creating the PostgreSQL schema failed"; }

    log_info "Importing into PostgreSQL..."
    ( cd /app/backend && pg_env node scripts/tududi-addon-import.js "$WORK/export.json.gz" "$WORK/admin.json" ) \
        > "$WORK/import.log" 2>&1 \
        || { tail -n 20 "$WORK/import.log"; migration_failed "Importing into PostgreSQL failed"; }
    local result; result=$(grep '^{' "$WORK/import.log" | tail -n 1)
    local admin_email; admin_email=$(jq -r '.admin_email // ""' <<<"$result")
    log_info "Imported; the 1.x admin ${admin_email} keeps their password"
    if [ -n "$TUDUDI_USER_EMAIL" ] && [ "${TUDUDI_USER_EMAIL,,}" != "${admin_email,,}" ]; then
        log_warning "The add-on option tududi_user_email (${TUDUDI_USER_EMAIL}) differs from the 1.x admin (${admin_email}). Sign in as ${admin_email}; update the option to avoid an extra admin account."
    fi

    # Verify: nothing skipped that should have come across, no rows missing
    local skipped
    skipped=$(jq -r '[.stats.calendar_feeds.skipped // 0, .stats.webhooks.skipped // 0] | add' <<<"$result")
    if [ "$skipped" != "0" ]; then
        migration_failed "Calendar feeds or webhooks could not be decrypted (skipped: ${skipped}). The session secret differs from the one 1.x used."
    fi
    local t lite pg missing=""
    for t in $VERIFY_TABLES; do
        lite=$(sqlite3 -readonly "$WORK/legacy.sqlite3" "SELECT count(*) FROM \"$t\"" 2>/dev/null) || continue
        pg=$(psql_admin -d "$PG_DB" -c "SELECT count(*) FROM \"$t\"" 2>/dev/null) || pg=0
        if [ "${pg:-0}" -lt "${lite:-0}" ]; then missing+=" $t($pg<$lite)"; fi
    done
    if [ -n "$missing" ]; then
        migration_failed "Verification failed, rows missing in PostgreSQL:${missing}"
    fi
    log_info "Verified: no rows missing"

    rename_legacy_files || migration_failed "Could not rename the 1.x database files"
    {
        echo "migrated_at=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
        echo "export=$TUDUDI_BACKUP_PATH/pre-2.0-export-$stamp.json.gz"
        echo "sqlite=${LEGACY_DB}.pre-2.0"
    } > "$MARKER"
    rm -rf "$WORK"
    log_info "Move to PostgreSQL complete. The 1.x database is kept as ${LEGACY_DB}.pre-2.0"
}

if [ ! -f "$MARKER" ] && [ -s "$LEGACY_DB" ]; then
    migrate_from_sqlite
fi

# ---------------------------------------------------------------------------
# Start tududi (upstream start.sh: schema, migrations, admin from options)
# and stop PostgreSQL cleanly when the add-on stops.
# ---------------------------------------------------------------------------
export DB_HOST=127.0.0.1 DB_PORT=5432 DB_NAME="$PG_DB" DB_USER="$PG_USER" DB_PASSWORD="$PG_PASSWORD"
cd /app/backend || log_fatal "Failed to change directory to /app/backend"
log_info "Starting Tududi..."
set +e
/app/backend/cmd/start.sh &
APP_PID=$!
trap 'kill -TERM "$APP_PID" 2>/dev/null' TERM INT
APP_RC=0
while kill -0 "$APP_PID" 2>/dev/null; do
    wait "$APP_PID"
    APP_RC=$?
done
stop_postgres
exit "$APP_RC"
