-- =============================================================
-- SEED: Menú — Informe de Productos (Catálogo completo)
-- Agrega "Catálogo de Productos" en Inventario > Informes
-- =============================================================
USE Ventas;
GO

DECLARE @IdInv INT = (
    SELECT Id FROM Seguridad.Menu
    WHERE Titulo = 'Inventario' AND ParentId IS NULL
);

IF @IdInv IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'InformeProductosViewModel')
BEGIN
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (@IdInv, N'Catálogo de Productos', N'📦', 'InformeProductosViewModel', 'INVENTARIO', 14);
END;
GO

-- Dar acceso al rol Administrador
DECLARE @MenuId INT = (SELECT Id FROM Seguridad.Menu WHERE ViewModelTarget = 'InformeProductosViewModel');
DECLARE @RolId  INT = (SELECT Id FROM Seguridad.Roles WHERE Nombre = 'Administrador');

IF @MenuId IS NOT NULL AND @RolId IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.RolMenu WHERE RolId = @RolId AND MenuId = @MenuId)
BEGIN
    INSERT INTO Seguridad.RolMenu (RolId, MenuId) VALUES (@RolId, @MenuId);
END;
GO
