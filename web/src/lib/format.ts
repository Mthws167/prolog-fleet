const currency = new Intl.NumberFormat('pt-BR', { style: 'currency', currency: 'BRL' });
const number = new Intl.NumberFormat('pt-BR');
const decimal = new Intl.NumberFormat('pt-BR', { maximumFractionDigits: 3 });
const date = new Intl.DateTimeFormat('pt-BR', { dateStyle: 'short' });
const dateTime = new Intl.DateTimeFormat('pt-BR', { dateStyle: 'short', timeStyle: 'short' });

export const formatCurrency = (value: number | null | undefined) => (value == null ? '—' : currency.format(value));
export const formatNumber = (value: number | null | undefined) => (value == null ? '—' : number.format(value));
export const formatDecimal = (value: number | null | undefined) => (value == null ? '—' : decimal.format(value));
export const formatKm = (value: number | null | undefined) => (value == null ? '—' : `${number.format(value)} km`);
export const formatPsi = (value: number | null | undefined) => (value == null ? '—' : `${decimal.format(value)} PSI`);
export const formatDate = (value: string | null | undefined) => (value ? date.format(new Date(value)) : '—');
export const formatDateTime = (value: string | null | undefined) => (value ? dateTime.format(new Date(value)) : '—');

export function formatBytes(bytes: number): string {
  if (bytes < 1024) return `${bytes} B`;
  if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(0)} KB`;
  return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
}

/** Placa no formato de exibição: ABC-1234 (antiga) ou ABC1D23 (Mercosul). */
export function formatPlate(plate: string): string {
  return /^[A-Z]{3}\d{4}$/.test(plate) ? `${plate.slice(0, 3)}-${plate.slice(3)}` : plate;
}

/** Máscara de CNPJ enquanto o usuário digita. */
export function maskCnpj(value: string): string {
  const d = value.replace(/\D/g, '').slice(0, 14);
  return d
    .replace(/^(\d{2})(\d)/, '$1.$2')
    .replace(/^(\d{2})\.(\d{3})(\d)/, '$1.$2.$3')
    .replace(/\.(\d{3})(\d)/, '.$1/$2')
    .replace(/(\d{4})(\d)/, '$1-$2');
}
