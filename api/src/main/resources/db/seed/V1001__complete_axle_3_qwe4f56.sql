-- Dados de demonstração: completa o eixo 3 do QWE4F56, que tinha pneus só do lado direito (321, 322).
-- Regra: os dois lados de um eixo precisam ter a mesma quantidade de pneus (ver docs/business-rules.md, P13).
-- Usa PN0019 e PN0020 (295/80 R22.5, a mesma medida do eixo), que estavam disponíveis em estoque.
INSERT INTO tire_mounting (vehicle_id, tire_id, tire_position_id, mounted_at)
SELECT v.id, t.id, p.id, '2026-07-15T08:00:00Z'::timestamptz
FROM (VALUES ('PN0019', '311'), ('PN0020', '312')) AS m (fire_number, code)
JOIN vehicle v ON v.plate = 'QWE4F56'
JOIN tire t ON t.fire_number = m.fire_number AND t.status = 'AVAILABLE'
JOIN tire_position p ON p.vehicle_type_id = v.vehicle_type_id AND p.code = m.code
WHERE NOT EXISTS (
    SELECT 1 FROM tire_mounting a WHERE a.vehicle_id = v.id AND a.tire_position_id = p.id AND a.removed_at IS NULL
);

UPDATE tire t SET status = 'IN_USE'
WHERE t.fire_number IN ('PN0019', 'PN0020')
  AND EXISTS (SELECT 1 FROM tire_mounting a WHERE a.tire_id = t.id AND a.removed_at IS NULL);
