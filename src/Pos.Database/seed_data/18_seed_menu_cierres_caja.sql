-- =============================================================
-- SEED: Menú — Informe de Cierres de Caja
-- Agrega "Cierres de Caja" en Ventas > Informes
-- =============================================================
USE Ventas;
GO

-- Buscar el nodo padre "Informes" dentro de Ventas
DECLARE @IdInformes INT = (
    SELECT m.Id FROM Seguridad.Menu m
    INNER JOIN Seguridad.Menu p ON p.Id = m.ParentId
    WHERE m.Titulo = 'Informes'
      AND p.Titulo = 'Ventas'
);

-- Si no existe un nodo Informes bajo Ventas, usar directamente el nodo Ventas
IF @IdInformes IS NULL
    SET @IdInformes = (
        SELECT Id FROM Seguridad.Menu
        WHERE Titulo = 'Ventas' AND ParentId IS NULL
    );

IF @IdInformes IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'InformeCierresCajaViewModel')
BEGIN
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (@IdInformes, N'Cierres de Caja', N'💰', 'InformeCierresCajaViewModel', 'VENTAS', 20);
END;
GO

-- Dar acceso a Administrador y Supervisor
DECLARE @MenuId INT = (SELECT Id FROM Seguridad.Menu WHERE ViewModelTarget = 'InformeCierresCajaViewModel');

-- Administrador
DECLARE @RolAdmin INT = (SELECT Id FROM Seguridad.Roles WHERE Nombre = 'Administrador');
IF @MenuId IS NOT NULL AND @RolAdmin IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.RolMenu WHERE RolId = @RolAdmin AND MenuId = @MenuId)
    INSERT INTO Seguridad.RolMenu (RolId, MenuId) VALUES (@RolAdmin, @MenuId);

-- Supervisor
DECLARE @RolSup INT = (SELECT Id FROM Seguridad.Roles WHERE Nombre = 'Supervisor');
IF @MenuId IS NOT NULL AND @RolSup IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.RolMenu WHERE RolId = @RolSup AND MenuId = @MenuId)
    INSERT INTO Seguridad.RolMenu (RolId, MenuId) VALUES (@RolSup, @MenuId);
GO
