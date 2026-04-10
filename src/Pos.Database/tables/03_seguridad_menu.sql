-- =============================================================
-- TABLAS: Seguridad.Menu y Seguridad.RolMenu
-- Descripción: Menú dinámico que se construye desde la BD.
-- DECISIÓN:
--   Menu → define los ítems disponibles en el sistema.
--   RolMenu → define qué ítems puede ver cada rol.
--   Esta separación permite activar/desactivar módulos por rol
--   sin tocar código fuente.
-- =============================================================

-- Ítems de menú (catálogo maestro de módulos del sistema)
CREATE TABLE Seguridad.Menu (
    Id              INT IDENTITY(1,1) NOT NULL,
    ParentId        INT               NULL,           -- NULL = ítem raíz
    Titulo          NVARCHAR(80)      NOT NULL,
    Icono           NVARCHAR(50)      NOT NULL DEFAULT '',
    ViewModelTarget NVARCHAR(100)     NOT NULL DEFAULT '',  -- Ej: "ProductosViewModel"
    ModuloCodigo    NVARCHAR(50)      NOT NULL DEFAULT '',  -- Ej: "INVENTARIO"
    Orden           INT               NOT NULL DEFAULT 0,
    Activo          BIT               NOT NULL DEFAULT 1,
    FechaCreacion   DATETIME          NOT NULL DEFAULT GETDATE(),

    CONSTRAINT PK_Menu PRIMARY KEY (Id),
    CONSTRAINT FK_Menu_Menu_Parent FOREIGN KEY (ParentId)
        REFERENCES Seguridad.Menu(Id)
);
GO

-- Asignación de ítems de menú por rol
CREATE TABLE Seguridad.RolMenu (
    Id          INT IDENTITY(1,1) NOT NULL,
    RolId       INT               NOT NULL,
    MenuId      INT               NOT NULL,
    Activo      BIT               NOT NULL DEFAULT 1,

    CONSTRAINT PK_RolMenu PRIMARY KEY (Id),
    CONSTRAINT UQ_RolMenu UNIQUE (RolId, MenuId),
    CONSTRAINT FK_RolMenu_Roles FOREIGN KEY (RolId)
        REFERENCES Seguridad.Roles(Id),
    CONSTRAINT FK_RolMenu_Menu  FOREIGN KEY (MenuId)
        REFERENCES Seguridad.Menu(Id)
);
GO

-- =============================================================
-- TABLA: Seguridad.Permisos
-- Permisos granulares por rol y módulo (leer, crear, editar, eliminar, exportar)
-- =============================================================
CREATE TABLE Seguridad.Permisos (
    Id              INT IDENTITY(1,1) NOT NULL,
    RolId           INT               NOT NULL,
    Modulo          NVARCHAR(50)      NOT NULL,  -- Ej: "INVENTARIO", "VENTAS"
    PuedeLeer       BIT               NOT NULL DEFAULT 0,
    PuedeCrear      BIT               NOT NULL DEFAULT 0,
    PuedeEditar     BIT               NOT NULL DEFAULT 0,
    PuedeEliminar   BIT               NOT NULL DEFAULT 0,
    PuedeExportar   BIT               NOT NULL DEFAULT 0,
    Activo          BIT               NOT NULL DEFAULT 1,
    FechaCreacion   DATETIME          NOT NULL DEFAULT GETDATE(),

    CONSTRAINT PK_Permisos PRIMARY KEY (Id),
    CONSTRAINT UQ_Permisos_RolModulo UNIQUE (RolId, Modulo),
    CONSTRAINT FK_Permisos_Roles FOREIGN KEY (RolId)
        REFERENCES Seguridad.Roles(Id)
);
GO

CREATE NONCLUSTERED INDEX IX_Permisos_RolModulo
    ON Seguridad.Permisos (RolId, Modulo)
    WHERE Activo = 1;
GO
