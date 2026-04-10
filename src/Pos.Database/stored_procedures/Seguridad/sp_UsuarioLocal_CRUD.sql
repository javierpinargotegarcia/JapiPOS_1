-- ============================================================
-- SPs CRUD: Seguridad.UsuarioLocales
-- Gestiona la asignación de sucursal / bodega / terminal por usuario.
-- ============================================================
USE Ventas;
GO

-- ============================================================
-- sp_UsuarioLocal_GetAll
-- Todos los registros con nombres descriptivos.
-- ============================================================
IF OBJECT_ID('Seguridad.sp_UsuarioLocal_GetAll', 'P') IS NOT NULL
    DROP PROCEDURE Seguridad.sp_UsuarioLocal_GetAll;
GO

CREATE PROCEDURE Seguridad.sp_UsuarioLocal_GetAll
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        ul.UsuarioId,
        u.NombreUsuario,
        u.NombreCompleto,
        r.Nombre          AS RolNombre,
        ul.SucursalId,
        ISNULL(s.Nombre, N'Todas')  AS SucursalNombre,
        ul.BodegaId,
        ISNULL(b.Nombre,  N'Todas') AS BodegaNombre,
        ul.TerminalId,
        ISNULL(t.Nombre,  N'Todas') AS TerminalNombre,
        ul.Activo,
        ul.FechaModificacion
    FROM Seguridad.UsuarioLocales ul
    INNER JOIN Seguridad.Usuarios  u ON u.Id = ul.UsuarioId
    INNER JOIN Seguridad.Roles     r ON r.Id = u.RolId
    LEFT  JOIN Ventas.Sucursales   s ON s.Id = ul.SucursalId
    LEFT  JOIN Inventario.Bodegas  b ON b.Id = ul.BodegaId
    LEFT  JOIN Ventas.TerminalesPOS t ON t.Id = ul.TerminalId
    ORDER BY u.NombreUsuario;
END;
GO

-- ============================================================
-- sp_UsuarioLocal_GetByUsuario
-- Configuración local de un usuario específico.
-- ============================================================
IF OBJECT_ID('Seguridad.sp_UsuarioLocal_GetByUsuario', 'P') IS NOT NULL
    DROP PROCEDURE Seguridad.sp_UsuarioLocal_GetByUsuario;
GO

CREATE PROCEDURE Seguridad.sp_UsuarioLocal_GetByUsuario
    @UsuarioId INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        ul.UsuarioId,
        u.NombreUsuario,
        u.NombreCompleto,
        r.Nombre          AS RolNombre,
        ul.SucursalId,
        ISNULL(s.Nombre, N'Todas')  AS SucursalNombre,
        ul.BodegaId,
        ISNULL(b.Nombre,  N'Todas') AS BodegaNombre,
        ul.TerminalId,
        ISNULL(t.Nombre,  N'Todas') AS TerminalNombre,
        ul.Activo,
        ul.FechaModificacion
    FROM Seguridad.UsuarioLocales ul
    INNER JOIN Seguridad.Usuarios  u ON u.Id = ul.UsuarioId
    INNER JOIN Seguridad.Roles     r ON r.Id = u.RolId
    LEFT  JOIN Ventas.Sucursales   s ON s.Id = ul.SucursalId
    LEFT  JOIN Inventario.Bodegas  b ON b.Id = ul.BodegaId
    LEFT  JOIN Ventas.TerminalesPOS t ON t.Id = ul.TerminalId
    WHERE ul.UsuarioId = @UsuarioId;
END;
GO

-- ============================================================
-- sp_UsuarioLocal_Upsert
-- INSERT o UPDATE del registro del usuario (MERGE).
-- @SucursalId / @BodegaId / @TerminalId = NULL → sin restricción.
-- ============================================================
IF OBJECT_ID('Seguridad.sp_UsuarioLocal_Upsert', 'P') IS NOT NULL
    DROP PROCEDURE Seguridad.sp_UsuarioLocal_Upsert;
GO

CREATE PROCEDURE Seguridad.sp_UsuarioLocal_Upsert
    @UsuarioId  INT,
    @SucursalId INT  = NULL,
    @BodegaId   INT  = NULL,
    @TerminalId INT  = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM Seguridad.Usuarios WHERE Id = @UsuarioId AND Activo = 1)
        THROW 50200, 'Usuario no encontrado o inactivo.', 1;

    MERGE Seguridad.UsuarioLocales AS tgt
    USING (SELECT @UsuarioId AS UsuarioId) AS src
        ON tgt.UsuarioId = src.UsuarioId
    WHEN MATCHED THEN
        UPDATE SET
            SucursalId        = @SucursalId,
            BodegaId          = @BodegaId,
            TerminalId        = @TerminalId,
            Activo            = 1,
            FechaModificacion = GETDATE()
    WHEN NOT MATCHED THEN
        INSERT (UsuarioId, SucursalId, BodegaId, TerminalId, Activo, FechaModificacion)
        VALUES (@UsuarioId, @SucursalId, @BodegaId, @TerminalId, 1, GETDATE());
END;
GO

-- ============================================================
-- sp_UsuarioLocal_Delete
-- Elimina el registro local de un usuario (vuelve a "sin restricción").
-- ============================================================
IF OBJECT_ID('Seguridad.sp_UsuarioLocal_Delete', 'P') IS NOT NULL
    DROP PROCEDURE Seguridad.sp_UsuarioLocal_Delete;
GO

CREATE PROCEDURE Seguridad.sp_UsuarioLocal_Delete
    @UsuarioId INT
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM Seguridad.UsuarioLocales WHERE UsuarioId = @UsuarioId;
END;
GO
