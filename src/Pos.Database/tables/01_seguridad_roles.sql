-- =============================================================
-- TABLA: Seguridad.Roles
-- Descripción: Roles del sistema (Administrador, Cajero, etc.)
-- Convención: Esquemas separados por dominio para organización.
-- =============================================================

-- Crear esquemas si no existen
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'Seguridad')
    EXEC('CREATE SCHEMA Seguridad');

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'Inventario')
    EXEC('CREATE SCHEMA Inventario');

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'Ventas')
    EXEC('CREATE SCHEMA Ventas');

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'Caja')
    EXEC('CREATE SCHEMA Caja');

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'Clientes')
    EXEC('CREATE SCHEMA Clientes');
GO

-- -------------------------------------------------------------
CREATE TABLE Seguridad.Roles (
    Id              INT IDENTITY(1,1) NOT NULL,
    Nombre          NVARCHAR(60)      NOT NULL,
    Descripcion     NVARCHAR(200)     NOT NULL DEFAULT '',
    EsRolSistema    BIT               NOT NULL DEFAULT 0,  -- Protege roles críticos
    Activo          BIT               NOT NULL DEFAULT 1,
    FechaCreacion   DATETIME          NOT NULL DEFAULT GETDATE(),
    FechaModificacion DATETIME        NULL,

    CONSTRAINT PK_Roles PRIMARY KEY (Id),
    CONSTRAINT UQ_Roles_Nombre UNIQUE (Nombre)
);
GO

EXEC sys.sp_addextendedproperty
    @name  = N'MS_Description',
    @value = N'Roles del sistema POS. Tabla base para el sistema de permisos.',
    @level0type = N'SCHEMA', @level0name = N'Seguridad',
    @level1type = N'TABLE',  @level1name = N'Roles';
GO
