-- =====================================================================
-- Dados de demonstração (mock). Carregados por padrão para que todos os endpoints
-- possam ser testados logo após "docker compose up". Desligue com APP_SEED_ENABLED=false.
-- Os dados são consistentes com as regras: pneus "em uso" são exatamente os vinculados,
-- OS fechadas têm todos os itens resolvidos e o estoque já reflete os produtos consumidos.
-- =====================================================================

INSERT INTO supplier (name, cnpj) VALUES
    ('Auto Center Rodovia Ltda', '11222333000181'),
    ('Recapadora Sul Pneus Ltda', '44555666000181'),
    ('Elétrica Diesel Express Ltda', '77888999000181');

INSERT INTO collaborator (name, role) VALUES
    ('Carlos Mendes', 'MECHANIC'),
    ('João Pereira', 'TIRE_TECHNICIAN'),
    ('Ana Souza', 'ELECTRICIAN'),
    ('Marcos Lima', 'PAINTER');

INSERT INTO product (name, unit, unit_cost, stock_quantity) VALUES
    ('Filtro de óleo', 'UNIT', 85.90, 29),
    ('Óleo de motor 15W40', 'LITER', 32.50, 172),
    ('Fluido de freio DOT 4', 'LITER', 45.00, 19),
    ('Pastilha de freio (jogo)', 'UNIT', 220.00, 11),
    ('Lâmpada farol H7', 'UNIT', 39.90, 25),
    ('Graxa para chassi', 'KILOGRAM', 28.00, 14.5);

INSERT INTO vehicle (plate, brand, model, vehicle_type_id, manufacture_year, model_year, odometer_km, status)
SELECT v.plate, v.brand, v.model, t.id, v.manufacture_year, v.model_year, v.odometer_km, v.status
FROM (VALUES
    ('RTA1B23', 'Volkswagen', 'VW 24.280', 'Truck', 2022, 2023, 185430, 'ACTIVE'),
    ('QWE4F56', 'Mercedes-Benz', 'Atego 2426', 'Truck', 2021, 2021, 240120, 'ACTIVE'),
    ('SCA2C19', 'Scania', 'P 320', 'Truck', 2020, 2021, 310500, 'ACTIVE'),
    ('TOC3C45', 'Volkswagen', 'VW 13.190', 'Toco', 2019, 2019, 420300, 'ACTIVE'),
    ('CRT5A67', 'Randon', 'Graneleira 3 eixos', 'Carreta', 2018, 2018, 512000, 'ACTIVE'),
    ('VAN7D89', 'Mercedes-Benz', 'Sprinter 416', 'Van', 2023, 2024, 48210, 'ACTIVE'),
    ('ONB8E01', 'Volkswagen', 'Volksbus 17.230', 'Ônibus', 2020, 2020, 298000, 'ACTIVE'),
    ('OLD1234', 'Ford', 'Cargo 1722', 'Toco', 2012, 2012, 890500, 'INACTIVE')
) AS v (plate, brand, model, type_name, manufacture_year, model_year, odometer_km, status)
JOIN vehicle_type t ON t.name = v.type_name;

INSERT INTO tire (fire_number, brand, width_mm, aspect_ratio, rim_inches, acquisition_cost, status,
                  recommended_pressure_psi, current_pressure_psi, pressure_measured_at)
