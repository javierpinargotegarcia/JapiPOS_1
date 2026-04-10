-- ============================================================
-- TABLA: Seguridad.UsuarioLocales
-- Asigna a cada cajero su sucursal, bodega y terminal fija.
-- NULL en SucursalId / BodegaId / TerminalId = sin restricción.
-- ============================================================
USE Ventas;
GO

IF OBJECT_ID('Seguridad.UsuarioLocales', 'U') IS NULL
BEGIN
    CREATE TABLE Seguridad.UsuarioLocales (
        UsuarioId         INT      NOT NULL,
        SucursalId        INT      NULL,
        BodegaId          INT      NULL,
        TerminalId        INT      NULL,
        Activo            BIT      NOT NULL CONSTRAINT DF_UL_Activo DEFAULT 1,
        FechaModificacion DATETIME NOT NULL CONSTRAINT DF_UL_FechaMod DEFAULT GETDATE(),
        CONSTRAINT PK_UsuarioLocales    PRIMARY KEY (UsuarioId),
        CONSTRAINT FK_UL_Usuario        FOREIGN KEY (UsuarioId)  REFERENCES Seguridad.Usuarios(Id),
        CONSTRAINT FK_UL_Sucursal       FOREIGN KEY (SucursalId) REFERENCES Ventas.Sucursales(Id),
        CONSTRAINT FK_UL_Bodega         FOREIGN KEY (BodegaId)   REFERENCES Inventario.Bodegas(Id),
        CONSTRAINT FK_UL_Terminal       FOREIGN KEY (TerminalId)  REFERENCES Ventas.TerminalPOS(Id)
    );
END
GO
