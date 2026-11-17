import { describe, expect, it } from 'vitest';
import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { delay, http, HttpResponse } from 'msw';
import { server } from '@/test/server';
import { authenticate, renderApp } from '@/test/render';
import { db } from '@/test/db';

describe('Veículos (integração com API mockada)', () => {
  it('lista veículos sem pneus e filtra pela busca', async () => {
    authenticate();
    const { router } = renderApp('/veiculos');
    expect(await screen.findByRole('link', { name: 'ABC1D23' })).toBeInTheDocument();
    expect(screen.getByRole('link', { name: 'XYZ-1234' })).toBeInTheDocument();

    await userEvent.type(screen.getByRole('searchbox', { name: /buscar/i }), 'ford');
    await waitFor(() => expect(router.state.location.search).toContain('search=ford'));
    await waitFor(() => expect(screen.queryByRole('link', { name: 'ABC1D23' })).not.toBeInTheDocument());
    expect(screen.getByRole('link', { name: 'XYZ-1234' })).toBeInTheDocument();
  });

  it('mostra estado de erro e permite tentar novamente', async () => {
    authenticate();
    server.use(http.get('/api/v1/vehicles', () => HttpResponse.json({ status: 500 }, { status: 500 }), { once: true }));
    renderApp('/veiculos');
    expect(await screen.findByText('Não foi possível carregar')).toBeInTheDocument();
    await userEvent.click(screen.getByRole('button', { name: /tentar novamente/i }));
    expect(await screen.findByRole('link', { name: 'ABC1D23' })).toBeInTheDocument();
  });

  it('valida o formulário no client antes de chamar a API', async () => {
    authenticate();
    let calls = 0;
    server.use(
      http.post('/api/v1/vehicles', () => {
        calls += 1;
        return HttpResponse.json({}, { status: 500 });
      }),
    );
    renderApp('/veiculos/novo');
    await screen.findByRole('heading', { name: 'Novo veículo' });
    await screen.findByRole('option', { name: /Toco/ });
    await userEvent.type(screen.getByLabelText(/placa/i), 'XX12');
    await userEvent.click(screen.getByRole('button', { name: /cadastrar veículo/i }));
    expect(await screen.findByText(/placa inválida/i)).toBeInTheDocument();
    expect(screen.getByText('Informe a marca')).toBeInTheDocument();
    expect(screen.getByText('Selecione o tipo')).toBeInTheDocument();

    // Campos válidos, mas ano modelo fora da regra (fabricação ou ano seguinte)
    await userEvent.clear(screen.getByLabelText(/placa/i));
    await userEvent.type(screen.getByLabelText(/placa/i), 'NEW1A23');
    await userEvent.type(screen.getByLabelText(/marca/i), 'VW');
    await userEvent.type(screen.getByLabelText(/^modelo/i), 'X');
    await userEvent.selectOptions(screen.getByLabelText(/tipo/i), '1');
    await userEvent.type(screen.getByLabelText(/ano de fabricação/i), '2020');
    await userEvent.type(screen.getByLabelText(/ano modelo/i), '2023');
    await userEvent.type(screen.getByLabelText(/quilometragem/i), '10');
    await userEvent.click(screen.getByRole('button', { name: /cadastrar veículo/i }));
    expect(await screen.findByText('Deve ser o ano de fabricação ou o seguinte')).toBeInTheDocument();
    expect(calls).toBe(0);
  });

  it('exibe o conflito retornado pela API (placa duplicada)', async () => {
    authenticate();
    renderApp('/veiculos/novo');
    await screen.findByRole('option', { name: /Toco/ });
    await userEvent.type(screen.getByLabelText(/placa/i), 'ABC1D23');
    await userEvent.type(screen.getByLabelText(/marca/i), 'VW');
    await userEvent.type(screen.getByLabelText(/^modelo/i), 'X');
    await userEvent.selectOptions(screen.getByLabelText(/tipo/i), '1');
    await userEvent.type(screen.getByLabelText(/ano de fabricação/i), '2024');
    await userEvent.type(screen.getByLabelText(/ano modelo/i), '2024');
    await userEvent.type(screen.getByLabelText(/quilometragem/i), '10');
    await userEvent.click(screen.getByRole('button', { name: /cadastrar veículo/i }));
    expect(await screen.findByText('Já existe um veículo com a placa ABC1D23')).toBeInTheDocument();
  });

  it('vincula um pneu disponível a uma posição livre pelo diagrama', async () => {
    authenticate();
    renderApp('/veiculos/1');
    await userEvent.click(await screen.findByRole('button', { name: /posição 121: livre/ }));

    const dialog = await screen.findByRole('dialog', { name: /posição 121/ });
    await userEvent.click(await within(dialog).findByRole('radio', { name: /PN0002/ }));
    await userEvent.click(within(dialog).getByRole('button', { name: 'Vincular' }));

    expect(await screen.findByRole('button', { name: /posição 121: pneu PN0002/ })).toBeInTheDocument();
    expect(screen.getByText(/Pneu PN0002 vinculado/)).toBeInTheDocument();
    expect(db.tires.find((t) => t.fireNumber === 'PN0002')?.status).toBe('IN_USE');
  });

  it('limita as opções do eixo à medida do pneu já aplicado nele', async () => {
    authenticate();
    renderApp('/veiculos/1');
    // Eixo 1 já tem o PN0001 (295/80 R22.5) na posição 111
    await userEvent.click(await screen.findByRole('button', { name: /posição 121: livre/ }));
    const axle1 = await screen.findByRole('dialog', { name: /posição 121/ });
    expect(within(axle1).getByText(/O eixo 1 usa pneus 295\/80 R22.5/)).toBeInTheDocument();
    expect(await within(axle1).findByRole('radio', { name: /PN0002/ })).toBeInTheDocument();
    expect(within(axle1).queryByRole('radio', { name: /PN0004/ })).not.toBeInTheDocument();
    await userEvent.click(within(axle1).getByRole('button', { name: 'Cancelar' }));

    // Eixo 2 está vazio: qualquer medida disponível pode ser escolhida
    await userEvent.click(screen.getByRole('button', { name: /posição 211: livre/ }));
    const axle2 = await screen.findByRole('dialog', { name: /posição 211/ });
    expect(await within(axle2).findByRole('radio', { name: /PN0004/ })).toBeInTheDocument();
    expect(within(axle2).getByRole('radio', { name: /PN0002/ })).toBeInTheDocument();
  });

  it('bloqueia o desvínculo que deixaria um lado do eixo sem pneu e oferece a substituição', async () => {
    // Eixo 1 completo: PN0001 (111, esquerda) e PN0002 (121, direita)
    const vehicle = db.vehicles[0];
    const pn0002 = db.tires.find((t) => t.fireNumber === 'PN0002')!;
    pn0002.status = 'IN_USE';
    Object.assign(vehicle.positions.find((s) => s.position.code === '121')!, { tire: pn0002, mountedAt: '2026-10-02T10:00:00Z' });
    vehicle.mountedTires = 2;

    authenticate();
    renderApp('/veiculos/1');
    await userEvent.click(await screen.findByRole('button', { name: /posição 111: pneu PN0001/ }));
    const dialog = await screen.findByRole('dialog', { name: /Posição 111/ });
    expect(within(dialog).getByRole('button', { name: 'Desvincular pneu' })).toBeDisabled();
    expect(within(dialog).getByText(/precisam ter a mesma quantidade de pneus/)).toBeInTheDocument();

    await userEvent.click(within(dialog).getByRole('button', { name: 'Substituir pneu' }));
    const replace = await screen.findByRole('dialog', { name: /Substituir pneu PN0001/ });
    expect(within(replace).getByText(/O eixo 1 usa pneus 295\/80 R22.5/)).toBeInTheDocument();
    await userEvent.click(await within(replace).findByRole('radio', { name: /PN0003/ }));
    expect(within(replace).queryByRole('radio', { name: /PN0004/ })).not.toBeInTheDocument();
    await userEvent.selectOptions(within(replace).getByLabelText(/Destino do pneu PN0001/), 'UNDER_ANALYSIS');
    await userEvent.click(within(replace).getByRole('button', { name: 'Substituir' }));

    expect(await screen.findByRole('button', { name: /posição 111: pneu PN0003/ })).toBeInTheDocument();
    expect(screen.getByText(/Pneu PN0001 substituído por PN0003/)).toBeInTheDocument();
    expect(db.tires.find((t) => t.fireNumber === 'PN0001')?.status).toBe('UNDER_ANALYSIS');
  });

  it('permite desvincular o único pneu do eixo e substituí-lo por qualquer medida', async () => {
    authenticate();
    renderApp('/veiculos/1');
    // Só o PN0001 no eixo 1: sair deixa os dois lados vazios, então o desvínculo é permitido
    await userEvent.click(await screen.findByRole('button', { name: /posição 111: pneu PN0001/ }));
    const dialog = await screen.findByRole('dialog', { name: /Posição 111/ });
    expect(within(dialog).queryByText(/precisam ter a mesma quantidade de pneus/)).not.toBeInTheDocument();

    await userEvent.click(within(dialog).getByRole('button', { name: 'Substituir pneu' }));
    const replace = await screen.findByRole('dialog', { name: /Substituir pneu PN0001/ });
    expect(await within(replace).findByRole('radio', { name: /PN0004/ })).toBeInTheDocument();
    await userEvent.click(within(replace).getByRole('button', { name: 'Voltar' }));

    await userEvent.click(within(await screen.findByRole('dialog', { name: /Posição 111/ })).getByRole('button', { name: 'Desvincular pneu' }));
    expect(await screen.findByRole('button', { name: /posição 111: livre/ })).toBeInTheDocument();
    expect(db.tires.find((t) => t.fireNumber === 'PN0001')?.status).toBe('AVAILABLE');
  });

  it('mostra o tipo do veículo na edição mesmo quando os tipos chegam depois do veículo', async () => {
    server.use(
      http.get('/api/v1/vehicle-types', async () => {
        await delay(150);
        return HttpResponse.json(db.types);
      }),
    );
    authenticate();
    renderApp('/veiculos/1/editar');
    expect(await screen.findByDisplayValue('Volkswagen')).toBeInTheDocument();
    await waitFor(() => expect(screen.getByLabelText(/^Tipo/)).toHaveValue('1'));
    expect(screen.getByLabelText(/^Tipo/)).toHaveDisplayValue(/Toco/);
  });

  it('veículo inexistente mostra "não encontrado" com link de volta, sem tentar de novo', async () => {
    authenticate();
    renderApp('/veiculos/999');
    expect(await screen.findByText('Veículo não encontrado')).toBeInTheDocument();
    expect(screen.getByText('Veículo 999 não encontrado')).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'Tentar novamente' })).not.toBeInTheDocument();
    await userEvent.click(screen.getByRole('link', { name: 'Ver veículos' }));
    expect(await screen.findByRole('heading', { name: 'Veículos' })).toBeInTheDocument();
  });
});
