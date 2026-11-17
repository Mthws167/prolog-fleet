import { describe, expect, it } from 'vitest';
import { formatCurrency, formatKm, formatPlate, maskCnpj } from './format';
import { isValidCnpj, maxDecimals, PLATE_REGEX } from './validation';

describe('format', () => {
  it('formata moeda, km e placa', () => {
    expect(formatCurrency(1234.5)).toMatch(/R\$\s?1\.234,50/);
    expect(formatKm(185430)).toBe('185.430 km');
    expect(formatPlate('ABC1234')).toBe('ABC-1234');
    expect(formatPlate('ABC1D23')).toBe('ABC1D23');
  });

  it('aplica máscara de CNPJ progressivamente', () => {
    expect(maskCnpj('11222333000181')).toBe('11.222.333/0001-81');
    expect(maskCnpj('1122')).toBe('11.22');
  });
});

describe('validation (replica das regras da API)', () => {
  it('valida dígitos verificadores do CNPJ', () => {
    expect(isValidCnpj('11.222.333/0001-81')).toBe(true);
    expect(isValidCnpj('11.222.333/0001-82')).toBe(false);
    expect(isValidCnpj('11111111111111')).toBe(false);
  });

  it('aceita placas antigas e Mercosul', () => {
    expect(PLATE_REGEX.test('ABC1234')).toBe(true);
    expect(PLATE_REGEX.test('abc-1d23')).toBe(true);
    expect(PLATE_REGEX.test('AB12345')).toBe(false);
  });

  it('limita casas decimais', () => {
    expect(maxDecimals(22.5, 1)).toBe(true);
    expect(maxDecimals(22.55, 1)).toBe(false);
  });
});
