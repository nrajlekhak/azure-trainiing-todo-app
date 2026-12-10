import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

export default defineConfig({
  plugins: [react()],
  server: {
    // Locally, the browser calls /api on the Vite dev server, which forwards
    // to the Express API. In Azure, VITE_API_URL points at the Web App instead.
    proxy: {
      '/api': 'http://localhost:3000',
      '/health': 'http://localhost:3000',
    },
  },
});
