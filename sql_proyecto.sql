-- ======================================================================
--  TrafikMax - Esquema de base de datos (3FN) para plataforma de alimentos online
--  Compatibilidad: MariaDB 10.4.32 (XAMPP) - Distrib 10.4.32-MariaDB
--  Codificación: utf8mb4 / utf8mb4_spanish_ci  (tildes y ñ)
--  Zona horaria por defecto: -05:00 (Colombia/Perú/Ecuador)
--  Estándares: Formato SQL (24 reglas), buenas prácticas MySQL/MariaDB
-- ======================================================================

-- --------------------------
-- 1) Configuración de sesión
-- --------------------------
SET @old_sql_mode := @@SESSION.sql_mode;                                    -- Guardar sql_mode actual
SET SESSION sql_mode = 'STRICT_ALL_TABLES,ERROR_FOR_DIVISION_BY_ZERO';       -- Modo estricto y errores seguros
SET time_zone = '-05:00';                                                    -- Ajuste de zona horaria a nivel de sesión (recomendado)
-- SET GLOBAL time_zone = '-05:00';                                          -- Opcional: requiere privilegios SUPER (si procede)

-- --------------------------
-- 2) Creación de la BD
-- --------------------------
CREATE DATABASE IF NOT EXISTS trafikmax_db                                   -- Crear BD si no existe
  DEFAULT CHARACTER SET utf8mb4                                              -- Codificación para caracteres en español
  DEFAULT COLLATE utf8mb4_spanish_ci;                                        -- Colación española (ordenación/acentos)
-- Nota: utf8mb4_spanish_ci permite comparaciones acorde al idioma.

USE trafikmax_db;                                                            -- Seleccionar la BD para el resto del script

-- -------------------------------------------------
-- 3) Tablas de catálogos y seguridad (3FN, dominios)
-- -------------------------------------------------

CREATE TABLE IF NOT EXISTS roles (                                           -- Catálogo de roles de usuario
  id_rol           SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'PK',   -- PK surrogate
  nombre           VARCHAR(50) NOT NULL UNIQUE COMMENT 'Nombre único del rol',
  descripcion      VARCHAR(255) NULL COMMENT 'Descripción del rol',
  activo           TINYINT(1) NOT NULL DEFAULT 1 COMMENT '1=activo,0=inactivo',
  PRIMARY KEY (id_rol)                                                       -- Clave primaria
) ENGINE=InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_spanish_ci
  COMMENT='Catálogo de roles (admin, cliente, operador, etc.).';             -- RF Usuarios (altas/consultas) [IEEE 830]

CREATE TABLE IF NOT EXISTS usuarios (                                        -- Tabla de usuarios
  id_usuario        INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'PK',       -- PK surrogate
  email             VARCHAR(150) NOT NULL COMMENT 'Correo electrónico (login)',
  contrasena_hash   CHAR(60) NOT NULL COMMENT 'Hash de contraseña (bcrypt/argon2)',
  nombre            VARCHAR(100) NOT NULL COMMENT 'Nombre(s) del usuario',
  apellido          VARCHAR(100) NOT NULL COMMENT 'Apellidos del usuario',
  telefono          VARCHAR(20)  NULL COMMENT 'Teléfono de contacto',
  fecha_registro    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT 'Alta',
  activo            TINYINT(1) NOT NULL DEFAULT 1 COMMENT '1=activo,0=inactivo',
  UNIQUE KEY uq_usuarios_email (email),                                      -- Unicidad de email
  PRIMARY KEY (id_usuario)                                                   -- Clave primaria
) ENGINE=InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_spanish_ci
  COMMENT='Usuarios finales y operadores. RF 01/03/04.';                     -- RF 01,03,04 (registro/actualización/consulta) :contentReference[oaicite:4]{index=4}

