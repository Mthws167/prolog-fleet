import { expect, test } from '@playwright/test';
import { login, runId, uniquePlate } from './support';

test.describe.configure({ mode: 'serial' });

const plate = uniquePlate(1);
const fireNumber = `E2E-${runId}`;
let vehicleUrl = '';

test('protege rotas e recusa credenciais inválidas', async ({ page }) => {
  await page.goto('/veiculos');
  await expect(page).toHaveURL(/\/login$/);
  await page.getByLabel('Usuário').fill('admin');
  await page.getByLabel('Senha').fill('senha-errada');
  await page.getByRole('button', { name: 'Entrar' }).click();
  await expect(page.getByRole('alert')).toContainText('Usuário ou senha inválidos');
});

test('cadastra veículo e pneu, vincula e desvincula pelo diagrama', async ({ page }) => {
  await login(page);

  // Veículo
  await page.getByRole('link', { name: 'Veículos', exact: true }).click();
  await page.getByRole('link', { name: 'Novo veículo' }).first().click();
  await page.getByLabel('Placa').fill(plate);
  await page.getByLabel('Marca').fill('Volvo');
  await page.getByLabel(/^Modelo/).fill('VM 270');
  await page.getByLabel('Tipo').selectOption({ label: 'Van (4 pneus)' });
  await page.getByLabel('Ano de fabricação').fill('2024');
  await page.getByLabel('Ano modelo').fill('2025');
  await page.getByLabel('Quilometragem').fill('1500');
  await page.getByRole('button', { name: 'Cadastrar veículo' }).click();
  await expect(page.getByRole('heading', { name: plate })).toBeVisible();
  vehicleUrl = page.url();

  // Regra da API: placa duplicada
  await page.goto('/veiculos/novo');
  await page.getByLabel('Placa').fill(plate);
  await page.getByLabel('Marca').fill('Volvo');
  await page.getByLabel(/^Modelo/).fill('VM 270');
  await page.getByLabel('Tipo').selectOption({ label: 'Van (4 pneus)' });
  await page.getByLabel('Ano de fabricação').fill('2024');
  await page.getByLabel('Ano modelo').fill('2024');
  await page.getByLabel('Quilometragem').fill('1');
  await page.getByRole('button', { name: 'Cadastrar veículo' }).click();
  await expect(page.getByText(`Já existe um veículo com a placa ${plate}`)).toBeVisible();

  // Pneu
  await page.goto('/pneus/novo');
  await page.getByLabel('Número de fogo').fill(fireNumber);
  await page.getByLabel('Marca').fill('Pirelli');
  await page.getByLabel('Custo de aquisição').fill('980');
  await page.getByLabel('Largura').fill('225');
  await page.getByLabel('Altura (perfil)').fill('75');
  await page.getByLabel('Aro').fill('16');
  await page.getByLabel('Pressão recomendada').fill('80');
  await page.getByRole('button', { name: 'Cadastrar pneu' }).click();
  await expect(page.getByRole('heading', { name: fireNumber })).toBeVisible();
  await expect(page.locator('main').getByText('Disponível', { exact: true })).toBeVisible();

  // Vincular na posição 111 da Van
  await page.goto(vehicleUrl);
  await page.getByRole('button', { name: /posição 111: livre/ }).click();
  const mountDialog = page.getByRole('dialog', { name: /posição 111/ });
  await mountDialog.getByLabel('Buscar pneu').fill(fireNumber);
  await mountDialog.getByRole('radio', { name: new RegExp(fireNumber) }).check();
  await mountDialog.getByRole('button', { name: 'Vincular' }).click();
  await expect(page.getByRole('button', { name: new RegExp(`posição 111: pneu ${fireNumber}`) })).toBeVisible();

  // Mesmo eixo: só pneus 225/75 R16 são oferecidos (PN0031 é 295/80 R22.5)
  await page.getByRole('button', { name: /posição 121: livre/ }).click();
  const sameAxleDialog = page.getByRole('dialog', { name: /posição 121/ });
  await expect(sameAxleDialog.getByText(/O eixo 1 usa pneus 225\/75 R16/)).toBeVisible();
  await sameAxleDialog.getByLabel('Buscar pneu').fill('PN0031');
  await expect(sameAxleDialog.getByText('Nenhum pneu 225/75 R16 disponível')).toBeVisible();
  await sameAxleDialog.getByRole('button', { name: 'Cancelar' }).click();

  // Desvincular enviando para análise
  await page.getByRole('button', { name: new RegExp(`posição 111: pneu ${fireNumber}`) }).click();
  const slotDialog = page.getByRole('dialog', { name: 'Posição 111' });
  await slotDialog.getByLabel('Destino do pneu ao sair da posição').selectOption('UNDER_ANALYSIS');
  await slotDialog.getByRole('button', { name: 'Desvincular pneu' }).click();
  await expect(page.getByRole('button', { name: /posição 111: livre/ })).toBeVisible();

  await page.goto('/pneus?search=' + fireNumber);
  await expect(page.getByRole('link', { name: fireNumber })).toBeVisible();
  await expect(page.getByRole('row').filter({ hasText: fireNumber }).getByText('Em análise')).toBeVisible();
});