VALUES
    ('PN0001', 'Michelin', 295, 80, 22.5, 2890.00, 'IN_USE', 110, 108, '2026-11-10T08:00:00Z'),
    ('PN0002', 'Michelin', 295, 80, 22.5, 2890.00, 'IN_USE', 110, 110, '2026-11-10T08:00:00Z'),
    ('PN0003', 'Continental', 295, 80, 22.5, 2650.00, 'IN_USE', 110, 104, '2026-11-10T08:00:00Z'),
    ('PN0004', 'Continental', 295, 80, 22.5, 2650.00, 'IN_USE', 110, 109, '2026-11-10T08:00:00Z'),
    ('PN0005', 'Continental', 295, 80, 22.5, 2650.00, 'IN_USE', 110, 111, '2026-11-10T08:00:00Z'),
    ('PN0006', 'Continental', 295, 80, 22.5, 2650.00, 'IN_USE', 110, 98, '2026-11-10T08:00:00Z'),
    ('PN0007', 'Pirelli', 295, 80, 22.5, 2480.00, 'IN_USE', 110, 110, '2026-11-10T08:00:00Z'),
    ('PN0008', 'Pirelli', 295, 80, 22.5, 2480.00, 'IN_USE', 110, 107, '2026-11-10T08:00:00Z'),
    ('PN0009', 'Pirelli', 295, 80, 22.5, 2480.00, 'IN_USE', 110, 110, '2026-11-10T08:00:00Z'),
    ('PN0010', 'Pirelli', 295, 80, 22.5, 2480.00, 'IN_USE', 110, 106, '2026-11-10T08:00:00Z'),
    ('PN0011', 'Bridgestone', 295, 80, 22.5, 2720.00, 'IN_USE', 110, 110, '2026-11-12T09:30:00Z'),
    ('PN0012', 'Bridgestone', 295, 80, 22.5, 2720.00, 'IN_USE', 110, 109, '2026-11-12T09:30:00Z'),
    ('PN0013', 'Bridgestone', 295, 80, 22.5, 2720.00, 'IN_USE', 110, 103, '2026-11-12T09:30:00Z'),
    ('PN0014', 'Bridgestone', 295, 80, 22.5, 2720.00, 'IN_USE', 110, 110, '2026-11-12T09:30:00Z'),
    ('PN0015', 'Goodyear', 295, 80, 22.5, 2560.00, 'IN_USE', 110, 108, '2026-11-12T09:30:00Z'),
    ('PN0016', 'Goodyear', 295, 80, 22.5, 2560.00, 'IN_USE', 110, 110, '2026-11-12T09:30:00Z'),
    ('PN0017', 'Goodyear', 295, 80, 22.5, 2560.00, 'IN_USE', 110, 92, '2026-11-12T09:30:00Z'),
    ('PN0018', 'Goodyear', 295, 80, 22.5, 2560.00, 'IN_USE', 110, 110, '2026-11-12T09:30:00Z'),
    ('PN0019', 'Michelin', 295, 80, 22.5, 2890.00, 'AVAILABLE', 110, NULL, NULL),
    ('PN0020', 'Michelin', 295, 80, 22.5, 2890.00, 'AVAILABLE', 110, NULL, NULL),
    ('PN0021', 'Pirelli', 225, 75, 16, 980.00, 'IN_USE', 80, 79, '2026-11-13T07:45:00Z'),
    ('PN0022', 'Pirelli', 225, 75, 16, 980.00, 'IN_USE', 80, 80, '2026-11-13T07:45:00Z'),
    ('PN0023', 'Pirelli', 225, 75, 16, 980.00, 'IN_USE', 80, 76, '2026-11-13T07:45:00Z'),
    ('PN0024', 'Pirelli', 225, 75, 16, 980.00, 'IN_USE', 80, 80, '2026-11-13T07:45:00Z'),
    ('PN0025', 'Michelin', 275, 80, 22.5, 2590.00, 'IN_USE', 115, 114, '2026-11-14T06:30:00Z'),
    ('PN0026', 'Michelin', 275, 80, 22.5, 2590.00, 'IN_USE', 115, 115, '2026-11-14T06:30:00Z'),
    ('PN0027', 'Michelin', 275, 80, 22.5, 2590.00, 'IN_USE', 115, 112, '2026-11-14T06:30:00Z'),
    ('PN0028', 'Michelin', 275, 80, 22.5, 2590.00, 'IN_USE', 115, 115, '2026-11-14T06:30:00Z'),
    ('PN0029', 'Michelin', 275, 80, 22.5, 2590.00, 'IN_USE', 115, 113, '2026-11-14T06:30:00Z'),
    ('PN0030', 'Michelin', 275, 80, 22.5, 2590.00, 'IN_USE', 115, 115, '2026-11-14T06:30:00Z'),
    ('PN0031', 'Continental', 295, 80, 22.5, 2650.00, 'AVAILABLE', 110, NULL, NULL),
    ('PN0032', 'Continental', 295, 80, 22.5, 2650.00, 'AVAILABLE', 110, NULL, NULL),
    ('PN0033', 'Goodyear', 295, 80, 22.5, 2560.00, 'AVAILABLE', 110, NULL, NULL),
    ('PN0034', 'Goodyear', 295, 80, 22.5, 2560.00, 'AVAILABLE', 110, NULL, NULL),
    ('PN0035', 'Bridgestone', 275, 80, 22.5, 2610.00, 'AVAILABLE', 115, NULL, NULL),
    ('PN0036', 'Bridgestone', 275, 80, 22.5, 2610.00, 'AVAILABLE', 115, NULL, NULL),
    ('PN0037', 'Pirelli', 225, 75, 16, 980.00, 'AVAILABLE', 80, NULL, NULL),
    ('PN0038', 'Michelin', 295, 80, 22.5, 2890.00, 'UNDER_ANALYSIS', 110, 72, '2026-10-20T10:00:00Z'),
    ('PN0039', 'Continental', 295, 80, 22.5, 2650.00, 'UNDER_ANALYSIS', 110, NULL, NULL),
    ('PN0040', 'Pirelli', 295, 80, 22.5, 2480.00, 'DISCARDED', 110, NULL, NULL);

