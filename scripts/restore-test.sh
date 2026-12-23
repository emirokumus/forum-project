#!/bin/bash
set -e
export PATH="$PATH:/snap/bin"

BUCKET=s3://project-backups-017011574119/db
FILE=$(mktemp)
trap 'rm -f "$FILE"' EXIT

LATEST=$(aws s3 ls "$BUCKET/" --region eu-central-1 | sort | tail -1 | awk '{print $4}')
echo "En son yedek: $LATEST"
aws s3 cp "$BUCKET/$LATEST" "$FILE" --region eu-central-1

docker exec project-db-1 psql -U forum_admin -d postgres -c "DROP DATABASE IF EXISTS restore_test"
docker exec project-db-1 psql -U forum_admin -d postgres -c "CREATE DATABASE restore_test"
docker exec -i project-db-1 pg_restore -U forum_admin -d restore_test --no-owner < "$FILE"

for db in forum restore_test; do
  echo "== $db"
  docker exec project-db-1 psql -U forum_admin -d $db -tAc "SELECT 'users', count(*) FROM users UNION ALL SELECT 'posts', count(*) FROM posts UNION ALL SELECT 'comments', count(*) FROM comments"
done

docker exec project-db-1 psql -U forum_admin -d postgres -c "DROP DATABASE restore_test"
