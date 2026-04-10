-- ============================================================
-- MIGRATION 40: Vincular CuentaContableId en Clientes,
--               Productos y Proveedores
-- Ejecutar en: Ventas (base de datos principal)
-- ============================================================
USE Ventas;
GO

-- 1. Columna en Clientes.Clientes
IF NOT EXISTS (
    SELECT 1 FROM sys.columns
    WHERE object_id = OBJECT_ID('Clientes.Clientes') AND name = 'CuentaContableId'
)
    ALTER TABLE Clientes.Clientes ADD CuentaContableId INT NULL;
GO

-- 2. Columna en Inventario.Productos
IF NOT EXISTS (
    SELECT 1 FROM sys.columns
    WHERE object_id = OBJECT_ID('Inventario.Productos') AND name = 'CuentaContableId'
)
    ALTER TABLE Inventario.Productos ADD CuentaContableId INT NULL;
GO

-- 3. Columna en Compras.Proveedores
IF NOT EXISTS (
    SELECT 1 FROM sys.columns
    WHERE object_id = OBJECT_ID('Compras.Proveedores') AND name = 'CuentaContableId'
)
    ALTER TABLE Compras.Proveedores ADD CuentaContableId INT NULL;
GO

-- ============================================================
-- SP_Cliente_GetAll  (incluye CuentaContableId)
-- ============================================================
IF OBJECT_ID('Clientes.sp_Cliente_GetAll', 'P') IS NOT NULL DROP PROCEDURE Clientes.sp_Cliente_GetAll;
GO
CREATE PROCEDURE Clientes.sp_Cliente_GetAll AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, Identificacion, TipoIdentificacion, NombreCompleto,
           Email, Telefono, Direccion, Ciudad,
           LimiteCredito, SaldoDeudor, Categoria, Activo,
           FechaCreacion, FechaModificacion, CuentaContableId
    FROM Clientes.Clientes
    WHERE Activo = 1
    ORDER BY NombreCompleto;
END;
GO

-- ============================================================
-- sp_Cliente_GetById
-- ============================================================
IF OBJECT_ID('Clientes.sp_Cliente_GetById', 'P') IS NOT NULL DROP PROCEDURE Clientes.sp_Cliente_GetById;
GO
CREATE PROCEDURE Clientes.sp_Cliente_GetById @Id INT AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, Identificacion, TipoIdentificacion, NombreCompleto,
           Email, Telefono, Direccion, Ciudad,
           LimiteCredito, SaldoDeudor, Categoria, Activo,
           FechaCreacion, FechaModificacion, CuentaContableId
    FROM Clientes.Clientes
    WHERE Id = @Id AND Activo = 1;
END;
GO

-- ============================================================
-- sp_Cliente_GetByIdentificacion
-- ============================================================
IF OBJECT_ID('Clientes.sp_Cliente_GetByIdentificacion', 'P') IS NOT NULL DROP PROCEDURE Clientes.sp_Cliente_GetByIdentificacion;
GO
CREATE PROCEDURE Clientes.sp_Cliente_GetByIdentificacion @Identificacion NVARCHAR(20) AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 1 Id, Identificacion, TipoIdentificacion, NombreCompleto,
           Email, Telefono, Direccion, Ciudad,
           LimiteCredito, SaldoDeudor, Categoria, Activo,
           FechaCreacion, FechaModificacion, CuentaContableId
    FROM Clientes.Clientes
    WHERE Identificacion = @Identificacion AND Activo = 1;
END;
GO

-- ============================================================
-- sp_Cliente_Search
-- ============================================================
IF OBJECT_ID('Clientes.sp_Cliente_Search', 'P') IS NOT NULL DROP PROCEDURE Clientes.sp_Cliente_Search;
GO
CREATE PROCEDURE Clientes.sp_Cliente_Search @Termino NVARCHAR(100) AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, Identificacion, TipoIdentificacion, NombreCompleto,
           Email, Telefono, Direccion, Ciudad,
           LimiteCredito, SaldoDeudor, Categoria, Activo,
           FechaCreacion, FechaModificacion, CuentaContableId
    FROM Clientes.Clientes
    WHERE Activo = 1
      AND (NombreCompleto LIKE @Termino OR Identificacion LIKE @Termino
           OR Email LIKE @Termino OR Telefono LIKE @Termino)
    ORDER BY NombreCompleto;
END;
GO

