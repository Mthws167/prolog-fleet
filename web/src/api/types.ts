/** Contratos da API (espelham os DTOs de resposta/requisição do back-end). */

export type VehicleStatus = 'ACTIVE' | 'INACTIVE';
export type TireStatus = 'IN_USE' | 'AVAILABLE' | 'UNDER_ANALYSIS' | 'DISCARDED';
export type AxleType = 'FRONT' | 'REAR';
export type VehicleSide = 'LEFT' | 'RIGHT';
export type ServiceOrderStatus = 'OPEN' | 'CLOSED';
export type ExecutionType = 'INTERNAL' | 'EXTERNAL';
export type ItemStatus = 'PENDING' | 'RESOLVED';
export type Priority = 'LOW' | 'MEDIUM' | 'HIGH';
export type MeasurementUnit = 'UNIT' | 'LITER' | 'KILOGRAM' | 'METER';
export type CollaboratorRole = 'MECHANIC' | 'TIRE_TECHNICIAN' | 'PAINTER' | 'ELECTRICIAN' | 'OTHER';

export interface Page<T> {
  content: T[];
  page: number;
  size: number;
  totalElements: number;
  totalPages: number;
}

export interface PageParams {
  page?: number;
  size?: number;
  sort?: string;
  direction?: 'asc' | 'desc';
}

export interface User {
  id: number;
  username: string;
  name: string;
  role: string;
}

export interface LoginResponse {
  accessToken: string;
  tokenType: 'Bearer';
  expiresAt: string;
  user: User;
}

// ---------- Veículos ----------

export interface TirePosition {
  id: number;
  code: string;
  axle: number;
  axleType: AxleType;
  side: VehicleSide;
  index: number;
}

export interface VehicleType {
  id: number;
  name: string;
  positions: TirePosition[];
}

export interface TypeRef {
  id: number;
  name: string;
}

export interface VehicleSummary {
  id: number;
  plate: string;
  brand: string;
  model: string;
  type: TypeRef;
  manufactureYear: number;
  modelYear: number;
  odometerKm: number;
  status: VehicleStatus;
  createdAt: string;
}

export interface PositionSlot {
  position: TirePosition;
  tire: Tire | null;
  mountedAt: string | null;
}

export interface VehiclePhoto {
  id: number;
  fileName: string;
  contentType: string;
  sizeBytes: number;
  uploadedAt: string;
}

export interface VehicleDetails extends VehicleSummary {
  mountedTires: number;
  positions: PositionSlot[];
  photos: VehiclePhoto[];
}

export interface VehiclePayload {
  brand: string;
  model: string;
  typeId: number;
  manufactureYear: number;
  modelYear: number;
  odometerKm: number;
  status: VehicleStatus;
}

export interface CreateVehiclePayload extends VehiclePayload {
  plate: string;
}

// ---------- Pneus ----------

export interface TireDimension {
  width: number;
  aspectRatio: number;
  rim: number;
  label: string;
}

export interface Tire {
  id: number;
  fireNumber: string;
  brand: string;
  dimension: TireDimension;
  acquisitionCost: number;
  status: TireStatus;
  recommendedPressurePsi: number;
  currentPressurePsi: number | null;
  pressureMeasuredAt: string | null;
  createdAt: string;
}

export interface TireMounting {
  vehicleId: number;
  vehiclePlate: string;
  positionCode: string;
  mountedAt: string;
  unmountedAt: string | null;
}

export interface TireDetails {
  tire: Tire;
  currentMounting: TireMounting | null;
  history: TireMounting[];
}

export interface TirePayload {
  brand: string;
  width: number;
  aspectRatio: number;
  rim: number;
  acquisitionCost: number;
  recommendedPressurePsi: number;
}

export interface CreateTirePayload extends TirePayload {
  fireNumber: string;
  currentPressurePsi?: number | null;
}

// ---------- Cadastros de apoio ----------

export interface Product {
  id: number;
  name: string;
  unit: MeasurementUnit;
  unitCost: number;
  stockQuantity: number;
}

export interface ServiceType {
  id: number;
  name: string;
}

export interface Supplier {
  id: number;
  name: string;
  cnpj: string;
}

export interface Collaborator {
  id: number;
  name: string;
  role: CollaboratorRole;
}

// ---------- Ordens de serviço ----------

export interface Costs {
  products: number;
  services: number;
  labor: number;
  total: number;
}

export interface VehicleRef {
  id: number;
  plate: string;
  brand: string;
  model: string;
  type: string;
}

export interface PerformedService {
  id: number;
  serviceTypeId: number;
  serviceTypeName: string;
  description: string | null;
  cost: number;
}

export interface UsedProduct {
  id: number;
  productId: number;
  productName: string;
  quantity: number;
  unitCost: number;
  totalCost: number;
}

export interface ServiceOrderItem {
  id: number;
  description: string;
  priority: Priority;
  status: ItemStatus;
  laborCost: number;
  resolutionNotes: string | null;
  createdAt: string;
  resolvedAt: string | null;
  services: PerformedService[];
  products: UsedProduct[];
  costs: Costs;
}

export interface Attachment {
  id: number;
  itemId: number | null;
  fileName: string;
  contentType: string;
  sizeBytes: number;
  uploadedAt: string;
}

export interface ServiceOrderSummary {
  id: number;
  status: ServiceOrderStatus;
  executionType: ExecutionType;
  vehicle: VehicleRef;
  collaborator: Collaborator | null;
  supplier: Supplier | null;
  openedOdometerKm: number;
  openedAt: string;
  closedAt: string | null;
  itemsTotal: number;
  itemsPending: number;
  costs: Costs;
}

export interface ServiceOrderDetails {
  id: number;
  status: ServiceOrderStatus;
  executionType: ExecutionType;
  description: string | null;
  vehicle: VehicleRef;
  collaborator: Collaborator | null;
  supplier: Supplier | null;
  openedOdometerKm: number;
  openedAt: string;
  closedAt: string | null;
  items: ServiceOrderItem[];
  costs: Costs;
  attachments: Attachment[];
}

export interface NewItemPayload {
  description: string;
  priority: Priority;
}

export interface OpenServiceOrderPayload {
  vehicleId: number;
  odometerKm: number;
  executionType: ExecutionType;
  collaboratorId?: number | null;
  supplierId?: number | null;
  description?: string;
  items: NewItemPayload[];
}

export interface ResolveItemPayload {
  services: { serviceTypeId: number; description?: string; cost: number }[];
  products: { productId: number; quantity: number }[];
  laborCost: number;
  notes?: string;
}

/** Erro da API no formato RFC 7807. */
export interface ProblemDetail {
  status: number;
  title?: string;
  detail?: string;
  code?: string;
  errors?: { field: string; message: string }[];
}
