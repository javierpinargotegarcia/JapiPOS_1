-- =============================================================================
-- Migración 33: S.5 — Sesiones activas + configuración de seguridad por rol
-- =============================================================================
-- Crea:
--   1. Seguridad.ConfiguracionSesion   — config por rol (timeout, max pestañas)
--   2. Seguridad.SesionesActivas       — registro de sesiones abiertas
--   3. SPs CRUD para ambas tablas
-- =============================================================================

SET NOCOUNT ON;
GO

-- ─────────────────────────────────────────────────────────────────────────────
-- 1. Tabla: Seguridad.ConfiguracionSesion
-- ─────────────────────────────────────────────────────────────────────────────
IF NOT EXISTS (SELECT 1 FROM sys.tables t
               INNER JOIN sys.schemas s ON s.schema_id = t.schema_id
               WHERE s.name = 'Seguridad' AND t.name = 'ConfiguracionSesion')
BEGIN
    CREATE TABLE Seguridad.ConfiguracionSesion (
        RolId                    INT           NOT NULL,
        TiempoInactividadMin     INT           NOT NULL DEFAULT 30,   -- minutos hasta expiración
        MinutosAvisoExpiracion   INT           NOT NULL DEFAULT 2,    -- aviso antes de expirar
        MaxSesionesPorUsuario    INT           NOT NULL DEFAULT 1,    -- pestañas simultáneas
        PermitirMultiplesDispositivos BIT      NOT NULL DEFAULT 0,    -- mismo usuario en 2 PCs
        FechaModificacion        DATETIME2     NOT NULL DEFAULT GETDATE(),
        ModificadoPorId          INT           NULL,
        CONSTRAINT PK_ConfiguracionSesion PRIMARY KEY (RolId),
        CONSTRAINT FK_ConfigSesion_Rol FOREIGN KEY (RolId) REFERENCES Seguridad.Roles(Id)
    );
    PRINT 'Tabla Seguridad.ConfiguracionSesion creada.';
END
ELSE
    PRINT 'Tabla Seguridad.ConfiguracionSesion ya existe.';
GO

-- ─────────────────────────────────────────────────────────────────────────────
-- 2. Tabla: Seguridad.SesionesActivas
-- ─────────────────────────────────────────────────────────────────────────────
IF NOT EXISTS (SELECT 1 FROM sys.tables t
               INNER JOIN sys.schemas s ON s.schema_id = t.schema_id
               WHERE s.name = 'Seguridad' AND t.name = 'SesionesActivas')
BEGIN
    CREATE TABLE Seguridad.SesionesActivas (
        Id              UNIQUEIDENTIFIER NOT NULL DEFAULT NEWID(),
        UsuarioId       INT              NOT NULL,
        NombreUsuario   NVARCHAR(100)    NOT NULL,
        RolId           INT              NOT NULL,
        FechaInicio     DATETIME2        NOT NULL DEFAULT GETDATE(),
        FechaExpira     DATETIME2        NOT NULL,
        UltimaActividad DATETIME2        NOT NULL DEFAULT GETDATE(),
        IP              NVARCHAR(50)     NULL,
        UserAgent       NVARCHAR(300)    NULL,
        Activa          BIT              NOT NULL DEFAULT 1,
        MotivoFin       NVARCHAR(50)     NULL,   -- LOGOUT / TIMEOUT / INVALIDADA / DESPLAZADA
        FechaFin        DATETIME2        NULL,
        CONSTRAINT PK_SesionesActivas PRIMARY KEY (Id),
        CONSTRAINT FK_Sesion_Usuario FOREIGN KEY (UsuarioId) REFERENCES Seguridad.Usuarios(Id)
    );

    CREATE NONCLUSTERED INDEX IX_Sesion_UsuarioActiva
        ON Seguridad.SesionesActivas (UsuarioId, Activa)
        INCLUDE (FechaExpira, UltimaActividad);

    PRINT 'Tabla Seguridad.SesionesActivas creada.';
END
ELSE
    PRINT 'Tabla Seguridad.SesionesActivas ya existe.';
GO

