-- =============================================================
-- SPs CRUD: Compras.DevolucionesCompra
-- Incluye: creación de tablas, GetAll, GetById, Insert, Anular
-- =============================================================
USE Ventas;
GO

-- ── Tabla DevolucionesCompra ─────────────────────────────────
IF OBJECT_ID('Compras.DevolucionesCompra', 'U') IS NULL
BEGIN
    CREATE TABLE Compras.DevolucionesCompra (
        Id                INT IDENTITY(1,1) NOT NULL,
        NumeroDevolucion  NVARCHAR(20)      NOT NULL,
        OrdenCompraId     INT               NOT NULL,
        ProveedorId       INT               NOT NULL,
        BodegaId          INT               NOT NULL,
        FechaDevolucion   DATETIME          NOT NULL DEFAULT GETDATE(),
        Motivo            NVARCHAR(500)     NOT NULL DEFAULT '',
        Total             DECIMAL(18,2)     NOT NULL DEFAULT 0,
        Estado            NVARCHAR(20)      NOT NULL DEFAULT 'PROCESADA',
        UsuarioId         INT               NOT NULL,
        FechaCreacion     DATETIME          NOT NULL DEFAULT GETDATE(),
        CONSTRAINT PK_DevolucionesCompra      PRIMARY KEY (Id),
        CONSTRAINT UQ_DevolucionesCompra_Num  UNIQUE (NumeroDevolucion),
        CONSTRAINT FK_DevCompra_OC            FOREIGN KEY (OrdenCompraId) REFERENCES Compras.OrdenesCompra(Id),
        CONSTRAINT FK_DevCompra_Proveedor     FOREIGN KEY (ProveedorId)   REFERENCES Compras.Proveedores(Id),
        CONSTRAINT FK_DevCompra_Bodega        FOREIGN KEY (BodegaId)      REFERENCES Inventario.Bodegas(Id),
        CONSTRAINT FK_DevCompra_Usuario       FOREIGN KEY (UsuarioId)     REFERENCES Seguridad.Usuarios(Id),
        CONSTRAINT CK_DevCompra_Estado        CHECK (Estado IN ('PROCESADA','ANULADA'))
    );
END;
GO

-- ── Tabla DetalleDevolucionCompra ────────────────────────────
IF OBJECT_ID('Compras.DetalleDevolucionCompra', 'U') IS NULL
BEGIN
    CREATE TABLE Compras.DetalleDevolucionCompra (
        Id             INT IDENTITY(1,1) NOT NULL,
        DevolucionId   INT               NOT NULL,
        ProductoId     INT               NOT NULL,
        Cantidad       DECIMAL(18,4)     NOT NULL,
        CostoUnitario  DECIMAL(18,4)     NOT NULL,
        Subtotal       DECIMAL(18,4)     NOT NULL,
        CONSTRAINT PK_DetalleDevCompra       PRIMARY KEY (Id),
        CONSTRAINT FK_DetalleDevCompra_Dev   FOREIGN KEY (DevolucionId) REFERENCES Compras.DevolucionesCompra(Id),
        CONSTRAINT FK_DetalleDevCompra_Prod  FOREIGN KEY (ProductoId)   REFERENCES Inventario.Productos(Id)
    );
END;
GO

-- Secuencia DVC (devoluciones de compra)
IF NOT EXISTS (SELECT 1 FROM Configuracion.SecuenciasDocumento WHERE TipoDocumento = 'DVC')
    INSERT INTO Configuracion.SecuenciasDocumento
        (TipoDocumento, Descripcion, Prefijo, Longitud, ValorActual, Activo)
    VALUES ('DVC', 'Devoluciones de Compra', 'DVC', 6, 0, 1);
GO

-- =============================================================
-- Compras.sp_DevolucionCompra_GetAll
-- =============================================================
IF OBJECT_ID('Compras.sp_DevolucionCompra_GetAll', 'P') IS NOT NULL
    DROP PROCEDURE Compras.sp_DevolucionCompra_GetAll;
GO

