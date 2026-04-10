-- =============================================================================
-- Stored Procedures: Módulo Impresión
-- Archivo: sp_Impresion_CRUD.sql
-- NOTA: Ejecutar 37_migration_impresion.sql primero para crear las tablas.
-- =============================================================================
SET NOCOUNT ON;
USE Ventas;
GO

-- Garantizar que el schema existe antes de crear los SPs
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'Impresion')
    EXEC('CREATE SCHEMA Impresion');
GO

-- ─────────────────────────────────────────────────────────────────────────────
-- sp_Plantilla_GetAll
-- Lista plantillas (sin ContenidoHtml) filtrado opcional por TipoDocumento
-- ─────────────────────────────────────────────────────────────────────────────
IF OBJECT_ID('Impresion.sp_Plantilla_GetAll', 'P') IS NOT NULL
    DROP PROCEDURE Impresion.sp_Plantilla_GetAll;
GO

CREATE PROCEDURE Impresion.sp_Plantilla_GetAll
    @TipoDocumento NVARCHAR(30) = NULL,
    @SoloActivas   BIT          = 0
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        p.Id,
        p.Nombre,
        p.TipoDocumento,
        td.Descripcion  AS TipoDocumentoDesc,
        p.TipoImpresora,
        p.TamanoPapelMm,
        N''             AS ContenidoHtml,   -- no cargamos HTML en el listado
        p.EsPredeterminada,
        p.IncluirLogo,
        p.OrientacionH,
        p.Activo,
        p.FechaCreacion,
        p.FechaModificacion,
        p.CreadoPor
    FROM Impresion.Plantilla p
    JOIN Impresion.TipoDocumento td ON td.Codigo = p.TipoDocumento
    WHERE (@TipoDocumento IS NULL OR p.TipoDocumento = @TipoDocumento)
      AND (@SoloActivas = 0    OR  p.Activo = 1)
    ORDER BY p.TipoDocumento, p.EsPredeterminada DESC, p.Nombre;
END
GO

-- ─────────────────────────────────────────────────────────────────────────────
-- sp_Plantilla_GetById
-- Devuelve registro completo incluyendo ContenidoHtml
-- ─────────────────────────────────────────────────────────────────────────────
IF OBJECT_ID('Impresion.sp_Plantilla_GetById', 'P') IS NOT NULL
    DROP PROCEDURE Impresion.sp_Plantilla_GetById;
GO

CREATE PROCEDURE Impresion.sp_Plantilla_GetById
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        p.Id,
        p.Nombre,
        p.TipoDocumento,
        td.Descripcion AS TipoDocumentoDesc,
        p.TipoImpresora,
        p.TamanoPapelMm,
        p.ContenidoHtml,
        p.EsPredeterminada,
        p.IncluirLogo,
        p.OrientacionH,
        p.Activo,
        p.FechaCreacion,
        p.FechaModificacion,
        p.CreadoPor
    FROM Impresion.Plantilla p
    JOIN Impresion.TipoDocumento td ON td.Codigo = p.TipoDocumento
    WHERE p.Id = @Id;
END
GO

-- ─────────────────────────────────────────────────────────────────────────────
-- sp_Plantilla_Insert
-- Crea nueva plantilla. Retorna nuevo Id.
-- ─────────────────────────────────────────────────────────────────────────────
IF OBJECT_ID('Impresion.sp_Plantilla_Insert', 'P') IS NOT NULL
    DROP PROCEDURE Impresion.sp_Plantilla_Insert;
GO

CREATE PROCEDURE Impresion.sp_Plantilla_Insert
    @Nombre           NVARCHAR(100),
    @TipoDocumento    NVARCHAR(30),
    @TipoImpresora    NVARCHAR(20),
    @TamanoPapelMm    INT,
    @ContenidoHtml    NVARCHAR(MAX),
    @EsPredeterminada BIT          = 0,
    @IncluirLogo      BIT          = 1,
    @OrientacionH     BIT          = 0,
    @CreadoPor        NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    -- Si se marca como predeterminada, quitar la anterior del mismo tipo
    IF @EsPredeterminada = 1
        UPDATE Impresion.Plantilla
        SET EsPredeterminada = 0
        WHERE TipoDocumento = @TipoDocumento;

    INSERT INTO Impresion.Plantilla
        (Nombre, TipoDocumento, TipoImpresora, TamanoPapelMm, ContenidoHtml,
         EsPredeterminada, IncluirLogo, OrientacionH, Activo, CreadoPor)
    VALUES
        (@Nombre, @TipoDocumento, @TipoImpresora, @TamanoPapelMm, @ContenidoHtml,
         @EsPredeterminada, @IncluirLogo, @OrientacionH, 1, @CreadoPor);

    SELECT CAST(SCOPE_IDENTITY() AS INT) AS NuevoId;
