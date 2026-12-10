#!/usr/bin/env bash
# Packages apps/api (with production node_modules) and zip-deploys it to the
# App Service created by Terraform.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
tf() { terraform -chdir="$ROOT/infra" output -raw "$1"; }

RG="$(tf resource_group_name)"
APP="$(tf api_app_name)"
API_URL="$(tf api_url)"

BUILD="$ROOT/.build/api"
rm -rf "$BUILD" && mkdir -p "$BUILD"

echo "==> Packaging API"
cp -R "$ROOT/apps/api/package.json" "$ROOT/apps/api/src" "$BUILD/"
# Installed outside the workspace, so the zip gets its own node_modules.
(cd "$BUILD" && npm install --omit=dev --no-audit --no-fund --no-package-lock --workspaces=false)
(cd "$BUILD" && rm -f ../api.zip && zip -qr ../api.zip .)

echo "==> Deploying to App Service: $APP"
az webapp deploy --resource-group "$RG" --name "$APP" \
  --src-path "$ROOT/.build/api.zip" --type zip --async false

echo "==> Checking $API_URL/health"
for _ in $(seq 1 20); do
  if curl -fsS "$API_URL/health"; then echo; echo "API is up: $API_URL"; exit 0; fi
  sleep 6
done
echo "API did not report healthy yet. Check logs with: az webapp log tail -g $RG -n $APP" >&2
exit 1
