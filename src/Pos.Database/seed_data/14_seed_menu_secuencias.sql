-- ============================================================
-- SEED: Menú — Secuencias de Documentos
-- Agregar ítem dentro del grupo Configuración de Inventario.
-- ============================================================
USE Ventas;
GO

-- Obtener el Id del padre Configuración dentro de Inventario
DECLARE @IdConfigInv INT = (
    SELECT Id FROM Seguridad.Menu
    WHERE ViewModelTarget = 'ConfigInventarioViewModel'
);

-- Insertar si no existe
IF @IdConfigInv IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'SecuenciasDocumentoViewModel')
BEGIN
    -- Obtener el separador padre del ítem ConfigInventarioViewModel
    DECLARE @Padre INT = (
        SELECT ParentId FROM Seguridad.Menu
        WHERE ViewModelTarget = 'ConfigInventarioViewModel'
    );

    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (@Padre, N'Secuencias de Documentos', N'🔢', 'SecuenciasDocumentoViewModel', 'INVENTARIO', 22);

    PRINT 'Menú Secuencias de Documentos insertado.';
END
ELSE
    PRINT 'Menú Secuencias de Documentos ya existe.';
GO

-- Conceder acceso al rol Administrador
INSERT INTO Seguridad.RolMenu (RolId, MenuId)
SELECT r.Id, m.Id
FROM Seguridad.Roles r
CROSS JOIN Seguridad.Menu m
WHERE r.Nombre = 'Administrador'
  AND m.ViewModelTarget = 'SecuenciasDocumentoViewModel'
  AND NOT EXISTS (
      SELECT 1 FROM Seguridad.RolMenu rm
      WHERE rm.RolId = r.Id AND rm.MenuId = m.Id
  );
GO
