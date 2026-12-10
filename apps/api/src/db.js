import pg from 'pg';

// Connection details come from the standard PG* environment variables
// (PGHOST, PGPORT, PGUSER, PGPASSWORD, PGDATABASE). On Azure they are set
// as App Service "app settings" by Terraform.
function sslConfig() {
  switch (process.env.DB_SSL ?? 'require') {
    case 'disable':
      return false;
    case 'no-verify':
      return { rejectUnauthorized: false };
    default:
      // Azure Database for PostgreSQL enforces TLS; its certificates chain to
      // public roots that Node.js already trusts.
      return { rejectUnauthorized: true };
  }
}

export const pool = new pg.Pool({ ssl: sslConfig(), max: 10 });

export async function initSchema() {
  await pool.query(`
    CREATE TABLE IF NOT EXISTS todos (
      id          SERIAL PRIMARY KEY,
      title       TEXT        NOT NULL,
      completed   BOOLEAN     NOT NULL DEFAULT FALSE,
      created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
    )
  `);
}
