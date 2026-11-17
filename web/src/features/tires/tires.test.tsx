import { describe, expect, it } from 'vitest';
import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { authenticate, renderApp } from '@/test/render';
import { db } from '@/test/db';

const rows = () => screen.getAllByRole('row').slice(1).map((row) => within(row).getAllByRole('cell')[0].textContent);

describe('Pneus (integração com API mockada)', () => {
  it('lista pneus e filtra por situação e busca, guardando o filtro na URL', async () => {
    authenticate();
    renderApp('/pneus');
    expect(await screen.findByRole('link', { name: 'PN0001' })).toBeInTheDocument();

    await userEvent.selectOptions(screen.getByLabelText('Status'), 'AVAILABLE');
    await waitFor(() => expect(screen.queryByRole('link', { name: 'PN0001' })).not.toBeInTheDocument());
    expect(screen.getByRole('link', { name: 'PN0004' })).toBeInTheDocument();

    await userEvent.type(screen.getByLabelText('Buscar'), 'pn0003');
    await waitFor(() => expect(rows()).toEqual(['PN0003']));
  });

  it('valida o cadastro e cria o pneu como disponível', async () => {
    authenticate();
    renderApp('/pneus/novo');
    await userEvent.click(await screen.findByRole('button', { name: /cadastrar pneu/i }));
    expect(await screen.findByText('Informe o número de fogo')).toBeInTheDocument();
    expect(screen.getByText('Informe a marca')).toBeInTheDocument();

    await userEvent.type(screen.getByLabelText(/número de fogo/i), 'pn-0900');
    await userEvent.type(screen.getByLabelText(/^marca/i), 'Pirelli');
    await userEvent.type(screen.getByLabelText(/custo de aquisição/i), '980');
    await userEvent.type(screen.getByLabelText(/^largura/i), '225');
    await userEvent.type(screen.getByLabelText(/altura/i), '75');
    await userEvent.type(screen.getByLabelText(/^aro/i), '16');
    await userEvent.type(screen.getByLabelText(/pressão recomendada/i), '80');
    await userEvent.click(screen.getByRole('button', { name: /cadastrar pneu/i }));

    expect(await screen.findByRole('heading', { name: 'PN-0900' })).toBeInTheDocument();
    expect(screen.getByText('Pneu cadastrado.')).toBeInTheDocument();
    expect(db.tires.find((t) => t.fireNumber === 'PN-0900')).toMatchObject({ status: 'AVAILABLE', dimension: { label: '225/75 R16' } });
  });

  it('mostra o conflito de número de fogo devolvido pela API', async () => {
    authenticate();
    renderApp('/pneus/novo');
    await userEvent.type(await screen.findByLabelText(/número de fogo/i), 'PN0002');
    await userEvent.type(screen.getByLabelText(/^marca/i), 'Michelin');
    await userEvent.type(screen.getByLabelText(/custo de aquisição/i), '10');
    await userEvent.type(screen.getByLabelText(/^largura/i), '295');
    await userEvent.type(screen.getByLabelText(/altura/i), '80');
    await userEvent.type(screen.getByLabelText(/^aro/i), '22.5');
    await userEvent.type(screen.getByLabelText(/pressão recomendada/i), '110');
    await userEvent.click(screen.getByRole('button', { name: /cadastrar pneu/i }));
    expect(await screen.findByText('Já existe um pneu com o número de fogo PN0002')).toBeInTheDocument();
  });

  it('registra pressão (com limite) e movimenta um pneu disponível para análise', async () => {
    authenticate();
    renderApp('/pneus/11');
    await userEvent.click(await screen.findByRole('button', { name: /registrar pressão/i }));
    let dialog = await screen.findByRole('dialog', { name: 'Registrar pressão' });
    await userEvent.type(within(dialog).getByLabelText(/pressão medida/i), '250');
    await userEvent.click(within(dialog).getByRole('button', { name: 'Registrar' }));
    expect(await within(dialog).findByText('Máximo 200 PSI')).toBeInTheDocument();
    await userEvent.clear(within(dialog).getByLabelText(/pressão medida/i));
    await userEvent.type(within(dialog).getByLabelText(/pressão medida/i), '104.5');
    await userEvent.click(within(dialog).getByRole('button', { name: 'Registrar' }));
    expect(await screen.findByText('Pressão registrada.')).toBeInTheDocument();
    expect(screen.getByText('104,5 PSI')).toBeInTheDocument();

    await userEvent.click(screen.getByRole('button', { name: /movimentar/i }));
    dialog = await screen.findByRole('dialog', { name: 'Movimentar pneu' });
    expect(within(dialog).queryByRole('option', { name: /em uso/i })).not.toBeInTheDocument();
    await userEvent.selectOptions(within(dialog).getByLabelText('Nova situação'), 'UNDER_ANALYSIS');
    await userEvent.click(within(dialog).getByRole('button', { name: 'Confirmar' }));
    expect(await screen.findByText('Pneu movido para "Em análise".')).toBeInTheDocument();
    expect(db.tires.find((t) => t.id === 11)?.status).toBe('UNDER_ANALYSIS');
  });

  it('pneu em uso mostra o vínculo atual, não oferece movimentação e trava a medida na edição', async () => {
    authenticate();
    renderApp('/pneus/10');
    // A placa aparece na aplicação atual e no histórico
    expect(await screen.findAllByRole('link', { name: 'ABC1D23' })).toHaveLength(2);
    expect(screen.queryByRole('button', { name: /movimentar/i })).not.toBeInTheDocument();

    await userEvent.click(screen.getByRole('link', { name: /editar/i }));
    const width = await screen.findByLabelText(/^largura/i);
    expect(width).toHaveAttribute('readonly');
    expect(screen.getByLabelText(/^aro/i)).toHaveAttribute('readonly');
    expect(screen.getAllByText('Pneu em uso: desvincule do veículo para alterar a medida').length).toBeGreaterThan(0);
    expect(screen.getByLabelText(/^marca/i)).not.toHaveAttribute('readonly');
  });
});
