-- ============================================================
-- STORED PROCEDURES: Inventario.Bodegas
-- ============================================================
USE Ventas;
GO

IF OBJECT_ID('Inventario.sp_Bodega_GetAll', 'P') IS NOT NULL
    DROP PROCEDURE Inventario.sp_Bodega_GetAll;
GO

CREATE PROCEDURE Inventario.sp_Bodega_GetAll
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        b.Id, b.Nombre, b.Ubicacion, b.EsBodegaPrincipal,
        b.SucursalId,
        ISNULL(s.Nombre, '') AS SucursalNombre,
        b.Activo, b.FechaCreacion, b.FechaModificacion
    FROM Inventario.Bodegas b
    LEFT JOIN Ventas.Sucursales s ON s.Id = b.SucursalId
    WHERE b.Activo = 1
    ORDER BY b.EsBodegaPrincipal DESC, b.Nombre;
END;
GO

IF OBJECT_ID('Inventario.sp_Bodega_GetById', 'P') IS NOT NULL
    DROP PROCEDURE Inventario.sp_Bodega_GetById;
GO

CREATE PROCEDURE Inventario.sp_Bodega_GetById
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        b.Id, b.Nombre, b.Ubicacion, b.EsBodegaPrincipal,
        b.SucursalId,
        ISNULL(s.Nombre, '') AS SucursalNombre,
        b.Activo, b.FechaCreacion, b.FechaModificacion
    FROM Inventario.Bodegas b
    LEFT JOIN Ventas.Sucursales s ON s.Id = b.SucursalId
    WHERE b.Id = @Id;
END;
GO

-- Retorna bodegas activas de una sucursal específica.
IF OBJECT_ID('Inventario.sp_Bodega_GetBySucursal', 'P') IS NOT NULL
    DROP PROCEDURE Inventario.sp_Bodega_GetBySucursal;
GO

CREATE PROCEDURE Inventario.sp_Bodega_GetBySucursal
    @SucursalId INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        b.Id, b.Nombre, b.Ubicacion, b.EsBodegaPrincipal,
        b.SucursalId,
        ISNULL(s.Nombre, '') AS SucursalNombre,
        b.Activo, b.FechaCreacion, b.FechaModificacion
    FROM Inventario.Bodegas b
    LEFT JOIN Ventas.Sucursales s ON s.Id = b.SucursalId
    WHERE b.SucursalId = @SucursalId AND b.Activo = 1
    ORDER BY b.EsBodegaPrincipal DESC, b.Nombre;
END;
GO

IF OBJECT_ID('Inventario.sp_Bodega_Insert', 'P') IS NOT NULL
    DROP PROCEDURE Inventario.sp_Bodega_Insert;
GO

CREATE PROCEDURE Inventario.sp_Bodega_Insert
    @Nombre            NVARCHAR(100),
    @Ubicacion         NVARCHAR(200) = '',
    @EsBodegaPrincipal BIT           = 0,
    @SucursalId        INT           = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Inventario.Bodegas (Nombre, Ubicacion, EsBodegaPrincipal, SucursalId, Activo, FechaCreacion)
    VALUES (@Nombre, @Ubicacion, @EsBodegaPrincipal, @SucursalId, 1, GETDATE());
    SELECT CAST(SCOPE_IDENTITY() AS INT) AS Id;
END;
GO

IF OBJECT_ID('Inventario.sp_Bodega_Update', 'P') IS NOT NULL
    DROP PROCEDURE Inventario.sp_Bodega_Update;
GO

CREATE PROCEDURE Inventario.sp_Bodega_Update
    @Id                INT,
    @Nombre            NVARCHAR(100),
    @Ubicacion         NVARCHAR(200) = '',
    @EsBodegaPrincipal BIT           = 0,
    @SucursalId        INT           = NULL,
    @Activo            BIT           = 1
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Inventario.Bodegas
    SET Nombre             = @Nombre,
        Ubicacion          = @Ubicacion,
        EsBodegaPrincipal  = @EsBodegaPrincipal,
        SucursalId         = @SucursalId,
        Activo             = @Activo,
        FechaModificacion  = GETDATE()
    WHERE Id = @Id;
END;
GO

IF OBJECT_ID('Inventario.sp_Bodega_Delete', 'P') IS NOT NULL
    DROP PROCEDURE Inventario.sp_Bodega_Delete;
GO

CREATE PROCEDURE Inventario.sp_Bodega_Delete
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Inventario.Bodegas
    SET Activo = 0, FechaModificacion = GETDATE()
    WHERE Id = @Id;
END;
GO
