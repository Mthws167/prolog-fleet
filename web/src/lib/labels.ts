import type { BadgeTone } from '@/design-system';
import type {
  AxleType,
  CollaboratorRole,
  ExecutionType,
  ItemStatus,
  MeasurementUnit,
  Priority,
  ServiceOrderStatus,
  TireStatus,
  VehicleSide,
  VehicleStatus,
} from '@/api/types';

type Labeled = { label: string; tone: BadgeTone };

export const vehicleStatus: Record<VehicleStatus, Labeled> = {
  ACTIVE: { label: 'Ativo', tone: 'success' },
  INACTIVE: { label: 'Inativo', tone: 'neutral' },
};

export const tireStatus: Record<TireStatus, Labeled> = {
  IN_USE: { label: 'Em uso', tone: 'primary' },
  AVAILABLE: { label: 'Disponível', tone: 'success' },
  UNDER_ANALYSIS: { label: 'Em análise', tone: 'warning' },
  DISCARDED: { label: 'Descartado', tone: 'neutral' },
};

export const serviceOrderStatus: Record<ServiceOrderStatus, Labeled> = {
  OPEN: { label: 'Aberta', tone: 'primary' },
  CLOSED: { label: 'Fechada', tone: 'success' },
};

export const itemStatus: Record<ItemStatus, Labeled> = {
  PENDING: { label: 'Pendente', tone: 'warning' },
  RESOLVED: { label: 'Resolvido', tone: 'success' },
};

export const priority: Record<Priority, Labeled> = {
  LOW: { label: 'Baixa', tone: 'neutral' },
  MEDIUM: { label: 'Média', tone: 'info' },
  HIGH: { label: 'Alta', tone: 'danger' },
};

export const executionType: Record<ExecutionType, string> = {
  INTERNAL: 'Interna',
  EXTERNAL: 'Externa',
};

export const measurementUnit: Record<MeasurementUnit, { label: string; short: string }> = {
  UNIT: { label: 'Unidade', short: 'un' },
  LITER: { label: 'Litro', short: 'L' },
  KILOGRAM: { label: 'Quilograma', short: 'kg' },
  METER: { label: 'Metro', short: 'm' },
};

export const collaboratorRole: Record<CollaboratorRole, string> = {
  MECHANIC: 'Mecânico',
  TIRE_TECHNICIAN: 'Borracheiro',
  PAINTER: 'Pintor',
  ELECTRICIAN: 'Eletricista',
  OTHER: 'Outro',
};

export const axleType: Record<AxleType, string> = { FRONT: 'Dianteiro', REAR: 'Traseiro' };
export const vehicleSide: Record<VehicleSide, string> = { LEFT: 'Esquerdo', RIGHT: 'Direito' };

export function toOptions<K extends string>(map: Record<K, string | { label: string }>) {
  return (Object.keys(map) as K[]).map((key) => {
    const entry = map[key];
    return { value: key, label: typeof entry === 'string' ? entry : entry.label };
  });
}