END
GO

-- ─────────────────────────────────────────────────────────────────────────────
-- sp_Plantilla_Update
-- ─────────────────────────────────────────────────────────────────────────────
IF OBJECT_ID('Impresion.sp_Plantilla_Update', 'P') IS NOT NULL
    DROP PROCEDURE Impresion.sp_Plantilla_Update;
GO

CREATE PROCEDURE Impresion.sp_Plantilla_Update
    @Id               INT,
    @Nombre           NVARCHAR(100),
    @TipoDocumento    NVARCHAR(30),
    @TipoImpresora    NVARCHAR(20),
    @TamanoPapelMm    INT,
    @ContenidoHtml    NVARCHAR(MAX),
    @EsPredeterminada BIT,
    @IncluirLogo      BIT,
    @OrientacionH     BIT,
    @Activo           BIT,
    @ModificadoPor    NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @EsPredeterminada = 1
        UPDATE Impresion.Plantilla
        SET EsPredeterminada = 0
        WHERE TipoDocumento = @TipoDocumento AND Id <> @Id;

    UPDATE Impresion.Plantilla SET
        Nombre            = @Nombre,
        TipoDocumento     = @TipoDocumento,
        TipoImpresora     = @TipoImpresora,
        TamanoPapelMm     = @TamanoPapelMm,
        ContenidoHtml     = @ContenidoHtml,
        EsPredeterminada  = @EsPredeterminada,
        IncluirLogo       = @IncluirLogo,
        OrientacionH      = @OrientacionH,
        Activo            = @Activo,
        FechaModificacion = GETDATE(),
        CreadoPor         = ISNULL(@ModificadoPor, CreadoPor)
    WHERE Id = @Id;
END
GO

-- ─────────────────────────────────────────────────────────────────────────────
-- sp_Plantilla_Delete (baja lógica)
-- ─────────────────────────────────────────────────────────────────────────────
IF OBJECT_ID('Impresion.sp_Plantilla_Delete', 'P') IS NOT NULL
    DROP PROCEDURE Impresion.sp_Plantilla_Delete;
GO

CREATE PROCEDURE Impresion.sp_Plantilla_Delete
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Impresion.Plantilla
    SET Activo = 0, EsPredeterminada = 0, FechaModificacion = GETDATE()
    WHERE Id = @Id;
END
GO

-- ─────────────────────────────────────────────────────────────────────────────
-- sp_Plantilla_SetPredeterminada
-- ─────────────────────────────────────────────────────────────────────────────
IF OBJECT_ID('Impresion.sp_Plantilla_SetPredeterminada', 'P') IS NOT NULL
    DROP PROCEDURE Impresion.sp_Plantilla_SetPredeterminada;
GO

CREATE PROCEDURE Impresion.sp_Plantilla_SetPredeterminada
    @Id            INT,
    @TipoDocumento NVARCHAR(30)
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    UPDATE Impresion.Plantilla SET EsPredeterminada = 0 WHERE TipoDocumento = @TipoDocumento;
    UPDATE Impresion.Plantilla SET EsPredeterminada = 1 WHERE Id = @Id;
    COMMIT;
END
GO

-- ─────────────────────────────────────────────────────────────────────────────
-- sp_TipoDocumento_GetAll
-- ─────────────────────────────────────────────────────────────────────────────
IF OBJECT_ID('Impresion.sp_TipoDocumento_GetAll', 'P') IS NOT NULL
    DROP PROCEDURE Impresion.sp_TipoDocumento_GetAll;
GO

CREATE PROCEDURE Impresion.sp_TipoDocumento_GetAll
    @SoloActivos BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Codigo, Descripcion, Variables, Activo
    FROM Impresion.TipoDocumento
    WHERE @SoloActivos = 0 OR Activo = 1
    ORDER BY Descripcion;
END
GO

-- ─────────────────────────────────────────────────────────────────────────────
-- sp_ConfigTerminal_GetAll
-- Lista configuraciones (global + por terminal). Fallback: si @TerminalId IS NULL
-- devuelve sólo las globales.
-- ─────────────────────────────────────────────────────────────────────────────
IF OBJECT_ID('Impresion.sp_ConfigTerminal_GetAll', 'P') IS NOT NULL
    DROP PROCEDURE Impresion.sp_ConfigTerminal_GetAll;
GO

