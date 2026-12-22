import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'
import { VitePWA } from 'vite-plugin-pwa'

// The app lives in a folder of a shared address: everything it stores or serves stays inside /latent/.
export default defineConfig({
  base: '/latent/',
  plugins: [
    react(),
    VitePWA({
      registerType: 'prompt',
      injectRegister: null,
      includeAssets: ['icon.svg', 'apple-touch-icon.png', 'boot.js'],
      manifest: {
        id: '/latent/', name: 'Latent', short_name: 'Latent', description: 'Vocabulary and concepts of the AI world', lang: 'ru',
        display: 'standalone', orientation: 'portrait', start_url: '/latent/', scope: '/latent/',
        background_color: '#0E0E10', theme_color: '#0E0E10',
        icons: [
          { src: 'icon-192.png', sizes: '192x192', type: 'image/png' },
          { src: 'icon-512.png', sizes: '512x512', type: 'image/png' },
          { src: 'icon-512.png', sizes: '512x512', type: 'image/png', purpose: 'maskable' },
        ],
      },
      workbox: { cacheId: 'latent', globPatterns: ['**/*.{js,css,html,svg,png,json,txt,webmanifest}'], maximumFileSizeToCacheInBytes: 3_000_000, navigateFallback: '/latent/index.html', cleanupOutdatedCaches: true },
    }),
  ],
  // The content files are fetched by address, even the small ones.
  build: { target: 'safari17', modulePreload: false, assetsInlineLimit: 0, chunkSizeWarningLimit: 1000 },
  server: { port: 5174 },
  preview: { port: 4174 },
  test: { include: ['tests/**/*.test.{ts,tsx}'] },
} as Parameters<typeof defineConfig>[0])
