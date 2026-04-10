-- =============================================================
-- SPs CRUD de Usuarios
-- =============================================================
USE Ventas;
GO

-- GET ALL
IF OBJECT_ID('Seguridad.sp_Usuario_GetAll', 'P') IS NOT NULL
    DROP PROCEDURE Seguridad.sp_Usuario_GetAll;
GO

CREATE PROCEDURE Seguridad.sp_Usuario_GetAll
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        u.Id, u.NombreUsuario, u.NombreCompleto, u.Email,
        u.PasswordHash, u.PasswordSalt,
        u.RolId, r.Nombre AS RolNombre,
        u.UltimoAcceso, u.RequiereCambioPassword, u.Activo,
        u.FechaCreacion, u.FechaModificacion
    FROM Seguridad.Usuarios u
    INNER JOIN Seguridad.Roles r ON r.Id = u.RolId
    WHERE u.Activo = 1
    ORDER BY u.NombreCompleto;
END;
GO

-- GET BY ID
IF OBJECT_ID('Seguridad.sp_Usuario_GetById', 'P') IS NOT NULL
    DROP PROCEDURE Seguridad.sp_Usuario_GetById;
GO

CREATE PROCEDURE Seguridad.sp_Usuario_GetById
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        u.Id, u.NombreUsuario, u.NombreCompleto, u.Email,
        u.PasswordHash, u.PasswordSalt,
        u.RolId, r.Nombre AS RolNombre,
        u.UltimoAcceso, u.RequiereCambioPassword, u.Activo,
        u.FechaCreacion, u.FechaModificacion
    FROM Seguridad.Usuarios u
    INNER JOIN Seguridad.Roles r ON r.Id = u.RolId
    WHERE u.Id = @Id;
END;
GO

-- INSERT — retorna el nuevo ID
IF OBJECT_ID('Seguridad.sp_Usuario_Insert', 'P') IS NOT NULL
    DROP PROCEDURE Seguridad.sp_Usuario_Insert;
GO

CREATE PROCEDURE Seguridad.sp_Usuario_Insert
    @NombreUsuario          NVARCHAR(50),
    @NombreCompleto         NVARCHAR(120),
    @Email                  NVARCHAR(100),
    @PasswordHash           NVARCHAR(256),
    @PasswordSalt           NVARCHAR(256),
    @RolId                  INT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM Seguridad.Usuarios WHERE NombreUsuario = @NombreUsuario)
    BEGIN
        RAISERROR('El nombre de usuario ya existe.', 16, 1);
        RETURN;
    END

    INSERT INTO Seguridad.Usuarios
        (NombreUsuario, NombreCompleto, Email, PasswordHash, PasswordSalt, RolId)
    VALUES
        (@NombreUsuario, @NombreCompleto, @Email, @PasswordHash, @PasswordSalt, @RolId);

    SELECT CAST(SCOPE_IDENTITY() AS INT) AS Id;
END;
GO

-- UPDATE
IF OBJECT_ID('Seguridad.sp_Usuario_Update', 'P') IS NOT NULL
    DROP PROCEDURE Seguridad.sp_Usuario_Update;
GO

CREATE PROCEDURE Seguridad.sp_Usuario_Update
    @Id             INT,
    @NombreCompleto NVARCHAR(120),
    @Email          NVARCHAR(100),
    @RolId          INT,
    @Activo         BIT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Seguridad.Usuarios
    SET
        NombreCompleto    = @NombreCompleto,
        Email             = @Email,
        RolId             = @RolId,
        Activo            = @Activo,
        FechaModificacion = GETDATE()
    WHERE Id = @Id;
END;
GO

-- SOFT DELETE
IF OBJECT_ID('Seguridad.sp_Usuario_Delete', 'P') IS NOT NULL
    DROP PROCEDURE Seguridad.sp_Usuario_Delete;
GO

CREATE PROCEDURE Seguridad.sp_Usuario_Delete
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Seguridad.Usuarios
    SET Activo = 0, FechaModificacion = GETDATE()
    WHERE Id = @Id;
END;
GO

-- UPDATE ÚLTIMO ACCESO (llamado tras login exitoso)
IF OBJECT_ID('Seguridad.sp_Usuario_UpdateUltimoAcceso', 'P') IS NOT NULL
    DROP PROCEDURE Seguridad.sp_Usuario_UpdateUltimoAcceso;
GO

CREATE PROCEDURE Seguridad.sp_Usuario_UpdateUltimoAcceso
    @UsuarioId INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Seguridad.Usuarios
    SET UltimoAcceso = GETDATE()
    WHERE Id = @UsuarioId;
END;
GO
