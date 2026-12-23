#!/bin/bash
set -euo pipefail

REGION=eu-central-1
SECRET_ID=project/prod

cd "$(dirname "$0")/.."

export TAG="${1:-$(git rev-parse HEAD)}"
ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
export REGISTRY="$ACCOUNT.dkr.ecr.$REGION.amazonaws.com"

SECRET=$(aws secretsmanager get-secret-value --secret-id "$SECRET_ID" --region "$REGION" --query SecretString --output text)
for key in POSTGRES_DB POSTGRES_USER POSTGRES_PASSWORD APP_DB_PASSWORD SESSION_SECRET GRAFANA_ADMIN_PASSWORD; do
  value=$(jq -er --arg k "$key" '.[$k]' <<< "$SECRET")
  export "$key=$value"
done

aws ecr get-login-password --region "$REGION" | docker login --username AWS --password-stdin "$REGISTRY"

docker compose -f docker-compose.prod.yml pull
docker compose -f docker-compose.prod.yml up -d
docker image prune -f