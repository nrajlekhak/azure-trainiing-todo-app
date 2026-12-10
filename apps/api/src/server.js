import express from 'express';
import cors from 'cors';
import { pool, initSchema } from './db.js';
import { todos } from './routes.js';

const app = express();
const port = process.env.PORT || 3000; // App Service injects PORT

const origins = (process.env.CORS_ORIGIN ?? '')
  .split(',')
  .map((o) => o.trim())
  .filter(Boolean);
app.use(cors({ origin: origins.length ? origins : true }));
app.use(express.json());

// Used by the App Service health check and handy in the demo.
app.get('/health', async (_req, res) => {
  try {
    await pool.query('SELECT 1');
    res.json({ status: 'ok', db: 'ok' });
  } catch (err) {
    res.status(503).json({ status: 'degraded', db: err.message });
  }
});

app.use('/api/todos', todos);

app.use((err, _req, res, _next) => {
  console.error(err);
  res.status(500).json({ error: 'internal server error' });
});

// Create the table on startup. Retry until it works, so the app recovers by
// itself if the database comes up after the API (or a firewall rule is late).
async function ensureSchema() {
  try {
    await initSchema();
    console.log('Database schema ready');
  } catch (err) {
    console.error('Database not ready, retrying in 10s:', err.message);
    setTimeout(ensureSchema, 10_000);
  }
}
ensureSchema();

app.listen(port, () => console.log(`API listening on port ${port}`));
