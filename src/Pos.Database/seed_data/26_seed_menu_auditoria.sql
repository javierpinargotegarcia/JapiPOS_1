-- =============================================================================
-- SEED 26 — Menú Auditoría del Sistema (S.1)
-- Sprint 3-5: Agrega entrada de menú para el informe de auditoría
-- =============================================================================
USE Ventas;
GO

DECLARE @IdSeguridad INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Seguridad' AND ParentId IS NULL);

-- Crear el grupo Seguridad si no existe (por si acaso)
IF @IdSeguridad IS NULL
BEGIN
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden, Activo, FechaCreacion)
    VALUES (NULL, 'Seguridad', N'🔐', '', 'SEGURIDAD', 90, 1, GETDATE());
    SET @IdSeguridad = SCOPE_IDENTITY();
END;

-- Ítem: Auditoría del Sistema
IF NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'AuditoriaViewModel')
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden, Activo, FechaCreacion)
    VALUES (@IdSeguridad, N'Auditoría', N'📋', 'AuditoriaViewModel', 'SEGURIDAD', 10, 1, GETDATE());

-- Dar acceso al rol Administrador
INSERT INTO Seguridad.RolMenu (RolId, MenuId, Activo)
SELECT r.Id, m.Id, 1
FROM Seguridad.Roles r
CROSS JOIN Seguridad.Menu m
WHERE r.Nombre = 'Administrador'
  AND m.ViewModelTarget = 'AuditoriaViewModel'
  AND NOT EXISTS (
      SELECT 1 FROM Seguridad.RolMenu rm
      WHERE rm.RolId = r.Id AND rm.MenuId = m.Id);

PRINT 'Menú Auditoría agregado correctamente.';
GO
