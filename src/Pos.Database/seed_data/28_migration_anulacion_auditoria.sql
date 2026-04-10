-- ============================================================
-- Migración 28: Auditoría de anulación en Ventas.Facturas
-- S.3: Campos dedicados para MotivoAnulacion, AnuladoPorId,
--      FechaAnulacion y FechaModificacion (en lugar de
--      concatenar en Observacion).
-- ============================================================
USE Ventas;
GO

-- FechaModificacion (requerido por sp_Factura_Anular y sp_Factura_CambiarEstado)
IF NOT EXISTS (
    SELECT 1 FROM sys.columns
    WHERE object_id = OBJECT_ID('Ventas.Facturas') AND name = 'FechaModificacion'
)
    ALTER TABLE Ventas.Facturas
    ADD FechaModificacion DATETIME NULL;
GO

-- MotivoAnulacion: razón de negocio registrada al anular
IF NOT EXISTS (
    SELECT 1 FROM sys.columns
    WHERE object_id = OBJECT_ID('Ventas.Facturas') AND name = 'MotivoAnulacion'
)
    ALTER TABLE Ventas.Facturas
    ADD MotivoAnulacion NVARCHAR(200) NULL;
GO

-- AnuladoPorId: usuario que ejecutó la anulación
IF NOT EXISTS (
    SELECT 1 FROM sys.columns
    WHERE object_id = OBJECT_ID('Ventas.Facturas') AND name = 'AnuladoPorId'
)
BEGIN
    ALTER TABLE Ventas.Facturas
    ADD AnuladoPorId INT NULL
        CONSTRAINT FK_Facturas_AnuladoPor FOREIGN KEY REFERENCES Seguridad.Usuarios(Id);
END;
GO

-- FechaAnulacion: timestamp exacto de la anulación
IF NOT EXISTS (
    SELECT 1 FROM sys.columns
    WHERE object_id = OBJECT_ID('Ventas.Facturas') AND name = 'FechaAnulacion'
)
    ALTER TABLE Ventas.Facturas
    ADD FechaAnulacion DATETIME NULL;
GO
