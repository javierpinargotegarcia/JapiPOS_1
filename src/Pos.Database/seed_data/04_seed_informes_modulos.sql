-- =============================================================
-- SEED: Informes por módulo
-- Agrega subítems de informes a cada módulo.
-- Elimina el grupo global "Reportes" y distribuye los informes
-- dentro del módulo al que pertenecen.
-- =============================================================
USE Ventas;
GO

-- ── Eliminar grupo Reportes global (ya no se usa) ──────────────
DELETE FROM Seguridad.RolMenu
WHERE MenuId IN (SELECT Id FROM Seguridad.Menu WHERE ModuloCodigo = 'REPORTES');

DELETE FROM Seguridad.Menu WHERE ModuloCodigo = 'REPORTES';
GO

-- ── Inventario: agregar informes ───────────────────────────────
DECLARE @IdInv INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Inventario' AND ParentId IS NULL);

IF NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'InformeStockViewModel')
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES
        (@IdInv, N'─── Informes ───',       '',  '',                          'INVENTARIO', 10),
        (@IdInv, N'Stock General',           N'📊', 'InformeStockViewModel',     'INVENTARIO', 11),
        (@IdInv, N'Valorización',            N'📊', 'InformeValorizacionViewModel','INVENTARIO', 12),
        (@IdInv, N'Movimientos por Período', N'📊', 'InformeMovimientosViewModel','INVENTARIO', 13);
GO

-- ── Compras: agregar informes ──────────────────────────────────
DECLARE @IdCom INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Compras' AND ParentId IS NULL);

IF @IdCom IS NOT NULL AND NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'InformeComprasProvViewModel')
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES
        (@IdCom, N'─── Informes ───',        '',   '',                              'COMPRAS', 10),
        (@IdCom, N'Compras por Proveedor',   N'📊', 'InformeComprasProvViewModel',   'COMPRAS', 11),
        (@IdCom, N'Compras por Período',     N'📊', 'InformeComprasPeriodoViewModel','COMPRAS', 12);
GO

-- ── Clientes: agregar informes ─────────────────────────────────
DECLARE @IdCli INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Clientes' AND ParentId IS NULL);

IF NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'InformeClientesViewModel')
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES
        (@IdCli, N'─── Informes ───',        '',   '',                          'CLIENTES', 10),
        (@IdCli, N'Clientes por Categoría',  N'📊', 'InformeClientesViewModel',  'CLIENTES', 11);
GO

-- ── Ventas: agregar informes ───────────────────────────────────
DECLARE @IdVen INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Ventas' AND ParentId IS NULL);

IF NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'InformeVentasDiaViewModel')
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES
        (@IdVen, N'─── Informes ───',     '',   '',                          'VENTAS', 10),
        (@IdVen, N'Ventas por Día',       N'📊', 'InformeVentasDiaViewModel', 'VENTAS', 11),
        (@IdVen, N'Utilidades',           N'📊', 'InformeUtilidadesViewModel','VENTAS', 12);
GO

-- ── Reasignar permisos de menú al Administrador ────────────────
INSERT INTO Seguridad.RolMenu (RolId, MenuId)
SELECT r.Id, m.Id
FROM Seguridad.Roles r
CROSS JOIN Seguridad.Menu m
WHERE r.Nombre = 'Administrador'
  AND NOT EXISTS (
      SELECT 1 FROM Seguridad.RolMenu rm
      WHERE rm.RolId = r.Id AND rm.MenuId = m.Id
  );
GO

-- Supervisor: todo excepto Seguridad
INSERT INTO Seguridad.RolMenu (RolId, MenuId)
SELECT r.Id, m.Id
FROM Seguridad.Roles r
CROSS JOIN Seguridad.Menu m
WHERE r.Nombre = 'Supervisor'
  AND m.ModuloCodigo NOT IN ('SEGURIDAD')
  AND NOT EXISTS (
      SELECT 1 FROM Seguridad.RolMenu rm
      WHERE rm.RolId = r.Id AND rm.MenuId = m.Id
  );
GO
