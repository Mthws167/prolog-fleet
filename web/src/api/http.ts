import axios, { AxiosError } from 'axios';
import type { ProblemDetail } from './types';
import { useAuthStore } from '@/store/authStore';

/**
 * Cliente HTTP único. A URL base é relativa (/api/v1): em dev o Vite faz proxy e em produção o nginx,
 * então o navegador fala sempre com a mesma origem (sem CORS e sem expor a porta da API).
 */
export const http = axios.create({
  baseURL: import.meta.env.VITE_API_BASE_URL ?? '/api/v1',
  timeout: 20_000,
});

http.interceptors.request.use((config) => {
  const token = useAuthStore.getState().token;
  if (token) {
    config.headers.Authorization = `Bearer ${token}`;
  }
  return config;
});

http.interceptors.response.use(
  (response) => response,
  (error: AxiosError<ProblemDetail>) => {
    const apiError = ApiError.from(error);
    // Token expirado/inválido: encerra a sessão (o RequireAuth redireciona para o login)
    if (apiError.status === 401 && !error.config?.url?.endsWith('/auth/login')) {
      useAuthStore.getState().logout('expired');
    }
    return Promise.reject(apiError);
  },
);

/** Erro normalizado consumido pela UI (mensagem amigável + erros de campo). */
export class ApiError extends Error {
  readonly status: number;
  readonly code?: string;
  readonly fieldErrors: Record<string, string>;

  constructor(status: number, message: string, code?: string, fieldErrors: Record<string, string> = {}) {
    super(message);
    this.name = 'ApiError';
    this.status = status;
    this.code = code;
    this.fieldErrors = fieldErrors;
  }

  static from(error: unknown): ApiError {
    if (error instanceof ApiError) return error;
    if (axios.isAxiosError(error)) {
      if (!error.response) {
        const timeout = error.code === 'ECONNABORTED';
        return new ApiError(
          0,
          timeout
            ? 'O servidor demorou para responder. Tente novamente.'
            : 'Não foi possível conectar ao servidor. Verifique sua conexão.',
          timeout ? 'TIMEOUT' : 'NETWORK_ERROR',
        );
      }
      const data = error.response.data as ProblemDetail | undefined;
      const fieldErrors = Object.fromEntries((data?.errors ?? []).map((e) => [e.field, e.message]));
      return new ApiError(
        error.response.status,
        data?.detail ?? defaultMessage(error.response.status),
        data?.code,
        fieldErrors,
      );
    }
    return new ApiError(0, 'Erro inesperado. Tente novamente.');
  }
}

function defaultMessage(status: number): string {
  if (status === 401) return 'Sua sessão expirou. Entre novamente.';
  if (status === 403) return 'Você não tem permissão para esta ação.';
  if (status === 404) return 'Registro não encontrado.';
  if (status === 413) return 'Arquivo muito grande.';
  if (status === 429) return 'Muitas tentativas. Aguarde um instante.';
  if (status >= 500) return 'Erro no servidor. Tente novamente em instantes.';
  return 'Não foi possível concluir a operação.';
}

/** Remove parâmetros vazios antes de enviar a query string. */
export function cleanParams<T extends object>(params: T): Partial<T> {
  return Object.fromEntries(
    Object.entries(params).filter(([, v]) => v !== undefined && v !== null && v !== ''),
  ) as Partial<T>;
}