-- Vínculos ativos (pneus "em uso")
INSERT INTO tire_mounting (vehicle_id, tire_id, tire_position_id, mounted_at)
SELECT v.id, t.id, p.id, m.mounted_at::timestamptz
FROM (VALUES
    ('RTA1B23', 'PN0001', '111', '2026-08-01T08:00:00Z'), ('RTA1B23', 'PN0002', '121', '2026-08-01T08:00:00Z'),
    ('RTA1B23', 'PN0003', '211', '2026-08-01T08:00:00Z'), ('RTA1B23', 'PN0004', '212', '2026-08-01T08:00:00Z'),
    ('RTA1B23', 'PN0005', '221', '2026-08-01T08:00:00Z'), ('RTA1B23', 'PN0006', '222', '2026-08-01T08:00:00Z'),
    ('RTA1B23', 'PN0007', '311', '2026-08-01T08:00:00Z'), ('RTA1B23', 'PN0008', '312', '2026-08-01T08:00:00Z'),
    ('RTA1B23', 'PN0009', '321', '2026-08-01T08:00:00Z'), ('RTA1B23', 'PN0010', '322', '2026-08-01T08:00:00Z'),
    ('QWE4F56', 'PN0011', '111', '2026-07-15T08:00:00Z'), ('QWE4F56', 'PN0012', '121', '2026-07-15T08:00:00Z'),
    ('QWE4F56', 'PN0013', '211', '2026-07-15T08:00:00Z'), ('QWE4F56', 'PN0014', '212', '2026-07-15T08:00:00Z'),
    ('QWE4F56', 'PN0015', '221', '2026-07-15T08:00:00Z'), ('QWE4F56', 'PN0016', '222', '2026-07-15T08:00:00Z'),
    ('QWE4F56', 'PN0017', '321', '2026-07-15T08:00:00Z'), ('QWE4F56', 'PN0018', '322', '2026-07-15T08:00:00Z'),
    ('VAN7D89', 'PN0021', '111', '2026-09-01T08:00:00Z'), ('VAN7D89', 'PN0022', '121', '2026-09-01T08:00:00Z'),
    ('VAN7D89', 'PN0023', '211', '2026-09-01T08:00:00Z'), ('VAN7D89', 'PN0024', '221', '2026-09-01T08:00:00Z'),
    ('ONB8E01', 'PN0025', '111', '2026-06-10T08:00:00Z'), ('ONB8E01', 'PN0026', '121', '2026-06-10T08:00:00Z'),
    ('ONB8E01', 'PN0027', '211', '2026-06-10T08:00:00Z'), ('ONB8E01', 'PN0028', '212', '2026-06-10T08:00:00Z'),
    ('ONB8E01', 'PN0029', '221', '2026-06-10T08:00:00Z'), ('ONB8E01', 'PN0030', '222', '2026-06-10T08:00:00Z')
) AS m (plate, fire_number, code, mounted_at)
JOIN vehicle v ON v.plate = m.plate
JOIN tire t ON t.fire_number = m.fire_number
JOIN tire_position p ON p.vehicle_type_id = v.vehicle_type_id AND p.code = m.code;