test('abre OS, resolve todos os itens (fecha automaticamente) e anexa um PDF', async ({ page }) => {
  await login(page);
  await page.goto(vehicleUrl);
  await page.getByRole('link', { name: 'Abrir OS' }).click();

  await expect(page.getByLabel('Quilometragem na abertura')).toHaveValue('1500');
  await page.getByLabel('Quilometragem na abertura').fill('1600');
  // Seletor com busca no servidor (combobox): digita parte do nome e escolhe a opção
  await page.getByRole('combobox', { name: /^Responsável/ }).fill('Carlos');
  await page.getByRole('option', { name: /Carlos Mendes/ }).click();
  await page.getByRole('textbox', { name: /^Item 1/ }).fill('Farol queimado');
  await page.getByRole('button', { name: 'Adicionar item' }).click();
  await page.getByRole('textbox', { name: /^Item 2/ }).fill('Troca de óleo');
  await page.getByRole('combobox', { name: 'Prioridade' }).nth(1).selectOption('HIGH');
  await page.getByRole('button', { name: 'Abrir OS' }).click();

  await expect(page.getByRole('heading', { name: /OS #\d+/ })).toBeVisible();
  await expect(page.getByText('2 pendente(s) de 2')).toBeVisible();

  // Item 1: serviço + produto do estoque
  await page.getByRole('button', { name: 'Resolver' }).first().click();
  let dialog = page.getByRole('dialog', { name: 'Resolver item' });
  await dialog.getByRole('button', { name: 'Serviço' }).click();
  await dialog.getByLabel(/^Serviço/).selectOption({ label: 'Troca de óleo' });
  await dialog.getByRole('spinbutton', { name: /^Custo(?! de)/ }).fill('80');
  await dialog.getByRole('button', { name: 'Produto' }).click();
  await dialog.getByRole('combobox', { name: /^Produto/ }).fill('Filtro de óleo');
  await dialog.getByRole('option', { name: /Filtro de óleo/ }).click();
  await dialog.getByLabel('Quantidade').fill('1');
  await dialog.getByLabel('Custo de mão de obra').fill('100');
  await dialog.getByRole('button', { name: 'Marcar como resolvido' }).click();
  await expect(page.getByText('1 pendente(s) de 2')).toBeVisible();

  // Item 2, sem recarregar: o formulário abre limpo (antes, o serviço do item 1 reaparecia escondido)
  await page.getByRole('button', { name: 'Resolver' }).click();
  dialog = page.getByRole('dialog', { name: 'Resolver item' });
  await expect(dialog.getByText('Nenhum serviço adicionado.')).toBeVisible();
  await expect(dialog.getByText('R$ 0,00')).toBeVisible();
  await dialog.getByRole('button', { name: 'Serviço' }).click();
  await expect(dialog.getByRole('button', { name: /Remover serviço/ })).toHaveCount(1);
  await dialog.getByRole('button', { name: 'Remover serviço 1' }).click();
  await dialog.getByLabel('Custo de mão de obra').fill('50');
  await expect(dialog.getByText('R$ 50,00')).toBeVisible();
  await dialog.getByRole('button', { name: 'Marcar como resolvido' }).click();

  await expect(page.getByText(/OS fechada automaticamente/)).toBeVisible();
  await expect(page.getByRole('button', { name: 'Resolver' })).toHaveCount(0);
  await expect(page.getByRole('button', { name: 'Adicionar item' })).toHaveCount(0);

  // Anexo (comprovação) mesmo com a OS fechada
  await page.locator('input[type=file]').setInputFiles({
    name: 'laudo.pdf',
    mimeType: 'application/pdf',
    buffer: Buffer.from('%PDF-1.4\n% laudo e2e\n'),
  });
  await expect(page.getByText('laudo.pdf')).toBeVisible();

  // Km do veículo foi atualizada pela abertura da OS
  await page.goto(vehicleUrl);
  await expect(page.getByText('1.600 km').first()).toBeVisible();
});

test('cadastros de apoio validam CNPJ e criam produto', async ({ page }) => {
  await login(page);
  await page.getByRole('link', { name: 'Fornecedores', exact: true }).click();
  await page.getByRole('button', { name: 'Novo fornecedor' }).click();
  const dialog = page.getByRole('dialog', { name: 'Novo fornecedor' });
  await dialog.getByLabel('Razão social').fill(`Oficina ${runId}`);
  await dialog.getByLabel('CNPJ').fill('11222333000182');
  await dialog.getByRole('button', { name: 'Salvar' }).click();
  await expect(dialog.getByText('CNPJ inválido')).toBeVisible();
  await dialog.getByRole('button', { name: 'Cancelar' }).click();

  await page.getByRole('link', { name: 'Produtos', exact: true }).click();
  await page.getByRole('button', { name: 'Novo produto' }).click();
  const product = page.getByRole('dialog', { name: 'Novo produto' });
  await product.getByLabel('Nome').fill(`Filtro de ar ${runId}`);
  await product.getByLabel('Unidade').selectOption('UNIT');
  await product.getByLabel('Custo unitário').fill('120.50');
  await product.getByLabel('Quantidade em estoque').fill('4');
  await product.getByRole('button', { name: 'Salvar' }).click();
  await expect(page.getByText('Produto cadastrado.')).toBeVisible();
  await page.getByRole('searchbox', { name: 'Buscar' }).fill(runId);
  await expect(page.getByRole('cell', { name: `Filtro de ar ${runId}` })).toBeVisible();
});
