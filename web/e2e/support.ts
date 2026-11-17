import { expect, type Page } from '@playwright/test';

export const USER = process.env.E2E_USER ?? 'admin';
export const PASSWORD = process.env.E2E_PASSWORD ?? 'Prolog@2026';

/** Sufixo único por execução: os testes criam seus próprios dados e não dependem de estado anterior. */
export const runId = Date.now().toString(36).toUpperCase().slice(-4);

export async function login(page: Page) {
  await page.goto('/login');
  await page.getByLabel('Usuário').fill(USER);
  await page.getByLabel('Senha').fill(PASSWORD);
  await page.getByRole('button', { name: 'Entrar' }).click();
  await expect(page.getByRole('heading', { name: /Olá/ })).toBeVisible();
}

/** Placa Mercosul válida e única (ABC1D23) derivada do runId. */
export function uniquePlate(seed: number) {
  const letters = 'ABCDEFGHJKLMNPRSTUVWXYZ';
  const n = parseInt(runId, 36) + seed;
  const l = (i: number) => letters[Math.floor(n / 23 ** i) % 23];
  return `E${l(0)}${l(1)}${n % 10}${l(2)}${Math.floor(n / 7) % 10}${Math.floor(n / 3) % 10}`;
}

export async function expectNoHorizontalOverflow(page: Page) {
  const overflow = await page.evaluate(() => document.documentElement.scrollWidth - document.documentElement.clientWidth);
  expect(overflow, 'a página não deve rolar na horizontal').toBeLessThanOrEqual(0);
}
