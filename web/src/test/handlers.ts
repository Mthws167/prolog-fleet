import { http, HttpResponse } from 'msw';
import type { Page, ServiceOrderSummary } from '@/api/types';
import { db } from './db';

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
    return vehicle ? HttpResponse.json(vehicle) : problem(404, 'VEHICLE_NOT_FOUND', 'Veículo não encontrado');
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

  http.get(`${API}/tires`, ({ request }) => {
    const url = new URL(request.url);
    const status = url.searchParams.get('status');
    const width = url.searchParams.get('width');
    const aspectRatio = url.searchParams.get('aspectRatio');
    const rim = url.searchParams.get('rim');
    const matches = (t: (typeof db.tires)[number]) =>
      (!status || t.status === status) &&
      (!width || t.dimension.width === Number(width)) &&
      (!aspectRatio || t.dimension.aspectRatio === Number(aspectRatio)) &&
      (!rim || t.dimension.rim === Number(rim));
    return HttpResponse.json(page(db.tires.filter(matches), url));
  }),

  http.get(`${API}/collaborators`, ({ request }) => HttpResponse.json(page(db.collaborators, new URL(request.url)))),
  http.get(`${API}/suppliers`, ({ request }) => HttpResponse.json(page(db.suppliers, new URL(request.url)))),
  http.get(`${API}/products`, ({ request }) => HttpResponse.json(page(db.products, new URL(request.url)))),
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
    return order ? HttpResponse.json(order) : problem(404, 'ORDER_NOT_FOUND', 'OS não encontrada');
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
