-- =============================================================
-- SPs CRUD: Compras.Proveedores
-- =============================================================
USE Ventas;
GO

IF OBJECT_ID('Compras.sp_Proveedor_GetAll', 'P') IS NOT NULL
    DROP PROCEDURE Compras.sp_Proveedor_GetAll;
GO

CREATE PROCEDURE Compras.sp_Proveedor_GetAll
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, Nombre, RUC, Telefono, Email, Direccion, Activo, FechaCreacion
    FROM Compras.Proveedores WHERE Activo = 1 ORDER BY Nombre;
END;
GO

IF OBJECT_ID('Compras.sp_Proveedor_GetById', 'P') IS NOT NULL
    DROP PROCEDURE Compras.sp_Proveedor_GetById;
GO

CREATE PROCEDURE Compras.sp_Proveedor_GetById
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, Nombre, RUC, Telefono, Email, Direccion, Activo, FechaCreacion
    FROM Compras.Proveedores WHERE Id = @Id;
END;
GO

IF OBJECT_ID('Compras.sp_Proveedor_Insert', 'P') IS NOT NULL
    DROP PROCEDURE Compras.sp_Proveedor_Insert;
GO

CREATE PROCEDURE Compras.sp_Proveedor_Insert
    @Nombre    NVARCHAR(150),
    @RUC       NVARCHAR(20),
    @Telefono  NVARCHAR(20)  = '',
    @Email     NVARCHAR(100) = '',
    @Direccion NVARCHAR(300) = ''
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM Compras.Proveedores WHERE RUC = @RUC AND Activo = 1)
        THROW 50010, 'Ya existe un proveedor con ese RUC.', 1;

    INSERT INTO Compras.Proveedores (Nombre, RUC, Telefono, Email, Direccion)
    VALUES (@Nombre, @RUC, @Telefono, @Email, @Direccion);
    SELECT CAST(SCOPE_IDENTITY() AS INT) AS Id;
END;
GO

IF OBJECT_ID('Compras.sp_Proveedor_Update', 'P') IS NOT NULL
    DROP PROCEDURE Compras.sp_Proveedor_Update;
GO

CREATE PROCEDURE Compras.sp_Proveedor_Update
    @Id        INT,
    @Nombre    NVARCHAR(150),
    @RUC       NVARCHAR(20),
    @Telefono  NVARCHAR(20)  = '',
    @Email     NVARCHAR(100) = '',
    @Direccion NVARCHAR(300) = '',
    @Activo    BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM Compras.Proveedores WHERE RUC = @RUC AND Id <> @Id AND Activo = 1)
        THROW 50010, 'Ya existe otro proveedor con ese RUC.', 1;

    UPDATE Compras.Proveedores
    SET Nombre = @Nombre, RUC = @RUC, Telefono = @Telefono,
        Email = @Email, Direccion = @Direccion, Activo = @Activo
    WHERE Id = @Id;
END;
GO

IF OBJECT_ID('Compras.sp_Proveedor_Delete', 'P') IS NOT NULL
    DROP PROCEDURE Compras.sp_Proveedor_Delete;
GO

CREATE PROCEDURE Compras.sp_Proveedor_Delete
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Compras.Proveedores SET Activo = 0 WHERE Id = @Id;
END;
GO
