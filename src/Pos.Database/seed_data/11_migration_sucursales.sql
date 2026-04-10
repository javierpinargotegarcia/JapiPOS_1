-- =============================================================
-- MIGRACIÓN: Tabla Ventas.Sucursales + SucursalId en Facturas
-- Ejecutar UNA sola vez en BD existente.
-- =============================================================
USE Ventas;
GO

-- 1. Crear tabla Ventas.Sucursales
IF OBJECT_ID('Ventas.Sucursales', 'U') IS NULL
BEGIN
    CREATE TABLE Ventas.Sucursales (
        Id                    INT IDENTITY(1,1) NOT NULL,
        Nombre                NVARCHAR(100)     NOT NULL,   -- Ej: "Matriz", "Sucursal Norte"
        RUC                   NVARCHAR(13)      NOT NULL,   -- RUC del emisor (13 dígitos)
        RazonSocial           NVARCHAR(300)     NOT NULL,   -- Razón social legal
        NombreComercial       NVARCHAR(300)     NULL,       -- Nombre comercial (opcional)
        Direccion             NVARCHAR(400)     NOT NULL,
        Telefono              NVARCHAR(30)      NULL,
        CodigoEstablecimiento NVARCHAR(3)       NOT NULL DEFAULT '001',  -- 001-XXX-000000000
        PuntoEmision          NVARCHAR(3)       NOT NULL DEFAULT '001',  -- XXX-001-000000000
        EsPrincipal           BIT               NOT NULL DEFAULT 0,
        Activo                BIT               NOT NULL DEFAULT 1,
        FechaCreacion         DATETIME          NOT NULL DEFAULT GETDATE(),
        FechaModificacion     DATETIME          NULL,

        CONSTRAINT PK_Sucursales PRIMARY KEY (Id),
        CONSTRAINT UQ_Sucursales_EstabEmision UNIQUE (CodigoEstablecimiento, PuntoEmision)
    );
    PRINT 'Tabla Ventas.Sucursales creada.';
END
ELSE
    PRINT 'Tabla Ventas.Sucursales ya existe.';
GO

-- 2. Agregar SucursalId a Ventas.Facturas (nullable para compatibilidad)
IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID('Ventas.Facturas') AND name = 'SucursalId')
BEGIN
    ALTER TABLE Ventas.Facturas ADD SucursalId INT NULL;
    ALTER TABLE Ventas.Facturas ADD CONSTRAINT FK_Facturas_Sucursales
        FOREIGN KEY (SucursalId) REFERENCES Ventas.Sucursales(Id);
    PRINT 'Columna SucursalId agregada a Ventas.Facturas.';
END
ELSE
    PRINT 'Columna SucursalId ya existe.';
GO

PRINT 'Migración Sucursales completada.';
GO
