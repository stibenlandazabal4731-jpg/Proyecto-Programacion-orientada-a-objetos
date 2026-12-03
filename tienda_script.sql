-- =====================================================================
-- Base de datos: Tienda de Barrio (SQLite)
-- Proyecto: Tienda de Barrio - Inventario, ventas, clientes y facturación
-- UTS - Tecnología en Desarrollo de Sistemas Informáticos - Grupo D192
--
-- Ejecutar en DB Browser for SQLite, DBeaver o con:
--     sqlite3 tienda.db < tienda_script.sql
-- =====================================================================

PRAGMA foreign_keys = ON;

DROP TABLE IF EXISTS factura_detalle;
DROP TABLE IF EXISTS facturas;
DROP TABLE IF EXISTS inventario;
DROP TABLE IF EXISTS ventas;
DROP TABLE IF EXISTS clientes;
DROP TABLE IF EXISTS productos;
DROP TABLE IF EXISTS usuarios;
DROP TABLE IF EXISTS configuracion;

-- ---------------------------------------------------------------------
-- Tablas
-- ---------------------------------------------------------------------

-- Personas que usan el sistema
CREATE TABLE usuarios (
    id_usuario INTEGER PRIMARY KEY AUTOINCREMENT,
    nombre     TEXT NOT NULL,
    correo     TEXT NOT NULL UNIQUE,
    rol        TEXT NOT NULL
);

-- Productos del inventario (el precio incluye el IVA)
CREATE TABLE productos (
    id_producto   INTEGER PRIMARY KEY AUTOINCREMENT,
    codigo        TEXT NOT NULL UNIQUE,
    nombre        TEXT NOT NULL,
    unidad_medida TEXT NOT NULL,
    precio        NUMERIC NOT NULL CHECK (precio >= 0),
    stock_actual  INTEGER NOT NULL CHECK (stock_actual >= 0),
    stock_minimo  INTEGER NOT NULL DEFAULT 5 CHECK (stock_minimo >= 0),
    iva           INTEGER NOT NULL DEFAULT 0 CHECK (iva >= 0 AND iva <= 100)
);

-- Clientes (se registran una sola vez)
CREATE TABLE clientes (
    id_cliente          INTEGER PRIMARY KEY AUTOINCREMENT,
    tipo_persona        TEXT NOT NULL DEFAULT 'Natural',
    tipo_documento      TEXT NOT NULL,
    numero_documento    TEXT NOT NULL UNIQUE,
    dv                  TEXT,
    nombre              TEXT NOT NULL,
    correo              TEXT,
    telefono            TEXT,
    direccion           TEXT,
    ciudad              TEXT,
    departamento        TEXT,
    regimen             TEXT NOT NULL DEFAULT 'No responsable de IVA',
    responsabilidad     TEXT NOT NULL DEFAULT 'R-99-PN',
    preferencia_factura TEXT,
    fecha_registro      TEXT DEFAULT (datetime('now', 'localtime'))
);

-- Ventas
CREATE TABLE ventas (
    id_venta    INTEGER PRIMARY KEY AUTOINCREMENT,
    id_usuario  INTEGER REFERENCES usuarios(id_usuario),
    fecha_venta TEXT DEFAULT (datetime('now', 'localtime')),
    total_venta NUMERIC NOT NULL CHECK (total_venta >= 0),
    id_cliente  INTEGER REFERENCES clientes(id_cliente),
    medio_pago  TEXT NOT NULL DEFAULT 'Efectivo',
    recibido    NUMERIC
);

-- Productos vendidos en cada venta (detalle de la venta)
CREATE TABLE inventario (
    id_inventario    INTEGER PRIMARY KEY AUTOINCREMENT,
    id_venta         INTEGER REFERENCES ventas(id_venta) ON DELETE CASCADE,
    id_producto      INTEGER REFERENCES productos(id_producto),
    cantidad         INTEGER NOT NULL CHECK (cantidad > 0),
    subtotal         NUMERIC NOT NULL CHECK (subtotal >= 0),
    fecha_movimiento TEXT DEFAULT (datetime('now', 'localtime')),
    porcentaje_iva   INTEGER NOT NULL DEFAULT 0
);