-- ─────────────────────────────────────────────────────────────────────────────
-- 3. Valores por defecto para roles existentes
-- ─────────────────────────────────────────────────────────────────────────────
INSERT INTO Seguridad.ConfiguracionSesion (RolId, TiempoInactividadMin, MinutosAvisoExpiracion, MaxSesionesPorUsuario, PermitirMultiplesDispositivos)
SELECT r.Id,
    CASE r.Nombre
        WHEN 'Administrador' THEN 60
        WHEN 'Supervisor'    THEN 45
        ELSE 30   -- Cajero y cualquier otro rol
    END,
    2,  -- aviso 2 min antes
    CASE r.Nombre
        WHEN 'Administrador' THEN 5
        WHEN 'Supervisor'    THEN 3
        ELSE 1
    END,
    CASE r.Nombre
        WHEN 'Administrador' THEN 1
        ELSE 0
    END
FROM Seguridad.Roles r
WHERE NOT EXISTS (
    SELECT 1 FROM Seguridad.ConfiguracionSesion c WHERE c.RolId = r.Id
);
PRINT 'Configuración por defecto insertada para todos los roles.';
GO

-- ─────────────────────────────────────────────────────────────────────────────
-- 4. SP: sp_ConfigSesion_GetAll
-- ─────────────────────────────────────────────────────────────────────────────
IF OBJECT_ID('Seguridad.sp_ConfigSesion_GetAll', 'P') IS NOT NULL
    DROP PROCEDURE Seguridad.sp_ConfigSesion_GetAll;
GO
CREATE PROCEDURE Seguridad.sp_ConfigSesion_GetAll
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        c.RolId,
        r.Nombre                      AS RolNombre,
        r.EsRolSistema,
        c.TiempoInactividadMin,
        c.MinutosAvisoExpiracion,
        c.MaxSesionesPorUsuario,
        c.PermitirMultiplesDispositivos,
        c.FechaModificacion,
        ISNULL(u.NombreUsuario, '')   AS ModificadoPor
    FROM Seguridad.ConfiguracionSesion c
    INNER JOIN Seguridad.Roles   r ON r.Id = c.RolId
    LEFT  JOIN Seguridad.Usuarios u ON u.Id = c.ModificadoPorId
    WHERE r.Activo = 1
    ORDER BY r.Nombre;
END;
GO

-- ─────────────────────────────────────────────────────────────────────────────
-- 5. SP: sp_ConfigSesion_GetByRol
-- ─────────────────────────────────────────────────────────────────────────────
IF OBJECT_ID('Seguridad.sp_ConfigSesion_GetByRol', 'P') IS NOT NULL
    DROP PROCEDURE Seguridad.sp_ConfigSesion_GetByRol;
GO
CREATE PROCEDURE Seguridad.sp_ConfigSesion_GetByRol
    @RolId INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        c.RolId,
        c.TiempoInactividadMin,
        c.MinutosAvisoExpiracion,
        c.MaxSesionesPorUsuario,
        c.PermitirMultiplesDispositivos
    FROM Seguridad.ConfiguracionSesion c
    WHERE c.RolId = @RolId;
END;
GO

-- ─────────────────────────────────────────────────────────────────────────────
-- 6. SP: sp_ConfigSesion_Update
-- ─────────────────────────────────────────────────────────────────────────────
IF OBJECT_ID('Seguridad.sp_ConfigSesion_Update', 'P') IS NOT NULL
    DROP PROCEDURE Seguridad.sp_ConfigSesion_Update;
GO
CREATE PROCEDURE Seguridad.sp_ConfigSesion_Update
    @RolId                       INT,
    @TiempoInactividadMin        INT,
    @MinutosAvisoExpiracion      INT,
    @MaxSesionesPorUsuario       INT,
    @PermitirMultiplesDispositivos BIT,
    @ModificadoPorId             INT
AS
BEGIN
    SET NOCOUNT ON;

    IF @TiempoInactividadMin < 5
        THROW 50100, 'El tiempo de inactividad mínimo es 5 minutos.', 1;

    IF @MinutosAvisoExpiracion >= @TiempoInactividadMin
        THROW 50101, 'El aviso debe ser menor que el tiempo de inactividad.', 1;

    IF @MaxSesionesPorUsuario < 1 OR @MaxSesionesPorUsuario > 10
        THROW 50102, 'El máximo de sesiones debe estar entre 1 y 10.', 1;

    -- Upsert: si no existe la fila para este rol la inserta
    MERGE Seguridad.ConfiguracionSesion WITH (HOLDLOCK) AS tgt
    USING (SELECT @RolId AS RolId) AS src ON tgt.RolId = src.RolId
    WHEN MATCHED THEN
        UPDATE SET
            TiempoInactividadMin        = @TiempoInactividadMin,
            MinutosAvisoExpiracion      = @MinutosAvisoExpiracion,
            MaxSesionesPorUsuario       = @MaxSesionesPorUsuario,
            PermitirMultiplesDispositivos = @PermitirMultiplesDispositivos,
            FechaModificacion           = GETDATE(),
            ModificadoPorId             = @ModificadoPorId
    WHEN NOT MATCHED THEN
        INSERT (RolId, TiempoInactividadMin, MinutosAvisoExpiracion, MaxSesionesPorUsuario, PermitirMultiplesDispositivos, ModificadoPorId)
        VALUES (@RolId, @TiempoInactividadMin, @MinutosAvisoExpiracion, @MaxSesionesPorUsuario, @PermitirMultiplesDispositivos, @ModificadoPorId);