-- Histórico: PN0038 rodou no Scania e foi para análise (recapadora)
INSERT INTO tire_mounting (vehicle_id, tire_id, tire_position_id, mounted_at, removed_at)
SELECT v.id, t.id, p.id, '2026-03-01T08:00:00Z', '2026-10-20T10:00:00Z'
FROM vehicle v
JOIN tire t ON t.fire_number = 'PN0038'
JOIN tire_position p ON p.vehicle_type_id = v.vehicle_type_id AND p.code = '211'
WHERE v.plate = 'SCA2C19';

-- ---------- OS 1: interna, fechada (todos os itens resolvidos) ----------
WITH so AS (
    INSERT INTO service_order (vehicle_id, opened_odometer_km, execution_type, collaborator_id, description,
                               status, opened_at, closed_at)
    SELECT v.id, 182000, 'INTERNAL', c.id, 'Revisão preventiva de 180 mil km', 'CLOSED',
           '2026-10-02T08:00:00Z', '2026-10-03T17:30:00Z'
    FROM vehicle v, collaborator c
    WHERE v.plate = 'RTA1B23' AND c.name = 'Carlos Mendes'
    RETURNING id
), item1 AS (
    INSERT INTO service_order_item (service_order_id, description, priority, status, labor_cost,
                                    resolution_notes, created_at, resolved_at)
    SELECT id, 'Troca de óleo e filtro do motor', 'MEDIUM', 'RESOLVED', 120.00,
           'Óleo e filtro substituídos conforme manual', '2026-10-02T08:00:00Z', '2026-10-02T15:00:00Z'
    FROM so RETURNING id
), item2 AS (
    INSERT INTO service_order_item (service_order_id, description, priority, status, labor_cost,
                                    resolution_notes, created_at, resolved_at)
    SELECT id, 'Ruído na suspensão dianteira', 'HIGH', 'RESOLVED', 250.00,
           'Buchas lubrificadas e terminal substituído', '2026-10-02T08:00:00Z', '2026-10-03T17:30:00Z'
    FROM so RETURNING id
), svc AS (
    INSERT INTO item_service (item_id, service_type_id, description, cost)
    SELECT item1.id, st.id, 'Drenagem e reposição de óleo', 80.00 FROM item1, service_type st WHERE st.name = 'Troca de óleo'
    UNION ALL
    SELECT item2.id, st.id, 'Substituição do terminal de direção', 150.00 FROM item2, service_type st WHERE st.name = 'Troca de peça'
    RETURNING id
)
INSERT INTO item_product (item_id, product_id, quantity, unit_cost)
SELECT item1.id, p.id, 1, 85.90 FROM item1, product p WHERE p.name = 'Filtro de óleo'
UNION ALL
SELECT item1.id, p.id, 28, 32.50 FROM item1, product p WHERE p.name = 'Óleo de motor 15W40'
UNION ALL
SELECT item2.id, p.id, 0.5, 28.00 FROM item2, product p WHERE p.name = 'Graxa para chassi';

