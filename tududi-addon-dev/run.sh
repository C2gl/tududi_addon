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

DB_FILE=$(jq --raw-output '.db_file // "/data/production.sqlite3"' "$CONFIG_PATH")
export DB_FILE
log_info "Database file set to ${DB_FILE}"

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

# Ensure database, upload and backup directories exist
log_info "Creating necessary directories..."
if ! mkdir -p "$(dirname "$DB_FILE")" "$TUDUDI_UPLOAD_PATH" "$TUDUDI_BACKUP_PATH"; then
    log_fatal "Failed to create directories for database, uploads or backups"
fi

# Verify directories are writable
if [ ! -w "$(dirname "$DB_FILE")" ]; then
    log_fatal "Database directory $(dirname "$DB_FILE") is not writable"
fi

if [ ! -w "$TUDUDI_UPLOAD_PATH" ]; then
    log_fatal "Upload directory ${TUDUDI_UPLOAD_PATH} is not writable"
fi

if [ ! -w "$TUDUDI_BACKUP_PATH" ]; then
    log_fatal "Backup directory ${TUDUDI_BACKUP_PATH} is not writable"
fi

# Check if database needs initialization (file doesn't exist or is empty/corrupt)
if [ ! -f "$DB_FILE" ] || [ ! -s "$DB_FILE" ]; then
    log_info "Initializing new database..."
    cd /app/backend || log_fatal "Failed to change directory to /app/backend"
    
    if [ -f "scripts/db-init.js" ]; then
        if ! node scripts/db-init.js; then
            log_warning "Database initialization script failed - will attempt runtime initialization"
        else
            log_info "Database initialized successfully"
        fi
    else
        log_warning "Database initialization script not found - will attempt runtime initialization"
    fi
fi

# Run database migrations (CRITICAL for proper schema setup)
cd /app/backend || log_fatal "Failed to change directory to /app/backend"
log_info "Running database migrations..."
if command -v npx &> /dev/null; then
    if npx sequelize-cli db:migrate --config config/database.js 2>&1 | tee /tmp/migration.log; then
        log_info "Migrations completed successfully"
    else
        log_warning "Migration failed, but continuing startup (may be expected for new installations)"
        cat /tmp/migration.log || true
    fi
else
    log_warning "npx not found - skipping migrations"
fi

# Final tududi 1.x release: keep a fresh export for the move to tududi 2.x,
# which runs on PostgreSQL only and cannot read this SQLite database. The same
# script runs before every Home Assistant backup (backup_pre in config.yaml).
log_warning "This is the final tududi 1.x release. When updating this add-on to 2.x, keep 'Create backup' enabled in the update dialog (see the add-on documentation)."
log_info "Writing the pre-2.0 export..."
/usr/bin/tududi-backup-pre.sh || true

# Delegate to upstream entrypoints (prefer official scripts)
log_info "Looking for Tududi executable..."

if [ -x "/app/scripts/docker-entrypoint.sh" ]; then
    log_info "Using upstream entrypoint: /app/scripts/docker-entrypoint.sh"
    exec /app/scripts/docker-entrypoint.sh
fi

if [ -x "/app/backend/cmd/start.sh" ]; then
    log_info "Using upstream start script: /app/backend/cmd/start.sh"
    exec /app/backend/cmd/start.sh
fi

# Backwards-compatible fallbacks
if [ -x "/app/tududi" ]; then
    log_info "Executing /app/tududi"
    exec /app/tududi --port "${PORT}"
fi

if [ -f "/app/main.py" ]; then
    if ! command -v python3 &> /dev/null; then
        log_fatal "Python3 not found but main.py exists"
    fi
    log_info "Executing Python main.py"
    exec python3 /app/main.py --port "${PORT}"
fi

# If nothing worked, log error and list contents
log_error "No executable found to start Tududi"
log_error "Listing /app contents for debugging:"
ls -la /app || log_error "Failed to list /app directory"

if [ -d "/app/backend" ]; then
    log_error "Listing /app/backend contents:"
    ls -la /app/backend || log_error "Failed to list /app/backend directory"
fi

log_fatal "Failed to start Tududi - no valid executable found"
