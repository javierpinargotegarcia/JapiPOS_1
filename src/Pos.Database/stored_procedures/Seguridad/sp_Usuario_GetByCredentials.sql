-- =============================================================
-- SP: sp_Usuario_GetByCredentials
-- Propósito: Login — valida credenciales y retorna el usuario
--            con el nombre de su rol para mostrar en la UI.
-- =============================================================
USE Ventas;
GO

IF OBJECT_ID('Seguridad.sp_Usuario_GetByCredentials', 'P') IS NOT NULL
    DROP PROCEDURE Seguridad.sp_Usuario_GetByCredentials;
GO

CREATE PROCEDURE Seguridad.sp_Usuario_GetByCredentials
    @NombreUsuario  NVARCHAR(50),
    @PasswordHash   NVARCHAR(256)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        u.Id,
        u.NombreUsuario,
        u.NombreCompleto,
        u.Email,
        u.PasswordHash,
        u.PasswordSalt,
        u.RolId,
        r.Nombre        AS RolNombre,
        u.UltimoAcceso,
        u.RequiereCambioPassword,
        u.Activo,
        u.FechaCreacion
    FROM Seguridad.Usuarios u
    INNER JOIN Seguridad.Roles r ON r.Id = u.RolId
    WHERE
        u.NombreUsuario = @NombreUsuario
        AND u.Activo    = 1
        AND r.Activo    = 1
        -- Si el hash viene vacío, retornar el usuario para obtener el salt
        -- (primera pasada del login de dos pasos)
        AND (
            @PasswordHash = ''
            OR u.PasswordHash = @PasswordHash
        );

END;
GO
