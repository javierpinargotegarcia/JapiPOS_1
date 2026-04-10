-- =============================================================================
-- SEED 31 — Menú Versiones de Base de Datos (D.3)
-- Agrega "Versiones DB" bajo Seguridad — solo Administrador
-- =============================================================================
USE Ventas;
GO

IF NOT EXISTS (SELECT 1 FROM Sistema.SchemaVersion WHERE Version = '31')
BEGIN
    DECLARE @IdSeguridad INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Seguridad' AND ParentId IS NULL);

    IF NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'MigracionesViewModel')
        INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden, Activo, FechaCreacion)
        VALUES (@IdSeguridad, N'Versiones DB', N'🗄️', 'MigracionesViewModel', 'SEGURIDAD', 12, 1, GETDATE());

    INSERT INTO Seguridad.RolMenu (RolId, MenuId, Activo)
    SELECT r.Id, m.Id, 1
    FROM Seguridad.Roles r
    CROSS JOIN Seguridad.Menu m
    WHERE r.Nombre = 'Administrador'
      AND m.ViewModelTarget = 'MigracionesViewModel'
      AND NOT EXISTS (SELECT 1 FROM Seguridad.RolMenu rm WHERE rm.RolId = r.Id AND rm.MenuId = m.Id);

    INSERT INTO Sistema.SchemaVersion (Version, Descripcion)
    VALUES ('31', 'D.3 — Seed menú Versiones DB');

    PRINT '✔ Menú Versiones DB agregado.';
END
ELSE
    PRINT '  Seed 31 ya aplicado — omitido.';
GO
