-- =====================================================================
-- Esquema da gestão de frota: veículos, pneus e ordens de serviço avulsas
-- Regras críticas também são garantidas no banco (defesa em profundidade).
-- =====================================================================

-- ---------- Usuários ----------
CREATE TABLE app_user (
    id            BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    username      VARCHAR(60)  NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    name          VARCHAR(120) NOT NULL,
    role          VARCHAR(20)  NOT NULL,
    active        BOOLEAN      NOT NULL DEFAULT TRUE,
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT uk_app_user_username UNIQUE (username),
    CONSTRAINT ck_app_user_username_lower CHECK (username = lower(username)),
    CONSTRAINT ck_app_user_role CHECK (role IN ('ADMIN'))
);

-- ---------- Tipos de veículo e diagrama ----------
CREATE TABLE vehicle_type (
    id   BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR(60) NOT NULL,
    CONSTRAINT uk_vehicle_type_name UNIQUE (name)
);

CREATE TABLE tire_position (
    id              BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    vehicle_type_id BIGINT      NOT NULL REFERENCES vehicle_type (id),
    code            VARCHAR(3)  NOT NULL,
    axle            INTEGER     NOT NULL,
    axle_type       VARCHAR(10) NOT NULL,
    side            VARCHAR(10) NOT NULL,
    side_index      INTEGER     NOT NULL,
    CONSTRAINT uk_tire_position_code UNIQUE (vehicle_type_id, code),
    CONSTRAINT ck_tire_position_code CHECK (code ~ '^[1-9][12][1-9]$'),
    CONSTRAINT ck_tire_position_axle CHECK (axle BETWEEN 1 AND 9),
    CONSTRAINT ck_tire_position_axle_type CHECK (axle_type IN ('FRONT', 'REAR')),
    CONSTRAINT ck_tire_position_side CHECK (side IN ('LEFT', 'RIGHT')),
    CONSTRAINT ck_tire_position_index CHECK (side_index BETWEEN 1 AND 9),
    -- o código é derivado de eixo + lado + índice
    CONSTRAINT ck_tire_position_code_consistent CHECK (
        code = axle::text || CASE side WHEN 'LEFT' THEN '1' ELSE '2' END || side_index::text
    )
);

-- ---------- Veículos ----------
CREATE TABLE vehicle (
    id               BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    plate            VARCHAR(7)  NOT NULL,
    brand            VARCHAR(60) NOT NULL,
    model            VARCHAR(60) NOT NULL,
    vehicle_type_id  BIGINT      NOT NULL REFERENCES vehicle_type (id),
    manufacture_year INTEGER     NOT NULL,
    model_year       INTEGER     NOT NULL,
    odometer_km      BIGINT      NOT NULL,
    status           VARCHAR(10) NOT NULL,
    created_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
    version          BIGINT      NOT NULL DEFAULT 0,
    CONSTRAINT uk_vehicle_plate UNIQUE (plate),
    CONSTRAINT ck_vehicle_plate CHECK (plate ~ '^[A-Z]{3}[0-9][A-Z0-9][0-9]{2}$'),
    CONSTRAINT ck_vehicle_status CHECK (status IN ('ACTIVE', 'INACTIVE')),
    CONSTRAINT ck_vehicle_odometer CHECK (odometer_km >= 0),
    CONSTRAINT ck_vehicle_years CHECK (manufacture_year >= 1950
        AND model_year BETWEEN manufacture_year AND manufacture_year + 1)
);
CREATE INDEX ix_vehicle_type ON vehicle (vehicle_type_id);
CREATE INDEX ix_vehicle_status ON vehicle (status);

CREATE TABLE vehicle_photo (
    id           BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    vehicle_id   BIGINT       NOT NULL REFERENCES vehicle (id),
    file_name    VARCHAR(150) NOT NULL,
    content_type VARCHAR(50)  NOT NULL,
    size_bytes   BIGINT       NOT NULL,
    storage_key  VARCHAR(100) NOT NULL,
    uploaded_at  TIMESTAMPTZ  NOT NULL,
    CONSTRAINT uk_vehicle_photo_key UNIQUE (storage_key),
    CONSTRAINT ck_vehicle_photo_size CHECK (size_bytes > 0)
);
CREATE INDEX ix_vehicle_photo_vehicle ON vehicle_photo (vehicle_id);

