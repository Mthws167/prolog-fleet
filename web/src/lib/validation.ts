import { z } from 'zod';

/**
 * Validações replicadas no client para dar feedback imediato. A fonte da verdade continua sendo a API,
 * que valida tudo novamente.
 */
export const PLATE_REGEX = /^[A-Za-z]{3}-?[0-9][A-Za-z0-9][0-9]{2}$/;
export const FIRE_NUMBER_REGEX = /^[A-Za-z0-9-]+$/;
export const CURRENT_YEAR = new Date().getFullYear();

const toNumber = (v: unknown) => {
  if (v === '' || v === null || v === undefined) return undefined;
  const n = typeof v === 'number' ? v : Number(String(v).replace(',', '.'));
  return Number.isNaN(n) ? undefined : n;
};

/** Valor bruto de um campo numérico do formulário (o input entrega string; defaults podem ser number). */
export type NumericInput = string | number | null | undefined;
const numericInput = z.union([z.string(), z.number()]).optional().nullable();

/** Campo numérico obrigatório vindo de <input type="number"> (string vazia = não preenchido). */
export const numberField = (
  inner: z.ZodType<number, number> = z.number(),
  message = 'Campo obrigatório',
): z.ZodType<number, NumericInput> =>
  numericInput.transform(toNumber).pipe(z.number({ error: message }).pipe(inner)) as z.ZodType<number, NumericInput>;

export const optionalNumberField = (
  inner: z.ZodType<number, number> = z.number(),
): z.ZodType<number | undefined, NumericInput> =>
  numericInput.transform(toNumber).pipe(inner.optional()) as z.ZodType<number | undefined, NumericInput>;

export function isValidCnpj(value: string): boolean {
  const digits = value.replace(/\D/g, '');
  if (digits.length !== 14 || /^(\d)\1{13}$/.test(digits)) return false;
  const calc = (length: number) => {
    const weights = length === 12 ? [5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2] : [6, 5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2];
    const sum = weights.reduce((acc, w, i) => acc + Number(digits[i]) * w, 0);
    const rest = sum % 11;
    return rest < 2 ? 0 : 11 - rest;
  };
  return calc(12) === Number(digits[12]) && calc(13) === Number(digits[13]);
}

/** No máximo N casas decimais. */
export const maxDecimals = (n: number, places: number) => Math.abs(Math.round(n * 10 ** places) - n * 10 ** places) < 1e-9;
