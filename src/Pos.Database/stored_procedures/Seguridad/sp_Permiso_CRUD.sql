-- =============================================================
-- SPs: Seguridad.Permisos (permisos por pantalla/MenuId)
-- =============================================================
USE Ventas;
GO

-- =============================================================
-- Seguridad.sp_Permiso_GetByRol
-- Retorna TODAS las pantallas (ítems hoja del menú) con sus
-- permisos para el rol dado. Si no existe registro para una
-- pantalla, devuelve 0 en todos los flags.
-- Resultado ordenado por módulo y luego por orden del ítem.
-- =============================================================
IF OBJECT_ID('Seguridad.sp_Permiso_GetByRol', 'P') IS NOT NULL
    DROP PROCEDURE Seguridad.sp_Permiso_GetByRol;
GO

CREATE PROCEDURE Seguridad.sp_Permiso_GetByRol
    @RolId INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        ISNULL(p.Id, 0)            AS Id,
        @RolId                     AS RolId,
        m.Id                       AS MenuId,
        m.Titulo                   AS PantallaTitulo,
        m.ModuloCodigo,
        ISNULL(p.PuedeLeer,     0) AS PuedeLeer,
        ISNULL(p.PuedeCrear,    0) AS PuedeCrear,
        ISNULL(p.PuedeEditar,   0) AS PuedeEditar,
        ISNULL(p.PuedeEliminar, 0) AS PuedeEliminar,
        ISNULL(p.PuedeExportar, 0) AS PuedeExportar
    FROM Seguridad.Menu m
    LEFT JOIN Seguridad.Permisos p
           ON p.RolId  = @RolId
          AND p.MenuId = m.Id
          AND p.Activo = 1
    WHERE m.ParentId IS NOT NULL   -- sólo ítems hoja (pantallas), no grupos
      AND m.Activo   = 1
    ORDER BY
        m.ModuloCodigo ASC,
        m.Orden        ASC;
END;
GO

-- =============================================================
-- Seguridad.sp_Permiso_Upsert
-- INSERT o UPDATE según exista el registro (RolId + MenuId).
-- =============================================================
IF OBJECT_ID('Seguridad.sp_Permiso_Upsert', 'P') IS NOT NULL
    DROP PROCEDURE Seguridad.sp_Permiso_Upsert;
GO

CREATE PROCEDURE Seguridad.sp_Permiso_Upsert
    @RolId         INT,
    @MenuId        INT,
    @PuedeLeer     BIT,
    @PuedeCrear    BIT,
    @PuedeEditar   BIT,
    @PuedeEliminar BIT,
    @PuedeExportar BIT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM Seguridad.Permisos WHERE RolId = @RolId AND MenuId = @MenuId)
        UPDATE Seguridad.Permisos
        SET PuedeLeer     = @PuedeLeer,
            PuedeCrear    = @PuedeCrear,
            PuedeEditar   = @PuedeEditar,
            PuedeEliminar = @PuedeEliminar,
            PuedeExportar = @PuedeExportar,
            Activo        = 1
        WHERE RolId = @RolId AND MenuId = @MenuId;
    ELSE
        INSERT INTO Seguridad.Permisos
            (RolId, MenuId, PuedeLeer, PuedeCrear, PuedeEditar, PuedeEliminar, PuedeExportar, Activo, FechaCreacion)
        VALUES
            (@RolId, @MenuId, @PuedeLeer, @PuedeCrear, @PuedeEditar, @PuedeEliminar, @PuedeExportar, 1, GETDATE());
END;
GO

-- =============================================================
-- Seguridad.sp_RolMenu_SyncDesdePermisos
-- Sincroniza Seguridad.RolMenu a partir de Seguridad.Permisos.
-- Llamar DESPUÉS de guardar todos los permisos de un rol.
--
-- Lógica:
--   1. Activa en RolMenu las pantallas (hijos) donde el rol tiene
--      al menos un permiso habilitado.
--   2. Desactiva las pantallas sin ningún permiso.
--   3. Activa los grupos padre cuyo hijo está activo.
--   4. Desactiva grupos padre sin ningún hijo activo.
-- =============================================================
IF OBJECT_ID('Seguridad.sp_RolMenu_SyncDesdePermisos', 'P') IS NOT NULL
    DROP PROCEDURE Seguridad.sp_RolMenu_SyncDesdePermisos;
GO

CREATE PROCEDURE Seguridad.sp_RolMenu_SyncDesdePermisos
    @RolId INT