-- ---------- Pneus ----------
CREATE TABLE tire (
    id                       BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    fire_number              VARCHAR(20)   NOT NULL,
    brand                    VARCHAR(60)   NOT NULL,
    width_mm                 INTEGER       NOT NULL,
    aspect_ratio             INTEGER       NOT NULL,
    rim_inches               NUMERIC(3, 1) NOT NULL,
    acquisition_cost         NUMERIC(12, 2) NOT NULL,
    status                   VARCHAR(20)   NOT NULL,
    recommended_pressure_psi NUMERIC(5, 1) NOT NULL,
    current_pressure_psi     NUMERIC(5, 1),
    pressure_measured_at     TIMESTAMPTZ,
    created_at               TIMESTAMPTZ   NOT NULL DEFAULT now(),
    version                  BIGINT        NOT NULL DEFAULT 0,
    CONSTRAINT uk_tire_fire_number UNIQUE (fire_number),
    CONSTRAINT ck_tire_fire_number CHECK (fire_number ~ '^[A-Z0-9-]+$'),
    CONSTRAINT ck_tire_status CHECK (status IN ('IN_USE', 'AVAILABLE', 'UNDER_ANALYSIS', 'DISCARDED')),
    CONSTRAINT ck_tire_width CHECK (width_mm BETWEEN 100 AND 500),
    CONSTRAINT ck_tire_aspect CHECK (aspect_ratio BETWEEN 20 AND 120),
    CONSTRAINT ck_tire_rim CHECK (rim_inches BETWEEN 10 AND 30),
    CONSTRAINT ck_tire_cost CHECK (acquisition_cost >= 0),
    CONSTRAINT ck_tire_recommended_pressure CHECK (recommended_pressure_psi > 0 AND recommended_pressure_psi <= 200),
    CONSTRAINT ck_tire_current_pressure CHECK (current_pressure_psi IS NULL OR current_pressure_psi BETWEEN 0 AND 200),
    CONSTRAINT ck_tire_pressure_measured CHECK ((current_pressure_psi IS NULL) = (pressure_measured_at IS NULL))
);
CREATE INDEX ix_tire_status ON tire (status);

-- Histórico de vínculos pneu x veículo x posição. Ativo = removed_at IS NULL.
CREATE TABLE tire_mounting (
    id               BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    vehicle_id       BIGINT      NOT NULL REFERENCES vehicle (id),
    tire_id          BIGINT      NOT NULL REFERENCES tire (id),
    tire_position_id BIGINT      NOT NULL REFERENCES tire_position (id),
    mounted_at       TIMESTAMPTZ NOT NULL,
    removed_at       TIMESTAMPTZ,
    CONSTRAINT ck_tire_mounting_dates CHECK (removed_at IS NULL OR removed_at >= mounted_at)
);
-- Regra: um veículo não pode ter dois pneus na mesma posição.
CREATE UNIQUE INDEX uk_tire_mounting_active_position ON tire_mounting (vehicle_id, tire_position_id)
    WHERE removed_at IS NULL;
-- Regra: um pneu só pode estar aplicado em um lugar por vez.
CREATE UNIQUE INDEX uk_tire_mounting_active_tire ON tire_mounting (tire_id) WHERE removed_at IS NULL;
CREATE INDEX ix_tire_mounting_tire ON tire_mounting (tire_id);

-- ---------- Cadastros de apoio à OS ----------
CREATE TABLE supplier (
    id   BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR(120) NOT NULL,
    cnpj VARCHAR(14)  NOT NULL,
    CONSTRAINT uk_supplier_cnpj UNIQUE (cnpj),
    CONSTRAINT ck_supplier_cnpj CHECK (cnpj ~ '^[0-9]{14}$')
);

CREATE TABLE collaborator (
    id   BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR(120) NOT NULL,
    role VARCHAR(20)  NOT NULL,
    CONSTRAINT ck_collaborator_role CHECK (role IN ('MECHANIC', 'TIRE_TECHNICIAN', 'PAINTER', 'ELECTRICIAN', 'OTHER'))
);

CREATE TABLE product (
    id             BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name           VARCHAR(100)   NOT NULL,
    unit           VARCHAR(10)    NOT NULL,
    unit_cost      NUMERIC(12, 2) NOT NULL,
    stock_quantity NUMERIC(12, 3) NOT NULL,
    version        BIGINT         NOT NULL DEFAULT 0,
    CONSTRAINT ck_product_unit CHECK (unit IN ('UNIT', 'LITER', 'KILOGRAM', 'METER')),
    CONSTRAINT ck_product_cost CHECK (unit_cost >= 0),
    -- estoque nunca negativo
    CONSTRAINT ck_product_stock CHECK (stock_quantity >= 0)
);
CREATE UNIQUE INDEX uk_product_name ON product (lower(name));

