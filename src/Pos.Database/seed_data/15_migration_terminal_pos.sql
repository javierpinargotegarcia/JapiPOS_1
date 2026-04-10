-- =============================================================
-- MIGRACIÓN 15: Terminal POS
-- Crea Ventas.TerminalPOS y agrega TerminalPOSId / SucursalId
-- a Caja.SesionesCaja.
-- Requiere: migración 11 (Sucursales) y 14 (Bodegas con SucursalId)
-- =============================================================
USE Ventas;
GO

-- =============================================================
-- Tabla Ventas.TerminalPOS
-- =============================================================
IF NOT EXISTS (
    SELECT 1 FROM INFORMATION_SCHEMA.TABLES
    WHERE TABLE_SCHEMA = 'Ventas' AND TABLE_NAME = 'TerminalPOS'
)
BEGIN
    CREATE TABLE Ventas.TerminalPOS (
        Id            INT           IDENTITY(1,1) PRIMARY KEY,
        Nombre        NVARCHAR(100) NOT NULL,
        SucursalId    INT           NOT NULL,
        BodegaId      INT           NOT NULL,
        Descripcion   NVARCHAR(300) NULL,
        Activa        BIT           NOT NULL DEFAULT 1,
        Activo        BIT           NOT NULL DEFAULT 1,
        FechaCreacion DATETIME      NOT NULL DEFAULT GETDATE(),
        CONSTRAINT FK_TerminalPOS_Sucursal FOREIGN KEY (SucursalId) REFERENCES Ventas.Sucursales(Id),
        CONSTRAINT FK_TerminalPOS_Bodega   FOREIGN KEY (BodegaId)   REFERENCES Inventario.Bodegas(Id)
    );
    PRINT 'Tabla Ventas.TerminalPOS creada.';
END
ELSE
    PRINT 'Tabla Ventas.TerminalPOS ya existe.';
GO

-- =============================================================
-- Columna TerminalPOSId en Caja.SesionesCaja
-- =============================================================
IF NOT EXISTS (
    SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = 'Caja' AND TABLE_NAME = 'SesionesCaja' AND COLUMN_NAME = 'TerminalPOSId'
)
BEGIN
    ALTER TABLE Caja.SesionesCaja
        ADD TerminalPOSId INT NULL
            CONSTRAINT FK_SesionesCaja_TerminalPOS
            REFERENCES Ventas.TerminalPOS(Id);
    PRINT 'Columna TerminalPOSId agregada a Caja.SesionesCaja.';
END
ELSE
    PRINT 'Columna TerminalPOSId ya existe.';
GO

-- =============================================================
-- Columna SucursalId en Caja.SesionesCaja
-- =============================================================
IF NOT EXISTS (
    SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = 'Caja' AND TABLE_NAME = 'SesionesCaja' AND COLUMN_NAME = 'SucursalId'
)
BEGIN
    ALTER TABLE Caja.SesionesCaja
        ADD SucursalId INT NULL
            CONSTRAINT FK_SesionesCaja_Sucursal
            REFERENCES Ventas.Sucursales(Id);
    PRINT 'Columna SucursalId agregada a Caja.SesionesCaja.';
END
ELSE
    PRINT 'Columna SucursalId ya existe.';
GO

PRINT 'Migración 15 (TerminalPOS) completada.';
GO
