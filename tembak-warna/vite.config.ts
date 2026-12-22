import { defineConfig } from 'vite';

// The page to work on is src/index.html. The index.html next to this file is the finished game for GitHub Pages,
// written by `npm run pasang`; never edit it by hand.
// Relative base: the build runs from any folder of a static host or CDN.
export default defineConfig({
  root: 'src',
  base: './',
  publicDir: '../public',
  build: { outDir: '../dist', emptyOutDir: true, target: 'es2022', assetsInlineLimit: 0, chunkSizeWarningLimit: 900 },
});