CREATE TABLE service_type (
    id   BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR(80) NOT NULL,
    CONSTRAINT uk_service_type_name UNIQUE (name)
);

-- ---------- Ordem de Serviço Avulsa ----------
CREATE TABLE service_order (
    id                 BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    vehicle_id         BIGINT      NOT NULL REFERENCES vehicle (id),
    opened_odometer_km BIGINT      NOT NULL,
    execution_type     VARCHAR(10) NOT NULL,
    collaborator_id    BIGINT REFERENCES collaborator (id),
    supplier_id        BIGINT REFERENCES supplier (id),
    description        VARCHAR(1000),
    status             VARCHAR(10) NOT NULL,
    opened_at          TIMESTAMPTZ NOT NULL,
    closed_at          TIMESTAMPTZ,
    version            BIGINT      NOT NULL DEFAULT 0,
    CONSTRAINT ck_service_order_odometer CHECK (opened_odometer_km >= 0),
    CONSTRAINT ck_service_order_status CHECK (status IN ('OPEN', 'CLOSED')),
    CONSTRAINT ck_service_order_execution CHECK (
        (execution_type = 'INTERNAL' AND collaborator_id IS NOT NULL AND supplier_id IS NULL)
        OR (execution_type = 'EXTERNAL' AND supplier_id IS NOT NULL AND collaborator_id IS NULL)
    ),
    CONSTRAINT ck_service_order_closed CHECK (
        (status = 'OPEN' AND closed_at IS NULL) OR (status = 'CLOSED' AND closed_at IS NOT NULL)
    )
);
CREATE INDEX ix_service_order_vehicle ON service_order (vehicle_id);
CREATE INDEX ix_service_order_status ON service_order (status);

CREATE TABLE service_order_item (
    id               BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    service_order_id BIGINT         NOT NULL REFERENCES service_order (id),
    description      VARCHAR(500)   NOT NULL,
    priority         VARCHAR(10)    NOT NULL,
    status           VARCHAR(10)    NOT NULL,
    labor_cost       NUMERIC(12, 2) NOT NULL DEFAULT 0,
    resolution_notes VARCHAR(1000),
    created_at       TIMESTAMPTZ    NOT NULL,
    resolved_at      TIMESTAMPTZ,
    CONSTRAINT ck_item_priority CHECK (priority IN ('LOW', 'MEDIUM', 'HIGH')),
    CONSTRAINT ck_item_status CHECK (status IN ('PENDING', 'RESOLVED')),
    CONSTRAINT ck_item_labor_cost CHECK (labor_cost >= 0),
    CONSTRAINT ck_item_resolved CHECK (
        (status = 'PENDING' AND resolved_at IS NULL) OR (status = 'RESOLVED' AND resolved_at IS NOT NULL)
    )
);
CREATE INDEX ix_item_service_order ON service_order_item (service_order_id);

CREATE TABLE item_service (
    id              BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    item_id         BIGINT         NOT NULL REFERENCES service_order_item (id),
    service_type_id BIGINT         NOT NULL REFERENCES service_type (id),
    description     VARCHAR(255),
    cost            NUMERIC(12, 2) NOT NULL,
    CONSTRAINT ck_item_service_cost CHECK (cost >= 0)
);
CREATE INDEX ix_item_service_item ON item_service (item_id);

CREATE TABLE item_product (
    id         BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    item_id    BIGINT         NOT NULL REFERENCES service_order_item (id),
    product_id BIGINT         NOT NULL REFERENCES product (id),
    quantity   NUMERIC(12, 3) NOT NULL,
    unit_cost  NUMERIC(12, 2) NOT NULL,
    CONSTRAINT ck_item_product_quantity CHECK (quantity > 0),
    CONSTRAINT ck_item_product_cost CHECK (unit_cost >= 0)
);
CREATE INDEX ix_item_product_item ON item_product (item_id);

CREATE TABLE service_order_attachment (
    id               BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    service_order_id BIGINT       NOT NULL REFERENCES service_order (id),
    item_id          BIGINT REFERENCES service_order_item (id),
    file_name        VARCHAR(150) NOT NULL,
    content_type     VARCHAR(50)  NOT NULL,
    size_bytes       BIGINT       NOT NULL,
    storage_key      VARCHAR(100) NOT NULL,
    uploaded_at      TIMESTAMPTZ  NOT NULL,
    CONSTRAINT uk_attachment_key UNIQUE (storage_key),
    CONSTRAINT ck_attachment_size CHECK (size_bytes > 0)
);
CREATE INDEX ix_attachment_service_order ON service_order_attachment (service_order_id);
