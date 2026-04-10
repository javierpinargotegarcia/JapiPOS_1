-- =============================================================
-- Seed: Menú "Config. Contable" bajo Contabilidad
-- Archivo: 26_seed_menu_config_contable.sql
-- =============================================================
USE Ventas;
GO

DECLARE @IdCont INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Contabilidad' AND ParentId IS NULL);

IF @IdCont IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'ConfigContableViewModel')
BEGIN
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (@IdCont, N'Config. Contable - Rubros', N'⚙', 'ConfigContableViewModel', 'CONTABILIDAD', 3);
END
ELSE
BEGIN
    -- Renombrar si ya existe con el nombre anterior
    UPDATE Seguridad.Menu
    SET Titulo = N'Config. Contable - Rubros'
    WHERE ViewModelTarget = 'ConfigContableViewModel' AND Titulo = N'Config. Contable';
END;
GO

-- Permisos para Administrador y Supervisor
DECLARE @RolAdmin INT = (SELECT Id FROM Seguridad.Roles WHERE Nombre = 'Administrador');
DECLARE @RolSup   INT = (SELECT Id FROM Seguridad.Roles WHERE Nombre = 'Supervisor');
DECLARE @MId      INT = (SELECT Id FROM Seguridad.Menu WHERE ViewModelTarget = 'ConfigContableViewModel');

IF @MId IS NOT NULL AND @RolAdmin IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.RolMenu WHERE RolId = @RolAdmin AND MenuId = @MId)
    INSERT INTO Seguridad.RolMenu (RolId, MenuId) VALUES (@RolAdmin, @MId);

IF @MId IS NOT NULL AND @RolSup IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.RolMenu WHERE RolId = @RolSup AND MenuId = @MId)
    INSERT INTO Seguridad.RolMenu (RolId, MenuId) VALUES (@RolSup, @MId);
GO
