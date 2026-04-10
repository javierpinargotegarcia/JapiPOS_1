-- =============================================================
-- SPs CRUD completos para el módulo Inventario → Productos
-- =============================================================
USE Ventas;
GO

-- GET ALL
IF OBJECT_ID('Inventario.sp_Producto_GetAll', 'P') IS NOT NULL
    DROP PROCEDURE Inventario.sp_Producto_GetAll;
GO

CREATE PROCEDURE Inventario.sp_Producto_GetAll
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        p.Id, p.Codigo, p.Nombre, p.Descripcion,
        p.CategoriaId,      c.Nombre AS CategoriaNombre,
        p.UnidadMedidaId,   u.Nombre AS UnidadMedidaNombre,
        p.PrecioCosto, p.CostoPromedio, p.PrecioVenta,
        p.StockActual, p.StockMinimo,
        p.AplicaImpuesto, p.PorcentajeImpuesto,
        p.ImagenUrl, p.Activo,
        p.FechaCreacion, p.FechaModificacion
    FROM Inventario.Productos p
    INNER JOIN Inventario.Categorias     c ON c.Id = p.CategoriaId
    INNER JOIN Inventario.UnidadesMedida u ON u.Id = p.UnidadMedidaId
    WHERE p.Activo = 1
    ORDER BY p.Nombre;

END;
GO

-- GET BY ID
IF OBJECT_ID('Inventario.sp_Producto_GetById', 'P') IS NOT NULL
    DROP PROCEDURE Inventario.sp_Producto_GetById;
GO

CREATE PROCEDURE Inventario.sp_Producto_GetById
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        p.Id, p.Codigo, p.Nombre, p.Descripcion,
        p.CategoriaId,      c.Nombre AS CategoriaNombre,
        p.UnidadMedidaId,   u.Nombre AS UnidadMedidaNombre,
        p.PrecioCosto, p.CostoPromedio, p.PrecioVenta,
        p.StockActual, p.StockMinimo,
        p.AplicaImpuesto, p.PorcentajeImpuesto,
        p.ImagenUrl, p.Activo,
        p.FechaCreacion, p.FechaModificacion
    FROM Inventario.Productos p
    INNER JOIN Inventario.Categorias     c ON c.Id = p.CategoriaId
    INNER JOIN Inventario.UnidadesMedida u ON u.Id = p.UnidadMedidaId
    WHERE p.Id = @Id;

END;
GO

-- GET BY CÓDIGO (para lector de código de barras)
IF OBJECT_ID('Inventario.sp_Producto_GetByCodigo', 'P') IS NOT NULL
    DROP PROCEDURE Inventario.sp_Producto_GetByCodigo;
GO

CREATE PROCEDURE Inventario.sp_Producto_GetByCodigo
    @Codigo NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        p.Id, p.Codigo, p.Nombre, p.Descripcion,
        p.CategoriaId,      c.Nombre AS CategoriaNombre,
        p.UnidadMedidaId,   u.Nombre AS UnidadMedidaNombre,
        p.PrecioCosto, p.CostoPromedio, p.PrecioVenta,
        p.StockActual, p.StockMinimo,
        p.AplicaImpuesto, p.PorcentajeImpuesto,
        p.ImagenUrl, p.Activo,
        p.FechaCreacion, p.FechaModificacion
    FROM Inventario.Productos p
    INNER JOIN Inventario.Categorias     c ON c.Id = p.CategoriaId
    INNER JOIN Inventario.UnidadesMedida u ON u.Id = p.UnidadMedidaId
    WHERE p.Codigo = @Codigo AND p.Activo = 1;

END;
GO

-- SEARCH — búsqueda por nombre o código
IF OBJECT_ID('Inventario.sp_Producto_Search', 'P') IS NOT NULL
    DROP PROCEDURE Inventario.sp_Producto_Search;
GO

CREATE PROCEDURE Inventario.sp_Producto_Search
    @Termino NVARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        p.Id, p.Codigo, p.Nombre, p.Descripcion,
        p.CategoriaId,      c.Nombre AS CategoriaNombre,
        p.UnidadMedidaId,   u.Nombre AS UnidadMedidaNombre,
        p.PrecioCosto, p.CostoPromedio, p.PrecioVenta,
        p.StockActual, p.StockMinimo,
        p.AplicaImpuesto, p.PorcentajeImpuesto,
        p.ImagenUrl, p.Activo,
        p.FechaCreacion, p.FechaModificacion
    FROM Inventario.Productos p
    INNER JOIN Inventario.Categorias     c ON c.Id = p.CategoriaId
    INNER JOIN Inventario.UnidadesMedida u ON u.Id = p.UnidadMedidaId
    WHERE p.Activo = 1
      AND (
          p.Nombre LIKE @Termino
          OR p.Codigo LIKE @Termino
          OR p.Descripcion LIKE @Termino
      )
    ORDER BY p.Nombre;

END;
GO

-- INSERT — retorna el nuevo Id
IF OBJECT_ID('Inventario.sp_Producto_Insert', 'P') IS NOT NULL
    DROP PROCEDURE Inventario.sp_Producto_Insert;
GO

