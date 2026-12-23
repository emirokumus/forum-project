#!/bin/bash
set -e
export PATH="$PATH:/snap/bin"

FILE=$(mktemp)
trap 'rm -f "$FILE"' EXIT

docker exec project-db-1 pg_dump -U forum_admin -d forum -Fc > "$FILE"
aws s3 cp "$FILE" "s3://project-backups-017011574119/db/forum-$(date -u +%Y%m%d-%H%M%S).dump" --region eu-central-1
