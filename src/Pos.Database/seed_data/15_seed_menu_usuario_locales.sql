-- ============================================================
-- SEED: Menú — Locales de Usuario (Seguridad)
-- ============================================================
USE Ventas;
GO

DECLARE @IdSeguridad INT = (
    SELECT Id FROM Seguridad.Menu
    WHERE Titulo = 'Seguridad' AND ParentId IS NULL
);

IF @IdSeguridad IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'UsuarioLocalesViewModel')
BEGIN
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (@IdSeguridad, N'Locales de Usuario', N'🏪', 'UsuarioLocalesViewModel', 'SEGURIDAD', 15);
    PRINT 'Menú Locales de Usuario insertado.';
END
ELSE
    PRINT 'Menú ya existe o no se encontró padre Seguridad.';
GO

-- Acceso solo al Administrador
INSERT INTO Seguridad.RolMenu (RolId, MenuId)
SELECT r.Id, m.Id
FROM Seguridad.Roles r
CROSS JOIN Seguridad.Menu m
WHERE r.Nombre = 'Administrador'
  AND m.ViewModelTarget = 'UsuarioLocalesViewModel'
  AND NOT EXISTS (
      SELECT 1 FROM Seguridad.RolMenu rm
      WHERE rm.RolId = r.Id AND rm.MenuId = m.Id
  );
GO
