-- =============================================================================
-- SEED 27 — Menú Visor de Logs (D.1)
-- Agrega entrada de menú "Logs del Sistema" bajo Seguridad
-- Solo visible para el rol Administrador
-- =============================================================================
USE Ventas;
GO

DECLARE @IdSeguridad INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Seguridad' AND ParentId IS NULL);

-- Ítm: Logs del Sistema
IF NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'LogsViewModel')
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden, Activo, FechaCreacion)
    VALUES (@IdSeguridad, N'Logs del Sistema', N'📄', 'LogsViewModel', 'SEGURIDAD', 11, 1, GETDATE());

-- Dar acceso al rol Administrador
INSERT INTO Seguridad.RolMenu (RolId, MenuId, Activo)
SELECT r.Id, m.Id, 1
FROM Seguridad.Roles r
CROSS JOIN Seguridad.Menu m
WHERE r.Nombre = 'Administrador'
  AND m.ViewModelTarget = 'LogsViewModel'
  AND NOT EXISTS (
      SELECT 1 FROM Seguridad.RolMenu rm
      WHERE rm.RolId = r.Id AND rm.MenuId = m.Id);

PRINT 'Menú Logs del Sistema agregado correctamente.';
GO
