-- =============================================================================
-- SP_Auditoria_CRUD.sql — Stored Procedures de Auditoría
-- Sprint 3-5 / S.1: Trazabilidad UsuarioId
-- =============================================================================

-- ─────────────────────────────────────────────────────────────────────────────
-- sp_Auditoria_Registrar  →  INSERT de una acción de auditoría
-- ─────────────────────────────────────────────────────────────────────────────
IF OBJECT_ID('Sistema.sp_Auditoria_Registrar', 'P') IS NOT NULL
    DROP PROCEDURE Sistema.sp_Auditoria_Registrar;
GO

CREATE PROCEDURE Sistema.sp_Auditoria_Registrar
    @UsuarioId       INT,
    @NombreUsuario   NVARCHAR(100),
    @Modulo          VARCHAR(50),
    @TipoAccion      VARCHAR(30),
    @Descripcion     NVARCHAR(500),
    @DocumentoId     INT           = NULL,
    @EntidadNombre   VARCHAR(100)  = NULL,
    @DatosAdicionales NVARCHAR(MAX)= NULL,
    @IP              VARCHAR(50)   = NULL
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO Sistema.AuditoriaAccion
           (UsuarioId, NombreUsuario, Modulo, TipoAccion, Descripcion,
            DocumentoId, EntidadNombre, DatosAdicionales, IP, FechaHora)
    VALUES (@UsuarioId, @NombreUsuario, @Modulo, @TipoAccion, @Descripcion,
            @DocumentoId, @EntidadNombre, @DatosAdicionales, @IP, SYSDATETIME());
END;
GO

-- ─────────────────────────────────────────────────────────────────────────────
-- sp_Auditoria_GetInforme  →  Consulta con filtros para el informe web
-- ─────────────────────────────────────────────────────────────────────────────
IF OBJECT_ID('Sistema.sp_Auditoria_GetInforme', 'P') IS NOT NULL
    DROP PROCEDURE Sistema.sp_Auditoria_GetInforme;
GO

CREATE PROCEDURE Sistema.sp_Auditoria_GetInforme
    @Desde        DATE         = NULL,   -- si NULL → últimas 24 h
    @Hasta        DATE         = NULL,
    @UsuarioId    INT          = NULL,   -- NULL = todos los usuarios
    @Modulo       VARCHAR(50)  = NULL,   -- NULL = todos
    @TipoAccion   VARCHAR(30)  = NULL,   -- NULL = todos
    @PageSize     INT          = 200,
    @PageNumber   INT          = 1
AS
BEGIN
    SET NOCOUNT ON;

    -- Defaults de fechas
    SET @Desde  = ISNULL(@Desde,  CAST(DATEADD(DAY, -1, SYSDATETIME()) AS DATE));
    SET @Hasta  = ISNULL(@Hasta,  CAST(SYSDATETIME() AS DATE));

    -- Total de filas para paginación
    SELECT COUNT(*)
    FROM Sistema.AuditoriaAccion
    WHERE FechaHora >= @Desde
      AND FechaHora <  DATEADD(DAY, 1, @Hasta)
      AND (@UsuarioId  IS NULL OR UsuarioId   = @UsuarioId)
      AND (@Modulo     IS NULL OR Modulo      = @Modulo)
      AND (@TipoAccion IS NULL OR TipoAccion  = @TipoAccion);

    -- Página de resultados
    SELECT
        a.Id,
        a.UsuarioId,
        a.NombreUsuario,
        a.Modulo,
        a.TipoAccion,
        a.Descripcion,
        a.DocumentoId,
        a.EntidadNombre,
        a.DatosAdicionales,
        a.IP,
        a.FechaHora
    FROM Sistema.AuditoriaAccion a
    WHERE a.FechaHora >= @Desde
      AND a.FechaHora <  DATEADD(DAY, 1, @Hasta)
      AND (@UsuarioId  IS NULL OR a.UsuarioId   = @UsuarioId)
      AND (@Modulo     IS NULL OR a.Modulo      = @Modulo)
      AND (@TipoAccion IS NULL OR a.TipoAccion  = @TipoAccion)
    ORDER BY a.FechaHora DESC
    OFFSET  ((@PageNumber - 1) * @PageSize) ROWS
    FETCH NEXT @PageSize ROWS ONLY;
END;
GO

-- ─────────────────────────────────────────────────────────────────────────────
-- sp_Auditoria_GetResumenUsuario  →  Resumen de actividad por usuario
--   (usado para la tarjeta de resumen del informe)
-- ─────────────────────────────────────────────────────────────────────────────
IF OBJECT_ID('Sistema.sp_Auditoria_GetResumenUsuario', 'P') IS NOT NULL
    DROP PROCEDURE Sistema.sp_Auditoria_GetResumenUsuario;
GO

CREATE PROCEDURE Sistema.sp_Auditoria_GetResumenUsuario
    @Desde DATE = NULL,
    @Hasta DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET @Desde = ISNULL(@Desde, CAST(DATEADD(DAY, -7, SYSDATETIME()) AS DATE));
    SET @Hasta = ISNULL(@Hasta, CAST(SYSDATETIME() AS DATE));

    SELECT
        a.UsuarioId,
        a.NombreUsuario,
        COUNT(*)                                             AS TotalAcciones,
        SUM(CASE WHEN a.TipoAccion = 'LOGIN'    THEN 1 ELSE 0 END) AS Logins,
        SUM(CASE WHEN a.Modulo     = 'VENTAS'   THEN 1 ELSE 0 END) AS AccionesVentas,
        SUM(CASE WHEN a.Modulo     = 'COMPRAS'  THEN 1 ELSE 0 END) AS AccionesCompras,
        SUM(CASE WHEN a.Modulo     = 'INVENTARIO' THEN 1 ELSE 0 END) AS AccionesInventario,
        SUM(CASE WHEN a.TipoAccion = 'ANULAR'   THEN 1 ELSE 0 END) AS Anulaciones,
        MAX(a.FechaHora)                                     AS UltimaActividad
    FROM Sistema.AuditoriaAccion a
    WHERE a.FechaHora >= @Desde
      AND a.FechaHora <  DATEADD(DAY, 1, @Hasta)
    GROUP BY a.UsuarioId, a.NombreUsuario
    ORDER BY TotalAcciones DESC;
END;
GO