END;
GO

-- ─────────────────────────────────────────────────────────────────────────────
-- 7. SP: sp_Sesion_Crear
-- ─────────────────────────────────────────────────────────────────────────────
IF OBJECT_ID('Seguridad.sp_Sesion_Crear', 'P') IS NOT NULL
    DROP PROCEDURE Seguridad.sp_Sesion_Crear;
GO
CREATE PROCEDURE Seguridad.sp_Sesion_Crear
    @SessionId    UNIQUEIDENTIFIER,
    @UsuarioId    INT,
    @NombreUsuario NVARCHAR(100),
    @RolId        INT,
    @IP           NVARCHAR(50)  = NULL,
    @UserAgent    NVARCHAR(300) = NULL,
    @OutPermitido BIT           = NULL OUTPUT,
    @OutMensaje   NVARCHAR(200) = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    -- Leer config del rol
    DECLARE @MaxSesiones  INT = 1;
    DECLARE @MultiDispositivo BIT = 0;
    DECLARE @TimeoutMin   INT = 30;

    SELECT  @MaxSesiones      = MaxSesionesPorUsuario,
            @MultiDispositivo = PermitirMultiplesDispositivos,
            @TimeoutMin       = TiempoInactividadMin
    FROM Seguridad.ConfiguracionSesion WHERE RolId = @RolId;

    -- Limpiar sesiones expiradas antes de contar
    UPDATE Seguridad.SesionesActivas
    SET Activa = 0, MotivoFin = 'TIMEOUT', FechaFin = GETDATE()
    WHERE UsuarioId = @UsuarioId
      AND Activa = 1
      AND (FechaExpira < GETDATE() OR UltimaActividad < DATEADD(MINUTE, -@TimeoutMin, GETDATE()));

    -- Verificar dispositivos si no se permiten múltiples
    IF @MultiDispositivo = 0
    BEGIN
        DECLARE @SesionesActuales INT;
        SELECT @SesionesActuales = COUNT(*)
        FROM Seguridad.SesionesActivas
        WHERE UsuarioId = @UsuarioId AND Activa = 1;

        IF @SesionesActuales >= @MaxSesiones
        BEGIN
            SET @OutPermitido = 0;
            SET @OutMensaje = CONCAT('Ya tienes ', @SesionesActuales,
                                     ' sesión(es) activa(s). Máximo permitido: ', @MaxSesiones, '.');
            RETURN;
        END;
    END;

    -- Registrar nueva sesión
    INSERT INTO Seguridad.SesionesActivas
        (Id, UsuarioId, NombreUsuario, RolId, FechaInicio, FechaExpira, UltimaActividad, IP, UserAgent, Activa)
    VALUES
        (@SessionId, @UsuarioId, @NombreUsuario, @RolId,
         GETDATE(),
         DATEADD(MINUTE, @TimeoutMin, GETDATE()),
         GETDATE(),
         @IP, @UserAgent, 1);

    SET @OutPermitido = 1;
    SET @OutMensaje  = 'OK';
END;
GO

-- ─────────────────────────────────────────────────────────────────────────────
-- 8. SP: sp_Sesion_Actualizar (heartbeat / ping de actividad)
-- ─────────────────────────────────────────────────────────────────────────────
IF OBJECT_ID('Seguridad.sp_Sesion_Actualizar', 'P') IS NOT NULL
    DROP PROCEDURE Seguridad.sp_Sesion_Actualizar;
