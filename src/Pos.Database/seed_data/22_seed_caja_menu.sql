-- =============================================================
-- SEED 22: Menú Caja
--   - Mover "Cierres de Caja" al módulo Caja
--   - Asegurar "Movimientos Caja" bajo Caja
-- =============================================================
USE Ventas;
GO

DECLARE @IdCaja INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Caja' AND ParentId IS NULL);
DECLARE @RolAdmin INT = (SELECT Id FROM Seguridad.Roles WHERE Nombre = 'Administrador');
DECLARE @RolSup   INT = (SELECT Id FROM Seguridad.Roles WHERE Nombre = 'Supervisor');
DECLARE @RolCaj   INT = (SELECT Id FROM Seguridad.Roles WHERE Nombre = 'Cajero');

-- ── 1. Mover "Cierres de Caja" al módulo Caja ────────────────
IF @IdCaja IS NOT NULL
BEGIN
    UPDATE Seguridad.Menu
    SET ParentId    = @IdCaja,
        ModuloCodigo = 'CAJA',
        Orden       = 3
    WHERE ViewModelTarget = 'InformeCierresCajaViewModel';
END;
GO

-- ── 2. Asegurar que "Movimientos Caja" esté bajo Caja ────────
DECLARE @IdCaja2 INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Caja' AND ParentId IS NULL);

IF @IdCaja2 IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'MovimientosCajaViewModel')
BEGIN
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (@IdCaja2, N'Movimientos Caja', N'💵', 'MovimientosCajaViewModel', 'CAJA', 2);
END;
GO

-- ── 3. Permisos Movimientos Caja ─────────────────────────────
DECLARE @RolAdmin3 INT = (SELECT Id FROM Seguridad.Roles WHERE Nombre = 'Administrador');
DECLARE @RolSup3   INT = (SELECT Id FROM Seguridad.Roles WHERE Nombre = 'Supervisor');
DECLARE @RolCaj3   INT = (SELECT Id FROM Seguridad.Roles WHERE Nombre = 'Cajero');
DECLARE @MMovs     INT = (SELECT Id FROM Seguridad.Menu WHERE ViewModelTarget = 'MovimientosCajaViewModel');

IF @MMovs IS NOT NULL AND @RolAdmin3 IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.RolMenu WHERE RolId = @RolAdmin3 AND MenuId = @MMovs)
    INSERT INTO Seguridad.RolMenu (RolId, MenuId) VALUES (@RolAdmin3, @MMovs);

IF @MMovs IS NOT NULL AND @RolSup3 IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.RolMenu WHERE RolId = @RolSup3 AND MenuId = @MMovs)
    INSERT INTO Seguridad.RolMenu (RolId, MenuId) VALUES (@RolSup3, @MMovs);

IF @MMovs IS NOT NULL AND @RolCaj3 IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.RolMenu WHERE RolId = @RolCaj3 AND MenuId = @MMovs)
    INSERT INTO Seguridad.RolMenu (RolId, MenuId) VALUES (@RolCaj3, @MMovs);
GO

-- ── 4. Permisos Cierres de Caja para Cajero ──────────────────
DECLARE @MCierres INT = (SELECT Id FROM Seguridad.Menu WHERE ViewModelTarget = 'InformeCierresCajaViewModel');
DECLARE @RolCaj4  INT = (SELECT Id FROM Seguridad.Roles WHERE Nombre = 'Cajero');

IF @MCierres IS NOT NULL AND @RolCaj4 IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.RolMenu WHERE RolId = @RolCaj4 AND MenuId = @MCierres)
    INSERT INTO Seguridad.RolMenu (RolId, MenuId) VALUES (@RolCaj4, @MCierres);
GO
