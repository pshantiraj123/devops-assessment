#!/usr/bin/env bash
# scripts/backup.sh
# Creates a timestamped custom-format pg_dump of the running local database.
set -euo pipefail

CONTAINER_NAME="hotelbookings-db"
DB_USER="app_admin"
DB_NAME="appdb"
BACKUP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/backups"
TIMESTAMP="$(date +%Y%m%d_%H%M%S)"
BACKUP_FILE="${BACKUP_DIR}/appdb_${TIMESTAMP}.dump"

mkdir -p "${BACKUP_DIR}"

if ! docker ps --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
    echo "ERROR: container '${CONTAINER_NAME}' is not running. Start it with: docker compose up -d" >&2
    exit 1
fi

echo "Backing up ${DB_NAME} from container ${CONTAINER_NAME}..."
docker exec -t "${CONTAINER_NAME}" pg_dump -U "${DB_USER}" -d "${DB_NAME}" -F custom -f "/tmp/backup.dump"
docker cp "${CONTAINER_NAME}:/tmp/backup.dump" "${BACKUP_FILE}"
docker exec "${CONTAINER_NAME}" rm -f /tmp/backup.dump

echo "Backup complete: ${BACKUP_FILE}"