-- Datos del negocio y de las resoluciones de facturación
CREATE TABLE configuracion (
    clave TEXT PRIMARY KEY,
    valor TEXT
);

-- Encabezado de las facturas (física, electrónica o ambas)
CREATE TABLE facturas (
    id_factura              INTEGER PRIMARY KEY AUTOINCREMENT,
    id_venta                INTEGER REFERENCES ventas(id_venta) ON DELETE SET NULL,
    id_cliente              INTEGER REFERENCES clientes(id_cliente) ON DELETE SET NULL,
    tipo                    TEXT NOT NULL CHECK (tipo IN ('FISICA', 'ELECTRONICA', 'AMBAS')),
    prefijo                 TEXT NOT NULL,
    numero                  INTEGER NOT NULL,
    fecha_emision           TEXT NOT NULL,
    cliente_tipo_persona    TEXT,
    cliente_tipo_documento  TEXT,
    cliente_documento       TEXT,
    cliente_dv              TEXT,
    cliente_nombre          TEXT,
    cliente_correo          TEXT,
    cliente_telefono        TEXT,
    cliente_direccion       TEXT,
    cliente_ciudad          TEXT,
    cliente_departamento    TEXT,
    cliente_regimen         TEXT,
    cliente_responsabilidad TEXT,
    cajero                  TEXT,
    medio_pago              TEXT,
    recibido                NUMERIC,
    subtotal                NUMERIC NOT NULL,
    iva                     NUMERIC NOT NULL,
    total                   NUMERIC NOT NULL CHECK (total >= 0),
    cufe                    TEXT,
    ambiente                TEXT,
    resolucion              TEXT,
    correo_envio            TEXT,
    estado                  TEXT NOT NULL DEFAULT 'Emitida',
    archivo_xml             TEXT,
    archivo_html            TEXT,
    UNIQUE (prefijo, numero)
);

-- Líneas de cada factura
CREATE TABLE factura_detalle (
    id_detalle      INTEGER PRIMARY KEY AUTOINCREMENT,
    id_factura      INTEGER NOT NULL REFERENCES facturas(id_factura) ON DELETE CASCADE,
    codigo          TEXT,
    descripcion     TEXT NOT NULL,
    unidad          TEXT,
    cantidad        INTEGER NOT NULL CHECK (cantidad > 0),
    precio_unitario NUMERIC NOT NULL,
    porcentaje_iva  INTEGER NOT NULL DEFAULT 0,
    base            NUMERIC NOT NULL,
    iva             NUMERIC NOT NULL,
    total           NUMERIC NOT NULL
);

-- ---------------------------------------------------------------------
-- Datos de ejemplo
-- ---------------------------------------------------------------------

INSERT INTO usuarios (nombre, correo, rol) VALUES
('Yarith Sofía Gómez',    'ysofiagomez@uts.edu.co',    'Administrador'),
('Leonel Stiben Guarín',  'lstibenguarin@uts.edu.co',  'Cajero'),
('Andrés Camilo Guevara', 'andrescguevara@uts.edu.co', 'Inventarios');

INSERT INTO productos (codigo, nombre, unidad_medida, precio, stock_actual, stock_minimo, iva) VALUES
('P001', 'Arroz Diana',    '1 kg',      2500.00, 25, 5, 0),
('P002', 'Aceite Girasol', '1 Litro',   8000.00, 12, 4, 5),
('P003', 'Panela Redonda', '1 Unidad',  6000.00,  3, 5, 0),
('P004', 'Leche Entera',   '1 Litro',   4000.00, 18, 6, 0),
('P005', 'Huevos AA',      '30 und',   12000.00,  4, 5, 0);

