// Browser tests of the built site, in Chrome and in the engine of Safari:
//
//   npx playwright install webkit   (once)
//   ./scripts/build_web.sh && npm run e2e
import { defineConfig, devices } from '@playwright/test';

const ci = Boolean(process.env.CI);
const address = 'http://localhost:8097';
// The Chrome that is installed. In CI, the browser that Playwright brings.
const channel = ci ? undefined : 'chrome';

export default defineConfig({
  testDir: 'e2e',
  timeout: 60_000,
  expect: { timeout: 15_000 },
  fullyParallel: true,
  workers: 2,
  forbidOnly: ci,
  retries: ci ? 1 : 0,
  reporter: ci ? [['list'], ['html', { open: 'never' }]] : 'list',
  use: {
    baseURL: address,
    timezoneId: 'America/Los_Angeles',
    serviceWorkers: 'block',
    trace: 'retain-on-failure',
  },
  projects: [
    { name: 'desktop', use: { channel, viewport: { width: 1280, height: 800 } } },
    { name: 'phone', use: { ...devices['Pixel 7'], channel, deviceScaleFactor: 1 } },
    // WebKit, the engine of every browser on an iPhone.
    { name: 'iphone', use: { ...devices['iPhone 15'], deviceScaleFactor: 1 } },
  ],
  webServer: {
    command: 'node scripts/dev_server.mjs',
    url: `${address}/api/health`,
    // Without keys, so that no test can call a paid service.
    env: {
      PORT: '8097',
      GROQ_API_KEY: '',
      COHERE_API_KEY: '',
      PINECONE_API_KEY: '',
      OCR_SPACE_API_KEY: '',
    },
  },
});