CREATE PROCEDURE Impresion.sp_ConfigTerminal_GetAll
    @TerminalId INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        ct.Id,
        ct.TerminalId,
        t.Nombre            AS TerminalNombre,
        ct.TipoDocumento,
        td.Descripcion      AS TipoDocumentoDesc,
        ct.PlantillaId,
        p.Nombre            AS PlantillaNombre,
        p.TipoImpresora,
        ct.ImprimirAuto,
        ct.Copias
    FROM Impresion.ConfigTerminal ct
    JOIN Impresion.TipoDocumento  td ON td.Codigo = ct.TipoDocumento
    JOIN Impresion.Plantilla      p  ON p.Id      = ct.PlantillaId
    LEFT JOIN Ventas.TerminalPOS  t  ON t.Id      = ct.TerminalId
    WHERE @TerminalId IS NULL
       OR ct.TerminalId = @TerminalId
       OR ct.TerminalId IS NULL
    ORDER BY ct.TipoDocumento, ct.TerminalId;
END
GO

-- ─────────────────────────────────────────────────────────────────────────────
-- sp_ConfigTerminal_GetEfectiva
-- Devuelve la plantilla efectiva para un terminal + tipo de documento.
-- Prioridad: terminal específico > global (NULL)
-- ─────────────────────────────────────────────────────────────────────────────
IF OBJECT_ID('Impresion.sp_ConfigTerminal_GetEfectiva', 'P') IS NOT NULL
    DROP PROCEDURE Impresion.sp_ConfigTerminal_GetEfectiva;
GO

CREATE PROCEDURE Impresion.sp_ConfigTerminal_GetEfectiva
    @TipoDocumento NVARCHAR(30),
    @TerminalId    INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    -- Buscar plantilla: primero terminal específico, luego global
    SELECT TOP 1
        p.Id,
        p.Nombre,
        p.TipoDocumento,
        td.Descripcion AS TipoDocumentoDesc,
        p.TipoImpresora,
        p.TamanoPapelMm,
        p.ContenidoHtml,
        p.EsPredeterminada,
        p.IncluirLogo,
        p.OrientacionH,
        p.Activo,
        p.FechaCreacion,
        p.FechaModificacion,
        p.CreadoPor,
        ct.ImprimirAuto,
        ct.Copias
    FROM Impresion.ConfigTerminal ct
    JOIN Impresion.Plantilla      p  ON p.Id  = ct.PlantillaId
    JOIN Impresion.TipoDocumento  td ON td.Codigo = p.TipoDocumento
    WHERE ct.TipoDocumento = @TipoDocumento
      AND p.Activo = 1
      AND (ct.TerminalId = @TerminalId OR ct.TerminalId IS NULL)
    ORDER BY
        CASE WHEN ct.TerminalId = @TerminalId THEN 0 ELSE 1 END; -- terminal-específico primero
END
GO

-- ─────────────────────────────────────────────────────────────────────────────
-- sp_ConfigTerminal_Upsert
-- Inserta o actualiza la asignación terminal+tipoDoc → plantilla
-- ─────────────────────────────────────────────────────────────────────────────
IF OBJECT_ID('Impresion.sp_ConfigTerminal_Upsert', 'P') IS NOT NULL
    DROP PROCEDURE Impresion.sp_ConfigTerminal_Upsert;
GO

CREATE PROCEDURE Impresion.sp_ConfigTerminal_Upsert
    @TerminalId    INT          = NULL,
    @TipoDocumento NVARCHAR(30),
    @PlantillaId   INT,
    @ImprimirAuto  BIT          = 0,
    @Copias        TINYINT      = 1
AS
BEGIN
    SET NOCOUNT ON;

    MERGE Impresion.ConfigTerminal AS target
    USING (SELECT @TipoDocumento AS TipoDoc,
                  @TerminalId   AS TermId) AS src
        ON (target.TipoDocumento = src.TipoDoc
            AND (
                (target.TerminalId IS NULL AND src.TermId IS NULL)
                OR target.TerminalId = src.TermId
            ))
    WHEN MATCHED THEN
        UPDATE SET
            PlantillaId  = @PlantillaId,
            ImprimirAuto = @ImprimirAuto,
            Copias       = @Copias
    WHEN NOT MATCHED THEN
        INSERT (TerminalId, TipoDocumento, PlantillaId, ImprimirAuto, Copias)
        VALUES (@TerminalId, @TipoDocumento, @PlantillaId, @ImprimirAuto, @Copias);
END
GO

-- ─────────────────────────────────────────────────────────────────────────────
-- sp_ConfigTerminal_Delete
-- ─────────────────────────────────────────────────────────────────────────────
IF OBJECT_ID('Impresion.sp_ConfigTerminal_Delete', 'P') IS NOT NULL
    DROP PROCEDURE Impresion.sp_ConfigTerminal_Delete;
GO

CREATE PROCEDURE Impresion.sp_ConfigTerminal_Delete
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM Impresion.ConfigTerminal WHERE Id = @Id;
END
GO
