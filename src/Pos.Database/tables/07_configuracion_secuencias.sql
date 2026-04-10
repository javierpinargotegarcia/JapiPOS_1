-- ============================================================
-- ESQUEMA + TABLA: Configuracion.SecuenciasDocumento
-- Centraliza los consecutivos de todos los documentos del sistema.
-- ============================================================
USE Ventas;
GO

-- Crear schema Configuracion si no existe
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'Configuracion')
    EXEC('CREATE SCHEMA Configuracion');
GO

-- Tabla de secuencias
IF OBJECT_ID('Configuracion.SecuenciasDocumento', 'U') IS NULL
BEGIN
    CREATE TABLE Configuracion.SecuenciasDocumento (
        Id                INT           IDENTITY(1,1) NOT NULL,
        TipoDocumento     NVARCHAR(10)  NOT NULL,
        Descripcion       NVARCHAR(100) NOT NULL,
        Prefijo           NVARCHAR(10)  NOT NULL,
        Longitud          INT           NOT NULL CONSTRAINT DF_Seq_Longitud  DEFAULT 6,
        ValorActual       INT           NOT NULL CONSTRAINT DF_Seq_Valor     DEFAULT 0,
        Activo            BIT           NOT NULL CONSTRAINT DF_Seq_Activo    DEFAULT 1,
        FechaModificacion DATETIME      NOT NULL CONSTRAINT DF_Seq_FechaMod  DEFAULT GETDATE(),
        CONSTRAINT PK_SecuenciasDocumento PRIMARY KEY (Id),
        CONSTRAINT UQ_SecuenciasDocumento_Tipo UNIQUE (TipoDocumento),
        CONSTRAINT CK_SecuenciasDocumento_Longitud CHECK (Longitud BETWEEN 1 AND 10),
        CONSTRAINT CK_SecuenciasDocumento_Valor   CHECK (ValorActual >= 0)
    );
END
GO
