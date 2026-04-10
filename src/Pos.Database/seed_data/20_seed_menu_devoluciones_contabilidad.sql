-- =============================================================
-- SEED: Menú — Devoluciones de Ventas, Devoluciones de Compras
--             y módulo Contabilidad / Plan de Cuentas
-- =============================================================
USE Ventas;
GO

-- ── Devolución de Ventas (bajo Ventas) ──────────────────────
DECLARE @IdVentas INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Ventas' AND ParentId IS NULL);

IF @IdVentas IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'DevolucionVentasViewModel')
BEGIN
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (@IdVentas, N'Devoluciones', N'↩', 'DevolucionVentasViewModel', 'VENTAS', 15);
END;
GO

-- ── Devolución de Compras (bajo Compras) ────────────────────
DECLARE @IdCompras INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Compras' AND ParentId IS NULL);

IF @IdCompras IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'DevolucionComprasViewModel')
BEGIN
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (@IdCompras, N'Devoluciones', N'↩', 'DevolucionComprasViewModel', 'COMPRAS', 15);
END;
GO

-- ── Módulo Contabilidad ──────────────────────────────────────
IF NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE Titulo = 'Contabilidad' AND ParentId IS NULL)
BEGIN
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (NULL, N'Contabilidad', N'📒', '', 'CONTABILIDAD', 60);
END;
GO

DECLARE @IdCont INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Contabilidad' AND ParentId IS NULL);

IF @IdCont IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'PlanCuentasViewModel')
BEGIN
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (@IdCont, N'Plan de Cuentas', N'▸', 'PlanCuentasViewModel', 'CONTABILIDAD', 1);
END;
GO

-- ── Permisos: Administrador y Supervisor para todo ──────────
DECLARE @RolAdmin  INT = (SELECT Id FROM Seguridad.Roles WHERE Nombre = 'Administrador');
DECLARE @RolSup    INT = (SELECT Id FROM Seguridad.Roles WHERE Nombre = 'Supervisor');

-- DevolucionVentas
DECLARE @MDevV INT = (SELECT Id FROM Seguridad.Menu WHERE ViewModelTarget = 'DevolucionVentasViewModel');
IF @MDevV IS NOT NULL AND @RolAdmin IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.RolMenu WHERE RolId = @RolAdmin AND MenuId = @MDevV)
    INSERT INTO Seguridad.RolMenu (RolId, MenuId) VALUES (@RolAdmin, @MDevV);
IF @MDevV IS NOT NULL AND @RolSup IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.RolMenu WHERE RolId = @RolSup AND MenuId = @MDevV)
    INSERT INTO Seguridad.RolMenu (RolId, MenuId) VALUES (@RolSup, @MDevV);

-- DevolucionCompras
DECLARE @MDevC INT = (SELECT Id FROM Seguridad.Menu WHERE ViewModelTarget = 'DevolucionComprasViewModel');
IF @MDevC IS NOT NULL AND @RolAdmin IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.RolMenu WHERE RolId = @RolAdmin AND MenuId = @MDevC)
    INSERT INTO Seguridad.RolMenu (RolId, MenuId) VALUES (@RolAdmin, @MDevC);
IF @MDevC IS NOT NULL AND @RolSup IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.RolMenu WHERE RolId = @RolSup AND MenuId = @MDevC)
    INSERT INTO Seguridad.RolMenu (RolId, MenuId) VALUES (@RolSup, @MDevC);

-- PlanCuentas
DECLARE @MPlan INT = (SELECT Id FROM Seguridad.Menu WHERE ViewModelTarget = 'PlanCuentasViewModel');
IF @MPlan IS NOT NULL AND @RolAdmin IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.RolMenu WHERE RolId = @RolAdmin AND MenuId = @MPlan)
    INSERT INTO Seguridad.RolMenu (RolId, MenuId) VALUES (@RolAdmin, @MPlan);
IF @MPlan IS NOT NULL AND @RolSup IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.RolMenu WHERE RolId = @RolSup AND MenuId = @MPlan)
    INSERT INTO Seguridad.RolMenu (RolId, MenuId) VALUES (@RolSup, @MPlan);
GO
