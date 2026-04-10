-- =============================================================
-- SEED: Submódulo Configuración por módulo
-- - Corrige títulos de separadores Informes (quita ─── ───)
-- - Agrega separador + ítem Configuración a cada módulo
-- =============================================================
USE Ventas;
GO

-- ── Corregir títulos de separadores Informes ──────────────────
UPDATE Seguridad.Menu SET Titulo = N'Informes'
WHERE Titulo = N'─── Informes ───';
GO

-- ── Inventario: Configuración ─────────────────────────────────
DECLARE @IdInv INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Inventario' AND ParentId IS NULL);

IF NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'ConfigInventarioViewModel')
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES
        (@IdInv, N'Configuración', '',    '',                          'INVENTARIO', 20),
        (@IdInv, N'Configuración', N'⚙', 'ConfigInventarioViewModel', 'INVENTARIO', 21);
GO

-- ── Compras: Configuración ────────────────────────────────────
DECLARE @IdCom INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Compras' AND ParentId IS NULL);

IF @IdCom IS NOT NULL AND NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'ConfigComprasViewModel')
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES
        (@IdCom, N'Configuración', '',    '',                       'COMPRAS', 20),
        (@IdCom, N'Configuración', N'⚙', 'ConfigComprasViewModel', 'COMPRAS', 21);
GO

-- ── Clientes: Configuración ───────────────────────────────────
DECLARE @IdCli INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Clientes' AND ParentId IS NULL);

IF NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'ConfigClientesViewModel')
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES
        (@IdCli, N'Configuración', '',    '',                        'CLIENTES', 20),
        (@IdCli, N'Configuración', N'⚙', 'ConfigClientesViewModel', 'CLIENTES', 21);
GO

-- ── Ventas: Configuración ─────────────────────────────────────
DECLARE @IdVen INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Ventas' AND ParentId IS NULL);

IF NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'ConfigVentasViewModel')
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES
        (@IdVen, N'Configuración', '',    '',                       'VENTAS', 20),
        (@IdVen, N'Configuración', N'⚙', 'ConfigVentasViewModel',  'VENTAS', 21);
GO

-- ── Reasignar permisos al Administrador ───────────────────────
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
