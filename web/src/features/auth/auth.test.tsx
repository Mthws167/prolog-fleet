import { describe, expect, it } from 'vitest';
import { screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { http, HttpResponse } from 'msw';
import { server } from '@/test/server';
import { authenticate, renderApp } from '@/test/render';
import { useAuthStore } from '@/store/authStore';

describe('Autenticação', () => {
  it('redireciona para o login quando não autenticado e entra com credenciais válidas', async () => {
    renderApp('/veiculos');
    expect(await screen.findByRole('heading', { name: 'Entrar' })).toBeInTheDocument();

    await userEvent.type(screen.getByLabelText(/usuário/i), 'admin');
    await userEvent.type(screen.getByLabelText(/senha/i), 'Senha@123');
    await userEvent.click(screen.getByRole('button', { name: /entrar/i }));

    expect(await screen.findByRole('heading', { name: 'Veículos' })).toBeInTheDocument();
    expect(useAuthStore.getState().token).toBe('token-123');
  });

  it('valida campos e mostra a mensagem da API para credenciais inválidas', async () => {
    renderApp('/login');
    await userEvent.click(await screen.findByRole('button', { name: /entrar/i }));
    expect(screen.getByText('Informe o usuário')).toBeInTheDocument();

    await userEvent.type(screen.getByLabelText(/usuário/i), 'admin');
    await userEvent.type(screen.getByLabelText(/senha/i), 'errada');
    await userEvent.click(screen.getByRole('button', { name: /entrar/i }));
    expect(await screen.findByRole('alert')).toHaveTextContent('Usuário ou senha inválidos');
  });

  it('encerra a sessão quando a API responde 401 (token expirado)', async () => {
    authenticate();
    server.use(http.get('/api/v1/vehicles', () => HttpResponse.json({ status: 401, code: 'UNAUTHORIZED' }, { status: 401 })));
    renderApp('/veiculos');
    expect(await screen.findByText('Sua sessão expirou. Entre novamente.')).toBeInTheDocument();
    expect(useAuthStore.getState().token).toBeNull();
  });
});
