import { cleanParams, http } from './http';
import type {
  Attachment,
  Collaborator,
  CollaboratorRole,
  CreateTirePayload,
  CreateVehiclePayload,
  ExecutionType,
  LoginResponse,
  MeasurementUnit,
  NewItemPayload,
  OpenServiceOrderPayload,
  Page,
  PageParams,
  Product,
  ResolveItemPayload,
  ServiceOrderDetails,
  ServiceOrderStatus,
  ServiceOrderSummary,
  ServiceType,
  Supplier,
  TireDetails,
  TirePayload,
  TireStatus,
  Tire,
  User,
  VehicleDetails,
  VehiclePayload,
  VehiclePhoto,
  VehicleStatus,
  VehicleSummary,
  VehicleType,
} from './types';

/** Um módulo por recurso: cada função mapeia exatamente um endpoint da API. */

export const authApi = {
  login: (username: string, password: string) =>
    http.post<LoginResponse>('/auth/login', { username, password }).then((r) => r.data),
  me: () => http.get<User>('/auth/me').then((r) => r.data),
};

export interface VehicleFilters extends PageParams {
  search?: string;
  status?: VehicleStatus | '';
  typeId?: number | '';
}

export const vehicleApi = {
  types: () => http.get<VehicleType[]>('/vehicle-types').then((r) => r.data),
  list: (filters: VehicleFilters) =>
    http.get<Page<VehicleSummary>>('/vehicles', { params: cleanParams(filters) }).then((r) => r.data),
  get: (id: number) => http.get<VehicleDetails>(`/vehicles/${id}`).then((r) => r.data),
  create: (payload: CreateVehiclePayload) => http.post<VehicleDetails>('/vehicles', payload).then((r) => r.data),
  update: (id: number, payload: VehiclePayload) =>
    http.put<VehicleDetails>(`/vehicles/${id}`, payload).then((r) => r.data),
  mountTire: (id: number, tireId: number, positionCode: string) =>
    http.post<VehicleDetails>(`/vehicles/${id}/tires`, { tireId, positionCode }).then((r) => r.data),
  unmountTire: (id: number, tireId: number, destination: Exclude<TireStatus, 'IN_USE'>) =>
    http
      .delete<VehicleDetails>(`/vehicles/${id}/tires/${tireId}`, { params: { destination } })
      .then((r) => r.data),
  replaceTire: (id: number, tireId: number, newTireId: number, destination: Exclude<TireStatus, 'IN_USE'>) =>
    http
      .post<VehicleDetails>(`/vehicles/${id}/tires/${tireId}/replacement`, { newTireId, destination })
      .then((r) => r.data),
  uploadPhoto: (id: number, file: File) => {
    const form = new FormData();
    form.append('file', file);
    return http.post<VehiclePhoto>(`/vehicles/${id}/photos`, form).then((r) => r.data);
  },
  photoBlob: (id: number, photoId: number) =>
    http.get<Blob>(`/vehicles/${id}/photos/${photoId}/content`, { responseType: 'blob' }).then((r) => r.data),
};

export interface TireFilters extends PageParams {
  search?: string;
  status?: TireStatus | '';
  /** Medida exata (largura, altura e aro). */
  width?: number;
  aspectRatio?: number;
  rim?: number;
}

export const tireApi = {
  list: (filters: TireFilters) =>
    http.get<Page<Tire>>('/tires', { params: cleanParams(filters) }).then((r) => r.data),
  get: (id: number) => http.get<TireDetails>(`/tires/${id}`).then((r) => r.data),
  create: (payload: CreateTirePayload) => http.post<TireDetails>('/tires', payload).then((r) => r.data),
  update: (id: number, payload: TirePayload) => http.put<TireDetails>(`/tires/${id}`, payload).then((r) => r.data),
  registerPressure: (id: number, pressurePsi: number) =>
    http.patch<TireDetails>(`/tires/${id}/pressure`, { pressurePsi }).then((r) => r.data),
  changeStatus: (id: number, status: Exclude<TireStatus, 'IN_USE'>) =>
    http.patch<TireDetails>(`/tires/${id}/status`, { status }).then((r) => r.data),
};

export const catalogApi = {
  products: (filters: PageParams & { search?: string }) =>
    http.get<Page<Product>>('/products', { params: cleanParams(filters) }).then((r) => r.data),
  createProduct: (payload: { name: string; unit: MeasurementUnit; unitCost: number; stockQuantity: number }) =>
    http.post<Product>('/products', payload).then((r) => r.data),
  serviceTypes: () => http.get<ServiceType[]>('/service-types').then((r) => r.data),
  suppliers: (filters: PageParams & { search?: string }) =>
    http.get<Page<Supplier>>('/suppliers', { params: cleanParams(filters) }).then((r) => r.data),
  createSupplier: (payload: { name: string; cnpj: string }) =>
    http.post<Supplier>('/suppliers', payload).then((r) => r.data),
  collaborators: (filters: PageParams & { search?: string; role?: CollaboratorRole | '' }) =>
    http.get<Page<Collaborator>>('/collaborators', { params: cleanParams(filters) }).then((r) => r.data),
  createCollaborator: (payload: { name: string; role: CollaboratorRole }) =>
    http.post<Collaborator>('/collaborators', payload).then((r) => r.data),
};

export interface ServiceOrderFilters extends PageParams {
  status?: ServiceOrderStatus | '';
  vehicleId?: number | '';
  executionType?: ExecutionType | '';
}

export const serviceOrderApi = {
  list: (filters: ServiceOrderFilters) =>
    http.get<Page<ServiceOrderSummary>>('/service-orders', { params: cleanParams(filters) }).then((r) => r.data),
  get: (id: number) => http.get<ServiceOrderDetails>(`/service-orders/${id}`).then((r) => r.data),
  open: (payload: OpenServiceOrderPayload) =>
    http.post<ServiceOrderDetails>('/service-orders', payload).then((r) => r.data),
  addItem: (id: number, payload: NewItemPayload) =>
    http.post<ServiceOrderDetails>(`/service-orders/${id}/items`, payload).then((r) => r.data),
  resolveItem: (id: number, itemId: number, payload: ResolveItemPayload) =>
    http.post<ServiceOrderDetails>(`/service-orders/${id}/items/${itemId}/resolution`, payload).then((r) => r.data),
  uploadAttachment: (id: number, file: File, itemId?: number | null) => {
    const form = new FormData();
    form.append('file', file);
    return http
      .post<Attachment>(`/service-orders/${id}/attachments`, form, { params: cleanParams({ itemId }) })
      .then((r) => r.data);
  },
  attachmentBlob: (id: number, attachmentId: number) =>
    http
      .get<Blob>(`/service-orders/${id}/attachments/${attachmentId}/content`, { responseType: 'blob' })
      .then((r) => r.data),
};
