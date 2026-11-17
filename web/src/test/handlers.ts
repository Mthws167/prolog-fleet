import { http, HttpResponse } from 'msw';
import type { Collaborator, Page, Product, ServiceOrderSummary, Supplier, Tire, TireDetails } from '@/api/types';
import { db, makeTire } from './db';

const API = '/api/v1';

function page<T>(items: T[], url: URL): Page<T> {
  const size = Number(url.searchParams.get('size') ?? 20);
  const number = Number(url.searchParams.get('page') ?? 0);
  return {
    content: items.slice(number * size, number * size + size),
    page: number,
    size,
    totalElements: items.length,
    totalPages: Math.ceil(items.length / size),
  };
}

const problem = (status: number, code: string, detail: string, errors?: { field: string; message: string }[]) =>
  HttpResponse.json({ status, code, detail, errors }, { status });

type TireBody = { brand: string; width: number; aspectRatio: number; rim: number; acquisitionCost: number; recommendedPressurePsi: number };

const dimension = (b: Pick<TireBody, 'width' | 'aspectRatio' | 'rim'>) => ({
  width: b.width,
  aspectRatio: b.aspectRatio,
  rim: b.rim,
  label: `${b.width}/${b.aspectRatio} R${b.rim}`,
});

/** Detalhe do pneu como a API devolve: vínculo atual (se estiver no diagrama de algum veículo) e histórico. */
function tireDetails(tire: Tire): TireDetails {
  const mounted = db.vehicles.flatMap((v) => v.positions.filter((s) => s.tire?.id === tire.id).map((s) => ({ v, s })))[0];
  const currentMounting = mounted
    ? { vehicleId: mounted.v.id, vehiclePlate: mounted.v.plate, positionCode: mounted.s.position.code, mountedAt: mounted.s.mountedAt!, unmountedAt: null }
    : null;
  return { tire, currentMounting, history: currentMounting ? [currentMounting] : [] };
}