-- ---------- OS 2: externa, aberta (1 item resolvido, 1 pendente) ----------
WITH so AS (
    INSERT INTO service_order (vehicle_id, opened_odometer_km, execution_type, supplier_id, description,
                               status, opened_at)
    SELECT v.id, 239800, 'EXTERNAL', s.id, 'Veículo puxando para a direita e freio com ruído', 'OPEN',
           '2026-11-05T09:00:00Z'
    FROM vehicle v, supplier s
    WHERE v.plate = 'QWE4F56' AND s.cnpj = '11222333000181'
    RETURNING id
), item1 AS (
    INSERT INTO service_order_item (service_order_id, description, priority, status, created_at)
    SELECT id, 'Alinhamento e balanceamento', 'HIGH', 'PENDING', '2026-11-05T09:00:00Z' FROM so RETURNING id
), item2 AS (
    INSERT INTO service_order_item (service_order_id, description, priority, status, labor_cost,
                                    resolution_notes, created_at, resolved_at)
    SELECT id, 'Revisar sistema de freios', 'HIGH', 'RESOLVED', 180.00, 'Pastilhas e fluido substituídos',
           '2026-11-05T09:00:00Z', '2026-11-06T16:00:00Z'
    FROM so RETURNING id
), svc AS (
    INSERT INTO item_service (item_id, service_type_id, description, cost)
    SELECT item2.id, st.id, 'Troca de pastilhas dianteiras', 90.00 FROM item2, service_type st WHERE st.name = 'Troca de peça'
    RETURNING id
)
INSERT INTO item_product (item_id, product_id, quantity, unit_cost)
SELECT item2.id, p.id, 1, 220.00 FROM item2, product p WHERE p.name = 'Pastilha de freio (jogo)'
UNION ALL
SELECT item2.id, p.id, 1, 45.00 FROM item2, product p WHERE p.name = 'Fluido de freio DOT 4';

-- ---------- OS 3: interna, aberta (todos pendentes) ----------
WITH so AS (
    INSERT INTO service_order (vehicle_id, opened_odometer_km, execution_type, collaborator_id, status, opened_at)
    SELECT v.id, 48100, 'INTERNAL', c.id, 'OPEN', '2026-11-12T10:00:00Z'
    FROM vehicle v, collaborator c
    WHERE v.plate = 'VAN7D89' AND c.name = 'Ana Souza'
    RETURNING id
)
INSERT INTO service_order_item (service_order_id, description, priority, status, created_at)
SELECT id, 'Farol dianteiro esquerdo queimado', 'MEDIUM', 'PENDING', '2026-11-12T10:00:00Z'::timestamptz FROM so
UNION ALL
SELECT id, 'Luz de advertência acendendo no painel', 'LOW', 'PENDING', '2026-11-12T10:00:00Z'::timestamptz FROM so;

-- ---------- OS 4: externa, fechada ----------
WITH so AS (
    INSERT INTO service_order (vehicle_id, opened_odometer_km, execution_type, supplier_id, status, opened_at, closed_at)
    SELECT v.id, 418000, 'EXTERNAL', s.id, 'CLOSED', '2026-09-15T08:00:00Z', '2026-09-18T11:00:00Z'
    FROM vehicle v, supplier s
    WHERE v.plate = 'TOC3C45' AND s.cnpj = '77888999000181'
    RETURNING id
), item1 AS (
    INSERT INTO service_order_item (service_order_id, description, priority, status, labor_cost,
                                    resolution_notes, created_at, resolved_at)
    SELECT id, 'Alternador não carrega a bateria', 'HIGH', 'RESOLVED', 300.00, 'Alternador recondicionado',
           '2026-09-15T08:00:00Z', '2026-09-18T11:00:00Z'
    FROM so RETURNING id
)
INSERT INTO item_service (item_id, service_type_id, description, cost)
SELECT item1.id, st.id, 'Recondicionamento do alternador', 650.00 FROM item1, service_type st WHERE st.name = 'Reparo elétrico';

-- ---------- OS 5: interna, aberta ----------
WITH so AS (
    INSERT INTO service_order (vehicle_id, opened_odometer_km, execution_type, collaborator_id, status, opened_at)
    SELECT v.id, 297500, 'INTERNAL', c.id, 'OPEN', '2026-11-14T13:00:00Z'
    FROM vehicle v, collaborator c
    WHERE v.plate = 'ONB8E01' AND c.name = 'Marcos Lima'
    RETURNING id
)
INSERT INTO service_order_item (service_order_id, description, priority, status, created_at)
SELECT id, 'Risco profundo na lateral direita', 'LOW', 'PENDING', '2026-11-14T13:00:00Z' FROM so;
