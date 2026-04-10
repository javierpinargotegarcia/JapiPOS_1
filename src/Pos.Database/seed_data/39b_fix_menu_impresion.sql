-- =============================================================================
-- Fix: Corregir menú Config. Impresión — asignar al grupo Sistema correcto
-- Ejecutar si "Config. Impresión" no aparece en el menú de la aplicación
-- =============================================================================
SET NOCOUNT ON;
USE Ventas;
GO

-- 1. Asegurar que el grupo "Sistema" existe con datos correctos
DECLARE @GrupoSistema INT;
SELECT @GrupoSistema = Id FROM Seguridad.Menu WHERE Titulo = 'Sistema' AND ParentId IS NULL;

IF @GrupoSistema IS NULL
BEGIN
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (NULL, 'Sistema', '⚙️', '', 'SISTEMA',
            (SELECT ISNULL(MAX(Orden), 0) + 1 FROM Seguridad.Menu WHERE ParentId IS NULL));
    SET @GrupoSistema = SCOPE_IDENTITY();
    PRINT 'Grupo Sistema creado.';
END
ELSE PRINT 'Grupo Sistema ya existe (Id=' + CAST(@GrupoSistema AS NVARCHAR) + ').';

-- 2. Vincular el ítem al grupo (puede estar huérfano o con ParentId incorrecto)
UPDATE Seguridad.Menu
SET ParentId = @GrupoSistema
WHERE ViewModelTarget = 'ConfigImpresionViewModel';

IF @@ROWCOUNT > 0
    PRINT 'Config. Impresión vinculado al grupo Sistema.';
ELSE
BEGIN
    -- No existe aún, insertarlo
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (@GrupoSistema, 'Config. Impresión', '🖨️', 'ConfigImpresionViewModel', 'SISTEMA',
            (SELECT ISNULL(MAX(Orden), 0) + 1 FROM Seguridad.Menu WHERE ParentId = @GrupoSistema));
    PRINT 'Config. Impresión insertado en grupo Sistema.';
END
GO

-- 3. Asegurar permisos para Administrador y Supervisor
DECLARE @RolAdmin INT = (SELECT Id FROM Seguridad.Roles WHERE Nombre = 'Administrador');
DECLARE @RolSup   INT = (SELECT Id FROM Seguridad.Roles WHERE Nombre = 'Supervisor');
DECLARE @MId      INT = (SELECT Id FROM Seguridad.Menu WHERE ViewModelTarget = 'ConfigImpresionViewModel');

IF @MId IS NOT NULL AND @RolAdmin IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.RolMenu WHERE RolId = @RolAdmin AND MenuId = @MId)
BEGIN
    INSERT INTO Seguridad.RolMenu (RolId, MenuId) VALUES (@RolAdmin, @MId);
    PRINT 'Permiso Administrador asignado.';
END

IF @MId IS NOT NULL AND @RolSup IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.RolMenu WHERE RolId = @RolSup AND MenuId = @MId)
BEGIN
    INSERT INTO Seguridad.RolMenu (RolId, MenuId) VALUES (@RolSup, @MId);
    PRINT 'Permiso Supervisor asignado.';
END
GO
