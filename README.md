# Azure Todo – training monorepo

A small todo app used to demonstrate three Azure services, all created with Terraform:

| Layer    | Code       | Azure service                                                  |
| -------- | ---------- | -------------------------------------------------------------- |
| Frontend | `apps/web` | **Static Web Apps** (Free) – React + Vite                      |
| Backend  | `apps/api` | **App Service** (Linux, F1 Free) – Node.js + Express           |
| Database | –          | **Azure Database for PostgreSQL – Flexible Server** (Burstable B2s) |
| IaC      | `infra`    | Terraform (`azurerm` 4.x)                                      |

```
 Browser ──► Static Web App (React)          https://stapp-<name>.azurestaticapps.net
    │
    └─ fetch ─► App Service (Node.js API)    https://app-<name>-api.azurewebsites.net
                    │  TLS, firewall "Allow Azure services"
                    ▼
               PostgreSQL Flexible Server    psql-<name>.postgres.database.azure.com
```

```
.
├── apps/
│   ├── api/                 Express REST API (/api/todos, /health)
│   └── web/                 React UI
├── infra/                   Terraform (resource group, SWA, App Service, PostgreSQL)
├── scripts/
│   ├── deploy-api.sh        zip-deploy the API to App Service
│   └── deploy-web.sh        build + upload the UI to Static Web Apps
└── docker-compose.yml       local PostgreSQL
```

## Prerequisites

- Node.js 20+ and npm
- Terraform 1.6+
- Azure CLI (`az`), logged in with `az login`
- Docker (local development only)

## 1. Run locally

```bash
npm install
npm run db:up                               # PostgreSQL in Docker
cp apps/api/.env.example apps/api/.env      # if not already present
npm run dev                                 # API on :3000, UI on :5173
```

Open http://localhost:5173. Vite proxies `/api` to the Express server, so no CORS setup is needed locally.

## 2. Create the Azure resources

```bash
az login
export ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)

cd infra
cp terraform.tfvars.example terraform.tfvars   # optional: change region, add your IP
terraform init
terraform validate
terraform plan -out tfplan
terraform apply tfplan                         # ~5–10 min, mostly PostgreSQL
terraform output                               # URLs and names
cd ..
```

What Terraform creates in `rg-todo-<suffix>`:

- `psql-…` PostgreSQL Flexible Server, plus a `todos` database and firewall rules
- `asp-…` App Service plan (Linux F1 Free) and `app-…-api` Web App (Node 22 LTS) with:
  - app settings `PGHOST`, `PGUSER`, `PGPASSWORD`, … (read by the API as environment variables)
  - `CORS_ORIGIN` set to the Static Web App URL
  - Always On and the platform health check disabled on the Free tier
- `stapp-…` Static Web App (Free)

## 3. Deploy the code

```bash
./scripts/deploy-api.sh    # packages apps/api, runs az webapp deploy, waits for /health
./scripts/deploy-web.sh    # builds apps/web with VITE_API_URL=<api url>, uploads with the SWA CLI
```

Open the `web_url` from `terraform output -raw web_url`.

## Demo talking points

- **Static Web Apps**: global static hosting, a deployment token, and `staticwebapp.config.json` for SPA routing. The API URL is baked into the bundle at build time (`VITE_API_URL`).
- **App Service**: `az webapp deploy` (zip deploy), app settings as environment variables, the `PORT` injected by the platform, health checks, and log streaming:
  ```bash
  az webapp log tail -g $(terraform -chdir=infra output -raw resource_group_name) \
                     -n $(terraform -chdir=infra output -raw api_app_name)
  ```
- **PostgreSQL Flexible Server**: TLS is enforced (`DB_SSL=require`), and firewall rule `0.0.0.0` means "Allow Azure services". To connect with `psql`, set `client_ip_address` in `terraform.tfvars`, apply, then:
  ```bash
  export PGPASSWORD=$(terraform -chdir=infra output -raw postgres_admin_password)
  psql "$(terraform -chdir=infra output -raw postgres_connection_string)"
  # SELECT * FROM todos;
  ```
- **Terraform**: random suffix for globally unique names, implicit dependencies (the Web App references the database and the SWA hostname), sensitive outputs.

## API

| Method | Path              | Body                                  |
| ------ | ----------------- | ------------------------------------- |
| GET    | `/health`         | –                                     |
| GET    | `/api/todos`      | –                                     |
| POST   | `/api/todos`      | `{ "title": "Buy milk" }`             |
| PATCH  | `/api/todos/:id`  | `{ "completed": true }` and/or `title` |
| DELETE | `/api/todos/:id`  | –                                     |

The `todos` table is created automatically when the API starts.

## Troubleshooting

- **`apply` fails with `SkuNotAvailable` or "location is restricted"**: choose a region and SKU supported by Azure. A quota error reporting a limit of `0` is subscription-specific; changing regions might not resolve it, so request a quota increase or use a subscription with available quota.
- **The API's `/health` returns `degraded`**: check the app settings in the portal (Web App → Environment variables) and the PostgreSQL firewall rules, then look at the logs with `az webapp log tail`.
- **The UI shows a CORS or "Failed to fetch" error**: `CORS_ORIGIN` on the Web App must equal the SWA URL exactly, and the UI must have been built with the correct `VITE_API_URL` (rerun `deploy-web.sh`).

## Cost and clean-up

The App Service plan uses the Free tier, which has shared compute and CPU limits. PostgreSQL B2s and storage incur region-dependent charges; check current pricing before applying. The Static Web App is free. Destroy everything after the session:

```bash
terraform -chdir=infra destroy
```

## Going further (not included, by design)

This setup trades some security for simplicity. For production, consider:

- VNet integration for the Web App and private access for PostgreSQL, instead of the public firewall rule
- Microsoft Entra authentication with a managed identity, instead of a password in app settings (or at least a Key Vault reference)
- Standard-tier Static Web App with a linked backend, so `/api` is same-origin
- Remote Terraform state in an Azure Storage account
- GitHub Actions for CI/CD