CREATE PROCEDURE Inventario.sp_Producto_Insert
    @Codigo             NVARCHAR(50),
    @Nombre             NVARCHAR(150),
    @Descripcion        NVARCHAR(500),
    @CategoriaId        INT,
    @UnidadMedidaId     INT,
    @PrecioCosto        DECIMAL(18,4),
    @PrecioVenta        DECIMAL(18,4),
    @StockActual        DECIMAL(18,4),
    @StockMinimo        DECIMAL(18,4),
    @AplicaImpuesto     BIT,
    @PorcentajeImpuesto DECIMAL(5,2),
    @ImagenUrl          NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM Inventario.Productos WHERE Codigo = @Codigo AND Activo = 1)
    BEGIN
        RAISERROR('Ya existe un producto con el código "%s".', 16, 1, @Codigo);
        RETURN;
    END

    INSERT INTO Inventario.Productos
        (Codigo, Nombre, Descripcion, CategoriaId, UnidadMedidaId,
         PrecioCosto, PrecioVenta, StockActual, StockMinimo,
         AplicaImpuesto, PorcentajeImpuesto, ImagenUrl)
    VALUES
        (@Codigo, @Nombre, @Descripcion, @CategoriaId, @UnidadMedidaId,
         @PrecioCosto, @PrecioVenta, @StockActual, @StockMinimo,
         @AplicaImpuesto, @PorcentajeImpuesto, @ImagenUrl);

    SELECT CAST(SCOPE_IDENTITY() AS INT) AS Id;

END;
GO

-- UPDATE
IF OBJECT_ID('Inventario.sp_Producto_Update', 'P') IS NOT NULL
    DROP PROCEDURE Inventario.sp_Producto_Update;
GO

CREATE PROCEDURE Inventario.sp_Producto_Update
    @Id                 INT,
    @Codigo             NVARCHAR(50),
    @Nombre             NVARCHAR(150),
    @Descripcion        NVARCHAR(500),
    @CategoriaId        INT,
    @UnidadMedidaId     INT,
    @PrecioCosto        DECIMAL(18,4),
    @PrecioVenta        DECIMAL(18,4),
    @StockMinimo        DECIMAL(18,4),
    @AplicaImpuesto     BIT,
    @PorcentajeImpuesto DECIMAL(5,2),
    @ImagenUrl          NVARCHAR(500) = NULL,
    @Activo             BIT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1 FROM Inventario.Productos
        WHERE Codigo = @Codigo AND Id <> @Id AND Activo = 1
    )
    BEGIN
        RAISERROR('Ya existe otro producto con el código "%s".', 16, 1, @Codigo);
        RETURN;
    END

    UPDATE Inventario.Productos
    SET
        Codigo              = @Codigo,
        Nombre              = @Nombre,
        Descripcion         = @Descripcion,
        CategoriaId         = @CategoriaId,
        UnidadMedidaId      = @UnidadMedidaId,
        PrecioCosto         = @PrecioCosto,
        PrecioVenta         = @PrecioVenta,
        StockMinimo         = @StockMinimo,
        AplicaImpuesto      = @AplicaImpuesto,
        PorcentajeImpuesto  = @PorcentajeImpuesto,
        ImagenUrl           = @ImagenUrl,
        Activo              = @Activo,
        FechaModificacion   = GETDATE()
    WHERE Id = @Id;

END;
GO

-- SOFT DELETE
IF OBJECT_ID('Inventario.sp_Producto_Delete', 'P') IS NOT NULL
    DROP PROCEDURE Inventario.sp_Producto_Delete;
GO

CREATE PROCEDURE Inventario.sp_Producto_Delete
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Inventario.Productos
    SET Activo = 0, FechaModificacion = GETDATE()
    WHERE Id = @Id;
END;
GO

-- STOCK BAJO
IF OBJECT_ID('Inventario.sp_Producto_GetStockBajo', 'P') IS NOT NULL
    DROP PROCEDURE Inventario.sp_Producto_GetStockBajo;
GO

CREATE PROCEDURE Inventario.sp_Producto_GetStockBajo
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        p.Id, p.Codigo, p.Nombre, p.Descripcion,
        p.CategoriaId,      c.Nombre AS CategoriaNombre,
        p.UnidadMedidaId,   u.Nombre AS UnidadMedidaNombre,
        p.PrecioCosto, p.CostoPromedio, p.PrecioVenta,
        p.StockActual, p.StockMinimo,
        p.AplicaImpuesto, p.PorcentajeImpuesto,
        p.ImagenUrl, p.Activo,
        p.FechaCreacion, p.FechaModificacion
    FROM Inventario.Productos p
    INNER JOIN Inventario.Categorias     c ON c.Id = p.CategoriaId
    INNER JOIN Inventario.UnidadesMedida u ON u.Id = p.UnidadMedidaId
    WHERE p.Activo = 1
      AND p.StockActual < p.StockMinimo
    ORDER BY (p.StockMinimo - p.StockActual) DESC;

END;
GO

-- ============================================================
-- sp_Stock_GetPorBodega
-- A.3: Consulta de stock disponible por producto y bodega.
-- Usado por FacturaService para validar antes de emitir.
-- ============================================================
IF OBJECT_ID('Inventario.sp_Stock_GetPorBodega', 'P') IS NOT NULL
    DROP PROCEDURE Inventario.sp_Stock_GetPorBodega;
GO

CREATE PROCEDURE Inventario.sp_Stock_GetPorBodega
    @ProductoId INT,
    @BodegaId   INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ISNULL(StockActual, 0)
    FROM Inventario.StockBodega
    WHERE ProductoId = @ProductoId AND BodegaId = @BodegaId;
END;
GO