-- ============================================================
-- sp_Cliente_Insert
-- ============================================================
IF OBJECT_ID('Clientes.sp_Cliente_Insert', 'P') IS NOT NULL DROP PROCEDURE Clientes.sp_Cliente_Insert;
GO
CREATE PROCEDURE Clientes.sp_Cliente_Insert
    @Identificacion     NVARCHAR(20),
    @TipoIdentificacion NVARCHAR(5),
    @NombreCompleto     NVARCHAR(200),
    @Email              NVARCHAR(150) = NULL,
    @Telefono           NVARCHAR(20)  = NULL,
    @Direccion          NVARCHAR(300) = NULL,
    @Ciudad             NVARCHAR(100) = NULL,
    @LimiteCredito      DECIMAL(18,2) = 0,
    @Categoria          NVARCHAR(20)  = 'REGULAR',
    @CuentaContableId   INT           = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Clientes.Clientes
        (Identificacion, TipoIdentificacion, NombreCompleto,
         Email, Telefono, Direccion, Ciudad,
         LimiteCredito, SaldoDeudor, Categoria, Activo, FechaCreacion, CuentaContableId)
    VALUES
        (@Identificacion, @TipoIdentificacion, @NombreCompleto,
         @Email, @Telefono, @Direccion, @Ciudad,
         @LimiteCredito, 0, @Categoria, 1, GETDATE(), @CuentaContableId);
    SELECT CAST(SCOPE_IDENTITY() AS INT) AS Id;
END;
GO

-- ============================================================
-- sp_Cliente_Update
-- ============================================================
IF OBJECT_ID('Clientes.sp_Cliente_Update', 'P') IS NOT NULL DROP PROCEDURE Clientes.sp_Cliente_Update;
GO
CREATE PROCEDURE Clientes.sp_Cliente_Update
    @Id                 INT,
    @Identificacion     NVARCHAR(20),
    @TipoIdentificacion NVARCHAR(5),
    @NombreCompleto     NVARCHAR(200),
    @Email              NVARCHAR(150) = NULL,
    @Telefono           NVARCHAR(20)  = NULL,
    @Direccion          NVARCHAR(300) = NULL,
    @Ciudad             NVARCHAR(100) = NULL,
    @LimiteCredito      DECIMAL(18,2) = 0,
    @Categoria          NVARCHAR(20)  = 'REGULAR',
    @Activo             BIT           = 1,
    @CuentaContableId   INT           = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Clientes.Clientes
    SET Identificacion     = @Identificacion,
        TipoIdentificacion = @TipoIdentificacion,
        NombreCompleto     = @NombreCompleto,
        Email              = @Email,
        Telefono           = @Telefono,
        Direccion          = @Direccion,
        Ciudad             = @Ciudad,
        LimiteCredito      = @LimiteCredito,
        Categoria          = @Categoria,
        Activo             = @Activo,
        CuentaContableId   = @CuentaContableId,
        FechaModificacion  = GETDATE()
    WHERE Id = @Id;
END;
GO

-- ============================================================
-- sp_Producto_GetAll  (incluye CuentaContableId)
-- ============================================================
IF OBJECT_ID('Inventario.sp_Producto_GetAll', 'P') IS NOT NULL DROP PROCEDURE Inventario.sp_Producto_GetAll;
GO
CREATE PROCEDURE Inventario.sp_Producto_GetAll AS
BEGIN
    SET NOCOUNT ON;
    SELECT p.Id, p.Codigo, p.Nombre, p.Descripcion,
           p.CategoriaId,    c.Nombre AS CategoriaNombre,
           p.UnidadMedidaId, u.Nombre AS UnidadMedidaNombre,
           p.PrecioCosto, p.CostoPromedio, p.PrecioVenta,
           p.StockMinimo, p.AplicaImpuesto, p.PorcentajeImpuesto,
           p.ImagenUrl, p.Activo, p.FechaCreacion, p.FechaModificacion,
           p.CuentaContableId,
           ISNULL((SELECT SUM(spb.Stock) FROM Inventario.StockPorBodega spb
                   WHERE spb.ProductoId = p.Id), 0) AS StockActual
    FROM Inventario.Productos p
    LEFT JOIN Inventario.Categorias  c ON c.Id = p.CategoriaId
    LEFT JOIN Inventario.UnidadesMedida u ON u.Id = p.UnidadMedidaId
    WHERE p.Activo = 1
    ORDER BY p.Nombre;
END;
GO

