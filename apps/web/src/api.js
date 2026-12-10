// Empty locally (Vite proxy), the Web App URL in Azure. Baked in at build time.
const BASE = (import.meta.env.VITE_API_URL ?? '').replace(/\/$/, '');

async function request(path, options = {}) {
  const res = await fetch(`${BASE}${path}`, {
    headers: { 'Content-Type': 'application/json' },
    ...options,
  });
  if (!res.ok) {
    const body = await res.json().catch(() => ({}));
    throw new Error(body.error || `${res.status} ${res.statusText}`);
  }
  return res.status === 204 ? null : res.json();
}

export const api = {
  base: BASE || window.location.origin,
  list: () => request('/api/todos'),
  create: (title) => request('/api/todos', { method: 'POST', body: JSON.stringify({ title }) }),
  update: (id, changes) =>
    request(`/api/todos/${id}`, { method: 'PATCH', body: JSON.stringify(changes) }),
  remove: (id) => request(`/api/todos/${id}`, { method: 'DELETE' }),
};
