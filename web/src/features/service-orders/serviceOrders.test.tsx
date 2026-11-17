import { describe, expect, it } from 'vitest';
import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { http, HttpResponse } from 'msw';
import { server } from '@/test/server';
import { authenticate, renderApp } from '@/test/render';
import { db } from '@/test/db';

describe('Ordens de serviço (integração com API mockada)', () => {
  it('exige responsável na OS interna e km não menor que a do veículo', async () => {
    authenticate();
    renderApp('/ordens-servico/nova?vehicleId=1');
    const km = await screen.findByLabelText(/quilometragem na abertura/i);
    await waitFor(() => expect(km).toHaveValue(120000));
    await userEvent.clear(km);
    await userEvent.type(km, '1000');
    await userEvent.type(screen.getByRole('textbox', { name: /^Item 1/ }), 'Freio fazendo ruído');
    await userEvent.click(screen.getByRole('button', { name: 'Abrir OS' }));

    expect(await screen.findByText('Selecione o responsável')).toBeInTheDocument();
    expect(screen.getByText(/Não pode ser menor que a atual/)).toBeInTheDocument();
  });

  it('abre uma OS externa com itens dinâmicos e envia o payload correto', async () => {
    authenticate();
    let payload: Record<string, unknown> | undefined;
    server.use(
      http.post('/api/v1/service-orders', async ({ request }) => {
        payload = (await request.json()) as Record<string, unknown>;
        return HttpResponse.json({ id: 7 }, { status: 201 });
      }),
    );
    const { router } = renderApp('/ordens-servico/nova?vehicleId=1');
    await waitFor(() => expect(screen.getByLabelText(/quilometragem na abertura/i)).toHaveValue(120000));
    await userEvent.click(screen.getByText('Externa (fornecedor)'));
    expect(screen.getByRole('radio', { name: /externa/i })).toBeChecked();
    await userEvent.click(await screen.findByRole('combobox', { name: /^fornecedor/i }));
    await userEvent.click(await screen.findByRole('option', { name: /Auto Center/ }));
    await userEvent.type(screen.getByRole('textbox', { name: /^Item 1/ }), 'Alinhamento');
    await userEvent.click(screen.getByRole('button', { name: /adicionar item/i }));
    await userEvent.type(screen.getByRole('textbox', { name: /^Item 2/ }), 'Balanceamento');
    await userEvent.click(screen.getByRole('button', { name: 'Abrir OS' }));

    await waitFor(() => expect(router.state.location.pathname).toBe('/ordens-servico/7'));
    expect(payload).toMatchObject({
      vehicleId: 1,
      odometerKm: 120000,
      executionType: 'EXTERNAL',
      supplierId: 1,
      collaboratorId: null,
      items: [
        { description: 'Alinhamento', priority: 'MEDIUM' },
        { description: 'Balanceamento', priority: 'MEDIUM' },
      ],
    });
  });

  it('resolve o último item com produto do estoque e mostra a OS fechada', async () => {
    authenticate();
    renderApp('/ordens-servico/7');
    await userEvent.click(await screen.findByRole('button', { name: 'Resolver' }));
    const dialog = await screen.findByRole('dialog', { name: 'Resolver item' });

    await userEvent.click(within(dialog).getByRole('button', { name: /produto/i }));
    await userEvent.click(within(dialog).getByRole('combobox', { name: /^produto/i }));
    await userEvent.click(await within(dialog).findByRole('option', { name: /Filtro de óleo/ }));
    await userEvent.type(within(dialog).getByLabelText(/quantidade/i), '5');
    await userEvent.click(within(dialog).getByRole('button', { name: /marcar como resolvido/i }));
    expect(await within(dialog).findByText('Estoque disponível: 3')).toBeInTheDocument();

    await userEvent.clear(within(dialog).getByLabelText(/quantidade/i));
    await userEvent.type(within(dialog).getByLabelText(/quantidade/i), '1');
    await userEvent.clear(within(dialog).getByLabelText(/mão de obra/i));
    await userEvent.type(within(dialog).getByLabelText(/mão de obra/i), '120');
    expect(within(dialog).getByText('Custo estimado do item').nextSibling).toHaveTextContent(/205,90/);
    await userEvent.click(within(dialog).getByRole('button', { name: /marcar como resolvido/i }));

    expect(await screen.findByText(/OS fechada automaticamente/)).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'Resolver' })).not.toBeInTheDocument();
    expect(screen.queryByRole('button', { name: /adicionar item/i })).not.toBeInTheDocument();
  });

  it('abre o próximo item limpo depois de resolver um item com serviço e produto', async () => {
    const order = db.orders[0];
    order.items.push({ ...order.items[0], id: 71, description: 'Ruído no freio' });
    const sent: unknown[] = [];
    server.events.on('request:start', async ({ request }) => {
      if (request.method === 'POST' && request.url.includes('/resolution')) sent.push(await request.clone().json());
    });
    authenticate();
    renderApp('/ordens-servico/7');

    // Item 1: serviço + produto + mão de obra
    await userEvent.click((await screen.findAllByRole('button', { name: 'Resolver' }))[0]);
    let dialog = await screen.findByRole('dialog', { name: 'Resolver item' });
    await userEvent.click(within(dialog).getByRole('button', { name: /^serviço$/i }));
    await userEvent.selectOptions(within(dialog).getByLabelText(/^serviço/i), '1');
    await userEvent.type(within(dialog).getByLabelText(/^custo \*/i), '80');
    await userEvent.click(within(dialog).getByRole('button', { name: /^produto$/i }));
    await userEvent.click(within(dialog).getByRole('combobox', { name: /^produto/i }));
    await userEvent.click(await within(dialog).findByRole('option', { name: /Filtro de óleo/ }));
    await userEvent.type(within(dialog).getByLabelText(/quantidade/i), '999');
    await userEvent.clear(within(dialog).getByLabelText(/mão de obra/i));
    await userEvent.type(within(dialog).getByLabelText(/mão de obra/i), '150');
    await userEvent.click(within(dialog).getByRole('button', { name: /marcar como resolvido/i }));
    expect(await within(dialog).findByText('Estoque disponível: 3')).toBeInTheDocument();
    await userEvent.clear(within(dialog).getByLabelText(/quantidade/i));
    await userEvent.type(within(dialog).getByLabelText(/quantidade/i), '1');
    await userEvent.click(within(dialog).getByRole('button', { name: /marcar como resolvido/i }));
    await waitFor(() => expect(sent).toHaveLength(1));
    await waitFor(() => expect(screen.queryByRole('dialog')).not.toBeInTheDocument());

    // Item 2, sem recarregar: o formulário não pode herdar nada do item anterior
    await userEvent.click(await screen.findByRole('button', { name: 'Resolver' }));
    dialog = await screen.findByRole('dialog', { name: 'Resolver item' });
    expect(within(dialog).getByText('Nenhum serviço adicionado.')).toBeInTheDocument();
    expect(within(dialog).getByText('Custo estimado do item').nextSibling).toHaveTextContent(/0,00/);
    // Um clique em "Serviço" cria exatamente uma linha vazia (antes, reaparecia o serviço do item anterior)
    await userEvent.click(within(dialog).getByRole('button', { name: /^serviço$/i }));
    expect(within(dialog).getAllByRole('button', { name: /remover serviço/i })).toHaveLength(1);
    expect(within(dialog).getByLabelText(/^serviço/i)).toHaveValue('');
    await userEvent.click(within(dialog).getByRole('button', { name: /remover serviço 1/i }));
    await userEvent.clear(within(dialog).getByLabelText(/mão de obra/i));
    await userEvent.type(within(dialog).getByLabelText(/mão de obra/i), '200');
    expect(within(dialog).getByText('Custo estimado do item').nextSibling).toHaveTextContent(/200,00/);
    await userEvent.click(within(dialog).getByRole('button', { name: /marcar como resolvido/i }));

    await waitFor(() => expect(sent).toHaveLength(2));
    expect(sent[1]).toMatchObject({ services: [], products: [], laborCost: 200 });
    expect(await screen.findByText(/OS fechada automaticamente/)).toBeInTheDocument();
  });
});
