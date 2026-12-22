import { defineConfig } from 'vite';

// Relative base: the build runs from any folder of a static host or CDN.
export default defineConfig({
  base: './',
  build: { target: 'es2022', assetsInlineLimit: 0, chunkSizeWarningLimit: 900 },
});
