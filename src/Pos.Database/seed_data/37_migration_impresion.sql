-- =============================================================================
-- Migration 37: Módulo de Configuración de Impresión
-- Esquema: Impresion
-- Tablas: TipoDocumento, Plantilla, ConfigTerminal
-- =============================================================================
SET NOCOUNT ON;
USE Ventas;
GO

-- ─────────────────────────────────────────────────────────────────────────────
-- Schema
-- ─────────────────────────────────────────────────────────────────────────────
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'Impresion')
    EXEC('CREATE SCHEMA Impresion');
GO

-- ─────────────────────────────────────────────────────────────────────────────
-- Tabla: Impresion.TipoDocumento
-- Catálogo de tipos de documento que el sistema puede imprimir
-- ─────────────────────────────────────────────────────────────────────────────
IF NOT EXISTS (SELECT 1 FROM sys.tables t
               JOIN sys.schemas s ON t.schema_id = s.schema_id
               WHERE s.name='Impresion' AND t.name='TipoDocumento')
BEGIN
    CREATE TABLE Impresion.TipoDocumento (
        Codigo      NVARCHAR(30)  NOT NULL CONSTRAINT PK_ImpresionTipoDoc PRIMARY KEY,
        Descripcion NVARCHAR(100) NOT NULL,
        -- JSON array de variables disponibles p.ej. ["Numero","Fecha","NombreCliente"]
        Variables   NVARCHAR(MAX) NULL,
        Activo      BIT           NOT NULL CONSTRAINT DF_ImpresionTipoDoc_Activo DEFAULT 1
    );
    PRINT 'Tabla Impresion.TipoDocumento creada.';
END
ELSE PRINT 'Impresion.TipoDocumento ya existe.';
GO

-- ─────────────────────────────────────────────────────────────────────────────
-- Tabla: Impresion.Plantilla
-- Plantillas HTML almacenadas en BD con variables {{Nombre}}
-- TipoImpresora: POS_80MM | POS_58MM | A4 | A5
-- TamanoPapelMm: 80 | 58 | 210 | 148
-- ─────────────────────────────────────────────────────────────────────────────
IF NOT EXISTS (SELECT 1 FROM sys.tables t
               JOIN sys.schemas s ON t.schema_id = s.schema_id
               WHERE s.name='Impresion' AND t.name='Plantilla')
BEGIN
    CREATE TABLE Impresion.Plantilla (
        Id                INT           NOT NULL IDENTITY(1,1)
                          CONSTRAINT PK_ImpresionPlantilla PRIMARY KEY,
        Nombre            NVARCHAR(100) NOT NULL,
        TipoDocumento     NVARCHAR(30)  NOT NULL
                          CONSTRAINT FK_Plantilla_TipoDoc
                          REFERENCES Impresion.TipoDocumento(Codigo),
        TipoImpresora     NVARCHAR(20)  NOT NULL,   -- POS_80MM, POS_58MM, A4, A5
        TamanoPapelMm     INT           NOT NULL,   -- 80, 58, 210, 148
        ContenidoHtml     NVARCHAR(MAX) NOT NULL,
        EsPredeterminada  BIT           NOT NULL CONSTRAINT DF_Plantilla_Pred DEFAULT 0,
        IncluirLogo       BIT           NOT NULL CONSTRAINT DF_Plantilla_Logo DEFAULT 1,
        OrientacionH      BIT           NOT NULL CONSTRAINT DF_Plantilla_Hor  DEFAULT 0,  -- 0=vertical
        Activo            BIT           NOT NULL CONSTRAINT DF_Plantilla_Act  DEFAULT 1,
        FechaCreacion     DATETIME2     NOT NULL CONSTRAINT DF_Plantilla_FC   DEFAULT GETDATE(),
        FechaModificacion DATETIME2     NULL,
        CreadoPor         NVARCHAR(100) NULL
    );
    PRINT 'Tabla Impresion.Plantilla creada.';
END
ELSE PRINT 'Impresion.Plantilla ya existe.';
GO

-- ─────────────────────────────────────────────────────────────────────────────
-- Tabla: Impresion.ConfigTerminal
-- Asignación de plantilla por terminal y tipo de documento.
-- TerminalId NULL = configuración global (fallback)
-- ─────────────────────────────────────────────────────────────────────────────
IF NOT EXISTS (SELECT 1 FROM sys.tables t
               JOIN sys.schemas s ON t.schema_id = s.schema_id
               WHERE s.name='Impresion' AND t.name='ConfigTerminal')
BEGIN
    CREATE TABLE Impresion.ConfigTerminal (
        Id            INT          NOT NULL IDENTITY(1,1)
                      CONSTRAINT PK_ImpresionConfig PRIMARY KEY,
        TerminalId    INT          NULL,    -- NULL = global
        TipoDocumento NVARCHAR(30) NOT NULL
                      CONSTRAINT FK_Config_TipoDoc
                      REFERENCES Impresion.TipoDocumento(Codigo),
        PlantillaId   INT          NOT NULL
                      CONSTRAINT FK_Config_Plantilla
                      REFERENCES Impresion.Plantilla(Id),
        ImprimirAuto  BIT          NOT NULL CONSTRAINT DF_Config_Auto  DEFAULT 0,
        Copias        TINYINT      NOT NULL CONSTRAINT DF_Config_Copias DEFAULT 1,
        CONSTRAINT UQ_Config_Terminal_Doc
            UNIQUE (TerminalId, TipoDocumento)
    );
    -- Index para búsqueda efectiva por terminal + tipo doc
    CREATE INDEX IX_Config_TipoDoc ON Impresion.ConfigTerminal (TipoDocumento, TerminalId);
    PRINT 'Tabla Impresion.ConfigTerminal creada.';
END
ELSE PRINT 'Impresion.ConfigTerminal ya existe.';
GO

-- ─────────────────────────────────────────────────────────────────────────────
-- SchemaVersion
-- ─────────────────────────────────────────────────────────────────────────────
IF OBJECT_ID('Sistema.SchemaVersion', 'U') IS NOT NULL
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Sistema.SchemaVersion WHERE Version = '37')
    BEGIN
        INSERT INTO Sistema.SchemaVersion (Version, Descripcion, FechaAplicado, AplicadoPor)
        VALUES ('37', 'Módulo Impresión: schema + tablas TipoDocumento, Plantilla, ConfigTerminal',
                GETDATE(), SYSTEM_USER);
        PRINT 'Versión 37 registrada.';
    END
END
GO
