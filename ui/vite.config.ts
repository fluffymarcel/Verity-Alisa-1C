import { defineConfig } from 'vite';
import { svelte } from '@sveltejs/vite-plugin-svelte';

export default defineConfig({
  plugins: [svelte()],
  // Expression artwork is served directly from the canonical asset directory.
  publicDir: '../assets/verity_expressions/v0.2.0',
  build: { outDir: 'dist', emptyOutDir: true },
  server: { port: 1420, strictPort: true }
});
