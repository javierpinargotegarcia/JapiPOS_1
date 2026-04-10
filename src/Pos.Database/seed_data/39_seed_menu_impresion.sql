-- =============================================================================
-- Seed 39: Menú — Módulo de Configuración de Impresión
-- Grupo: Sistema (nuevo grupo raíz si no existe)
-- =============================================================================
SET NOCOUNT ON;
USE Ventas;
GO

-- ─── Crear grupo "Sistema" si no existe ──────────────────────────────────────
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
ELSE PRINT 'Grupo Sistema ya existe.';
GO

-- ─── Ítem: Configuración de Impresión ────────────────────────────────────────
DECLARE @GrupoSistema INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Sistema' AND ParentId IS NULL);

IF NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'ConfigImpresionViewModel')
BEGIN
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (@GrupoSistema, 'Config. Impresión', '🖨️', 'ConfigImpresionViewModel', 'SISTEMA',
            (SELECT ISNULL(MAX(Orden), 0) + 1 FROM Seguridad.Menu WHERE ParentId = @GrupoSistema));
    PRINT 'Menú Config. Impresión creado.';
END
ELSE PRINT 'Menú Config. Impresión ya existe.';
GO

-- ─── Permisos: Administrador y Supervisor ────────────────────────────────────
DECLARE @RolAdmin INT = (SELECT Id FROM Seguridad.Roles WHERE Nombre = 'Administrador');
DECLARE @RolSup   INT = (SELECT Id FROM Seguridad.Roles WHERE Nombre = 'Supervisor');
DECLARE @MId      INT = (SELECT Id FROM Seguridad.Menu WHERE ViewModelTarget = 'ConfigImpresionViewModel');

IF @MId IS NOT NULL AND @RolAdmin IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.RolMenu WHERE RolId = @RolAdmin AND MenuId = @MId)
    INSERT INTO Seguridad.RolMenu (RolId, MenuId) VALUES (@RolAdmin, @MId);

IF @MId IS NOT NULL AND @RolSup IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.RolMenu WHERE RolId = @RolSup AND MenuId = @MId)
    INSERT INTO Seguridad.RolMenu (RolId, MenuId) VALUES (@RolSup, @MId);
GO

-- SchemaVersion
IF OBJECT_ID('Sistema.SchemaVersion', 'U') IS NOT NULL
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Sistema.SchemaVersion WHERE Version = '39')
        INSERT INTO Sistema.SchemaVersion (Version, Descripcion, FechaAplicado, AplicadoPor)
        VALUES ('39', 'Menú Configuración de Impresión bajo grupo Sistema', GETDATE(), SYSTEM_USER);
END
GO
