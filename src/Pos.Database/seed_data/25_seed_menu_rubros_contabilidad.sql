-- =============================================================
-- SEED: Menú — Contabilidad / Rubros Contables
-- =============================================================
USE Ventas;
GO

DECLARE @IdCont INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Contabilidad' AND ParentId IS NULL);

IF @IdCont IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'RubrosViewModel')
BEGIN
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (@IdCont, N'Rubros', N'▸', 'RubrosViewModel', 'CONTABILIDAD', 2);
END;
GO

-- Permisos para Administrador y Supervisor
DECLARE @RolAdmin INT = (SELECT Id FROM Seguridad.Roles WHERE Nombre = 'Administrador');
DECLARE @RolSup   INT = (SELECT Id FROM Seguridad.Roles WHERE Nombre = 'Supervisor');
DECLARE @MRub     INT = (SELECT Id FROM Seguridad.Menu WHERE ViewModelTarget = 'RubrosViewModel');

IF @MRub IS NOT NULL AND @RolAdmin IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.RolMenu WHERE RolId = @RolAdmin AND MenuId = @MRub)
    INSERT INTO Seguridad.RolMenu (RolId, MenuId) VALUES (@RolAdmin, @MRub);

IF @MRub IS NOT NULL AND @RolSup IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.RolMenu WHERE RolId = @RolSup AND MenuId = @MRub)
    INSERT INTO Seguridad.RolMenu (RolId, MenuId) VALUES (@RolSup, @MRub);
GO
