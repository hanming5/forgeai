import { defineConfig } from 'vite';

export default defineConfig({
  server: {
    host: true,
    allowedHosts: [
      'defacing-overboard-palpable.ngrok-free.dev',
      '.ngrok-free.dev',
      '.ngrok.io'
    ]
  }
});
