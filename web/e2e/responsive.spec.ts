import { expect, test } from '@playwright/test';
import { expectNoHorizontalOverflow, login } from './support';

/** Executado no projeto "mobile" (Pixel 7): nenhuma tela pode quebrar ou rolar na horizontal. */
const PAGES = ['/', '/veiculos', '/pneus', '/ordens-servico', '/ordens-servico/nova', '/cadastros/produtos', '/veiculos/novo'];

test('telas principais cabem no celular sem rolagem horizontal', async ({ page }) => {
  await login(page);
  for (const path of PAGES) {
    await page.goto(path);
    await expect(page.locator('main h1')).toBeVisible();
    await expectNoHorizontalOverflow(page);
  }
});

test('detalhe do veículo e diagrama de pneus cabem no celular', async ({ page }) => {
  await login(page);
  await page.goto('/veiculos?search=RTA1B23');
  await page.getByRole('link', { name: 'RTA1B23' }).click();
  await expect(page.getByRole('button', { name: /posição 322/ })).toBeVisible();
  await expectNoHorizontalOverflow(page);
});

test('menu vira gaveta no celular, navega e fecha', async ({ page }) => {
  await login(page);
  const menu = page.getByRole('button', { name: 'Abrir menu' });
  await expect(menu).toBeVisible();
  await menu.click();
  await page.getByRole('link', { name: 'Pneus', exact: true }).click();
  await expect(page.getByRole('heading', { name: 'Pneus', level: 1 })).toBeVisible();
  await expect(page.getByRole('button', { name: 'Fechar menu' })).toBeHidden();
});