export const handlers = [
  http.post(`${API}/auth/login`, async ({ request }) => {
    const body = (await request.json()) as { username: string; password: string };
    if (body.username === 'admin' && body.password === 'Senha@123') {
      return HttpResponse.json({
        accessToken: 'token-123',
        tokenType: 'Bearer',
        expiresAt: new Date(Date.now() + 3_600_000).toISOString(),
        user: { id: 1, username: 'admin', name: 'Administrador', role: 'ADMIN' },
      });
    }
    return problem(401, 'INVALID_CREDENTIALS', 'Usuário ou senha inválidos');
  }),
  http.get(`${API}/auth/me`, () => HttpResponse.json({ id: 1, username: 'admin', name: 'Administrador', role: 'ADMIN' })),

  http.get(`${API}/vehicle-types`, () => HttpResponse.json(db.types)),
  http.get(`${API}/vehicles`, ({ request }) => {
    const url = new URL(request.url);
    const search = url.searchParams.get('search')?.toLowerCase();
    const status = url.searchParams.get('status');
    const items = db.vehicles
      .filter((v) => !search || `${v.plate} ${v.brand} ${v.model}`.toLowerCase().includes(search))
      .filter((v) => !status || v.status === status)
      .map(({ positions: _p, photos: _f, mountedTires: _m, ...summary }) => summary);
    return HttpResponse.json(page(items, url));
  }),
  http.get(`${API}/vehicles/:id`, ({ params }) => {
    const vehicle = db.vehicles.find((v) => v.id === Number(params.id));
    return vehicle ? HttpResponse.json(vehicle) : problem(404, 'VEHICLE_NOT_FOUND', `Veículo ${params.id} não encontrado`);
  }),
  http.post(`${API}/vehicles`, async ({ request }) => {
    const body = (await request.json()) as { plate: string; typeId: number };
    const plate = body.plate.replace('-', '').toUpperCase();
    if (db.vehicles.some((v) => v.plate === plate)) {
      return problem(409, 'PLATE_ALREADY_EXISTS', `Já existe um veículo com a placa ${plate}`);
    }
    const created = { ...db.vehicles[0], ...body, plate, id: 99, mountedTires: 0, photos: [], positions: [], type: { id: body.typeId, name: 'Toco' } };
    db.vehicles.push(created);
    return HttpResponse.json(created, { status: 201 });
  }),
  http.post(`${API}/vehicles/:id/tires`, async ({ params, request }) => {
    const body = (await request.json()) as { tireId: number; positionCode: string };
    const vehicle = db.vehicles.find((v) => v.id === Number(params.id))!;
    const slot = vehicle.positions.find((s) => s.position.code === body.positionCode)!;
    if (slot.tire) return problem(409, 'POSITION_OCCUPIED', 'A posição já possui um pneu aplicado');
    const tire = db.tires.find((t) => t.id === body.tireId)!;
    tire.status = 'IN_USE';
    slot.tire = tire;
    slot.mountedAt = new Date().toISOString();
    vehicle.mountedTires += 1;
    return HttpResponse.json(vehicle, { status: 201 });
  }),
  http.delete(`${API}/vehicles/:id/tires/:tireId`, ({ params, request }) => {
    const vehicle = db.vehicles.find((v) => v.id === Number(params.id))!;
    const slot = vehicle.positions.find((s) => s.tire?.id === Number(params.tireId));
    if (!slot) return problem(422, 'TIRE_NOT_ON_VEHICLE', 'O pneu informado não está aplicado neste veículo');
    // Mesma regra da API (AxleBalance): o desvínculo não pode deixar o eixo mais desbalanceado
    const onAxle = vehicle.positions.filter((s) => s.tire && s.position.axle === slot.position.axle);
    const left = onAxle.filter((s) => s.position.side === 'LEFT').length;
    const right = onAxle.length - left;
    const after = slot.position.side === 'LEFT' ? Math.abs(left - 1 - right) : Math.abs(left - (right - 1));
    if (after > Math.abs(left - right)) {
      return problem(422, 'AXLE_UNBALANCED', 'Os dois lados do eixo precisam ter a mesma quantidade de pneus');
    }
    slot.tire!.status = (new URL(request.url).searchParams.get('destination') ?? 'AVAILABLE') as Tire['status'];
    slot.tire = null;
    slot.mountedAt = null;
    vehicle.mountedTires -= 1;
    return HttpResponse.json(vehicle);
  }),
  http.post(`${API}/vehicles/:id/tires/:tireId/replacement`, async ({ params, request }) => {
    const body = (await request.json()) as { newTireId: number; destination?: Tire['status'] };
    const vehicle = db.vehicles.find((v) => v.id === Number(params.id))!;
    const slot = vehicle.positions.find((s) => s.tire?.id === Number(params.tireId));
    if (!slot) return problem(422, 'TIRE_NOT_ON_VEHICLE', 'O pneu informado não está aplicado neste veículo');
    const replacement = db.tires.find((t) => t.id === body.newTireId)!;
    if (replacement.status !== 'AVAILABLE') return problem(422, 'TIRE_NOT_AVAILABLE', 'O pneu não está disponível');
    slot.tire!.status = body.destination ?? 'AVAILABLE';
    replacement.status = 'IN_USE';
    slot.tire = replacement;
    slot.mountedAt = new Date().toISOString();
    return HttpResponse.json(vehicle);
  }),

  http.get(`${API}/tires`, ({ request }) => {
    const url = new URL(request.url);
    const status = url.searchParams.get('status');
    const width = url.searchParams.get('width');
    const aspectRatio = url.searchParams.get('aspectRatio');
    const rim = url.searchParams.get('rim');
    const search = url.searchParams.get('search')?.toLowerCase();
    const matches = (t: (typeof db.tires)[number]) =>
      (!search || t.fireNumber.toLowerCase().includes(search) || t.brand.toLowerCase().includes(search)) &&
      (!status || t.status === status) &&
      (!width || t.dimension.width === Number(width)) &&
      (!aspectRatio || t.dimension.aspectRatio === Number(aspectRatio)) &&
      (!rim || t.dimension.rim === Number(rim));
    return HttpResponse.json(page(db.tires.filter(matches), url));
  }),

  http.get(`${API}/tires/:id`, ({ params }) => {
    const tire = db.tires.find((t) => t.id === Number(params.id));
    return tire ? HttpResponse.json(tireDetails(tire)) : problem(404, 'NOT_FOUND', 'Pneu não encontrado');
  }),

  http.post(`${API}/tires`, async ({ request }) => {
    const body = (await request.json()) as TireBody & { fireNumber: string; currentPressurePsi: number | null };
    const fireNumber = body.fireNumber.toUpperCase();
    if (db.tires.some((t) => t.fireNumber === fireNumber)) {
      return problem(409, 'TIRE_FIRE_NUMBER_TAKEN', `Já existe um pneu com o número de fogo ${fireNumber}`);
    }
    const tire: Tire = {
      ...makeTire(Math.max(...db.tires.map((t) => t.id)) + 1, fireNumber, 'AVAILABLE', dimension(body)),
      brand: body.brand,
      acquisitionCost: body.acquisitionCost,
      recommendedPressurePsi: body.recommendedPressurePsi,
      currentPressurePsi: body.currentPressurePsi,
    };
    db.tires.push(tire);
    return HttpResponse.json(tireDetails(tire), { status: 201 });
  }),

  http.put(`${API}/tires/:id`, async ({ params, request }) => {
    const body = (await request.json()) as TireBody;
    const tire = db.tires.find((t) => t.id === Number(params.id))!;
    if (tire.status === 'IN_USE' && dimension(body).label !== tire.dimension.label) {
      return problem(422, 'TIRE_DIMENSION_LOCKED', 'A medida de um pneu em uso não pode ser alterada');
    }
    Object.assign(tire, {
      brand: body.brand,
      dimension: dimension(body),
      acquisitionCost: body.acquisitionCost,
      recommendedPressurePsi: body.recommendedPressurePsi,
    });
    return HttpResponse.json(tireDetails(tire));
  }),

  http.patch(`${API}/tires/:id/pressure`, async ({ params, request }) => {
    const { pressurePsi } = (await request.json()) as { pressurePsi: number };
    const tire = db.tires.find((t) => t.id === Number(params.id))!;
    tire.currentPressurePsi = pressurePsi;
    tire.pressureMeasuredAt = new Date().toISOString();
    return HttpResponse.json(tireDetails(tire));
  }),

  http.patch(`${API}/tires/:id/status`, async ({ params, request }) => {
    const { status } = (await request.json()) as { status: Tire['status'] };
    const tire = db.tires.find((t) => t.id === Number(params.id))!;
    tire.status = status;
    return HttpResponse.json(tireDetails(tire));
  }),

  http.get(`${API}/collaborators`, ({ request }) => HttpResponse.json(page(db.collaborators, new URL(request.url)))),
  http.get(`${API}/suppliers`, ({ request }) => HttpResponse.json(page(db.suppliers, new URL(request.url)))),
  http.get(`${API}/products`, ({ request }) => HttpResponse.json(page(db.products, new URL(request.url)))),

  http.post(`${API}/products`, async ({ request }) => {
    const body = (await request.json()) as Omit<Product, 'id'>;
    if (db.products.some((p) => p.name.toLowerCase() === body.name.trim().toLowerCase())) {
      return problem(409, 'PRODUCT_NAME_TAKEN', 'Já existe um produto com esse nome');
    }
    const product = { ...body, id: db.products.length + 1 };
    db.products.push(product);
    return HttpResponse.json(product, { status: 201 });
  }),

  http.post(`${API}/suppliers`, async ({ request }) => {
    const body = (await request.json()) as Omit<Supplier, 'id'>;
    if (db.suppliers.some((s) => s.cnpj === body.cnpj)) {
      return problem(409, 'SUPPLIER_CNPJ_TAKEN', 'Já existe um fornecedor com esse CNPJ');
    }
    const supplier = { ...body, id: db.suppliers.length + 1 };
    db.suppliers.push(supplier);
    return HttpResponse.json(supplier, { status: 201 });
  }),

  http.post(`${API}/collaborators`, async ({ request }) => {
    const body = (await request.json()) as Omit<Collaborator, 'id'>;
    const collaborator = { ...body, id: db.collaborators.length + 1 };
    db.collaborators.push(collaborator);
    return HttpResponse.json(collaborator, { status: 201 });
  }),
  http.get(`${API}/service-types`, () => HttpResponse.json(db.serviceTypes)),

  http.get(`${API}/service-orders`, ({ request }) => {
    const url = new URL(request.url);
    const summaries: ServiceOrderSummary[] = db.orders.map((o) => ({
      id: o.id,
      status: o.status,
      executionType: o.executionType,
      vehicle: o.vehicle,
      collaborator: o.collaborator,
      supplier: o.supplier,
      openedOdometerKm: o.openedOdometerKm,
      openedAt: o.openedAt,
      closedAt: o.closedAt,
      itemsTotal: o.items.length,
      itemsPending: o.items.filter((i) => i.status === 'PENDING').length,
      costs: o.costs,
    }));
    return HttpResponse.json(page(summaries, url));
  }),
  http.get(`${API}/service-orders/:id`, ({ params }) => {
    const order = db.orders.find((o) => o.id === Number(params.id));
    return order ? HttpResponse.json(order) : problem(404, 'SERVICE_ORDER_NOT_FOUND', `Ordem de serviço ${params.id} não encontrada`);
  }),
  http.post(`${API}/service-orders`, async ({ request }) => {
    const body = (await request.json()) as { vehicleId: number; items: { description: string; priority: 'LOW' }[] };
    const created = {
      ...db.orders[0],
      id: 8,
      items: body.items.map((item, i) => ({ ...db.orders[0].items[0], id: 80 + i, ...item })),
    };
    db.orders.push(created);
    return HttpResponse.json(created, { status: 201 });
  }),
  http.post(`${API}/service-orders/:id/items/:itemId/resolution`, async ({ params, request }) => {
    const body = (await request.json()) as { laborCost: number; products: { productId: number; quantity: number }[] };
    const order = db.orders.find((o) => o.id === Number(params.id))!;
    const item = order.items.find((i) => i.id === Number(params.itemId))!;
    const productsCost = body.products.reduce((acc, p) => acc + p.quantity * db.products.find((x) => x.id === p.productId)!.unitCost, 0);
    item.status = 'RESOLVED';
    item.resolvedAt = new Date().toISOString();
    item.laborCost = body.laborCost;
    item.costs = { products: productsCost, services: 0, labor: body.laborCost, total: productsCost + body.laborCost };
    order.costs = item.costs;
    if (order.items.every((i) => i.status === 'RESOLVED')) {
      order.status = 'CLOSED';
      order.closedAt = new Date().toISOString();
    }
    return HttpResponse.json(order);
  }),
];
