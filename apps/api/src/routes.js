import { Router } from 'express';
import { pool } from './db.js';

export const todos = Router();

// Reject non-numeric ids before they reach the database.
todos.param('id', (req, res, next, id) => {
  if (!/^\d+$/.test(id)) return res.status(400).json({ error: 'id must be a number' });
  next();
});

todos.get('/', async (_req, res) => {
  const { rows } = await pool.query('SELECT * FROM todos ORDER BY created_at DESC, id DESC');
  res.json(rows);
});

todos.post('/', async (req, res) => {
  const title = String(req.body?.title ?? '').trim();
  if (!title) return res.status(400).json({ error: 'title is required' });

  const { rows } = await pool.query(
    'INSERT INTO todos (title) VALUES ($1) RETURNING *',
    [title],
  );
  res.status(201).json(rows[0]);
});

todos.patch('/:id', async (req, res) => {
  const { title, completed } = req.body ?? {};
  const { rows } = await pool.query(
    `UPDATE todos
        SET title     = COALESCE($2, title),
            completed = COALESCE($3, completed)
      WHERE id = $1
  RETURNING *`,
    [req.params.id, title?.trim() || null, typeof completed === 'boolean' ? completed : null],
  );
  if (!rows.length) return res.status(404).json({ error: 'not found' });
  res.json(rows[0]);
});

todos.delete('/:id', async (req, res) => {
  const { rowCount } = await pool.query('DELETE FROM todos WHERE id = $1', [req.params.id]);
  if (!rowCount) return res.status(404).json({ error: 'not found' });
  res.status(204).end();
});
