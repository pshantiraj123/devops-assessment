#!/usr/bin/env bash
# scripts/restore.sh
# Restores a backup dump into a brand-new database on the same Postgres
# instance, so the original data is never touched and restore correctness
# can be verified independently.
#
# Usage:
#   ./scripts/restore.sh                      # restores the most recent backup
#   ./scripts/restore.sh backups/appdb_XXXX.dump   # restores a specific backup
set -euo pipefail

CONTAINER_NAME="hotelbookings-db"
DB_USER="app_admin"
RESTORE_DB="appdb_restore_test"
BACKUP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/backups"

if [ $# -ge 1 ]; then
    BACKUP_FILE="$1"
else
    BACKUP_FILE="$(ls -t "${BACKUP_DIR}"/appdb_*.dump 2>/dev/null | head -n1 || true)"
fi

if [ -z "${BACKUP_FILE:-}" ] || [ ! -f "${BACKUP_FILE}" ]; then
    echo "ERROR: no backup file found. Run ./scripts/backup.sh first, or pass a path explicitly." >&2
    exit 1
fi

if ! docker ps --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
    echo "ERROR: container '${CONTAINER_NAME}' is not running. Start it with: docker compose up -d" >&2
    exit 1
fi

echo "Restoring $(basename "${BACKUP_FILE}") into fresh database '${RESTORE_DB}'..."

# Drop and recreate a clean target database so the restore starts from empty.
docker exec -u postgres "${CONTAINER_NAME}" psql -U "${DB_USER}" -d postgres \
    -c "DROP DATABASE IF EXISTS ${RESTORE_DB};"
docker exec -u postgres "${CONTAINER_NAME}" psql -U "${DB_USER}" -d postgres \
    -c "CREATE DATABASE ${RESTORE_DB};"

docker cp "${BACKUP_FILE}" "${CONTAINER_NAME}:/tmp/restore.dump"
docker exec "${CONTAINER_NAME}" pg_restore -U "${DB_USER}" -d "${RESTORE_DB}" /tmp/restore.dump
docker exec "${CONTAINER_NAME}" rm -f /tmp/restore.dump

echo ""
echo "Restore complete into database '${RESTORE_DB}'."
echo "Verify with:"
echo "  docker exec -it ${CONTAINER_NAME} psql -U ${DB_USER} -d ${RESTORE_DB} -c \"SELECT COUNT(*) FROM hotel_bookings;\""
echo "  docker exec -it ${CONTAINER_NAME} psql -U ${DB_USER} -d ${RESTORE_DB} -c \"SELECT COUNT(*) FROM booking_events;\""
