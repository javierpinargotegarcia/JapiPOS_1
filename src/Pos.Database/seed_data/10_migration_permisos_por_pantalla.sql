-- =============================================================
-- MIGRACIÓN: Permisos por pantalla (MenuId) en vez de por módulo
-- Ejecutar UNA sola vez en BD existente.
-- =============================================================
USE Ventas;
GO

-- 1. Limpiar datos anteriores (eran por módulo, ya no sirven)
DELETE FROM Seguridad.Permisos;
GO

-- 2. Eliminar constraint única y índice anteriores
IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Permisos_RolModulo' AND object_id = OBJECT_ID('Seguridad.Permisos'))
    DROP INDEX IX_Permisos_RolModulo ON Seguridad.Permisos;
GO

IF EXISTS (SELECT 1 FROM sys.key_constraints WHERE name = 'UQ_Permisos_RolModulo' AND parent_object_id = OBJECT_ID('Seguridad.Permisos'))
    ALTER TABLE Seguridad.Permisos DROP CONSTRAINT UQ_Permisos_RolModulo;
GO

-- 3. Agregar columna MenuId
IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID('Seguridad.Permisos') AND name = 'MenuId')
    ALTER TABLE Seguridad.Permisos ADD MenuId INT NOT NULL DEFAULT 0;
GO

-- 4. Quitar el DEFAULT temporal
DECLARE @df NVARCHAR(200) = (
    SELECT dc.name
    FROM sys.default_constraints dc
    JOIN sys.columns c ON dc.parent_object_id = c.object_id AND dc.parent_column_id = c.column_id
    WHERE c.object_id = OBJECT_ID('Seguridad.Permisos') AND c.name = 'MenuId'
);
IF @df IS NOT NULL
    EXEC ('ALTER TABLE Seguridad.Permisos DROP CONSTRAINT ' + @df);
GO

-- 5. Eliminar columna Modulo si existe
IF EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID('Seguridad.Permisos') AND name = 'Modulo')
    ALTER TABLE Seguridad.Permisos DROP COLUMN Modulo;
GO

-- 6. FK hacia Seguridad.Menu
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Permisos_Menu')
    ALTER TABLE Seguridad.Permisos
        ADD CONSTRAINT FK_Permisos_Menu FOREIGN KEY (MenuId) REFERENCES Seguridad.Menu(Id);
GO

-- 7. Nueva constraint única (RolId + MenuId)
IF NOT EXISTS (SELECT 1 FROM sys.key_constraints WHERE name = 'UQ_Permisos_RolMenu')
    ALTER TABLE Seguridad.Permisos
        ADD CONSTRAINT UQ_Permisos_RolMenu UNIQUE (RolId, MenuId);
GO

-- 8. Nuevo índice filtrado
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Permisos_RolMenu' AND object_id = OBJECT_ID('Seguridad.Permisos'))
    CREATE NONCLUSTERED INDEX IX_Permisos_RolMenu
        ON Seguridad.Permisos (RolId, MenuId)
        WHERE Activo = 1;
GO

PRINT 'Migración completada: Seguridad.Permisos ahora es por pantalla (MenuId).';
GO
