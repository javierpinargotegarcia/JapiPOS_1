-- =============================================================
-- SPs CRUD: Seguridad.Roles
-- =============================================================
USE Ventas;
GO

-- =============================================================
-- Seguridad.sp_Rol_GetAll
-- =============================================================
IF OBJECT_ID('Seguridad.sp_Rol_GetAll', 'P') IS NOT NULL
    DROP PROCEDURE Seguridad.sp_Rol_GetAll;
GO

CREATE PROCEDURE Seguridad.sp_Rol_GetAll
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        Id, Nombre, Descripcion, EsRolSistema, Activo, FechaCreacion, FechaModificacion,
        (SELECT COUNT(*) FROM Seguridad.Usuarios u WHERE u.RolId = r.Id AND u.Activo = 1) AS TotalUsuarios
    FROM Seguridad.Roles r
    ORDER BY EsRolSistema DESC, Nombre;
END;
GO

-- =============================================================
-- Seguridad.sp_Rol_Insert
-- =============================================================
IF OBJECT_ID('Seguridad.sp_Rol_Insert', 'P') IS NOT NULL
    DROP PROCEDURE Seguridad.sp_Rol_Insert;
GO

CREATE PROCEDURE Seguridad.sp_Rol_Insert
    @Nombre      NVARCHAR(50),
    @Descripcion NVARCHAR(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM Seguridad.Roles WHERE Nombre = @Nombre)
        THROW 50060, 'Ya existe un rol con ese nombre.', 1;

    INSERT INTO Seguridad.Roles (Nombre, Descripcion, EsRolSistema, Activo, FechaCreacion)
    VALUES (@Nombre, @Descripcion, 0, 1, GETDATE());

    SELECT CAST(SCOPE_IDENTITY() AS INT) AS Id;
END;
GO

-- =============================================================
-- Seguridad.sp_Rol_Update
-- =============================================================
IF OBJECT_ID('Seguridad.sp_Rol_Update', 'P') IS NOT NULL
    DROP PROCEDURE Seguridad.sp_Rol_Update;
GO

CREATE PROCEDURE Seguridad.sp_Rol_Update
    @Id          INT,
    @Nombre      NVARCHAR(50),
    @Descripcion NVARCHAR(200) = NULL,
    @Activo      BIT = 1
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM Seguridad.Roles WHERE EsRolSistema = 1 AND Id = @Id)
        THROW 50061, 'No se puede modificar un rol de sistema.', 1;

    IF EXISTS (SELECT 1 FROM Seguridad.Roles WHERE Nombre = @Nombre AND Id <> @Id)
        THROW 50062, 'Ya existe otro rol con ese nombre.', 1;

    UPDATE Seguridad.Roles
    SET Nombre      = @Nombre,
        Descripcion = @Descripcion,
        Activo      = @Activo,
        FechaModificacion = GETDATE()
    WHERE Id = @Id;
END;
GO

-- =============================================================
-- Seguridad.sp_Rol_Delete  (soft-delete; protege roles de sistema)
-- =============================================================
IF OBJECT_ID('Seguridad.sp_Rol_Delete', 'P') IS NOT NULL
    DROP PROCEDURE Seguridad.sp_Rol_Delete;
GO

CREATE PROCEDURE Seguridad.sp_Rol_Delete
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM Seguridad.Roles WHERE EsRolSistema = 1 AND Id = @Id)
        THROW 50063, 'No se puede eliminar un rol de sistema.', 1;

    IF EXISTS (SELECT 1 FROM Seguridad.Usuarios WHERE RolId = @Id AND Activo = 1)
        THROW 50064, 'El rol tiene usuarios activos asignados.', 1;

    UPDATE Seguridad.Roles
    SET Activo = 0, FechaModificacion = GETDATE()
    WHERE Id = @Id;
END;
GO