AS
BEGIN
    SET NOCOUNT ON;

    -- ── PASO 1: Calcular qué pantallas tienen acceso ─────────────────
    -- Una pantalla tiene acceso si tiene al menos un permiso = 1
    ;WITH PantallasConAcceso AS (
        SELECT p.MenuId
        FROM   Seguridad.Permisos p
        WHERE  p.RolId  = @RolId
          AND  p.Activo = 1
          AND  (p.PuedeLeer = 1 OR p.PuedeCrear    = 1
             OR p.PuedeEditar = 1 OR p.PuedeEliminar = 1
             OR p.PuedeExportar = 1)
    )
    MERGE Seguridad.RolMenu AS tgt
    USING PantallasConAcceso            AS src ON tgt.RolId = @RolId AND tgt.MenuId = src.MenuId
    WHEN MATCHED     THEN UPDATE SET Activo = 1
    WHEN NOT MATCHED THEN INSERT (RolId, MenuId, Activo) VALUES (@RolId, src.MenuId, 1);

    -- ── PASO 2: Desactivar pantallas sin ningún permiso ──────────────
    UPDATE rm
    SET    rm.Activo = 0
    FROM   Seguridad.RolMenu rm
    INNER JOIN Seguridad.Menu m ON m.Id = rm.MenuId
    WHERE  rm.RolId       = @RolId
      AND  m.ParentId     IS NOT NULL   -- es pantalla (hijo), no grupo
      AND  NOT EXISTS (
               SELECT 1
               FROM   Seguridad.Permisos p
               WHERE  p.RolId  = @RolId
                 AND  p.MenuId = rm.MenuId
                 AND  p.Activo = 1
                 AND  (p.PuedeLeer=1 OR p.PuedeCrear=1
                    OR p.PuedeEditar=1 OR p.PuedeEliminar=1
                    OR p.PuedeExportar=1)
           );

    -- ── PASO 3: Activar grupos padre con al menos un hijo activo ─────
    ;WITH PadresConHijoActivo AS (
        SELECT DISTINCT m.ParentId AS MenuId
        FROM   Seguridad.RolMenu rm
        INNER JOIN Seguridad.Menu m ON m.Id = rm.MenuId
        WHERE  rm.RolId    = @RolId
          AND  rm.Activo   = 1
          AND  m.ParentId  IS NOT NULL
    )
    MERGE Seguridad.RolMenu AS tgt
    USING PadresConHijoActivo           AS src ON tgt.RolId = @RolId AND tgt.MenuId = src.MenuId
    WHEN MATCHED     THEN UPDATE SET Activo = 1
    WHEN NOT MATCHED THEN INSERT (RolId, MenuId, Activo) VALUES (@RolId, src.MenuId, 1);

    -- ── PASO 4: Desactivar grupos padre sin ningún hijo activo ───────
    UPDATE rm
    SET    rm.Activo = 0
    FROM   Seguridad.RolMenu rm
    INNER JOIN Seguridad.Menu m ON m.Id = rm.MenuId
    WHERE  rm.RolId      = @RolId
      AND  m.ParentId    IS NULL        -- es grupo raíz
      AND  NOT EXISTS (
               SELECT 1
               FROM   Seguridad.RolMenu rmh
               INNER JOIN Seguridad.Menu mh ON mh.Id = rmh.MenuId
               WHERE  rmh.RolId   = @RolId
                 AND  rmh.Activo  = 1
                 AND  mh.ParentId = m.Id
           );
END;
GO

-- =============================================================
-- Seguridad.sp_Usuario_UpdatePassword
-- Actualiza hash y salt de contraseña.
-- =============================================================
IF OBJECT_ID('Seguridad.sp_Usuario_UpdatePassword', 'P') IS NOT NULL
    DROP PROCEDURE Seguridad.sp_Usuario_UpdatePassword;
GO

CREATE PROCEDURE Seguridad.sp_Usuario_UpdatePassword
    @Id                     INT,
    @PasswordHash           NVARCHAR(200),
    @PasswordSalt           NVARCHAR(200),
    @RequiereCambioPassword BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Seguridad.Usuarios
    SET PasswordHash           = @PasswordHash,
        PasswordSalt           = @PasswordSalt,
        RequiereCambioPassword = @RequiereCambioPassword,
        FechaModificacion      = GETDATE()
    WHERE Id = @Id;
END;
GO
