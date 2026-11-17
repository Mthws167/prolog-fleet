import type {
  Collaborator,
  Product,
  ServiceOrderDetails,
  ServiceType,
  Supplier,
  Tire,
  TirePosition,
  VehicleDetails,
  VehicleType,
} from '@/api/types';

/** Banco em memória usado pelos handlers do MSW: os fluxos de tela rodam como se houvesse uma API real. */
const truckPositions: TirePosition[] = [
  { id: 1, code: '111', axle: 1, axleType: 'FRONT', side: 'LEFT', index: 1 },
  { id: 2, code: '121', axle: 1, axleType: 'FRONT', side: 'RIGHT', index: 1 },
  { id: 3, code: '211', axle: 2, axleType: 'REAR', side: 'LEFT', index: 1 },
  { id: 4, code: '212', axle: 2, axleType: 'REAR', side: 'LEFT', index: 2 },
  { id: 5, code: '221', axle: 2, axleType: 'REAR', side: 'RIGHT', index: 1 },
  { id: 6, code: '222', axle: 2, axleType: 'REAR', side: 'RIGHT', index: 2 },
];

const DIM_295 = { width: 295, aspectRatio: 80, rim: 22.5, label: '295/80 R22.5' };
const DIM_275 = { width: 275, aspectRatio: 80, rim: 22.5, label: '275/80 R22.5' };

export const makeTire = (
  id: number,
  fireNumber: string,
  status: Tire['status'] = 'AVAILABLE',
  dimension: Tire['dimension'] = DIM_295,
): Tire => ({
  id,
  fireNumber,
  brand: 'Michelin',
  dimension,
  acquisitionCost: 2890,
  status,
  recommendedPressurePsi: 110,
  currentPressurePsi: status === 'IN_USE' ? 108 : null,
  pressureMeasuredAt: null,
  createdAt: '2026-11-01T10:00:00Z',
});

function initial() {
  const types: VehicleType[] = [
    { id: 1, name: 'Toco', positions: truckPositions },
    { id: 2, name: 'Van', positions: truckPositions.slice(0, 2) },
  ];
  const tires: Tire[] = [makeTire(10, 'PN0001', 'IN_USE'), makeTire(11, 'PN0002'), makeTire(12, 'PN0003'), makeTire(13, 'PN0004', 'AVAILABLE', DIM_275)];
  const vehicle: VehicleDetails = {
    id: 1,
    plate: 'ABC1D23',
    brand: 'Volkswagen',
    model: 'VW 13.190',
    type: { id: 1, name: 'Toco' },
    manufactureYear: 2022,
    modelYear: 2023,
    odometerKm: 120000,
    status: 'ACTIVE',
    createdAt: '2026-10-01T10:00:00Z',
    mountedTires: 1,
    photos: [],
    positions: truckPositions.map((position) => ({
      position,
      tire: position.code === '111' ? tires[0] : null,
      mountedAt: position.code === '111' ? '2026-10-02T10:00:00Z' : null,
    })),
  };
  const vehicle2: VehicleDetails = { ...vehicle, id: 2, plate: 'XYZ1234', brand: 'Ford', model: 'Cargo', status: 'INACTIVE', mountedTires: 0, positions: [] };
  const collaborators: Collaborator[] = [{ id: 1, name: 'Carlos Mendes', role: 'MECHANIC' }];
  const suppliers: Supplier[] = [{ id: 1, name: 'Auto Center Rodovia Ltda', cnpj: '11.222.333/0001-81' }];
  const products: Product[] = [{ id: 1, name: 'Filtro de óleo', unit: 'UNIT', unitCost: 85.9, stockQuantity: 3 }];
  const serviceTypes: ServiceType[] = [{ id: 1, name: 'Troca de óleo' }];
  const order: ServiceOrderDetails = {
    id: 7,
    status: 'OPEN',
    executionType: 'INTERNAL',
    description: null,
    vehicle: { id: 1, plate: 'ABC1D23', brand: 'Volkswagen', model: 'VW 13.190', type: 'Toco' },
    collaborator: collaborators[0],
    supplier: null,
    openedOdometerKm: 119000,
    openedAt: '2026-11-10T10:00:00Z',
    closedAt: null,
    costs: { products: 0, services: 0, labor: 0, total: 0 },
    attachments: [],
    items: [
      {
        id: 70,
        description: 'Troca de óleo e filtro',
        priority: 'MEDIUM',
        status: 'PENDING',
        laborCost: 0,
        resolutionNotes: null,
        createdAt: '2026-11-10T10:00:00Z',
        resolvedAt: null,
        services: [],
        products: [],
        costs: { products: 0, services: 0, labor: 0, total: 0 },
      },
    ],
  };
  return { types, tires, vehicles: [vehicle, vehicle2], collaborators, suppliers, products, serviceTypes, orders: [order] };
}

export let db = initial();

export function resetDb() {
  db = initial();
}
