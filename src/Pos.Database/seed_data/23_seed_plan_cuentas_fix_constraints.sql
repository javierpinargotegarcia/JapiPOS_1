-- =============================================================
-- SEED 23: Ampliar restricciones de PlanCuentas
--   - Agrega DUAL a Naturaleza (cuentas de doble naturaleza)
--   - Agrega OTRO y ORDEN a Tipo (cuentas de orden, misceláneas)
--   - Actualiza sp_PlanCuentas_ImportarJSON para normalizar
--     valores inválidos antes del MERGE
-- =============================================================
USE Ventas;
GO

-- ── 1. Ampliar CHECK constraints ──────────────────────────────
IF OBJECT_ID('Contabilidad.PlanCuentas', 'U') IS NOT NULL
BEGIN
    -- Naturaleza: agregar DUAL
    IF EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_PlanCuentas_Nat'
               AND parent_object_id = OBJECT_ID('Contabilidad.PlanCuentas'))
        ALTER TABLE Contabilidad.PlanCuentas DROP CONSTRAINT CK_PlanCuentas_Nat;

    ALTER TABLE Contabilidad.PlanCuentas
        ADD CONSTRAINT CK_PlanCuentas_Nat
            CHECK (Naturaleza IN ('DEUDORA','ACREEDORA','DUAL'));

    -- Tipo: agregar OTRO y ORDEN
    IF EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_PlanCuentas_Tipo'
               AND parent_object_id = OBJECT_ID('Contabilidad.PlanCuentas'))
        ALTER TABLE Contabilidad.PlanCuentas DROP CONSTRAINT CK_PlanCuentas_Tipo;

    ALTER TABLE Contabilidad.PlanCuentas
        ADD CONSTRAINT CK_PlanCuentas_Tipo
            CHECK (Tipo IN ('ACTIVO','PASIVO','PATRIMONIO','INGRESO','GASTO','COSTO','OTRO','ORDEN'));

    PRINT 'Constraints actualizadas OK';
END
ELSE
    PRINT 'Tabla Contabilidad.PlanCuentas no existe aún — ejecute primero sp_PlanCuentas_CRUD.sql';
GO

-- ── 2. Recrear sp_PlanCuentas_ImportarJSON con normalización ──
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
        DECLARE @Insertadas  INT = 0;
        DECLARE @Actualizadas INT = 0;

        -- Primero: upsert sin parentId (para tener las filas base)
        MERGE Contabilidad.PlanCuentas WITH (HOLDLOCK) AS tgt
        USING (
            SELECT
                LTRIM(RTRIM(j.Codigo))  AS Codigo,
                LTRIM(RTRIM(j.Nombre))  AS Nombre,
                -- Normalizar Tipo: solo valores permitidos
                CASE UPPER(LTRIM(RTRIM(ISNULL(j.Tipo,''))))
                    WHEN 'ACTIVO'      THEN 'ACTIVO'
                    WHEN 'PASIVO'      THEN 'PASIVO'
                    WHEN 'PATRIMONIO'  THEN 'PATRIMONIO'
                    WHEN 'INGRESO'     THEN 'INGRESO'
                    WHEN 'GASTO'       THEN 'GASTO'
                    WHEN 'COSTO'       THEN 'COSTO'
                    WHEN 'OTRO'        THEN 'OTRO'
                    WHEN 'ORDEN'       THEN 'ORDEN'
                    ELSE 'ACTIVO'  -- fallback seguro
                END AS Tipo,
                -- Normalizar Naturaleza
                CASE UPPER(LTRIM(RTRIM(ISNULL(j.Naturaleza,''))))
                    WHEN 'DEUDORA'   THEN 'DEUDORA'
                    WHEN 'ACREEDORA' THEN 'ACREEDORA'
                    WHEN 'DUAL'      THEN 'DUAL'
                    ELSE 'DEUDORA'  -- fallback seguro
                END AS Naturaleza,
                NULLIF(LTRIM(RTRIM(j.Descripcion)),'') AS Descripcion,
                NULLIF(LTRIM(RTRIM(j.ParentCodigo)),'') AS ParentCodigo
            FROM OPENJSON(@Json)
            WITH (
                Codigo       NVARCHAR(20),
                Nombre       NVARCHAR(200),
                Tipo         NVARCHAR(20),
                Naturaleza   NVARCHAR(20),
                Descripcion  NVARCHAR(500),
                ParentCodigo NVARCHAR(20)
            ) j
            WHERE LTRIM(RTRIM(ISNULL(j.Codigo,''))) <> ''
              AND LTRIM(RTRIM(ISNULL(j.Nombre,''))) <> ''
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

        -- Capturar AQUÍ: justo después del MERGE (no después del UPDATE)
        SET @Insertadas = @@ROWCOUNT;

        -- Segundo: actualizar ParentId y Nivel (puede requerir múltiples pasadas para jerarquías profundas)
        DECLARE @Pasadas INT = 0;
        WHILE @Pasadas < 10
        BEGIN
            UPDATE c
            SET c.ParentId = p.Id,
                c.Nivel    = p.Nivel + 1
            FROM Contabilidad.PlanCuentas c
            INNER JOIN (
                SELECT
                    LTRIM(RTRIM(j.Codigo))       AS Codigo,
                    LTRIM(RTRIM(j.ParentCodigo)) AS ParentCodigo
                FROM OPENJSON(@Json)
                WITH (Codigo NVARCHAR(20), ParentCodigo NVARCHAR(20)) j
                WHERE LTRIM(RTRIM(ISNULL(j.ParentCodigo,''))) <> ''
            ) src ON src.Codigo = c.Codigo
            INNER JOIN Contabilidad.PlanCuentas p ON p.Codigo = src.ParentCodigo
            WHERE c.ParentId IS NULL OR c.Nivel <> p.Nivel + 1;

            IF @@ROWCOUNT = 0 BREAK;
            SET @Pasadas = @Pasadas + 1;
        END;

        COMMIT TRANSACTION;
        SELECT @Insertadas AS FilasProcesadas;

        PRINT 'Importación completada. Filas procesadas: ' + CAST(@Insertadas AS VARCHAR);
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

PRINT 'SEED 23 completado: constraints ampliadas + SP actualizado.';
GO
