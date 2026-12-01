#!/bin/bash
# Pre-2.0 export (add-on 1.15.1.1, the final tududi 1.x release).
#
# tududi 2.x runs on PostgreSQL only and cannot read this add-on's SQLite
# database. This script writes a full export that the 2.x add-on imports:
#   /data/backups/pre-2.0-export.json.gz     the export (all accounts)
#   /data/backups/pre-2.0-export.fingerprint row counts + newest change per
#                                             content table at export time
# and copies both to $TUDUDI_SHARE_DIR (/share/tududi or /share/tududi-dev)
# so they are visible outside the add-on.
#
# It runs on every add-on start (from run.sh) and before every Home Assistant
# backup (backup_pre in config.yaml), which includes the "create backup"
# option of an add-on update - so the export is fresh at update time.
#
# The 2.x add-on recomputes the fingerprint from the SQLite file and only
# migrates when it matches. This script never fails its caller.

log() { echo "[tududi-export] $*"; }

OPTIONS=/data/options.json
DB_FILE="${DB_FILE:-$(jq -r '.db_file // "/data/production.sqlite3"' "$OPTIONS" 2>/dev/null)}"
DB_FILE="${DB_FILE:-/data/production.sqlite3}"
SHARE_DIR="${TUDUDI_SHARE_DIR:-/share/tududi}"
OUT_DIR=/data/backups
OUT="$OUT_DIR/pre-2.0-export.json.gz"
FP="$OUT_DIR/pre-2.0-export.fingerprint"

# Content tables: row count + newest updated_at. Housekeeping tables
# (sessions, rate limits, notifications, visit counts, ...) are left out on
# purpose - they change on every login or by the scheduler.
FP_TABLES_UPDATED="tasks projects notes areas tags inbox_items goals people views comments task_relations daily_plans daily_plan_items task_attachments note_attachments project_attachments inbox_item_attachments webhooks calendar_feeds user_groups group_shares"
# Tables without a usable updated_at: row count only.
FP_TABLES_COUNT="users tasks_tags notes_tags projects_tags recurring_completions task_events"

fingerprint() {
    local db="$1" existing sql="" t
    existing=$(sqlite3 -readonly "$db" "select name from sqlite_master where type='table';") || return 1
    for t in $FP_TABLES_UPDATED; do
        grep -qx "$t" <<<"$existing" && sql+="select '$t', count(*), coalesce(max(updated_at),'') from \"$t\" union all "
    done
    for t in $FP_TABLES_COUNT; do
        grep -qx "$t" <<<"$existing" && sql+="select '$t', count(*), '' from \"$t\" union all "
    done
    [ -n "$sql" ] || return 1
    sqlite3 -readonly -separator '|' "$db" "${sql% union all };"
}

main() {
    if [ ! -s "$DB_FILE" ]; then
        log "No database at $DB_FILE yet, skipping export"
        return 0
    fi
    if ! command -v sqlite3 >/dev/null || [ ! -f /app/backend/scripts/tududi-addon-export.js ]; then
        log "WARNING: export tools missing, skipping export"
        return 0
    fi
    mkdir -p "$OUT_DIR" || { log "WARNING: cannot create $OUT_DIR"; return 0; }

    # Same key material as run.sh (encrypted fields stay encrypted in the export)
    if [ -z "$TUDUDI_SESSION_SECRET" ]; then
        TUDUDI_SESSION_SECRET=$(jq -r '.tududi_session_secret // ""' "$OPTIONS" 2>/dev/null)
        [ -z "$TUDUDI_SESSION_SECRET" ] && [ -f /data/.session_secret ] && TUDUDI_SESSION_SECRET=$(cat /data/.session_secret)
    fi

    local before after result rc
    before=$(fingerprint "$DB_FILE") || { log "WARNING: cannot read $DB_FILE, skipping export"; return 0; }

    result=$(cd /app/backend && NODE_ENV=production DB_FILE="$DB_FILE" \
        TUDUDI_SESSION_SECRET="$TUDUDI_SESSION_SECRET" \
        node scripts/tududi-addon-export.js "$OUT.tmp" 2>&1)
    rc=$?
    result=$(grep -vE '^\[Config\]|SQLite support ends|^Using database file' <<<"$result" | tail -n 5)
    if [ "$rc" = 3 ]; then
        log "No users yet, skipping export"; rm -f "$OUT.tmp"; return 0
    elif [ "$rc" != 0 ] || [ ! -s "$OUT.tmp" ]; then
        log "WARNING: export failed, previous export (if any) kept: $result"; rm -f "$OUT.tmp"; return 0
    fi

    after=$(fingerprint "$DB_FILE")
    if [ "$before" != "$after" ]; then
        log "WARNING: data changed during the export, previous export kept; it is retried on the next start or backup"
        rm -f "$OUT.tmp"; return 0
    fi

    mv -f "$OUT.tmp" "$OUT"
    {
        echo "# tududi pre-2.0 export fingerprint: table, rows, newest updated_at"
        echo "exported_at=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
        echo "db_file=$DB_FILE"
        echo "$after"
    } > "$FP.tmp" && mv -f "$FP.tmp" "$FP"
    log "Export written to $OUT ($result)"

    if mkdir -p "$SHARE_DIR" 2>/dev/null && cp -f "$OUT" "$FP" "$SHARE_DIR/" 2>/dev/null; then
        log "Copied to $SHARE_DIR"
    else
        log "WARNING: could not copy the export to $SHARE_DIR"
    fi
}

main
exit 0
