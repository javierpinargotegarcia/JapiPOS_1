-- =============================================================
-- SEED DATA: Datos iniciales del sistema
-- EJECUTAR EN ORDEN después de crear todas las tablas.
-- =============================================================

-- -------------------------------------------------------------
-- ROLES
-- -------------------------------------------------------------
INSERT INTO Seguridad.Roles (Nombre, Descripcion, EsRolSistema)
VALUES
    ('Administrador', 'Acceso total al sistema. No puede eliminarse.', 1),
    ('Cajero',        'Acceso a punto de venta y caja.', 0),
    ('Supervisor',    'Acceso a reportes, ventas e inventario.', 0),
    ('Inventarista',  'Solo puede gestionar inventario y productos.', 0);
GO

-- -------------------------------------------------------------
-- USUARIO ADMINISTRADOR INICIAL
-- Contraseña: Admin2024!
-- Hash y Salt generados externamente con SHA-256 + Salt.
-- IMPORTANTE: Cambiar el password en el primer login.
-- -------------------------------------------------------------
INSERT INTO Seguridad.Usuarios
    (NombreUsuario, NombreCompleto, Email, PasswordHash, PasswordSalt, RolId, RequiereCambioPassword)
SELECT
    'admin',
    'Administrador del Sistema',
    'admin@posystem.com',
    -- NOTA: Este hash es de ejemplo. El sistema real generará hash+salt en el servicio C#.
    -- Para testing, usar la aplicación para crear el primer usuario con la lógica de C#.
    'HASH_PLACEHOLDER_CAMBIAR_AL_INICIAR',
    'SALT_PLACEHOLDER_CAMBIAR_AL_INICIAR',
    r.Id,
    1   -- Requiere cambio de contraseña
FROM Seguridad.Roles r
WHERE r.Nombre = 'Administrador';
GO

-- -------------------------------------------------------------
-- MENÚ DEL SISTEMA
-- Ítems raíz (ParentId = NULL) y subítems (ParentId = Id del padre)
-- -------------------------------------------------------------

-- Nivel 1: Grupos principales
INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
VALUES
    (NULL, 'Inventario',   N'📦', '',                  'INVENTARIO', 10),
    (NULL, 'Ventas',       N'🛒', '',                  'VENTAS',     20),
    (NULL, 'Caja',         N'💰', '',                  'CAJA',       30),
    (NULL, 'Clientes',     N'👥', '',                  'CLIENTES',   40),
    (NULL, 'Reportes',     N'📊', '',                  'REPORTES',   50),
    (NULL, 'Seguridad',    N'🔐', '',                  'SEGURIDAD',  90);
GO

-- Nivel 2: Subítems (usar IDs dinámicos)
DECLARE @IdInventario INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Inventario');
DECLARE @IdVentas     INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Ventas');
DECLARE @IdCaja       INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Caja');
DECLARE @IdClientes   INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Clientes');
DECLARE @IdReportes   INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Reportes');
DECLARE @IdSeguridad  INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Seguridad');

INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
VALUES
    -- Inventario
    (@IdInventario, 'Productos',           '▸', 'ProductosViewModel',      'INVENTARIO', 1),
    (@IdInventario, 'Categorías',          '▸', 'CategoriasViewModel',     'INVENTARIO', 2),
    (@IdInventario, 'Bodegas',             '▸', 'BodegasViewModel',        'INVENTARIO', 3),
    (@IdInventario, 'Unidades de Medida',  '▸', 'UnidadMedidaViewModel',   'INVENTARIO', 4),
    (@IdInventario, 'Kardex',              '▸', 'KardexViewModel',         'INVENTARIO', 5),
    (@IdInventario, 'Stock bajo mínimo',   '▸', 'StockBajoViewModel',      'INVENTARIO', 6),

    -- Ventas
    (@IdVentas,     'Punto de Venta',      '▸', 'PuntoVentaViewModel',     'VENTAS',     1),
    (@IdVentas,     'Historial Ventas',    '▸', 'HistorialVentasViewModel', 'VENTAS',     2),

    -- Caja
    (@IdCaja,       'Apertura/Cierre',     '▸', 'SesionCajaViewModel',     'CAJA',       1),
    (@IdCaja,       'Movimientos Caja',    '▸', 'MovimientosCajaViewModel','CAJA',       2),

    -- Clientes
    (@IdClientes,   'Lista Clientes',      '▸', 'ClientesViewModel',       'CLIENTES',   1),
    (@IdClientes,   'Cuenta Corriente',    '▸', 'CuentaCorrienteViewModel','CLIENTES',   2),

    -- Reportes
    (@IdReportes,   'Ventas por día',      '▸', 'ReporteVentasDiaViewModel','REPORTES',  1),
    (@IdReportes,   'Inventario General',  '▸', 'ReporteInventarioViewModel','REPORTES', 2),
    (@IdReportes,   'Utilidades',          '▸', 'ReporteUtilidadesViewModel','REPORTES', 3),

    -- Seguridad
    (@IdSeguridad,  'Usuarios',            '▸', 'UsuariosViewModel',       'SEGURIDAD',  1),
    (@IdSeguridad,  'Roles y Permisos',    '▸', 'RolesViewModel',          'SEGURIDAD',  2);
GO

-- -------------------------------------------------------------
-- ASIGNACIÓN DE MENÚ POR ROL
-- El Administrador ve TODO
-- -------------------------------------------------------------
INSERT INTO Seguridad.RolMenu (RolId, MenuId)
SELECT r.Id, m.Id
FROM Seguridad.Roles r
CROSS JOIN Seguridad.Menu m
WHERE r.Nombre = 'Administrador';
GO

-- El Cajero solo ve Ventas y Caja
INSERT INTO Seguridad.RolMenu (RolId, MenuId)
SELECT r.Id, m.Id
FROM Seguridad.Roles r
CROSS JOIN Seguridad.Menu m
WHERE r.Nombre = 'Cajero'
  AND m.ModuloCodigo IN ('VENTAS', 'CAJA');
GO

-- El Supervisor ve todo excepto Seguridad
INSERT INTO Seguridad.RolMenu (RolId, MenuId)
SELECT r.Id, m.Id
FROM Seguridad.Roles r
CROSS JOIN Seguridad.Menu m
WHERE r.Nombre = 'Supervisor'
  AND m.ModuloCodigo NOT IN ('SEGURIDAD');
GO

-- El Inventarista solo ve Inventario
INSERT INTO Seguridad.RolMenu (RolId, MenuId)
SELECT r.Id, m.Id
FROM Seguridad.Roles r
CROSS JOIN Seguridad.Menu m
WHERE r.Nombre = 'Inventarista'
  AND m.ModuloCodigo = 'INVENTARIO';
GO

-- -------------------------------------------------------------
-- PERMISOS GRANULARES POR ROL Y MÓDULO
-- -------------------------------------------------------------

-- Administrador: acceso total a todos los módulos
INSERT INTO Seguridad.Permisos (RolId, Modulo, PuedeLeer, PuedeCrear, PuedeEditar, PuedeEliminar, PuedeExportar)
SELECT r.Id, m.ModuloCodigo, 1, 1, 1, 1, 1
FROM Seguridad.Roles r
CROSS JOIN (
    SELECT DISTINCT ModuloCodigo
    FROM Seguridad.Menu
    WHERE ModuloCodigo <> ''
) m
WHERE r.Nombre = 'Administrador';
GO

-- Cajero: solo leer en ventas y caja (crear venta, no eliminar)
INSERT INTO Seguridad.Permisos (RolId, Modulo, PuedeLeer, PuedeCrear, PuedeEditar, PuedeEliminar, PuedeExportar)
SELECT r.Id, modulo, 1, 1, 0, 0, 0
FROM Seguridad.Roles r
CROSS JOIN (VALUES ('VENTAS'), ('CAJA')) AS m(modulo)
WHERE r.Nombre = 'Cajero';
GO

-- Supervisor: leer, crear, editar y exportar. No eliminar.
INSERT INTO Seguridad.Permisos (RolId, Modulo, PuedeLeer, PuedeCrear, PuedeEditar, PuedeEliminar, PuedeExportar)
SELECT r.Id, m.ModuloCodigo, 1, 1, 1, 0, 1
FROM Seguridad.Roles r
CROSS JOIN (
    SELECT DISTINCT ModuloCodigo
    FROM Seguridad.Menu
    WHERE ModuloCodigo NOT IN ('', 'SEGURIDAD')
) m
WHERE r.Nombre = 'Supervisor';
GO

-- Inventarista: solo inventario, leer y editar
INSERT INTO Seguridad.Permisos (RolId, Modulo, PuedeLeer, PuedeCrear, PuedeEditar, PuedeEliminar, PuedeExportar)
SELECT r.Id, 'INVENTARIO', 1, 1, 1, 0, 1
FROM Seguridad.Roles r
WHERE r.Nombre = 'Inventarista';
GO

-- -------------------------------------------------------------
-- DATOS BASE DE INVENTARIO
-- -------------------------------------------------------------
INSERT INTO Inventario.UnidadesMedida (Nombre, Abreviatura, Equivalencia)
VALUES
    ('Unidad',     'UND',    1),
    ('Kilogramo',  'KG',  1000),
    ('Gramo',      'GR',     1),
    ('Litro',      'LT',  1000),
    ('Mililitro',  'ML',     1),
    ('Caja',       'CJA',   12),
    ('Docena',     'DOC',   12),
    ('Metro',      'MT',     1);
GO

INSERT INTO Inventario.Categorias (Nombre, Descripcion)
VALUES
    ('General',       'Productos sin categoría específica'),
    ('Alimentos',     'Productos alimenticios y bebidas'),
    ('Electrónica',   'Dispositivos y accesorios electrónicos'),
    ('Ropa y Calzado','Prendas de vestir y zapatos'),
    ('Hogar',         'Artículos para el hogar'),
    ('Papelería',     'Útiles de oficina y papelería');
GO

INSERT INTO Inventario.Bodegas (Nombre, Ubicacion, EsBodegaPrincipal)
VALUES ('Bodega Principal', 'Planta baja, almacén central', 1);
GO

-- Cliente Consumidor Final (para ventas sin datos del cliente)
INSERT INTO Clientes.Clientes (Identificacion, TipoIdentificacion, NombreCompleto, Categoria)
VALUES ('9999999999', 'CF', 'Consumidor Final', 'REGULAR');
GO

PRINT 'Seed data insertado correctamente.';
GO
