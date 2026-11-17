import { defineConfig, devices } from '@playwright/test';

/**
 * E2E contra a stack real (client + API + PostgreSQL com seed).
 * - Local: `npm run dev` (client em :5173 com proxy para a API em :8080).
 * - Docker Compose: E2E_BASE_URL=http://localhost:3000.
 * PW_CHANNEL permite usar um navegador já instalado (ex.: msedge, chrome) sem baixar o Chromium.
 */
const baseURL = process.env.E2E_BASE_URL ?? 'http://localhost:5173';
const channel = process.env.PW_CHANNEL;

export default defineConfig({
  testDir: './e2e',
  timeout: 60_000,
  expect: { timeout: 10_000 },
  fullyParallel: false,
  workers: 1,
  retries: process.env.CI ? 1 : 0,
  reporter: [['list'], ['html', { open: 'never' }]],
  use: {
    baseURL,
    locale: 'pt-BR',
    trace: 'retain-on-failure',
    screenshot: 'only-on-failure',
  },
  projects: [
    { name: 'desktop', use: { ...devices['Desktop Chrome'], channel }, testIgnore: /responsive\.spec\.ts/ },
    { name: 'mobile', use: { ...devices['Pixel 7'], channel }, testMatch: /responsive\.spec\.ts/ },
  ],
});
