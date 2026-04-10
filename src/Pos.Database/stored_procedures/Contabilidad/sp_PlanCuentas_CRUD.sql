-- =============================================================
-- SPs CRUD: Contabilidad.PlanCuentas
-- Incluye: creación de schema + tabla + CRUD SPs + importación
-- =============================================================
USE Ventas;
GO

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'Contabilidad')
    EXEC('CREATE SCHEMA Contabilidad');
GO

-- ── Tabla PlanCuentas ────────────────────────────────────────
IF OBJECT_ID('Contabilidad.PlanCuentas', 'U') IS NULL
BEGIN
    CREATE TABLE Contabilidad.PlanCuentas (
        Id            INT IDENTITY(1,1) NOT NULL,
        Codigo        NVARCHAR(20)      NOT NULL,
        Nombre        NVARCHAR(200)     NOT NULL,
        Nivel         INT               NOT NULL DEFAULT 1,
        ParentId      INT               NULL,
        Tipo          NVARCHAR(20)      NOT NULL DEFAULT 'ACTIVO',
            -- ACTIVO | PASIVO | PATRIMONIO | INGRESO | GASTO | COSTO | OTRO | ORDEN
        Naturaleza    NVARCHAR(20)      NOT NULL DEFAULT 'DEUDORA',
            -- DEUDORA | ACREEDORA | DUAL
        Descripcion   NVARCHAR(500)     NULL,
        Activo        BIT               NOT NULL DEFAULT 1,
        FechaCreacion DATETIME          NOT NULL DEFAULT GETDATE(),
        CONSTRAINT PK_PlanCuentas        PRIMARY KEY (Id),
        CONSTRAINT UQ_PlanCuentas_Codigo UNIQUE (Codigo),
        CONSTRAINT FK_PlanCuentas_Parent FOREIGN KEY (ParentId) REFERENCES Contabilidad.PlanCuentas(Id),
        CONSTRAINT CK_PlanCuentas_Tipo   CHECK (Tipo IN ('ACTIVO','PASIVO','PATRIMONIO','INGRESO','GASTO','COSTO','OTRO','ORDEN')),
        CONSTRAINT CK_PlanCuentas_Nat    CHECK (Naturaleza IN ('DEUDORA','ACREEDORA','DUAL'))
    );
END;
GO

-- =============================================================
-- Contabilidad.sp_PlanCuentas_GetAll
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_PlanCuentas_GetAll', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_PlanCuentas_GetAll;
GO

CREATE PROCEDURE Contabilidad.sp_PlanCuentas_GetAll
    @Activo BIT          = NULL,
    @Tipo   NVARCHAR(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        c.Id, c.Codigo, c.Nombre, c.Nivel, c.ParentId,
        p.Codigo        AS ParentCodigo,
        p.Nombre        AS ParentNombre,
        c.Tipo, c.Naturaleza, c.Descripcion, c.Activo, c.FechaCreacion
    FROM Contabilidad.PlanCuentas c
    LEFT JOIN Contabilidad.PlanCuentas p ON p.Id = c.ParentId
    WHERE (@Activo IS NULL OR c.Activo = @Activo)
      AND (@Tipo   IS NULL OR c.Tipo   = @Tipo)
    ORDER BY c.Codigo;
END;
GO

-- =============================================================
-- Contabilidad.sp_PlanCuentas_GetById
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_PlanCuentas_GetById', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_PlanCuentas_GetById;
GO

CREATE PROCEDURE Contabilidad.sp_PlanCuentas_GetById
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        c.Id, c.Codigo, c.Nombre, c.Nivel, c.ParentId,
        p.Codigo AS ParentCodigo, p.Nombre AS ParentNombre,
        c.Tipo, c.Naturaleza, c.Descripcion, c.Activo, c.FechaCreacion
    FROM Contabilidad.PlanCuentas c
    LEFT JOIN Contabilidad.PlanCuentas p ON p.Id = c.ParentId
    WHERE c.Id = @Id;
END;
GO

-- =============================================================
-- Contabilidad.sp_PlanCuentas_Insert
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_PlanCuentas_Insert', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_PlanCuentas_Insert;
GO

CREATE PROCEDURE Contabilidad.sp_PlanCuentas_Insert
    @Codigo      NVARCHAR(20),
    @Nombre      NVARCHAR(200),
    @Tipo        NVARCHAR(20),
    @Naturaleza  NVARCHAR(20),
    @ParentId    INT          = NULL,
    @Descripcion NVARCHAR(500)= NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM Contabilidad.PlanCuentas WHERE Codigo = @Codigo)
        THROW 50080, 'Ya existe una cuenta con ese código.', 1;

    -- Calcular nivel automáticamente
    DECLARE @Nivel INT = 1;
    IF @ParentId IS NOT NULL
        SELECT @Nivel = Nivel + 1 FROM Contabilidad.PlanCuentas WHERE Id = @ParentId;

    INSERT INTO Contabilidad.PlanCuentas (Codigo, Nombre, Nivel, ParentId, Tipo, Naturaleza, Descripcion, Activo, FechaCreacion)
    VALUES (@Codigo, @Nombre, @Nivel, @ParentId, @Tipo, @Naturaleza, @Descripcion, 1, GETDATE());

    SELECT CAST(SCOPE_IDENTITY() AS INT) AS Id;