-- ============================================================
-- sp_Producto_GetById
-- ============================================================
IF OBJECT_ID('Inventario.sp_Producto_GetById', 'P') IS NOT NULL DROP PROCEDURE Inventario.sp_Producto_GetById;
GO
CREATE PROCEDURE Inventario.sp_Producto_GetById @Id INT AS
BEGIN
    SET NOCOUNT ON;
    SELECT p.Id, p.Codigo, p.Nombre, p.Descripcion,
           p.CategoriaId,    c.Nombre AS CategoriaNombre,
           p.UnidadMedidaId, u.Nombre AS UnidadMedidaNombre,
           p.PrecioCosto, p.CostoPromedio, p.PrecioVenta,
           p.StockMinimo, p.AplicaImpuesto, p.PorcentajeImpuesto,
           p.ImagenUrl, p.Activo, p.FechaCreacion, p.FechaModificacion,
           p.CuentaContableId,
           ISNULL((SELECT SUM(spb.Stock) FROM Inventario.StockPorBodega spb
                   WHERE spb.ProductoId = p.Id), 0) AS StockActual
    FROM Inventario.Productos p
    LEFT JOIN Inventario.Categorias  c ON c.Id = p.CategoriaId
    LEFT JOIN Inventario.UnidadesMedida u ON u.Id = p.UnidadMedidaId
    WHERE p.Id = @Id AND p.Activo = 1;
END;
GO

-- ============================================================
-- sp_Producto_Search
-- ============================================================
IF OBJECT_ID('Inventario.sp_Producto_Search', 'P') IS NOT NULL DROP PROCEDURE Inventario.sp_Producto_Search;
GO
CREATE PROCEDURE Inventario.sp_Producto_Search @Termino NVARCHAR(100) AS
BEGIN
    SET NOCOUNT ON;
    SELECT p.Id, p.Codigo, p.Nombre, p.Descripcion,
           p.CategoriaId,    c.Nombre AS CategoriaNombre,
           p.UnidadMedidaId, u.Nombre AS UnidadMedidaNombre,
           p.PrecioCosto, p.CostoPromedio, p.PrecioVenta,
           p.StockMinimo, p.AplicaImpuesto, p.PorcentajeImpuesto,
           p.ImagenUrl, p.Activo, p.FechaCreacion, p.FechaModificacion,
           p.CuentaContableId,
           ISNULL((SELECT SUM(spb.Stock) FROM Inventario.StockPorBodega spb
                   WHERE spb.ProductoId = p.Id), 0) AS StockActual
    FROM Inventario.Productos p
    LEFT JOIN Inventario.Categorias  c ON c.Id = p.CategoriaId
    LEFT JOIN Inventario.UnidadesMedida u ON u.Id = p.UnidadMedidaId
    WHERE p.Activo = 1
      AND (p.Nombre LIKE @Termino OR p.Codigo LIKE @Termino)
    ORDER BY p.Nombre;
END;
GO

-- ============================================================
-- sp_Producto_Insert
-- ============================================================
IF OBJECT_ID('Inventario.sp_Producto_Insert', 'P') IS NOT NULL DROP PROCEDURE Inventario.sp_Producto_Insert;
GO
CREATE PROCEDURE Inventario.sp_Producto_Insert
    @Codigo             NVARCHAR(50),
    @Nombre             NVARCHAR(200),
    @Descripcion        NVARCHAR(500)  = '',
    @CategoriaId        INT,
    @UnidadMedidaId     INT,
    @PrecioCosto        DECIMAL(18,4)  = 0,
    @PrecioVenta        DECIMAL(18,4)  = 0,
    @StockActual        DECIMAL(18,4)  = 0,
    @StockMinimo        DECIMAL(18,4)  = 0,
    @AplicaImpuesto     BIT            = 1,
    @PorcentajeImpuesto DECIMAL(5,2)   = 15,
    @ImagenUrl          NVARCHAR(500)  = NULL,
    @CuentaContableId   INT            = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Inventario.Productos
        (Codigo, Nombre, Descripcion, CategoriaId, UnidadMedidaId,
         PrecioCosto, CostoPromedio, PrecioVenta, StockMinimo,
         AplicaImpuesto, PorcentajeImpuesto, ImagenUrl,
         Activo, FechaCreacion, CuentaContableId)
    VALUES
        (@Codigo, @Nombre, @Descripcion, @CategoriaId, @UnidadMedidaId,
         @PrecioCosto, @PrecioCosto, @PrecioVenta, @StockMinimo,
         @AplicaImpuesto, @PorcentajeImpuesto, @ImagenUrl,
         1, GETDATE(), @CuentaContableId);
    SELECT CAST(SCOPE_IDENTITY() AS INT) AS Id;
END;
GO

