-- ============================================================
-- STORED PROCEDURES: Inventario.UnidadesMedida
-- ============================================================
USE Ventas;
GO

IF OBJECT_ID('Inventario.sp_UnidadMedida_GetAll', 'P') IS NOT NULL
    DROP PROCEDURE Inventario.sp_UnidadMedida_GetAll;
GO

CREATE PROCEDURE Inventario.sp_UnidadMedida_GetAll
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, Nombre, Abreviatura, Equivalencia, Activo
    FROM Inventario.UnidadesMedida WHERE Activo = 1 ORDER BY Nombre;
END;
GO

IF OBJECT_ID('Inventario.sp_UnidadMedida_GetById', 'P') IS NOT NULL
    DROP PROCEDURE Inventario.sp_UnidadMedida_GetById;
GO

CREATE PROCEDURE Inventario.sp_UnidadMedida_GetById
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, Nombre, Abreviatura, Equivalencia, Activo
    FROM Inventario.UnidadesMedida WHERE Id = @Id;
END;
GO

IF OBJECT_ID('Inventario.sp_UnidadMedida_Insert', 'P') IS NOT NULL
    DROP PROCEDURE Inventario.sp_UnidadMedida_Insert;
GO

CREATE PROCEDURE Inventario.sp_UnidadMedida_Insert
    @Nombre       NVARCHAR(40),
    @Abreviatura  NVARCHAR(10),
    @Equivalencia DECIMAL(18,4) = 1
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Inventario.UnidadesMedida (Nombre, Abreviatura, Equivalencia, Activo)
    VALUES (@Nombre, @Abreviatura, @Equivalencia, 1);
    SELECT CAST(SCOPE_IDENTITY() AS INT) AS Id;
END;
GO

IF OBJECT_ID('Inventario.sp_UnidadMedida_Update', 'P') IS NOT NULL
    DROP PROCEDURE Inventario.sp_UnidadMedida_Update;
GO

CREATE PROCEDURE Inventario.sp_UnidadMedida_Update
    @Id           INT,
    @Nombre       NVARCHAR(40),
    @Abreviatura  NVARCHAR(10),
    @Equivalencia DECIMAL(18,4) = 1,
    @Activo       BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Inventario.UnidadesMedida
    SET Nombre = @Nombre, Abreviatura = @Abreviatura,
        Equivalencia = @Equivalencia, Activo = @Activo
    WHERE Id = @Id;
END;
GO

IF OBJECT_ID('Inventario.sp_UnidadMedida_Delete', 'P') IS NOT NULL
    DROP PROCEDURE Inventario.sp_UnidadMedida_Delete;
GO

CREATE PROCEDURE Inventario.sp_UnidadMedida_Delete
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Inventario.UnidadesMedida SET Activo = 0 WHERE Id = @Id;
END;
GO
