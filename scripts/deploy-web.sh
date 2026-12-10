#!/usr/bin/env bash
# Builds the React app with the API URL baked in and uploads it to the
# Static Web App created by Terraform.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
tf() { terraform -chdir="$ROOT/infra" output -raw "$1"; }

API_URL="$(tf api_url)"
WEB_URL="$(tf web_url)"
TOKEN="$(tf static_web_app_deployment_token)"

echo "==> Building web app (VITE_API_URL=$API_URL)"
(cd "$ROOT" && npm install --no-audit --no-fund && VITE_API_URL="$API_URL" npm run build -w apps/web)

echo "==> Uploading to Static Web App"
npx --yes @azure/static-web-apps-cli@latest deploy "$ROOT/apps/web/dist" \
  --deployment-token "$TOKEN" --env production

echo "Web app is live: $WEB_URL"
