/// <reference types="vitest" />

import { defineConfig } from 'vite'
import RubyPlugin from 'vite-plugin-ruby'
import * as path from 'node:path'
import { NodePackageImporter } from 'sass'

export default defineConfig({
  plugins: [RubyPlugin()],
  build: {
    emptyOutDir: true,
    cssMinify: 'esbuild'
  },
  css: {
    preprocessorOptions: {
      scss: {
        api: 'modern',
        importers: [new NodePackageImporter()],
        quietDeps: true
      },
      devSourcemaps: true
    },
    transformer: 'postcss'
  },
  resolve: {
    alias: {
      '@govuk': path.resolve(
        import.meta.dirname,
        'node_modules/govuk-frontend/dist/govuk'
      ),
      '@images': path.resolve(import.meta.dirname, 'app/frontend/images')
    }
  },
  test: {
    globals: true,
    setupFiles: ['test/setup.js']
  },
  cacheDir: '../../node_modules/.vite'
})
