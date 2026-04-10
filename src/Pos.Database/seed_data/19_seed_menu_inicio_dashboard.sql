-- =============================================================
-- SEED: Menú — Inicio / Dashboard
-- Agrega grupo "Inicio" con el Dashboard como primer ítem del menú
-- =============================================================
USE Ventas;
GO

-- Crear grupo Inicio si no existe
IF NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE Titulo = 'Inicio' AND ParentId IS NULL)
BEGIN
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (NULL, N'Inicio', N'🏠', '', 'INICIO', 1);
END;
GO

DECLARE @IdInicio INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Inicio' AND ParentId IS NULL);

-- Dashboard
IF @IdInicio IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'DashboardViewModel')
BEGIN
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (@IdInicio, N'Dashboard', N'▸', 'DashboardViewModel', 'INICIO', 1);
END;
GO

-- Dar acceso a todos los roles
DECLARE @MenuId   INT = (SELECT Id FROM Seguridad.Menu WHERE ViewModelTarget = 'DashboardViewModel');

DECLARE @RolAdmin INT = (SELECT Id FROM Seguridad.Roles WHERE Nombre = 'Administrador');
DECLARE @RolSup   INT = (SELECT Id FROM Seguridad.Roles WHERE Nombre = 'Supervisor');
DECLARE @RolCaj   INT = (SELECT Id FROM Seguridad.Roles WHERE Nombre = 'Cajero');
DECLARE @RolInv   INT = (SELECT Id FROM Seguridad.Roles WHERE Nombre = 'Inventarista');

IF @MenuId IS NOT NULL AND @RolAdmin IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.RolMenu WHERE RolId = @RolAdmin AND MenuId = @MenuId)
    INSERT INTO Seguridad.RolMenu (RolId, MenuId) VALUES (@RolAdmin, @MenuId);

IF @MenuId IS NOT NULL AND @RolSup IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.RolMenu WHERE RolId = @RolSup AND MenuId = @MenuId)
    INSERT INTO Seguridad.RolMenu (RolId, MenuId) VALUES (@RolSup, @MenuId);

IF @MenuId IS NOT NULL AND @RolCaj IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.RolMenu WHERE RolId = @RolCaj AND MenuId = @MenuId)
    INSERT INTO Seguridad.RolMenu (RolId, MenuId) VALUES (@RolCaj, @MenuId);

IF @MenuId IS NOT NULL AND @RolInv IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.RolMenu WHERE RolId = @RolInv AND MenuId = @MenuId)
    INSERT INTO Seguridad.RolMenu (RolId, MenuId) VALUES (@RolInv, @MenuId);
GO
