import type { FieldValues, Path, UseFormSetError } from 'react-hook-form';
import { ApiError } from '@/api/http';

/**
 * Leva os erros de campo devolvidos pela API (400) para o formulário. Retorna a mensagem geral
 * para exibir em toast quando o erro não é de um campo específico (ex.: regra de negócio 422).
 */
export function applyApiErrors<T extends FieldValues>(error: unknown, setError: UseFormSetError<T>): string {
  const apiError = ApiError.from(error);
  const entries = Object.entries(apiError.fieldErrors);
  entries.forEach(([field, message]) => setError(field as Path<T>, { type: 'server', message }));
  return entries.length > 0 ? 'Corrija os campos destacados.' : apiError.message;
}
