import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';
import { VitePWA } from 'vite-plugin-pwa';

export default defineConfig({
  server: {
    host: true,
    allowedHosts: true,
  },
  plugins: [
    react(),
    VitePWA({
      registerType: 'autoUpdate',
      includeAssets: ['assets/images/logo.png', 'assets/images/skilifts/*.png'],
      manifest: {
        name: 'PdF Points — Tabere Ski & Snowboard',
        short_name: 'PdF Points',
        description: 'Gestionare offline-first puncte, cartele și decontări tabere Poiana Brașov & Ski de Tură',
        theme_color: '#264A4A',
        background_color: '#F4F7F8',
        display: 'standalone',
        start_url: '/instructor',
        icons: [
          {
            src: '/assets/images/logo.png',
            sizes: '512x512',
            type: 'image/png',
          },
        ],
      },
      workbox: {
        globPatterns: ['**/*.{js,css,html,ico,png,svg,woff2}'],
      },
    }),
  ],
  optimizeDeps: {
    include: ['@pdf-points/shared'],
  },
});