END;
GO

-- =============================================================
-- Contabilidad.sp_PlanCuentas_Update
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_PlanCuentas_Update', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_PlanCuentas_Update;
GO

CREATE PROCEDURE Contabilidad.sp_PlanCuentas_Update
    @Id          INT,
    @Codigo      NVARCHAR(20),
    @Nombre      NVARCHAR(200),
    @Tipo        NVARCHAR(20),
    @Naturaleza  NVARCHAR(20),
    @ParentId    INT          = NULL,
    @Descripcion NVARCHAR(500)= NULL,
    @Activo      BIT          = 1
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM Contabilidad.PlanCuentas WHERE Codigo = @Codigo AND Id <> @Id)
        THROW 50081, 'Ya existe otra cuenta con ese código.', 1;

    DECLARE @Nivel INT = 1;
    IF @ParentId IS NOT NULL
        SELECT @Nivel = Nivel + 1 FROM Contabilidad.PlanCuentas WHERE Id = @ParentId;

    UPDATE Contabilidad.PlanCuentas
    SET Codigo = @Codigo, Nombre = @Nombre, Nivel = @Nivel,
        ParentId = @ParentId, Tipo = @Tipo, Naturaleza = @Naturaleza,
        Descripcion = @Descripcion, Activo = @Activo
    WHERE Id = @Id;
END;
GO

-- =============================================================
-- Contabilidad.sp_PlanCuentas_Delete
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_PlanCuentas_Delete', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_PlanCuentas_Delete;
GO

CREATE PROCEDURE Contabilidad.sp_PlanCuentas_Delete
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM Contabilidad.PlanCuentas WHERE ParentId = @Id)
        THROW 50082, 'No se puede eliminar: tiene subcuentas asociadas.', 1;

    DELETE FROM Contabilidad.PlanCuentas WHERE Id = @Id;
END;
GO

-- =============================================================
-- Contabilidad.sp_PlanCuentas_ImportarJSON
-- Importa un array JSON: [{"Codigo":"1","Nombre":"...","Tipo":"ACTIVO","Naturaleza":"DEUDORA","ParentCodigo":"","Descripcion":""}]
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_PlanCuentas_ImportarJSON', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_PlanCuentas_ImportarJSON;
GO

CREATE PROCEDURE Contabilidad.sp_PlanCuentas_ImportarJSON
    @Json      NVARCHAR(MAX),
    @UsuarioId INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    BEGIN TRY
        DECLARE @Insertadas INT = 0;
        DECLARE @Actualizadas INT = 0;

        -- Primero: upsert sin parentId (para tener las filas base)
        MERGE Contabilidad.PlanCuentas WITH (HOLDLOCK) AS tgt
        USING (
            SELECT
                j.Codigo, j.Nombre,
                ISNULL(j.Tipo,'ACTIVO')     AS Tipo,
                ISNULL(j.Naturaleza,'DEUDORA') AS Naturaleza,
                j.Descripcion,
                j.ParentCodigo
            FROM OPENJSON(@Json)
            WITH (
                Codigo       NVARCHAR(20),
                Nombre       NVARCHAR(200),
                Tipo         NVARCHAR(20),
                Naturaleza   NVARCHAR(20),
                Descripcion  NVARCHAR(500),
                ParentCodigo NVARCHAR(20)
            ) j
            WHERE j.Codigo IS NOT NULL AND j.Nombre IS NOT NULL
        ) AS src
        ON tgt.Codigo = src.Codigo
        WHEN MATCHED THEN
            UPDATE SET
                tgt.Nombre      = src.Nombre,
                tgt.Tipo        = src.Tipo,
                tgt.Naturaleza  = src.Naturaleza,
                tgt.Descripcion = src.Descripcion
        WHEN NOT MATCHED THEN
            INSERT (Codigo, Nombre, Nivel, ParentId, Tipo, Naturaleza, Descripcion, Activo, FechaCreacion)
            VALUES (src.Codigo, src.Nombre, 1, NULL, src.Tipo, src.Naturaleza, src.Descripcion, 1, GETDATE());

        -- Segundo: actualizar ParentId y Nivel
        UPDATE c
        SET c.ParentId = p.Id,
            c.Nivel    = p.Nivel + 1
        FROM Contabilidad.PlanCuentas c
        INNER JOIN (
            SELECT j.Codigo, j.ParentCodigo
            FROM OPENJSON(@Json)
            WITH (Codigo NVARCHAR(20), ParentCodigo NVARCHAR(20)) j
            WHERE j.ParentCodigo IS NOT NULL AND j.ParentCodigo <> ''
        ) src ON src.Codigo = c.Codigo
        INNER JOIN Contabilidad.PlanCuentas p ON p.Codigo = src.ParentCodigo;

        SET @Insertadas = @@ROWCOUNT;

        COMMIT TRANSACTION;
        SELECT @Insertadas AS FilasProcesadas;
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO
