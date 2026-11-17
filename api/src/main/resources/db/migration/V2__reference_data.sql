-- =====================================================================
-- Dados de referência necessários para o sistema funcionar
-- (tipos de veículo com diagrama de pneus e catálogo de tipos de serviço).
-- Código da posição: EIXO + LADO (1 = esquerdo, 2 = direito) + ÍNDICE (1 = externo, 2 = interno).
-- =====================================================================

INSERT INTO vehicle_type (name) VALUES ('Truck'), ('Toco'), ('Carreta'), ('Van'), ('Ônibus');

-- Truck: eixo 1 dianteiro simples; eixos 2 e 3 traseiros duplos (10 pneus)
INSERT INTO tire_position (vehicle_type_id, code, axle, axle_type, side, side_index)
SELECT t.id, p.code, p.axle, p.axle_type, p.side, p.side_index
FROM vehicle_type t
CROSS JOIN (VALUES
    ('111', 1, 'FRONT', 'LEFT', 1), ('121', 1, 'FRONT', 'RIGHT', 1),
    ('211', 2, 'REAR', 'LEFT', 1), ('212', 2, 'REAR', 'LEFT', 2), ('221', 2, 'REAR', 'RIGHT', 1), ('222', 2, 'REAR', 'RIGHT', 2),
    ('311', 3, 'REAR', 'LEFT', 1), ('312', 3, 'REAR', 'LEFT', 2), ('321', 3, 'REAR', 'RIGHT', 1), ('322', 3, 'REAR', 'RIGHT', 2)
) AS p (code, axle, axle_type, side, side_index)
WHERE t.name = 'Truck';

-- Toco e Ônibus: eixo 1 dianteiro simples; eixo 2 traseiro duplo (6 pneus)
INSERT INTO tire_position (vehicle_type_id, code, axle, axle_type, side, side_index)
SELECT t.id, p.code, p.axle, p.axle_type, p.side, p.side_index
FROM vehicle_type t
CROSS JOIN (VALUES
    ('111', 1, 'FRONT', 'LEFT', 1), ('121', 1, 'FRONT', 'RIGHT', 1),
    ('211', 2, 'REAR', 'LEFT', 1), ('212', 2, 'REAR', 'LEFT', 2), ('221', 2, 'REAR', 'RIGHT', 1), ('222', 2, 'REAR', 'RIGHT', 2)
) AS p (code, axle, axle_type, side, side_index)
WHERE t.name IN ('Toco', 'Ônibus');

-- Carreta: três eixos traseiros duplos, sem eixo dianteiro (12 pneus)
INSERT INTO tire_position (vehicle_type_id, code, axle, axle_type, side, side_index)
SELECT t.id, p.code, p.axle, p.axle_type, p.side, p.side_index
FROM vehicle_type t
CROSS JOIN (VALUES
    ('111', 1, 'REAR', 'LEFT', 1), ('112', 1, 'REAR', 'LEFT', 2), ('121', 1, 'REAR', 'RIGHT', 1), ('122', 1, 'REAR', 'RIGHT', 2),
    ('211', 2, 'REAR', 'LEFT', 1), ('212', 2, 'REAR', 'LEFT', 2), ('221', 2, 'REAR', 'RIGHT', 1), ('222', 2, 'REAR', 'RIGHT', 2),
    ('311', 3, 'REAR', 'LEFT', 1), ('312', 3, 'REAR', 'LEFT', 2), ('321', 3, 'REAR', 'RIGHT', 1), ('322', 3, 'REAR', 'RIGHT', 2)
) AS p (code, axle, axle_type, side, side_index)
WHERE t.name = 'Carreta';

-- Van: eixo 1 dianteiro simples; eixo 2 traseiro simples (4 pneus)
INSERT INTO tire_position (vehicle_type_id, code, axle, axle_type, side, side_index)
SELECT t.id, p.code, p.axle, p.axle_type, p.side, p.side_index
FROM vehicle_type t
CROSS JOIN (VALUES
    ('111', 1, 'FRONT', 'LEFT', 1), ('121', 1, 'FRONT', 'RIGHT', 1),
    ('211', 2, 'REAR', 'LEFT', 1), ('221', 2, 'REAR', 'RIGHT', 1)
) AS p (code, axle, axle_type, side, side_index)
WHERE t.name = 'Van';

-- Serviços citados no contexto de OS
INSERT INTO service_type (name) VALUES
    ('Troca de óleo'),
    ('Limpeza'),
    ('Revisão do motor'),
    ('Alinhamento'),
    ('Balanceamento'),
    ('Troca de peça'),
    ('Reparo elétrico'),
    ('Pintura');