-- ============================================================
-- sp_Producto_Update
-- ============================================================
IF OBJECT_ID('Inventario.sp_Producto_Update', 'P') IS NOT NULL DROP PROCEDURE Inventario.sp_Producto_Update;
GO
CREATE PROCEDURE Inventario.sp_Producto_Update
    @Id                 INT,
    @Codigo             NVARCHAR(50),
    @Nombre             NVARCHAR(200),
    @Descripcion        NVARCHAR(500)  = '',
    @CategoriaId        INT,
    @UnidadMedidaId     INT,
    @PrecioCosto        DECIMAL(18,4)  = 0,
    @PrecioVenta        DECIMAL(18,4)  = 0,
    @StockMinimo        DECIMAL(18,4)  = 0,
    @AplicaImpuesto     BIT            = 1,
    @PorcentajeImpuesto DECIMAL(5,2)   = 15,
    @ImagenUrl          NVARCHAR(500)  = NULL,
    @Activo             BIT            = 1,
    @CuentaContableId   INT            = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Inventario.Productos
    SET Codigo             = @Codigo,
        Nombre             = @Nombre,
        Descripcion        = @Descripcion,
        CategoriaId        = @CategoriaId,
        UnidadMedidaId     = @UnidadMedidaId,
        PrecioCosto        = @PrecioCosto,
        PrecioVenta        = @PrecioVenta,
        StockMinimo        = @StockMinimo,
        AplicaImpuesto     = @AplicaImpuesto,
        PorcentajeImpuesto = @PorcentajeImpuesto,
        ImagenUrl          = @ImagenUrl,
        Activo             = @Activo,
        CuentaContableId   = @CuentaContableId,
        FechaModificacion  = GETDATE()
    WHERE Id = @Id;
END;
GO

-- ============================================================
-- sp_Proveedor_GetAll  (incluye CuentaContableId)
-- ============================================================
IF OBJECT_ID('Compras.sp_Proveedor_GetAll', 'P') IS NOT NULL DROP PROCEDURE Compras.sp_Proveedor_GetAll;
GO
CREATE PROCEDURE Compras.sp_Proveedor_GetAll AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, Nombre, RUC, Telefono, Email, Direccion, Activo, FechaCreacion, CuentaContableId
    FROM Compras.Proveedores
    WHERE Activo = 1
    ORDER BY Nombre;
END;
GO

-- ============================================================
-- sp_Proveedor_GetById
-- ============================================================
IF OBJECT_ID('Compras.sp_Proveedor_GetById', 'P') IS NOT NULL DROP PROCEDURE Compras.sp_Proveedor_GetById;
GO
CREATE PROCEDURE Compras.sp_Proveedor_GetById @Id INT AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, Nombre, RUC, Telefono, Email, Direccion, Activo, FechaCreacion, CuentaContableId
    FROM Compras.Proveedores
    WHERE Id = @Id;
END;
GO

-- ============================================================
-- sp_Proveedor_Insert
-- ============================================================
IF OBJECT_ID('Compras.sp_Proveedor_Insert', 'P') IS NOT NULL DROP PROCEDURE Compras.sp_Proveedor_Insert;
GO
CREATE PROCEDURE Compras.sp_Proveedor_Insert
    @Nombre           NVARCHAR(150),
    @RUC              NVARCHAR(20),
    @Telefono         NVARCHAR(20)  = '',
    @Email            NVARCHAR(100) = '',
    @Direccion        NVARCHAR(300) = '',
    @CuentaContableId INT           = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM Compras.Proveedores WHERE RUC = @RUC AND Activo = 1)
        THROW 50010, 'Ya existe un proveedor con ese RUC.', 1;

    INSERT INTO Compras.Proveedores (Nombre, RUC, Telefono, Email, Direccion, CuentaContableId)
    VALUES (@Nombre, @RUC, @Telefono, @Email, @Direccion, @CuentaContableId);
    SELECT CAST(SCOPE_IDENTITY() AS INT) AS Id;
END;
GO

-- ============================================================
-- sp_Proveedor_Update
-- ============================================================
IF OBJECT_ID('Compras.sp_Proveedor_Update', 'P') IS NOT NULL DROP PROCEDURE Compras.sp_Proveedor_Update;
GO
CREATE PROCEDURE Compras.sp_Proveedor_Update
    @Id               INT,
    @Nombre           NVARCHAR(150),
    @RUC              NVARCHAR(20),
    @Telefono         NVARCHAR(20)  = '',
    @Email            NVARCHAR(100) = '',
    @Direccion        NVARCHAR(300) = '',
    @Activo           BIT           = 1,
    @CuentaContableId INT           = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM Compras.Proveedores WHERE RUC = @RUC AND Id <> @Id AND Activo = 1)
        THROW 50010, 'Ya existe otro proveedor con ese RUC.', 1;

    UPDATE Compras.Proveedores
    SET Nombre           = @Nombre,
        RUC              = @RUC,
        Telefono         = @Telefono,
        Email            = @Email,
        Direccion        = @Direccion,
        Activo           = @Activo,
        CuentaContableId = @CuentaContableId
    WHERE Id = @Id;
END;
GO

PRINT 'Migration 40 aplicada correctamente.';
GO
