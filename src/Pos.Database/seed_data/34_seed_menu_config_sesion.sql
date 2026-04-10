-- =============================================================================
-- Seed 34: S.5 — Menú "Configuración de Sesiones" bajo Seguridad
-- =============================================================================
SET NOCOUNT ON;

DECLARE @GrupoId INT;
SELECT @GrupoId = Id FROM Seguridad.Menu WHERE Titulo = 'Seguridad' AND ParentId IS NULL;

IF @GrupoId IS NULL
BEGIN
    PRINT 'ERROR: Grupo Seguridad no encontrado en el menú.';
    RETURN;
END

IF NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'ConfigSesionViewModel')
BEGIN
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (@GrupoId, 'Config. Sesiones', '🔒', 'ConfigSesionViewModel', 'SEGURIDAD',
            (SELECT ISNULL(MAX(Orden), 0) + 1 FROM Seguridad.Menu WHERE ParentId = @GrupoId));
    PRINT 'Menú Config. Sesiones creado.';
END
ELSE
    PRINT 'Menú Config. Sesiones ya existe.';
GO

IF OBJECT_ID('Sistema.SchemaVersion', 'U') IS NOT NULL
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Sistema.SchemaVersion WHERE Version = '34')
    BEGIN
        INSERT INTO Sistema.SchemaVersion (Version, Descripcion, FechaAplicado, AplicadoPor)
        VALUES ('34', 'S.5 Menú Configuración de Sesiones', GETDATE(), SYSTEM_USER);
        PRINT 'Versión 34 registrada.';
    END
END
GO