CREATE PROCEDURE Compras.sp_DevolucionCompra_GetAll
    @Desde       DATETIME     = NULL,
    @Hasta       DATETIME     = NULL,
    @ProveedorId INT          = NULL,
    @Estado      NVARCHAR(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        d.Id,
        d.NumeroDevolucion,
        d.OrdenCompraId,
        oc.Numero               AS OrdenCompraNumero,
        d.ProveedorId,
        ISNULL(p.Nombre,'')    AS ProveedorNombre,
        d.BodegaId,
        ISNULL(b.Nombre,'')    AS BodegaNombre,
        d.FechaDevolucion,
        d.Motivo,
        d.Total,
        d.Estado,
        d.UsuarioId,
        u.NombreUsuario         AS UsuarioNombre,
        d.FechaCreacion
    FROM Compras.DevolucionesCompra d
    INNER JOIN Compras.OrdenesCompra    oc ON oc.Id = d.OrdenCompraId
    LEFT  JOIN Compras.Proveedores      p  ON p.Id  = d.ProveedorId
    LEFT  JOIN Inventario.Bodegas       b  ON b.Id  = d.BodegaId
    INNER JOIN Seguridad.Usuarios       u  ON u.Id  = d.UsuarioId
    WHERE (@Desde       IS NULL OR d.FechaDevolucion >= @Desde)
      AND (@Hasta       IS NULL OR d.FechaDevolucion <  DATEADD(DAY,1,@Hasta))
      AND (@ProveedorId IS NULL OR d.ProveedorId     = @ProveedorId)
      AND (@Estado      IS NULL OR d.Estado           = @Estado)
    ORDER BY d.FechaDevolucion DESC;
END;
GO

-- =============================================================
-- Compras.sp_DevolucionCompra_GetById
-- =============================================================
IF OBJECT_ID('Compras.sp_DevolucionCompra_GetById', 'P') IS NOT NULL
    DROP PROCEDURE Compras.sp_DevolucionCompra_GetById;
GO

CREATE PROCEDURE Compras.sp_DevolucionCompra_GetById
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        d.Id, d.NumeroDevolucion, d.OrdenCompraId, oc.Numero AS OrdenCompraNumero,
        d.ProveedorId, ISNULL(p.Nombre,'') AS ProveedorNombre,
        d.BodegaId, ISNULL(b.Nombre,'') AS BodegaNombre,
        d.FechaDevolucion, d.Motivo, d.Total, d.Estado,
        d.UsuarioId, u.NombreUsuario AS UsuarioNombre, d.FechaCreacion
    FROM Compras.DevolucionesCompra d
    INNER JOIN Compras.OrdenesCompra    oc ON oc.Id = d.OrdenCompraId
    LEFT  JOIN Compras.Proveedores      p  ON p.Id  = d.ProveedorId
    LEFT  JOIN Inventario.Bodegas       b  ON b.Id  = d.BodegaId
    INNER JOIN Seguridad.Usuarios       u  ON u.Id  = d.UsuarioId
    WHERE d.Id = @Id;

    SELECT
        dd.Id, dd.DevolucionId, dd.ProductoId,
        pr.Nombre AS ProductoNombre, pr.Codigo AS ProductoCodigo,
        dd.Cantidad, dd.CostoUnitario, dd.Subtotal
    FROM Compras.DetalleDevolucionCompra dd
    INNER JOIN Inventario.Productos pr ON pr.Id = dd.ProductoId
    WHERE dd.DevolucionId = @Id;
END;
GO

-- =============================================================
-- Compras.sp_DevolucionCompra_GetDetalle
-- =============================================================
IF OBJECT_ID('Compras.sp_DevolucionCompra_GetDetalle', 'P') IS NOT NULL
    DROP PROCEDURE Compras.sp_DevolucionCompra_GetDetalle;
GO

CREATE PROCEDURE Compras.sp_DevolucionCompra_GetDetalle
    @DevolucionId INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        dd.Id, dd.DevolucionId, dd.ProductoId,
        pr.Nombre AS ProductoNombre, pr.Codigo AS ProductoCodigo,
        dd.Cantidad, dd.CostoUnitario, dd.Subtotal
    FROM Compras.DetalleDevolucionCompra dd
    INNER JOIN Inventario.Productos pr ON pr.Id = dd.ProductoId
    WHERE dd.DevolucionId = @DevolucionId;
END;
GO

-- =============================================================
-- Compras.sp_DevolucionCompra_Insert
-- @Detalle : JSON [{"ProductoId":1,"Cantidad":2,"CostoUnitario":5.00}, ...]
-- =============================================================
IF OBJECT_ID('Compras.sp_DevolucionCompra_Insert', 'P') IS NOT NULL
    DROP PROCEDURE Compras.sp_DevolucionCompra_Insert;
GO

CREATE PROCEDURE Compras.sp_DevolucionCompra_Insert
    @OrdenCompraId INT,
    @ProveedorId   INT,
    @BodegaId      INT,
    @Motivo        NVARCHAR(500),
    @UsuarioId     INT,
    @Detalle       NVARCHAR(MAX)   -- JSON
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM Compras.OrdenesCompra WHERE Id = @OrdenCompraId AND Estado = 'RECIBIDA')
            THROW 50070, 'La orden de compra no existe o no está recibida.', 1;

        IF ISNULL(@Detalle, '[]') = '[]' OR LEN(@Detalle) < 5
            THROW 50071, 'Debe seleccionar al menos un producto a devolver.', 1;

        -- Número secuencial
        DECLARE @NumDev NVARCHAR(20);
        EXEC Configuracion.sp_SecuenciaDocumento_SiguienteNumero 'DVC', @NumDev OUTPUT;

        -- Total
        DECLARE @Total DECIMAL(18,2);
        SELECT @Total = ISNULL(SUM(CAST(j.Cantidad AS DECIMAL(18,4)) * CAST(j.CostoUnitario AS DECIMAL(18,4))), 0)
        FROM OPENJSON(@Detalle)
        WITH (Cantidad DECIMAL(18,4), CostoUnitario DECIMAL(18,4)) j;

        -- Cabecera
        INSERT INTO Compras.DevolucionesCompra
            (NumeroDevolucion, OrdenCompraId, ProveedorId, BodegaId, FechaDevolucion, Motivo, Total, Estado, UsuarioId, FechaCreacion)
        VALUES
            (@NumDev, @OrdenCompraId, @ProveedorId, @BodegaId, GETDATE(), @Motivo, @Total, 'PROCESADA', @UsuarioId, GETDATE());

        DECLARE @DevId INT = SCOPE_IDENTITY();

        -- Detalle + Kardex SAL (sale del almacén de vuelta al proveedor)
        DECLARE @ProdId    INT;
        DECLARE @Cant      DECIMAL(18,4);
        DECLARE @Costo     DECIMAL(18,4);

        DECLARE cur CURSOR LOCAL FAST_FORWARD FOR
            SELECT CAST(j.ProductoId AS INT), CAST(j.Cantidad AS DECIMAL(18,4)), CAST(j.CostoUnitario AS DECIMAL(18,4))
            FROM OPENJSON(@Detalle)
            WITH (ProductoId INT, Cantidad DECIMAL(18,4), CostoUnitario DECIMAL(18,4)) j;
        OPEN cur;
        FETCH NEXT FROM cur INTO @ProdId, @Cant, @Costo;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            INSERT INTO Compras.DetalleDevolucionCompra (DevolucionId, ProductoId, Cantidad, CostoUnitario, Subtotal)
            VALUES (@DevId, @ProdId, @Cant, @Costo, @Cant * @Costo);

            EXEC Inventario.sp_Kardex_Registrar
                @ProductoId          = @ProdId,
                @BodegaId            = @BodegaId,
                @TipoMovimiento      = 'SAL',
                @Cantidad            = @Cant,
                @CostoUnitario       = @Costo,
                @Concepto            = 'DEVOLUCION',
                @DocumentoReferencia = @NumDev,
                @AfectaCosto         = 0,
                @UsuarioId           = @UsuarioId;

            FETCH NEXT FROM cur INTO @ProdId, @Cant, @Costo;
        END;
        CLOSE cur; DEALLOCATE cur;

        COMMIT TRANSACTION;
        SELECT @DevId AS Id, @NumDev AS NumeroDevolucion;
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- =============================================================
-- Compras.sp_DevolucionCompra_Anular
-- =============================================================
IF OBJECT_ID('Compras.sp_DevolucionCompra_Anular', 'P') IS NOT NULL
    DROP PROCEDURE Compras.sp_DevolucionCompra_Anular;