CREATE TABLE IF NOT EXISTS usuarios_roles (                                  -- Relación N:M usuarios-roles
  id_usuario        INT UNSIGNED NOT NULL COMMENT 'FK a usuarios',
  id_rol            SMALLINT UNSIGNED NOT NULL COMMENT 'FK a roles',
  fecha_asignacion  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT 'Alta',
  PRIMARY KEY (id_usuario, id_rol),                                          -- PK compuesta
  CONSTRAINT fk_ur_usuario FOREIGN KEY (id_usuario)                          -- FK a usuarios (Relación N:M)
    REFERENCES usuarios (id_usuario)
    ON UPDATE CASCADE ON DELETE RESTRICT,                                    -- Sin borrado en cascada
  CONSTRAINT fk_ur_rol FOREIGN KEY (id_rol)                                  -- FK a roles (Relación N:M)
    REFERENCES roles (id_rol)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_spanish_ci
  COMMENT='Asignación de roles por usuario. (N:M)';                          

-- ------------------------------
-- Direcciones de envío (usuarios)
-- ------------------------------
CREATE TABLE IF NOT EXISTS direcciones_envio (                               -- Direcciones de entrega
  id_direccion      INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'PK',
  id_usuario        INT UNSIGNED NOT NULL COMMENT 'FK a usuarios (1:N)',
  alias             VARCHAR(50)  NULL COMMENT 'Ej.: Casa, Oficina',
  receptor_nombre   VARCHAR(100) NOT NULL COMMENT 'Nombre receptor',
  linea1            VARCHAR(150) NOT NULL COMMENT 'Calle/avenida y número',
  linea2            VARCHAR(150) NULL COMMENT 'Apto/Interior/Referencia',
  ciudad            VARCHAR(80)  NOT NULL COMMENT 'Ciudad',
  departamento      VARCHAR(80)  NOT NULL COMMENT 'Departamento/Provincia',
  codigo_postal     VARCHAR(20)  NULL COMMENT 'Código postal',
  pais              VARCHAR(80)  NOT NULL DEFAULT 'Colombia' COMMENT 'País',
  predeterminada    TINYINT(1)   NOT NULL DEFAULT 0 COMMENT '1=por defecto',
  PRIMARY KEY (id_direccion),
  KEY ix_dir_usuario (id_usuario),                                           -- Índice para FK
  CONSTRAINT fk_dir_usuario FOREIGN KEY (id_usuario)                         -- FK a usuarios (1:N)
    REFERENCES usuarios (id_usuario)
    ON UPDATE CASCADE ON DELETE RESTRICT                                     -- Restringir borrado
) ENGINE=InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_spanish_ci
  COMMENT='Direcciones de envío por usuario. RF 21-24.';                     -- RF 21..24 :contentReference[oaicite:5]{index=5}

-- --------------------
-- Catálogo de productos
-- --------------------
CREATE TABLE IF NOT EXISTS categorias (                                      -- Categorías de productos
  id_categoria      SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'PK',
  nombre            VARCHAR(80)  NOT NULL UNIQUE COMMENT 'Nombre único',
  descripcion       VARCHAR(255) NULL COMMENT 'Descripción',
  activa            TINYINT(1)   NOT NULL DEFAULT 1 COMMENT '1=activa',
  PRIMARY KEY (id_categoria)
) ENGINE=InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_spanish_ci
  COMMENT='Categorías de productos.';

CREATE TABLE IF NOT EXISTS productos (                                       -- Productos alimenticios
  id_producto       INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'PK',
  id_categoria      SMALLINT UNSIGNED NOT NULL COMMENT 'FK a categorías (1:N)',
  sku               VARCHAR(50)  NOT NULL UNIQUE COMMENT 'SKU único',
  nombre            VARCHAR(150) NOT NULL COMMENT 'Nombre comercial',
  descripcion       TEXT         NULL COMMENT 'Descripción detallada',
  unidad_medida     VARCHAR(20)  NOT NULL DEFAULT 'unidad' COMMENT 'Unidad',
  stock_disponible  INT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Inventario',
  activo            TINYINT(1)   NOT NULL DEFAULT 1 COMMENT '1=activo',
  fecha_creacion    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT 'Alta',
  PRIMARY KEY (id_producto),
  KEY ix_prod_categoria (id_categoria),                                      -- Índice por FK
  FULLTEXT KEY ft_prod_busqueda (nombre, descripcion),                       -- Búsqueda (rendimiento)
  CONSTRAINT fk_prod_categoria FOREIGN KEY (id_categoria)                    -- FK a categorías (1:N)
    REFERENCES categorias (id_categoria)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_spanish_ci
  COMMENT='Productos. RF 05-08 (altas/consultas/actualizaciones).';          -- RF 05..08 :contentReference[oaicite:6]{index=6}

CREATE TABLE IF NOT EXISTS imagenes_producto (                               -- Imágenes (galería)
  id_imagen         INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'PK',
  id_producto       INT UNSIGNED NOT NULL COMMENT 'FK a productos (1:N)',
  url               VARCHAR(255) NOT NULL COMMENT 'Ruta/URL de imagen',
  es_principal      TINYINT(1)   NOT NULL DEFAULT 0 COMMENT '1=principal',
  PRIMARY KEY (id_imagen),
  KEY ix_img_producto (id_producto),
  CONSTRAINT fk_img_producto FOREIGN KEY (id_producto)                       -- FK (1:N)
    REFERENCES productos (id_producto)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_spanish_ci
  COMMENT='Imágenes de producto. RNF 19 (archivos).';                         -- RNF 19 :contentReference[oaicite:7]{index=7}

-- --------------------------------
-- Proveedores y documentos adjuntos
-- --------------------------------
CREATE TABLE IF NOT EXISTS proveedores (                                     -- Proveedores
  id_proveedor      INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'PK',
  razon_social      VARCHAR(150) NOT NULL COMMENT 'Nombre/Razón social',
  nit               VARCHAR(30)  NOT NULL UNIQUE COMMENT 'Identificación/NIT',
  email             VARCHAR(150) NULL COMMENT 'Correo proveedor',
  telefono          VARCHAR(20)  NULL COMMENT 'Teléfono',
  activo            TINYINT(1)   NOT NULL DEFAULT 1 COMMENT '1=activo',
  PRIMARY KEY (id_proveedor)
) ENGINE=InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_spanish_ci
  COMMENT='Proveedores homologados.';

CREATE TABLE IF NOT EXISTS producto_proveedor (                              -- Relación N:M producto-proveedor
  id_producto       INT UNSIGNED NOT NULL COMMENT 'FK a productos',
  id_proveedor      INT UNSIGNED NOT NULL COMMENT 'FK a proveedores',
  precio_base       DECIMAL(12,2) NOT NULL COMMENT 'Precio base proveedor',
  PRIMARY KEY (id_producto, id_proveedor),
  CONSTRAINT fk_pp_producto FOREIGN KEY (id_producto)                        -- FK (N:M)
    REFERENCES productos (id_producto)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_pp_proveedor FOREIGN KEY (id_proveedor)                      -- FK (N:M)
    REFERENCES proveedores (id_proveedor)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_spanish_ci
  COMMENT='N:M entre productos y proveedores.';

CREATE TABLE IF NOT EXISTS documentos (                                      -- Documentos de proveedores
  id_documento      INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'PK',
  id_proveedor      INT UNSIGNED NOT NULL COMMENT 'FK a proveedores (1:N)',
  tipo              VARCHAR(40)  NOT NULL COMMENT 'Ej.: licencia, certificado',
  nombre_archivo    VARCHAR(255) NOT NULL COMMENT 'Nombre del archivo',
  url               VARCHAR(255) NOT NULL COMMENT 'Ruta/URL del documento',
  fecha_carga       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT 'Alta',
  PRIMARY KEY (id_documento),
  KEY ix_doc_proveedor (id_proveedor),
  CONSTRAINT fk_doc_proveedor FOREIGN KEY (id_proveedor)                     -- FK (1:N)
    REFERENCES proveedores (id_proveedor)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_spanish_ci
  COMMENT='Adjuntos de proveedor (RNF seguridad/trazabilidad).';             -- RNF 05, RNF 27 :contentReference[oaicite:8]{index=8}

-- -------------------------
-- Multimoneda y pasarelas
-- -------------------------
CREATE TABLE IF NOT EXISTS monedas (                                         -- Catálogo de monedas
  id_moneda         SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'PK',
  codigo_iso        CHAR(3)      NOT NULL UNIQUE COMMENT 'ISO 4217 (COP, USD)',
  nombre            VARCHAR(50)  NOT NULL COMMENT 'Nombre de moneda',
  simbolo           VARCHAR(6)   NOT NULL COMMENT 'Símbolo',
  PRIMARY KEY (id_moneda)
) ENGINE=InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_spanish_ci
  COMMENT='Monedas soportadas (RNF 18).';                                    -- RNF 18 :contentReference[oaicite:9]{index=9}

CREATE TABLE IF NOT EXISTS precios_producto (                                -- Precios por moneda
  id_precio         INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'PK',
  id_producto       INT UNSIGNED NOT NULL COMMENT 'FK a productos (1:N)',
  id_moneda         SMALLINT UNSIGNED NOT NULL COMMENT 'FK a monedas (1:N)',
  precio_unitario   DECIMAL(12,2) NOT NULL COMMENT 'Precio por moneda',
  vigente_desde     DATE NOT NULL COMMENT 'Inicio vigencia',
  vigente_hasta     DATE NULL COMMENT 'Fin vigencia (NULL=actual)',
  PRIMARY KEY (id_precio),
  UNIQUE KEY uq_precio_producto_moneda (id_producto, id_moneda, vigente_desde), -- Unicidad por rango
  KEY ix_precio_producto (id_producto),
  KEY ix_precio_moneda (id_moneda),
  CONSTRAINT fk_precio_producto FOREIGN KEY (id_producto)                    -- FK (1:N)
    REFERENCES productos (id_producto)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_precio_moneda FOREIGN KEY (id_moneda)                        -- FK (1:N)
    REFERENCES monedas (id_moneda)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_spanish_ci
  COMMENT='Histórico de precios por moneda (RNF 18).';

CREATE TABLE IF NOT EXISTS pasarelas_pago (                                  -- Pasarelas de pago
  id_pasarela       SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'PK',
  nombre            VARCHAR(80)  NOT NULL UNIQUE COMMENT 'Nombre (Stripe, etc.)',
  activa            TINYINT(1)   NOT NULL DEFAULT 1 COMMENT '1=activa',
  PRIMARY KEY (id_pasarela)
) ENGINE=InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_spanish_ci
  COMMENT='Pasarelas de pago soportadas (RNF 21).';                           -- RNF 21 :contentReference[oaicite:10]{index=10}

-- --------------------
-- Carrito de compras
-- --------------------
CREATE TABLE IF NOT EXISTS carritos (                                        -- Carritos por usuario
  id_carrito        INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'PK',
  id_usuario        INT UNSIGNED NOT NULL COMMENT 'FK a usuarios (1:N)',
  estado            ENUM('abierto','cerrado','cancelado') NOT NULL DEFAULT 'abierto' COMMENT 'Estado',
  creado_en         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT 'Alta',
  PRIMARY KEY (id_carrito),
  KEY ix_carrito_usuario (id_usuario, estado),
  CONSTRAINT fk_car_usuario FOREIGN KEY (id_usuario)                         -- FK (1:N)
    REFERENCES usuarios (id_usuario)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_spanish_ci
  COMMENT='Carritos de compra por usuario. RF 09-12.';                        -- RF 09..12 :contentReference[oaicite:11]{index=11}

CREATE TABLE IF NOT EXISTS carrito_items (                                   -- Ítems del carrito
  id_item           INT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'PK',
  id_carrito        INT UNSIGNED NOT NULL COMMENT 'FK a carritos (1:N)',
  id_producto       INT UNSIGNED NOT NULL COMMENT 'FK a productos (1:N)',
  cantidad          INT UNSIGNED NOT NULL DEFAULT 1 COMMENT 'Cantidad',
  precio_unitario   DECIMAL(12,2) NOT NULL COMMENT 'Snapshot de precio',
  PRIMARY KEY (id_item),
  UNIQUE KEY uq_item_carrito_producto (id_carrito, id_producto),             -- Un producto una vez por carrito
  KEY ix_item_carrito (id_carrito),
  KEY ix_item_producto (id_producto),
  CONSTRAINT fk_ci_carrito FOREIGN KEY (id_carrito)                           -- FK (1:N)
    REFERENCES carritos (id_carrito)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_ci_producto FOREIGN KEY (id_producto)                         -- FK (1:N)
    REFERENCES productos (id_producto)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_spanish_ci
  COMMENT='Detalle de carritos (N registros por carrito).';

-- -------------
-- Pedidos/pagos
-- -------------
CREATE TABLE IF NOT EXISTS estados_pedido (                                  -- Catálogo de estados
  id_estado         TINYINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'PK',
  nombre            VARCHAR(40) NOT NULL UNIQUE COMMENT 'Ej.: En preparación',
  orden             TINYINT UNSIGNED NOT NULL COMMENT 'Orden lógico',
  PRIMARY KEY (id_estado)
) ENGINE=InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_spanish_ci
  COMMENT='Estados de pedido (flujo).';

CREATE TABLE IF NOT EXISTS pedidos (                                         -- Cabecera de pedido
  id_pedido         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'PK',
  id_usuario        INT UNSIGNED NOT NULL COMMENT 'FK a usuarios (1:N)',
  id_estado         TINYINT UNSIGNED NOT NULL COMMENT 'FK a estados_pedido (1:N)',
  id_direccion      INT UNSIGNED NOT NULL COMMENT 'FK a direcciones_envio (1:N)',
  moneda_total_id   SMALLINT UNSIGNED NOT NULL COMMENT 'FK a monedas (1:N)',
  total_bruto       DECIMAL(14,2) NOT NULL COMMENT 'Suma de items',
  total_descuento   DECIMAL(14,2) NOT NULL DEFAULT 0.00 COMMENT 'Descuentos',
  total_neto        DECIMAL(14,2) NOT NULL COMMENT 'Total a pagar',
  creado_en         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT 'Alta',
  PRIMARY KEY (id_pedido),
  KEY ix_ped_usuario (id_usuario, creado_en),
  KEY ix_ped_estado (id_estado),
  KEY ix_ped_direccion (id_direccion),
  CONSTRAINT fk_ped_usuario FOREIGN KEY (id_usuario)                          -- FK (1:N)
    REFERENCES usuarios (id_usuario)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_ped_estado FOREIGN KEY (id_estado)                            -- FK (1:N)
    REFERENCES estados_pedido (id_estado)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_ped_direccion FOREIGN KEY (id_direccion)                      -- FK (1:N)
    REFERENCES direcciones_envio (id_direccion)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_ped_moneda FOREIGN KEY (moneda_total_id)                      -- FK (1:N)
    REFERENCES monedas (id_moneda)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_spanish_ci
  COMMENT='Pedidos (cabecera). RF 13-16.';                                    -- RF 13..16 :contentReference[oaicite:12]{index=12}

CREATE TABLE IF NOT EXISTS pedido_items (                                    -- Detalle de pedido
  id_item           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'PK',
  id_pedido         BIGINT UNSIGNED NOT NULL COMMENT 'FK a pedidos (1:N)',
  id_producto       INT UNSIGNED NOT NULL COMMENT 'FK a productos (1:N)',
  cantidad          INT UNSIGNED NOT NULL COMMENT 'Cantidad',
  precio_unitario   DECIMAL(12,2) NOT NULL COMMENT 'Precio al momento',
  subtotal          DECIMAL(14,2) NOT NULL COMMENT 'cantidad*precio',
  PRIMARY KEY (id_item),
  KEY ix_pi_pedido (id_pedido),
  KEY ix_pi_producto (id_producto),
  CONSTRAINT fk_pi_pedido FOREIGN KEY (id_pedido)                             -- FK (1:N)
    REFERENCES pedidos (id_pedido)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_pi_producto FOREIGN KEY (id_producto)                         -- FK (1:N)
    REFERENCES productos (id_producto)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_spanish_ci
  COMMENT='Detalle de pedidos.';

CREATE TABLE IF NOT EXISTS pagos (                                           -- Pagos asociados a pedido
  id_pago           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'PK',
  id_pedido         BIGINT UNSIGNED NOT NULL COMMENT 'FK a pedidos (1:N)',
  id_pasarela       SMALLINT UNSIGNED NOT NULL COMMENT 'FK a pasarelas (1:N)',
  referencia        VARCHAR(100) NOT NULL COMMENT 'Referencia de pasarela',
  monto             DECIMAL(14,2) NOT NULL COMMENT 'Monto pagado',
  moneda_id         SMALLINT UNSIGNED NOT NULL COMMENT 'FK a monedas (1:N)',
  estado            ENUM('pendiente','aprobado','rechazado') NOT NULL COMMENT 'Estado pago',
  pagado_en         DATETIME NULL COMMENT 'Fecha de confirmación',
  PRIMARY KEY (id_pago),
  KEY ix_pago_pedido (id_pedido),
  CONSTRAINT fk_pago_pedido FOREIGN KEY (id_pedido)                           -- FK (1:N)
    REFERENCES pedidos (id_pedido)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_pago_pasarela FOREIGN KEY (id_pasarela)                       -- FK (1:N)
    REFERENCES pasarelas_pago (id_pasarela)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_pago_moneda FOREIGN KEY (moneda_id)                           -- FK (1:N)
    REFERENCES monedas (id_moneda)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_spanish_ci
  COMMENT='Pagos de pedidos (RNF 21).';

-- ------------------
-- PQRS (atención al cliente)
-- ------------------
CREATE TABLE IF NOT EXISTS pqrs (                                            -- PQRS de usuarios
  id_pqrs           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'PK',
  id_usuario        INT UNSIGNED NOT NULL COMMENT 'FK a usuarios (1:N)',
  id_pedido         BIGINT UNSIGNED NULL COMMENT 'FK opcional a pedidos',
  tipo              ENUM('petición','queja','reclamo','sugerencia') NOT NULL COMMENT 'Tipo',
  asunto            VARCHAR(120) NOT NULL COMMENT 'Asunto',
  mensaje           TEXT NOT NULL COMMENT 'Detalle',
  estado            ENUM('abierto','en_proceso','cerrado') NOT NULL DEFAULT 'abierto' COMMENT 'Estado',
  creado_en         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT 'Alta',
  PRIMARY KEY (id_pqrs),
  KEY ix_pqrs_usuario (id_usuario, estado),
  KEY ix_pqrs_pedido (id_pedido),
  CONSTRAINT fk_pqrs_usuario FOREIGN KEY (id_usuario)                         -- FK (1:N)
    REFERENCES usuarios (id_usuario)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_pqrs_pedido FOREIGN KEY (id_pedido)                           -- FK opcional (N:1)
    REFERENCES pedidos (id_pedido)
    ON UPDATE CASCADE ON DELETE SET NULL                                      -- No cascada; si borran pedido quedará NULL
) ENGINE=InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_spanish_ci
  COMMENT='PQRS de usuarios. RF 29-32.';                                      -- RF 29..32 :contentReference[oaicite:13]{index=13}

-- ------------------------
-- Multilenguaje (básico)
-- ------------------------
CREATE TABLE IF NOT EXISTS idiomas (                                         -- Catálogo de idiomas
  id_idioma         SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'PK',
  codigo_iso        VARCHAR(10) NOT NULL UNIQUE COMMENT 'es-ES, en-US, etc.',
  nombre            VARCHAR(60) NOT NULL COMMENT 'Nombre del idioma',
  PRIMARY KEY (id_idioma)
) ENGINE=InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_spanish_ci
  COMMENT='Idiomas soportados (RNF 17).';                                     -- RNF 17 :contentReference[oaicite:14]{index=14}

CREATE TABLE IF NOT EXISTS categorias_trad (                                 -- Traducción de categorías
  id_categoria      SMALLINT UNSIGNED NOT NULL COMMENT 'FK a categorías',
  id_idioma         SMALLINT UNSIGNED NOT NULL COMMENT 'FK a idiomas',
  nombre_trad       VARCHAR(80) NOT NULL COMMENT 'Nombre traducido',
  descripcion_trad  VARCHAR(255) NULL COMMENT 'Descripción traducida',
  PRIMARY KEY (id_categoria, id_idioma),
  CONSTRAINT fk_ct_categoria FOREIGN KEY (id_categoria)                       -- FK (N:M lógica sin tabla extra)
    REFERENCES categorias (id_categoria)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_ct_idioma FOREIGN KEY (id_idioma)                             -- FK (N:M lógica sin tabla extra)
    REFERENCES idiomas (id_idioma)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_spanish_ci
  COMMENT='Traducciones de categorías.';

-- -------------------------
-- Auditoría / monitoreo RNF
-- -------------------------
CREATE TABLE IF NOT EXISTS auditoria_logs (                                   -- Registro de eventos
  id_log            BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'PK',
  id_usuario        INT UNSIGNED NULL COMMENT 'FK opcional usuario que ejecuta',
  entidad           VARCHAR(60) NOT NULL COMMENT 'Tabla/Entidad afectada',
  entidad_id        BIGINT UNSIGNED NULL COMMENT 'ID de la entidad',
  accion            ENUM('INSERT','UPDATE','DELETE','LOGIN','LOGOUT','PAGO') NOT NULL COMMENT 'Acción',
  descripcion       VARCHAR(255) NULL COMMENT 'Resumen de evento',
  creado_en         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT 'Fecha evento',
  PRIMARY KEY (id_log),
  KEY ix_log_usuario (id_usuario, creado_en),
  KEY ix_log_entidad (entidad, entidad_id),
  CONSTRAINT fk_log_usuario FOREIGN KEY (id_usuario)                          -- FK opcional (N:1)
    REFERENCES usuarios (id_usuario)
    ON UPDATE CASCADE ON DELETE SET NULL                                      -- Mantener trazabilidad
) ENGINE=InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_spanish_ci
  COMMENT='Bitácora de auditoría (RNF 13/27).';                                -- RNF 13, RNF 27 :contentReference[oaicite:15]{index=15}

-- ------------------------------------------------
-- 4) Datos de prueba (semillas) con tildes y ñ
-- ------------------------------------------------

INSERT INTO roles (nombre, descripcion, activo)                               -- Rol: Administrador
VALUES ('administrador', 'Gestión total del sistema', 1);

INSERT INTO roles (nombre, descripcion, activo)                               -- Rol: Cliente
VALUES ('cliente', 'Compra y seguimiento de pedidos', 1);

INSERT INTO usuarios (email, contrasena_hash, nombre, apellido, telefono)     -- Usuario: Ana Núñez
VALUES ('ana.nunez@example.com', '$2y$10$hashdepruebaaaaaaaaaaaaaaaaaaaaaaaa', 'Ana', 'Núñez', '+57 3001234567');

INSERT INTO usuarios (email, contrasena_hash, nombre, apellido, telefono)     -- Usuario: José Gómez
VALUES ('jose.gomez@example.com', '$2y$10$hashdepruebaaaaaaaaaaaaaaaaaaaaaaaa', 'José', 'Gómez', '+57 3017654321');

INSERT INTO usuarios_roles (id_usuario, id_rol)                               -- Asignar rol cliente a Ana
SELECT u.id_usuario, r.id_rol FROM usuarios u, roles r
WHERE u.email='ana.nunez@example.com' AND r.nombre='cliente';

INSERT INTO usuarios_roles (id_usuario, id_rol)                               -- Asignar rol administrador a José
SELECT u.id_usuario, r.id_rol FROM usuarios u, roles r
WHERE u.email='jose.gomez@example.com' AND r.nombre='administrador';

INSERT INTO direcciones_envio (id_usuario, alias, receptor_nombre,            -- Dirección de Ana (Bogotá)
  linea1, linea2, ciudad, departamento, codigo_postal, pais, predeterminada)
SELECT id_usuario, 'Casa', 'Ana Núñez', 'Cll 123 #45-67', 'Apto 302', 'Bogotá',
       'Cundinamarca', '110111', 'Colombia', 1
FROM usuarios WHERE email='ana.nunez@example.com';

INSERT INTO categorias (nombre, descripcion)                                  -- Categoría: Frutas
VALUES ('Frutas', 'Frutas frescas y de temporada');

INSERT INTO categorias (nombre, descripcion)                                  -- Categoría: Lácteos
VALUES ('Lácteos', 'Leche, quesos y derivados');

INSERT INTO productos (id_categoria, sku, nombre, descripcion,                -- Producto: Manzana roja
  unidad_medida, stock_disponible, activo)
SELECT c.id_categoria, 'SKU-MNZ-ROJA', 'Manzana roja', 'Manzana roja importada',
       'unidad', 500, 1
FROM categorias c WHERE c.nombre='Frutas';

INSERT INTO productos (id_categoria, sku, nombre, descripcion,                -- Producto: Yogur griego
  unidad_medida, stock_disponible, activo)
SELECT c.id_categoria, 'SKU-YOG-GRQ', 'Yogur griego', 'Yogur griego natural 1L',
       'litro', 120, 1
FROM categorias c WHERE c.nombre='Lácteos';

INSERT INTO imagenes_producto (id_producto, url, es_principal)                -- Imagen manzana
SELECT p.id_producto, '/img/productos/manzana.jpg', 1
FROM productos p WHERE p.sku='SKU-MNZ-ROJA';

INSERT INTO proveedores (razon_social, nit, email, telefono, activo)          -- Proveedor: Alimentos Ñam
VALUES ('Alimentos Ñam S.A.S.', '900123456-7', 'contacto@nam.com', '+57 601 7654321', 1);

INSERT INTO producto_proveedor (id_producto, id_proveedor, precio_base)       -- Asignar proveedor a manzana
SELECT p.id_producto, pr.id_proveedor, 1200.00
FROM productos p CROSS JOIN proveedores pr
WHERE p.sku='SKU-MNZ-ROJA' AND pr.nit='900123456-7';

INSERT INTO documentos (id_proveedor, tipo, nombre_archivo, url)              -- Certificado proveedor
SELECT id_proveedor, 'licencia', 'licencia_sanitaria.pdf', '/docs/licencia_sanitaria.pdf'
FROM proveedores WHERE nit='900123456-7';

INSERT INTO monedas (codigo_iso, nombre, simbolo)                             -- Monedas: COP y USD
VALUES ('COP','Peso colombiano','$'), ('USD','Dólar estadounidense','US$');

INSERT INTO precios_producto (id_producto, id_moneda, precio_unitario,        -- Precio manzana en COP
  vigente_desde, vigente_hasta)
SELECT p.id_producto, m.id_moneda, 2500.00, CURDATE(), NULL
FROM productos p, monedas m
WHERE p.sku='SKU-MNZ-ROJA' AND m.codigo_iso='COP';

INSERT INTO precios_producto (id_producto, id_moneda, precio_unitario,        -- Precio manzana en USD
  vigente_desde, vigente_hasta)
SELECT p.id_producto, m.id_moneda, 0.65, CURDATE(), NULL
FROM productos p, monedas m
WHERE p.sku='SKU-MNZ-ROJA' AND m.codigo_iso='USD';

INSERT INTO pasarelas_pago (nombre, activa)                                   -- Pasarela: MercadoPago
VALUES ('MercadoPago', 1);

INSERT INTO estados_pedido (nombre, orden)                                    -- Estados de pedido
VALUES ('En preparación', 1), ('En camino', 2), ('Entregado', 3), ('Cancelado', 4);

-- Crear carrito e items de Ana
INSERT INTO carritos (id_usuario, estado)                                     -- Carrito de Ana
SELECT id_usuario, 'abierto' FROM usuarios WHERE email='ana.nunez@example.com';

INSERT INTO carrito_items (id_carrito, id_producto, cantidad,                 -- Añadir manzanas al carrito
  precio_unitario)
SELECT c.id_carrito, p.id_producto, 4, 2500.00
FROM carritos c
JOIN usuarios u ON u.id_usuario = c.id_usuario
JOIN productos p ON p.sku='SKU-MNZ-ROJA'
WHERE u.email='ana.nunez@example.com' AND c.estado='abierto';

-- Simular pedido de Ana
INSERT INTO pedidos (id_usuario, id_estado, id_direccion, moneda_total_id,    -- Pedido cabecera
  total_bruto, total_descuento, total_neto)
SELECT u.id_usuario, e.id_estado, d.id_direccion, m.id_moneda,
       10000.00, 0.00, 10000.00
FROM usuarios u
JOIN estados_pedido e ON e.nombre='En preparación'
JOIN direcciones_envio d ON d.id_usuario = u.id_usuario AND d.predeterminada=1
JOIN monedas m ON m.codigo_iso='COP'
WHERE u.email='ana.nunez@example.com'
LIMIT 1;

INSERT INTO pedido_items (id_pedido, id_producto, cantidad,                   -- Pedido detalle
  precio_unitario, subtotal)
SELECT p.id_pedido, pr.id_producto, 4, 2500.00, 10000.00
FROM pedidos p
JOIN usuarios u ON u.id_usuario = p.id_usuario
JOIN productos pr ON pr.sku='SKU-MNZ-ROJA'
WHERE u.email='ana.nunez@example.com'
ORDER BY p.id_pedido DESC
LIMIT 1;

INSERT INTO pagos (id_pedido, id_pasarela, referencia, monto,                 -- Pago aprobado
  moneda_id, estado, pagado_en)
SELECT p.id_pedido, pa.id_pasarela, 'MP-REF-0001', 10000.00, m.id_moneda,
       'aprobado', NOW()
FROM pedidos p
JOIN usuarios u ON u.id_usuario = p.id_usuario
JOIN pasarelas_pago pa ON pa.nombre='MercadoPago'
JOIN monedas m ON m.codigo_iso='COP'
WHERE u.email='ana.nunez@example.com'
ORDER BY p.id_pedido DESC
LIMIT 1;

INSERT INTO pqrs (id_usuario, id_pedido, tipo, asunto, mensaje,               -- PQRS de ejemplo
  estado)
SELECT u.id_usuario, p.id_pedido, 'sugerencia', 'Entrega rápida',
       '¡La entrega fue muy rápida! Gracias.', 'cerrado'
FROM usuarios u
JOIN pedidos p ON p.id_usuario = u.id_usuario
WHERE u.email='ana.nunez@example.com'
ORDER BY p.id_pedido DESC
LIMIT 1;

INSERT INTO idiomas (codigo_iso, nombre)                                      -- Idiomas: Español/ Inglés
VALUES ('es-CO','Español (Colombia)'), ('en-US','English (US)');

INSERT INTO categorias_trad (id_categoria, id_idioma, nombre_trad,            -- Traducción de "Frutas"
  descripcion_trad)
SELECT c.id_categoria, i.id_idioma, 'Fruits', 'Fresh and seasonal fruits'
FROM categorias c, idiomas i
WHERE c.nombre='Frutas' AND i.codigo_iso='en-US';

INSERT INTO auditoria_logs (id_usuario, entidad, entidad_id, accion,          -- Log de pago
  descripcion)
SELECT u.id_usuario, 'pagos', pg.id_pago, 'INSERT', 'Pago aprobado'
FROM pagos pg
JOIN pedidos p  ON p.id_pedido = pg.id_pedido
JOIN usuarios u ON u.id_usuario = p.id_usuario
ORDER BY pg.id_pago DESC
LIMIT 1;

-- ------------------------------------------------
-- 5) Vistas útiles (solo lectura, rendimiento)
-- ------------------------------------------------
CREATE OR REPLACE VIEW vw_productos_activos AS                               -- Vista: productos activos con precio COP
SELECT p.id_producto, p.sku, p.nombre, c.nombre AS categoria,
       pp.precio_unitario AS precio_cop, p.stock_disponible
FROM productos p
JOIN categorias c       ON c.id_categoria = p.id_categoria
LEFT JOIN monedas m     ON m.codigo_iso='COP'
LEFT JOIN precios_producto pp
       ON pp.id_producto = p.id_producto
      AND pp.id_moneda = m.id_moneda
      AND pp.vigente_hasta IS NULL
WHERE p.activo = 1;

-- ------------------------------------------------
-- 6) Checks y recomendaciones (seguridad/rendimiento)
-- ------------------------------------------------
-- Recomendación: garantizar longitud/entropía de contraseñas en capa de aplicación.
-- Recomendación: usar índices compuestos donde apliquen (agregados arriba).
-- Recomendación: programar backups (RNF 32) y rotación de logs (auditoría).

-- ------------------------------------------------
-- 7) Relaciones (resumen) - Tipos y campos
-- ------------------------------------------------
/*
RELACIONES Y CAMPOS (todas con ON DELETE RESTRICT/SET NULL; sin cascada de borrado)

1) ROLES (1) ---- (N) USUARIOS_ROLES ---- (N) USUARIOS
   - usuarios_roles.id_rol -> roles.id_rol                [N:M]
   - usuarios_roles.id_usuario -> usuarios.id_usuario     [N:M]

2) USUARIOS (1) ---- (N) DIRECCIONES_ENVIO
   - direcciones_envio.id_usuario -> usuarios.id_usuario  [1:N]

3) CATEGORIAS (1) ---- (N) PRODUCTOS
   - productos.id_categoria -> categorias.id_categoria    [1:N]

4) PRODUCTOS (1) ---- (N) IMAGENES_PRODUCTO
   - imagenes_producto.id_producto -> productos.id_producto [1:N]

5) PROVEEDORES (1) ---- (N) PRODUCTO_PROVEEDOR ---- (N) PRODUCTOS
   - producto_proveedor.id_proveedor -> proveedores.id_proveedor [N:M]
   - producto_proveedor.id_producto  -> productos.id_producto     [N:M]

6) USUARIOS (1) ---- (N) CARRITOS
   - carritos.id_usuario -> usuarios.id_usuario            [1:N]

7) CARRITOS (1) ---- (N) CARRITO_ITEMS ---- (N) PRODUCTOS
   - carrito_items.id_carrito  -> carritos.id_carrito      [1:N]
   - carrito_items.id_producto -> productos.id_producto    [N:1]

8) ESTADOS_PEDIDO (1) ---- (N) PEDIDOS
   - pedidos.id_estado -> estados_pedido.id_estado        [1:N]

9) USUARIOS (1) ---- (N) PEDIDOS
   - pedidos.id_usuario -> usuarios.id_usuario            [1:N]

10) DIRECCIONES_ENVIO (1) ---- (N) PEDIDOS
   - pedidos.id_direccion -> direcciones_envio.id_direccion [1:N]

11) MONEDAS (1) ---- (N) PEDIDOS
   - pedidos.moneda_total_id -> monedas.id_moneda         [1:N]

12) PEDIDOS (1) ---- (N) PEDIDO_ITEMS ---- (N) PRODUCTOS
   - pedido_items.id_pedido  -> pedidos.id_pedido         [1:N]
   - pedido_items.id_producto-> productos.id_producto     [N:1]

13) PASARELAS_PAGO (1) ---- (N) PAGOS
   - pagos.id_pasarela -> pasarelas_pago.id_pasarela      [1:N]

14) PEDIDOS (1) ---- (N) PAGOS
   - pagos.id_pedido -> pedidos.id_pedido                 [1:N]

15) MONEDAS (1) ---- (N) PAGOS
   - pagos.moneda_id -> monedas.id_moneda                 [1:N]

16) MONEDAS (1) ---- (N) PRECIOS_PRODUCTO
   - precios_producto.id_moneda -> monedas.id_moneda      [1:N]

17) PRODUCTOS (1) ---- (N) PRECIOS_PRODUCTO
   - precios_producto.id_producto -> productos.id_producto [1:N]

18) IDIOMAS (1) ---- (N) CATEGORIAS_TRAD ---- (N) CATEGORIAS (N:M lógico)
   - categorias_trad.id_idioma    -> idiomas.id_idioma    [1:N]
   - categorias_trad.id_categoria -> categorias.id_categoria [1:N]

19) USUARIOS (1) ---- (N) PQRS
   - pqrs.id_usuario -> usuarios.id_usuario               [1:N]

20) PEDIDOS (1) ---- (N) PQRS (opcional)
   - pqrs.id_pedido -> pedidos.id_pedido                  [1:N opcional, SET NULL]

21) USUARIOS (1) ---- (N) AUDITORIA_LOGS (opcional)
   - auditoria_logs.id_usuario -> usuarios.id_usuario     [1:N opcional, SET NULL]
*/
-- ------------------------------------------------

-- Restaurar sql_mode original de la sesión
SET SESSION sql_mode = @old_sql_mode;                                         -- Devolver sql_mode
