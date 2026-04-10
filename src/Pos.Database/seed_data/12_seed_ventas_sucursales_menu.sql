-- =============================================================
-- SEED: Agrega ítem de menú Sucursales bajo el grupo Ventas
-- Ejecutar en BD existente si la pantalla no aparece en el menú.
-- =============================================================
USE Ventas;
GO

DECLARE @IdVentas INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Ventas' AND ParentId IS NULL);

IF @IdVentas IS NULL
BEGIN
    PRINT 'AVISO: No se encontró el grupo Ventas en el menú. Verifica el seed de menú de ventas.';
END
ELSE
BEGIN
    -- Ítem Sucursales
    IF NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'SucursalesViewModel')
    BEGIN
        INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden, Activo, FechaCreacion)
        VALUES (@IdVentas, 'Sucursales', '▸', 'SucursalesViewModel', 'VENTAS', 10, 1, GETDATE());
        PRINT 'Ítem Sucursales creado.';
    END
    ELSE
        PRINT 'Ítem Sucursales ya existe.';

    -- Dar acceso al Administrador
    INSERT INTO Seguridad.RolMenu (RolId, MenuId, Activo)
    SELECT r.Id, m.Id, 1
    FROM Seguridad.Roles r
    CROSS JOIN Seguridad.Menu m
    WHERE r.Nombre = 'Administrador'
      AND m.ViewModelTarget = 'SucursalesViewModel'
      AND NOT EXISTS (SELECT 1 FROM Seguridad.RolMenu rm WHERE rm.RolId = r.Id AND rm.MenuId = m.Id);
END;
GO

PRINT 'Seed menú Sucursales completado.';
GO
