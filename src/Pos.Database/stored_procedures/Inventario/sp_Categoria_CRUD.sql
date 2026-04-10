-- ============================================================
-- STORED PROCEDURES: Inventario.Categorias
-- ============================================================
USE Ventas;
GO

IF OBJECT_ID('Inventario.sp_Categoria_GetAll', 'P') IS NOT NULL
    DROP PROCEDURE Inventario.sp_Categoria_GetAll;
GO

CREATE PROCEDURE Inventario.sp_Categoria_GetAll
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, Nombre, Descripcion, Activo, FechaCreacion
    FROM Inventario.Categorias WHERE Activo = 1 ORDER BY Nombre;
END;
GO

IF OBJECT_ID('Inventario.sp_Categoria_GetById', 'P') IS NOT NULL
    DROP PROCEDURE Inventario.sp_Categoria_GetById;
GO

CREATE PROCEDURE Inventario.sp_Categoria_GetById
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, Nombre, Descripcion, Activo, FechaCreacion
    FROM Inventario.Categorias WHERE Id = @Id;
END;
GO

IF OBJECT_ID('Inventario.sp_Categoria_Insert', 'P') IS NOT NULL
    DROP PROCEDURE Inventario.sp_Categoria_Insert;
GO

CREATE PROCEDURE Inventario.sp_Categoria_Insert
    @Nombre      NVARCHAR(80),
    @Descripcion NVARCHAR(200) = ''
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM Inventario.Categorias WHERE Nombre = @Nombre AND Activo = 1)
        THROW 50001, 'Ya existe una categoría con ese nombre.', 1;

    INSERT INTO Inventario.Categorias (Nombre, Descripcion, Activo, FechaCreacion)
    VALUES (@Nombre, @Descripcion, 1, GETDATE());
    SELECT CAST(SCOPE_IDENTITY() AS INT) AS Id;
END;
GO

IF OBJECT_ID('Inventario.sp_Categoria_Update', 'P') IS NOT NULL
    DROP PROCEDURE Inventario.sp_Categoria_Update;
GO

CREATE PROCEDURE Inventario.sp_Categoria_Update
    @Id          INT,
    @Nombre      NVARCHAR(80),
    @Descripcion NVARCHAR(200) = '',
    @Activo      BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM Inventario.Categorias WHERE Nombre = @Nombre AND Id <> @Id AND Activo = 1)
        THROW 50001, 'Ya existe una categoría con ese nombre.', 1;

    UPDATE Inventario.Categorias
    SET Nombre = @Nombre, Descripcion = @Descripcion, Activo = @Activo
    WHERE Id = @Id;
END;
GO

IF OBJECT_ID('Inventario.sp_Categoria_Delete', 'P') IS NOT NULL
    DROP PROCEDURE Inventario.sp_Categoria_Delete;
GO

CREATE PROCEDURE Inventario.sp_Categoria_Delete
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Inventario.Categorias SET Activo = 0 WHERE Id = @Id;
END;
GO