GO
CREATE PROCEDURE Seguridad.sp_Sesion_Actualizar
    @SessionId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @TimeoutMin INT = 30;
    DECLARE @RolId      INT;

    SELECT @RolId = RolId FROM Seguridad.SesionesActivas WHERE Id = @SessionId AND Activa = 1;

    IF @RolId IS NOT NULL
        SELECT @TimeoutMin = TiempoInactividadMin
        FROM Seguridad.ConfiguracionSesion WHERE RolId = @RolId;

    UPDATE Seguridad.SesionesActivas
    SET UltimaActividad = GETDATE(),
        FechaExpira     = DATEADD(MINUTE, @TimeoutMin, GETDATE())
    WHERE Id = @SessionId AND Activa = 1;
END;
GO

-- ─────────────────────────────────────────────────────────────────────────────
-- 9. SP: sp_Sesion_Cerrar
-- ─────────────────────────────────────────────────────────────────────────────
IF OBJECT_ID('Seguridad.sp_Sesion_Cerrar', 'P') IS NOT NULL
    DROP PROCEDURE Seguridad.sp_Sesion_Cerrar;
GO
CREATE PROCEDURE Seguridad.sp_Sesion_Cerrar
    @SessionId  UNIQUEIDENTIFIER,
    @MotivoFin  NVARCHAR(50) = 'LOGOUT'
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Seguridad.SesionesActivas
    SET Activa = 0, MotivoFin = @MotivoFin, FechaFin = GETDATE()
    WHERE Id = @SessionId;
END;
GO

-- ─────────────────────────────────────────────────────────────────────────────
-- 10. SP: sp_Sesion_GetActivas (para pantalla admin)
-- ─────────────────────────────────────────────────────────────────────────────
IF OBJECT_ID('Seguridad.sp_Sesion_GetActivas', 'P') IS NOT NULL
    DROP PROCEDURE Seguridad.sp_Sesion_GetActivas;
GO
CREATE PROCEDURE Seguridad.sp_Sesion_GetActivas
AS
BEGIN
    SET NOCOUNT ON;
    -- Limpiar expiradas automáticamente
    UPDATE sa
    SET Activa = 0, MotivoFin = 'TIMEOUT', FechaFin = GETDATE()
    FROM Seguridad.SesionesActivas sa
    INNER JOIN Seguridad.ConfiguracionSesion cs ON cs.RolId = sa.RolId
    WHERE sa.Activa = 1
      AND (sa.FechaExpira < GETDATE()
           OR sa.UltimaActividad < DATEADD(MINUTE, -cs.TiempoInactividadMin, GETDATE()));

    SELECT
        sa.Id,
        sa.UsuarioId,
        sa.NombreUsuario,
        r.Nombre        AS RolNombre,
        sa.FechaInicio,
        sa.UltimaActividad,
        sa.FechaExpira,
        sa.IP,
        DATEDIFF(MINUTE, sa.UltimaActividad, GETDATE()) AS MinutosInactivo
    FROM Seguridad.SesionesActivas sa
    INNER JOIN Seguridad.Roles r ON r.Id = sa.RolId
    WHERE sa.Activa = 1
    ORDER BY sa.UltimaActividad DESC;
END;
GO

-- ─────────────────────────────────────────────────────────────────────────────
-- 11. SP: sp_Sesion_Invalidar (admin cierra sesión de otro usuario)
-- ─────────────────────────────────────────────────────────────────────────────
IF OBJECT_ID('Seguridad.sp_Sesion_Invalidar', 'P') IS NOT NULL
    DROP PROCEDURE Seguridad.sp_Sesion_Invalidar;
GO
CREATE PROCEDURE Seguridad.sp_Sesion_Invalidar
    @SessionId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Seguridad.SesionesActivas
    SET Activa = 0, MotivoFin = 'INVALIDADA', FechaFin = GETDATE()
    WHERE Id = @SessionId;
END;
GO

-- ─────────────────────────────────────────────────────────────────────────────
-- Registrar versión
-- ─────────────────────────────────────────────────────────────────────────────
IF OBJECT_ID('Sistema.SchemaVersion', 'U') IS NOT NULL
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Sistema.SchemaVersion WHERE Version = '33')
    BEGIN
        INSERT INTO Sistema.SchemaVersion (Version, Descripcion, FechaAplicado, AplicadoPor)
        VALUES ('33', 'S.5 Sesiones activas + ConfiguracionSesion por rol', GETDATE(), SYSTEM_USER);
        PRINT 'Versión 33 registrada.';
    END
END
GO
