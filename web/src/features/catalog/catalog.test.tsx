import { describe, expect, it } from 'vitest';
import { screen, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { authenticate, renderApp } from '@/test/render';
import { db } from '@/test/db';

describe('Cadastros de apoio (integração com API mockada)', () => {
  it('fornecedor: valida o CNPJ no client, mostra o conflito da API e cadastra', async () => {
    authenticate();
    renderApp('/cadastros/fornecedores');
    await userEvent.click(await screen.findByRole('button', { name: 'Novo fornecedor' }));
    const dialog = await screen.findByRole('dialog', { name: 'Novo fornecedor' });
    const cnpj = within(dialog).getByLabelText(/cnpj/i);

    await userEvent.type(within(dialog).getByLabelText(/razão social/i), 'Borracharia Centro Ltda');
    await userEvent.type(cnpj, '11222333000182');
    expect(cnpj).toHaveValue('11.222.333/0001-82');
    await userEvent.click(within(dialog).getByRole('button', { name: 'Salvar' }));
    expect(await within(dialog).findByText('CNPJ inválido')).toBeInTheDocument();

    await userEvent.clear(cnpj);
    await userEvent.type(cnpj, '11222333000181');
    await userEvent.click(within(dialog).getByRole('button', { name: 'Salvar' }));
    expect(await screen.findByText('Já existe um fornecedor com esse CNPJ')).toBeInTheDocument();

    await userEvent.clear(cnpj);
    await userEvent.type(cnpj, '45723174000110');
    await userEvent.click(within(dialog).getByRole('button', { name: 'Salvar' }));
    expect(await screen.findByText('Fornecedor cadastrado.')).toBeInTheDocument();
    expect(await screen.findByText('Borracharia Centro Ltda')).toBeInTheDocument();
    expect(db.suppliers.at(-1)).toMatchObject({ name: 'Borracharia Centro Ltda', cnpj: '45.723.174/0001-10' });
  });

  it('produto: exige os campos, cadastra e mostra nome duplicado', async () => {
    authenticate();
    renderApp('/cadastros/produtos');
    await userEvent.click(await screen.findByRole('button', { name: 'Novo produto' }));
    let dialog = await screen.findByRole('dialog', { name: 'Novo produto' });
    await userEvent.click(within(dialog).getByRole('button', { name: 'Salvar' }));
    expect(await within(dialog).findAllByText(/informe|selecione|obrigatório/i)).not.toHaveLength(0);

    await userEvent.type(within(dialog).getByLabelText(/^nome/i), 'Lâmpada H4');
    await userEvent.selectOptions(within(dialog).getByLabelText(/unidade/i), 'UNIT');
    await userEvent.type(within(dialog).getByLabelText(/custo unitário/i), '39.9');
    await userEvent.type(within(dialog).getByLabelText(/quantidade em estoque/i), '10');
    await userEvent.click(within(dialog).getByRole('button', { name: 'Salvar' }));
    expect(await screen.findByText('Produto cadastrado.')).toBeInTheDocument();
    expect(await screen.findByText('Lâmpada H4')).toBeInTheDocument();

    await userEvent.click(screen.getByRole('button', { name: 'Novo produto' }));
    dialog = await screen.findByRole('dialog', { name: 'Novo produto' });
    await userEvent.type(within(dialog).getByLabelText(/^nome/i), 'filtro de óleo');
    await userEvent.selectOptions(within(dialog).getByLabelText(/unidade/i), 'UNIT');
    await userEvent.type(within(dialog).getByLabelText(/custo unitário/i), '1');
    await userEvent.type(within(dialog).getByLabelText(/quantidade em estoque/i), '1');
    await userEvent.click(within(dialog).getByRole('button', { name: 'Salvar' }));
    expect(await screen.findByText('Já existe um produto com esse nome')).toBeInTheDocument();
  });

  it('colaborador: cadastra com a função escolhida', async () => {
    authenticate();
    renderApp('/cadastros/colaboradores');
    await userEvent.click(await screen.findByRole('button', { name: 'Novo colaborador' }));
    const dialog = await screen.findByRole('dialog', { name: 'Novo colaborador' });
    await userEvent.type(within(dialog).getByLabelText(/^nome/i), 'Paula Reis');
    await userEvent.selectOptions(within(dialog).getByLabelText(/função/i), 'MECHANIC');
    await userEvent.click(within(dialog).getByRole('button', { name: 'Salvar' }));
    expect(await screen.findByText('Colaborador cadastrado.')).toBeInTheDocument();
    expect(await screen.findByText('Paula Reis')).toBeInTheDocument();
    expect(db.collaborators.at(-1)).toMatchObject({ name: 'Paula Reis', role: 'MECHANIC' });
  });
});