INSERT INTO clientes (tipo_persona, tipo_documento, numero_documento, dv, nombre, correo, telefono,
                      direccion, ciudad, departamento, regimen, responsabilidad) VALUES
('Natural',  'CC',  '222222222222', '',  'Consumidor final', '', '', '', '', '',
 'No responsable de IVA', 'R-99-PN'),
('Natural',  'CC',  '1098765432',   '',  'María Fernanda Rojas', 'mafe.rojas@example.com', '3001234567',
 'Calle 45 # 27-18', 'Bucaramanga', 'Santander', 'No responsable de IVA', 'R-99-PN'),
('Jurídica', 'NIT', '901234567',    '7', 'Distribuciones El Puente S.A.S.', 'compras.elpuente@example.com', '6076543210',
 'Carrera 15 # 36-40', 'Floridablanca', 'Santander', 'Responsable de IVA', 'O-47');

INSERT INTO ventas (id_usuario, total_venta) VALUES (2, 16000.00);

INSERT INTO inventario (id_venta, id_producto, cantidad, subtotal, porcentaje_iva) VALUES
(1, 2, 1, 8000.00, 5),
(1, 4, 2, 8000.00, 0);

-- Configuración inicial del negocio y de la facturación (ambiente de pruebas)
INSERT INTO configuracion (clave, valor) VALUES
('empresa.razon_social',     'Tienda de Barrio'),
('empresa.nombre_comercial', 'Tienda de Barrio'),
('empresa.tipo_persona',     'Natural'),
('empresa.nit',              '900123456'),
('empresa.dv',               '8'),
('empresa.regimen',          'Responsable de IVA'),
('empresa.responsabilidad',  'R-99-PN'),
('empresa.direccion',        'Carrera 27 # 45-12, Barrio Sotomayor'),
('empresa.ciudad',           'Bucaramanga'),
('empresa.departamento',     'Santander'),
('empresa.telefono',         '607 634 5678'),
('empresa.correo',           'tiendadebarrio@example.com'),
('fe.prefijo',               'FE'),
('fe.resolucion',            '18764000000001'),
('fe.fecha',                 '2026-01-15'),
('fe.desde',                 '1'),
('fe.hasta',                 '5000'),
('fe.vigencia',              '2028-01-15'),
('fe.clave_tecnica',         'clave-tecnica-de-pruebas'),
('fe.ambiente',              'Pruebas'),
('fis.prefijo',              'FV'),
('fis.resolucion',           '18764000000002'),
('fis.fecha',                '2026-01-15'),
('fis.desde',                '1'),
('fis.hasta',                '5000'),
('fis.vigencia',             '2028-01-15'),
('factura.pie',              '¡Gracias por su compra! Vuelva pronto.');

-- ---------------------------------------------------------------------
-- Consultas de prueba
-- ---------------------------------------------------------------------

SELECT * FROM productos;

SELECT * FROM usuarios;

SELECT * FROM clientes;

-- Productos con stock bajo
SELECT codigo, nombre, stock_actual, stock_minimo
FROM productos
WHERE stock_actual <= stock_minimo;

-- Detalle de ventas
SELECT
    i.id_inventario,
    v.id_venta,
    u.nombre AS cajero,
    p.nombre AS producto,
    p.unidad_medida,
    i.cantidad,
    i.porcentaje_iva,
    i.subtotal,
    v.total_venta,
    v.medio_pago,
    i.fecha_movimiento
FROM inventario i
JOIN ventas v    ON i.id_venta = v.id_venta
JOIN productos p ON i.id_producto = p.id_producto
JOIN usuarios u  ON v.id_usuario = u.id_usuario;

-- Facturas emitidas con su cliente
SELECT prefijo || numero AS factura, tipo, fecha_emision, cliente_nombre, total, estado
FROM facturas
ORDER BY id_factura DESC;
