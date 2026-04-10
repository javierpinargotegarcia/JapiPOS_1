-- =============================================================
-- MIGRACIÓN: Asegura ítems de menú Seguridad en BD existente
-- Ejecutar si el menú de Seguridad no aparece en la aplicación.
-- =============================================================
USE Ventas;
GO

DECLARE @IdSeguridad INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Seguridad' AND ParentId IS NULL);

-- Crear el grupo si no existe
IF @IdSeguridad IS NULL
BEGIN
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden, Activo, FechaCreacion)
    VALUES (NULL, 'Seguridad', N'🔐', '', 'SEGURIDAD', 90, 1, GETDATE());
    SET @IdSeguridad = SCOPE_IDENTITY();
END;

-- Ítem: Usuarios
IF NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'UsuariosViewModel')
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden, Activo, FechaCreacion)
    VALUES (@IdSeguridad, 'Usuarios', '▸', 'UsuariosViewModel', 'SEGURIDAD', 1, 1, GETDATE());

-- Ítem: Roles y Permisos
IF NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'RolesViewModel')
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden, Activo, FechaCreacion)
    VALUES (@IdSeguridad, 'Roles y Permisos', '▸', 'RolesViewModel', 'SEGURIDAD', 2, 1, GETDATE());

-- Dar acceso al rol Administrador a todos los nuevos ítems
INSERT INTO Seguridad.RolMenu (RolId, MenuId, Activo)
SELECT r.Id, m.Id, 1
FROM Seguridad.Roles r
CROSS JOIN Seguridad.Menu m
WHERE r.Nombre = 'Administrador'
  AND m.ViewModelTarget IN ('UsuariosViewModel', 'RolesViewModel')
  AND NOT EXISTS (SELECT 1 FROM Seguridad.RolMenu rm WHERE rm.RolId = r.Id AND rm.MenuId = m.Id);

PRINT 'Menú Seguridad actualizado correctamente.';
GO
