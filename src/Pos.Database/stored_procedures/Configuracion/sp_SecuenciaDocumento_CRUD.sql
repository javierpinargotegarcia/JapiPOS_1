-- ============================================================
-- SPs: Configuracion.SecuenciasDocumento
-- Gestión de consecutivos de documentos del sistema.
-- ============================================================
USE Ventas;
GO

-- ============================================================
-- sp_SecuenciaDocumento_GetAll
-- Devuelve todas las secuencias configuradas.
-- ============================================================
IF OBJECT_ID('Configuracion.sp_SecuenciaDocumento_GetAll', 'P') IS NOT NULL
    DROP PROCEDURE Configuracion.sp_SecuenciaDocumento_GetAll;
GO

CREATE PROCEDURE Configuracion.sp_SecuenciaDocumento_GetAll
AS
BEGIN
    SET NOCOUNT ON;
    SELECT  Id, TipoDocumento, Descripcion, Prefijo, Longitud,
            ValorActual, Activo, FechaModificacion
    FROM    Configuracion.SecuenciasDocumento
    ORDER BY TipoDocumento;
END;
GO

-- ============================================================
-- sp_SecuenciaDocumento_Update
-- Actualiza prefijo, longitud, valor actual y estado.
-- Use ValorActual = 0 para reiniciar la secuencia desde 1.
-- ============================================================
IF OBJECT_ID('Configuracion.sp_SecuenciaDocumento_Update', 'P') IS NOT NULL
    DROP PROCEDURE Configuracion.sp_SecuenciaDocumento_Update;
GO

CREATE PROCEDURE Configuracion.sp_SecuenciaDocumento_Update
    @TipoDocumento NVARCHAR(10),
    @Descripcion   NVARCHAR(100),
    @Prefijo       NVARCHAR(10),
    @Longitud      INT,
    @ValorActual   INT,
    @Activo        BIT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM Configuracion.SecuenciasDocumento WHERE TipoDocumento = @TipoDocumento)
        THROW 50100, 'Tipo de documento no encontrado.', 1;

    UPDATE Configuracion.SecuenciasDocumento
    SET Descripcion       = @Descripcion,
        Prefijo           = @Prefijo,
        Longitud          = @Longitud,
        ValorActual       = @ValorActual,
        Activo            = @Activo,
        FechaModificacion = GETDATE()
    WHERE TipoDocumento = @TipoDocumento;
END;
GO

-- ============================================================
-- sp_SecuenciaDocumento_SiguienteNumero
-- Incrementa atomicamente el contador y devuelve el número
-- formateado: Prefijo-000001 (longitud configurable).
-- Diseñado para ser llamado desde dentro de transacciones.
-- Si el tipo no existe o está inactivo, genera fallback.
-- ============================================================
IF OBJECT_ID('Configuracion.sp_SecuenciaDocumento_SiguienteNumero', 'P') IS NOT NULL
    DROP PROCEDURE Configuracion.sp_SecuenciaDocumento_SiguienteNumero;
GO

CREATE PROCEDURE Configuracion.sp_SecuenciaDocumento_SiguienteNumero
    @TipoDocumento NVARCHAR(10),
    @Numero        NVARCHAR(50) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    -- Incremento atómico (UPDLOCK protege contra concurrencia)
    UPDATE Configuracion.SecuenciasDocumento WITH (UPDLOCK)
    SET    ValorActual       = ValorActual + 1,
           FechaModificacion = GETDATE()
    WHERE  TipoDocumento = @TipoDocumento
      AND  Activo        = 1;

    -- Leer el valor recién generado y construir el número formateado
    SELECT @Numero = Prefijo + '-'
                     + RIGHT(REPLICATE('0', Longitud)
                             + CAST(ValorActual AS NVARCHAR(20)),
                             Longitud)
    FROM   Configuracion.SecuenciasDocumento
    WHERE  TipoDocumento = @TipoDocumento;

    -- Fallback: si el tipo no existe o está inactivo
    IF @Numero IS NULL
        SET @Numero = @TipoDocumento + '-000001';
END;
GO