GO

CREATE PROCEDURE Compras.sp_DevolucionCompra_Anular
    @Id        INT,
    @UsuarioId INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    BEGIN TRY
        DECLARE @Estado   NVARCHAR(20);
        DECLARE @BodegaId INT;
        DECLARE @NumDev   NVARCHAR(20);

        SELECT @Estado = Estado, @BodegaId = BodegaId, @NumDev = NumeroDevolucion
        FROM Compras.DevolucionesCompra WHERE Id = @Id;

        IF @Estado IS NULL THROW 50075, 'Devolución no encontrada.', 1;
        IF @Estado = 'ANULADA' THROW 50076, 'La devolución ya está anulada.', 1;

        -- Revertir kardex: ENT (regresa el stock que salió)
        DECLARE @ProdId INT, @Cant DECIMAL(18,4), @Costo DECIMAL(18,4);
        DECLARE cur CURSOR LOCAL FAST_FORWARD FOR
            SELECT ProductoId, Cantidad, CostoUnitario
            FROM Compras.DetalleDevolucionCompra WHERE DevolucionId = @Id;
        OPEN cur;
        FETCH NEXT FROM cur INTO @ProdId, @Cant, @Costo;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            EXEC Inventario.sp_Kardex_Registrar
                @ProductoId          = @ProdId,
                @BodegaId            = @BodegaId,
                @TipoMovimiento      = 'ENT',
                @Cantidad            = @Cant,
                @CostoUnitario       = @Costo,
                @Concepto            = 'AJUSTE_ENT',
                @DocumentoReferencia = @NumDev,
                @AfectaCosto         = 0,
                @UsuarioId           = @UsuarioId;
            FETCH NEXT FROM cur INTO @ProdId, @Cant, @Costo;
        END;
        CLOSE cur; DEALLOCATE cur;

        UPDATE Compras.DevolucionesCompra SET Estado = 'ANULADA' WHERE Id = @Id;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO
