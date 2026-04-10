-- =============================================================
-- SEED DATA: Módulo Compras — Menú y permisos
-- EJECUTAR después del seed principal (01_seed_seguridad.sql)
-- =============================================================
USE Ventas;
GO

-- Insertar grupo Compras en el menú (nivel 1)
IF NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE Titulo = 'Compras' AND ParentId IS NULL)
BEGIN
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (NULL, 'Compras', N'🛒', '', 'COMPRAS', 45);
END;
GO

-- Insertar subítems del módulo Compras
DECLARE @IdCompras INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Compras' AND ParentId IS NULL);

IF NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'ProveedoresViewModel')
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (@IdCompras, 'Proveedores', '▸', 'ProveedoresViewModel', 'COMPRAS', 1);

IF NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'OrdenesCompraViewModel')
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (@IdCompras, 'Órdenes de Compra', '▸', 'OrdenesCompraViewModel', 'COMPRAS', 2);
GO

-- Asignar todo el módulo COMPRAS al rol Administrador
INSERT INTO Seguridad.RolMenu (RolId, MenuId)
SELECT r.Id, m.Id
FROM Seguridad.Roles r
CROSS JOIN Seguridad.Menu m
WHERE r.Nombre = 'Administrador'
  AND m.ModuloCodigo = 'COMPRAS'
  AND NOT EXISTS (
      SELECT 1 FROM Seguridad.RolMenu rm
      WHERE rm.RolId = r.Id AND rm.MenuId = m.Id
  );
GO

-- Asignar Compras al rol Supervisor
INSERT INTO Seguridad.RolMenu (RolId, MenuId)
SELECT r.Id, m.Id
FROM Seguridad.Roles r
CROSS JOIN Seguridad.Menu m
WHERE r.Nombre = 'Supervisor'
  AND m.ModuloCodigo = 'COMPRAS'
  AND NOT EXISTS (
      SELECT 1 FROM Seguridad.RolMenu rm
      WHERE rm.RolId = r.Id AND rm.MenuId = m.Id
  );
GO

-- Permisos granulares: Administrador en Compras
INSERT INTO Seguridad.Permisos (RolId, Modulo, PuedeLeer, PuedeCrear, PuedeEditar, PuedeEliminar, PuedeExportar)
SELECT r.Id, 'COMPRAS', 1, 1, 1, 1, 1
FROM Seguridad.Roles r
WHERE r.Nombre = 'Administrador'
  AND NOT EXISTS (
      SELECT 1 FROM Seguridad.Permisos p
      WHERE p.RolId = r.Id AND p.Modulo = 'COMPRAS'
  );
GO

-- Permisos granulares: Supervisor en Compras (sin eliminar)
INSERT INTO Seguridad.Permisos (RolId, Modulo, PuedeLeer, PuedeCrear, PuedeEditar, PuedeEliminar, PuedeExportar)
SELECT r.Id, 'COMPRAS', 1, 1, 1, 0, 1
FROM Seguridad.Roles r
WHERE r.Nombre = 'Supervisor'
  AND NOT EXISTS (
      SELECT 1 FROM Seguridad.Permisos p
      WHERE p.RolId = r.Id AND p.Modulo = 'COMPRAS'
  );
GO

-- También agregar la columna CostoPromedio a Productos si aún no existe
IF NOT EXISTS (
    SELECT 1 FROM sys.columns
    WHERE object_id = OBJECT_ID('Inventario.Productos')
      AND name = 'CostoPromedio'
)
BEGIN
    ALTER TABLE Inventario.Productos
    ADD CostoPromedio DECIMAL(18,4) NOT NULL DEFAULT 0;
END;
GO

-- Agregar la columna Concepto a Kardex si aún no existe
IF NOT EXISTS (
    SELECT 1 FROM sys.columns
    WHERE object_id = OBJECT_ID('Inventario.Kardex')
      AND name = 'Concepto'
)
BEGIN
    ALTER TABLE Inventario.Kardex
    ADD Concepto NVARCHAR(20) NOT NULL DEFAULT 'AJUSTE_ENT';
END;
GO
