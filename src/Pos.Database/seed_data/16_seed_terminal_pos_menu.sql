-- =============================================================
-- SEED 16: Menú Terminales POS
-- Agrega el ítem de configuración de terminales bajo Ventas > Config
-- Ejecutar después de la migración 15.
-- =============================================================
USE Ventas;
GO

DECLARE @IdVentas INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Ventas' AND ParentId IS NULL);

IF @IdVentas IS NULL
BEGIN
    PRINT 'AVISO: No se encontró el grupo Ventas en el menú.';
END
ELSE
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'TerminalPOSViewModel')
    BEGIN
        INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden, Activo, FechaCreacion)
        VALUES (@IdVentas, 'Terminales POS', '▸', 'TerminalPOSViewModel', 'VENTAS', 15, 1, GETDATE());
        PRINT 'Ítem Terminales POS creado.';
    END
    ELSE
        PRINT 'Ítem Terminales POS ya existe.';

    -- Acceso sólo para Administrador
    INSERT INTO Seguridad.RolMenu (RolId, MenuId, Activo)
    SELECT r.Id, m.Id, 1
    FROM Seguridad.Roles r
    CROSS JOIN Seguridad.Menu m
    WHERE r.Nombre = 'Administrador'
      AND m.ViewModelTarget = 'TerminalPOSViewModel'
      AND NOT EXISTS (SELECT 1 FROM Seguridad.RolMenu rm WHERE rm.RolId = r.Id AND rm.MenuId = m.Id);
END;
GO

PRINT 'Seed 16 (Terminales POS) completado.';
GO
