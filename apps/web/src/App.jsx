import { useEffect, useState } from 'react';
import { api } from './api.js';

export default function App() {
  const [todos, setTodos] = useState([]);
  const [title, setTitle] = useState('');
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(true);

  const run = async (fn) => {
    setError('');
    try {
      await fn();
    } catch (err) {
      setError(err.message);
    }
  };

  useEffect(() => {
    run(async () => setTodos(await api.list())).finally(() => setLoading(false));
  }, []);

  const add = (e) => {
    e.preventDefault();
    if (!title.trim()) return;
    run(async () => {
      const todo = await api.create(title);
      setTodos((t) => [todo, ...t]);
      setTitle('');
    });
  };

  const toggle = (todo) =>
    run(async () => {
      const updated = await api.update(todo.id, { completed: !todo.completed });
      setTodos((t) => t.map((x) => (x.id === todo.id ? updated : x)));
    });

  const remove = (id) =>
    run(async () => {
      await api.remove(id);
      setTodos((t) => t.filter((x) => x.id !== id));
    });

  const remaining = todos.filter((t) => !t.completed).length;

  return (
    <main className="app">
      <h1>Azure Todo</h1>
      <p className="subtitle">
        React on Static Web Apps → Node.js on App Service → Azure Database for PostgreSQL
      </p>

      <form onSubmit={add} className="new-todo">
        <input
          value={title}
          onChange={(e) => setTitle(e.target.value)}
          placeholder="What needs to be done?"
          aria-label="New todo"
          autoFocus
        />
        <button type="submit">Add</button>
      </form>

      {error && <p className="error">⚠ {error}</p>}
      {loading ? (
        <p className="muted">Loading…</p>
      ) : todos.length === 0 ? (
        <p className="muted">Nothing to do yet. Add a todo above.</p>
      ) : (
        <ul className="todos">
          {todos.map((todo) => (
            <li key={todo.id} className={todo.completed ? 'done' : ''}>
              <label>
                <input type="checkbox" checked={todo.completed} onChange={() => toggle(todo)} />
                <span>{todo.title}</span>
              </label>
              <button className="delete" onClick={() => remove(todo.id)} aria-label="Delete">
                ×
              </button>
            </li>
          ))}
        </ul>
      )}

      <footer className="muted">
        {remaining} item{remaining === 1 ? '' : 's'} left · API: <code>{api.base}</code>
      </footer>
    </main>
  );
}
