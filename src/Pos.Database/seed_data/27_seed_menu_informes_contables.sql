-- =============================================================
-- Seed: Menú "Informes Contables" bajo Contabilidad
-- Archivo: 27_seed_menu_informes_contables.sql
-- =============================================================
USE Ventas;
GO

DECLARE @IdCont INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Contabilidad' AND ParentId IS NULL);

IF @IdCont IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'InformesContablesViewModel')
BEGIN
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (@IdCont, N'Informes Contables', N'📊', 'InformesContablesViewModel', 'CONTABILIDAD', 4);
END;
GO

DECLARE @RolAdmin INT = (SELECT Id FROM Seguridad.Roles WHERE Nombre = 'Administrador');
DECLARE @RolSup   INT = (SELECT Id FROM Seguridad.Roles WHERE Nombre = 'Supervisor');
DECLARE @MId      INT = (SELECT Id FROM Seguridad.Menu WHERE ViewModelTarget = 'InformesContablesViewModel');

IF @MId IS NOT NULL AND @RolAdmin IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.RolMenu WHERE RolId = @RolAdmin AND MenuId = @MId)
    INSERT INTO Seguridad.RolMenu (RolId, MenuId) VALUES (@RolAdmin, @MId);

IF @MId IS NOT NULL AND @RolSup IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.RolMenu WHERE RolId = @RolSup AND MenuId = @MId)
    INSERT INTO Seguridad.RolMenu (RolId, MenuId) VALUES (@RolSup, @MId);
GO
