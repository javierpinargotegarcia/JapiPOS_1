-- =============================================================================
-- Seed 36: A.5 — Menú "Config. Contable" bajo Contabilidad
-- =============================================================================
SET NOCOUNT ON;
USE Ventas;
GO

DECLARE @GrupoId INT;
SELECT @GrupoId = Id
FROM Seguridad.Menu
WHERE Titulo = 'Contabilidad' AND ParentId IS NULL;

IF @GrupoId IS NULL
BEGIN
    PRINT 'ERROR: Grupo Contabilidad no encontrado en el menú.';
    RETURN;
END

IF NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'ConfigContableGlobalViewModel')
BEGIN
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (@GrupoId, 'Config. Contable - Ecuador', '🏦', 'ConfigContableGlobalViewModel', 'CONTABILIDAD',
            (SELECT ISNULL(MAX(Orden), 0) + 1 FROM Seguridad.Menu WHERE ParentId = @GrupoId));
    PRINT 'Menú Config. Contable - Ecuador creado.';
END
ELSE
BEGIN
    UPDATE Seguridad.Menu
    SET Titulo = N'Config. Contable - Ecuador'
    WHERE ViewModelTarget = 'ConfigContableGlobalViewModel' AND Titulo = N'Config. Contable';
    PRINT 'Menú Config. Contable - Ecuador ya existe.';
END
GO

IF OBJECT_ID('Sistema.SchemaVersion', 'U') IS NOT NULL
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Sistema.SchemaVersion WHERE Version = '36')
    BEGIN
        INSERT INTO Sistema.SchemaVersion (Version, Descripcion, FechaAplicado, AplicadoPor)
        VALUES ('36', 'A.5 Menú Configuración Contable Unificada', GETDATE(), SYSTEM_USER);
        PRINT 'Versión 36 registrada.';
    END
END
GO
