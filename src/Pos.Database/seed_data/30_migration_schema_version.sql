-- =============================================================================
-- MIGRACIÓN 30 — D.3: Sistema de Versionado de Esquema de Base de Datos
-- 
-- PROPÓSITO:
--   1. Crea la tabla de control Sistema.SchemaVersion
--   2. Registra retroactivamente todas las migraciones 01-29 ya aplicadas
--   3. A partir de esta migración, TODOS los scripts nuevos deben usar el patrón:
--
--      IF NOT EXISTS (SELECT 1 FROM Sistema.SchemaVersion WHERE Version = 'XX')
--      BEGIN
--          -- código del migration
--          INSERT INTO Sistema.SchemaVersion 
--              VALUES ('XX', 'Descripción', GETDATE(), SYSTEM_USER);
--      END
--
-- EJECUCIÓN: Idempotente — se puede ejecutar múltiples veces sin efectos secundarios
-- =============================================================================
USE Ventas;
GO

-- ── 1. Crear esquema Sistema si no existe ─────────────────────────────────────
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'Sistema')
    EXEC('CREATE SCHEMA Sistema');
GO

-- ── 2. Crear tabla SchemaVersion si no existe ─────────────────────────────────
IF NOT EXISTS (SELECT 1 FROM INFORMATION_SCHEMA.TABLES
               WHERE TABLE_SCHEMA = 'Sistema' AND TABLE_NAME = 'SchemaVersion')
BEGIN
    CREATE TABLE Sistema.SchemaVersion (
        Version       VARCHAR(20)    NOT NULL,
        Descripcion   NVARCHAR(500)  NOT NULL,
        FechaAplicado DATETIME       NOT NULL DEFAULT GETDATE(),
        AplicadoPor   VARCHAR(100)   NOT NULL DEFAULT SYSTEM_USER,
        CONSTRAINT PK_SchemaVersion PRIMARY KEY (Version)
    );

    PRINT '✔ Tabla Sistema.SchemaVersion creada.';
END
ELSE
BEGIN
    PRINT '  Tabla Sistema.SchemaVersion ya existe — omitiendo creación.';
END
GO

-- ── 3. Registrar historial de migraciones previas ────────────────────────────
-- Cada INSERT usa IF NOT EXISTS para ser idempotente

INSERT INTO Sistema.SchemaVersion (Version, Descripcion, FechaAplicado, AplicadoPor)
SELECT v, d, GETDATE(), 'RETROACTIVO'
FROM (VALUES
    ('01', 'Datos iniciales seguridad: roles, usuarios, menú base'),
    ('02', 'Ejemplo nuevo módulo — plantilla'),
    ('03', 'Menú módulo Compras'),
    ('04', 'Menú informes por módulo'),
    ('05', 'Menú configuración por módulo'),
    ('07', 'Menú módulo Ventas'),
    ('08', 'Fix menú historial Ventas'),
    ('09', 'Menú módulo Seguridad'),
    ('10', 'Migración permisos por pantalla'),
    ('11', 'Migración sucursales'),
    ('12', 'Seed ventas, sucursales y menú'),
    ('13a','Migración SRI electrónica'),
    ('13b','Seed secuencias de documento'),
    ('14a','Migración stock por bodega'),
    ('14b','Seed menú secuencias'),
    ('15a','Migración terminal POS'),
    ('15b','Seed menú usuario-locales'),
    ('16', 'Seed menú terminal POS'),
    ('17', 'Seed menú informe productos'),
    ('18', 'Seed menú cierres de caja'),
    ('19', 'Seed menú inicio/dashboard'),
    ('20', 'Seed menú devoluciones y contabilidad'),
    ('21', 'Seed actualizaciones de menú'),
    ('22', 'Seed menú caja'),
    ('23', 'Seed fix restricciones plan de cuentas'),
    ('24', 'Seed secuencias de documento (docnumero)'),
    ('25a','Migración tabla AuditoriaAccion'),
    ('25b','Seed menú rubros contabilidad'),
    ('26a','Seed menú auditoría del sistema'),
    ('26b','Seed menú configuración contable'),
    ('27a','Seed menú informes contables'),
    ('27b','Seed menú visor de logs'),
    ('28', 'Migración anulación y auditoría'),
    ('29', 'Seed rubro compra')
) AS src(v, d)
WHERE NOT EXISTS (
    SELECT 1 FROM Sistema.SchemaVersion sv WHERE sv.Version = src.v
);

DECLARE @total INT = (SELECT COUNT(*) FROM Sistema.SchemaVersion);
PRINT CONCAT('✔ Historial retroactivo registrado. Total versiones: ', @total);
GO

-- ── 4. Registrar esta misma migración ─────────────────────────────────────────
IF NOT EXISTS (SELECT 1 FROM Sistema.SchemaVersion WHERE Version = '30')
    INSERT INTO Sistema.SchemaVersion (Version, Descripcion)
    VALUES ('30', 'D.3 — Creación tabla SchemaVersion + registro histórico retroactivo');

PRINT '✔ Migración 30 completada.';
GO
