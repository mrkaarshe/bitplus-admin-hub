import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

// In development Vite serves the UI and forwards API calls to the backend.
// In production nginx does the same (see nginx.conf.template).
export default defineConfig({
  plugins: [react()],
  server: { proxy: { '/api': process.env.BACKEND_URL ?? 'http://localhost:8080' } },
});
