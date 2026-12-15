import { defineConfig } from '@playwright/test';

const baseURL = 'http://127.0.0.1:4173';

export default defineConfig({
  use: { baseURL, reducedMotion: 'reduce' },
  webServer: {
    command: 'bundle exec ruby -run -e httpd _site -b 127.0.0.1 -p 4173',
    stderr: 'ignore',
    cwd: process.cwd(),
    url: baseURL,
  },
});
