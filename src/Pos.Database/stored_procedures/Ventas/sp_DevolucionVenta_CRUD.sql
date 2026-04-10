-- =============================================================
-- SPs CRUD: Ventas.DevolucionesVenta
-- Incluye: creación de tablas, GetAll, GetById, Insert, Anular
-- =============================================================
USE Ventas;
GO

-- ── Tabla DevolucionesVenta ──────────────────────────────────
IF OBJECT_ID('Ventas.DevolucionesVenta', 'U') IS NULL
BEGIN
    CREATE TABLE Ventas.DevolucionesVenta (
        Id                INT IDENTITY(1,1) NOT NULL,
        NumeroDevolucion  NVARCHAR(20)      NOT NULL,
        FacturaId         INT               NOT NULL,
        ClienteId         INT               NOT NULL,
        BodegaId          INT               NOT NULL,
        FechaDevolucion   DATETIME          NOT NULL DEFAULT GETDATE(),
        Motivo            NVARCHAR(500)     NOT NULL DEFAULT '',
        Total             DECIMAL(18,2)     NOT NULL DEFAULT 0,
        Estado            NVARCHAR(20)      NOT NULL DEFAULT 'PROCESADA',
        UsuarioId         INT               NOT NULL,
        FechaCreacion     DATETIME          NOT NULL DEFAULT GETDATE(),
        CONSTRAINT PK_DevolucionesVenta      PRIMARY KEY (Id),
        CONSTRAINT UQ_DevolucionesVenta_Num  UNIQUE (NumeroDevolucion),
        CONSTRAINT FK_DevVenta_Factura       FOREIGN KEY (FacturaId)  REFERENCES Ventas.Facturas(Id),
        CONSTRAINT FK_DevVenta_Bodega        FOREIGN KEY (BodegaId)   REFERENCES Inventario.Bodegas(Id),
        CONSTRAINT FK_DevVenta_Usuario       FOREIGN KEY (UsuarioId)  REFERENCES Seguridad.Usuarios(Id),
        CONSTRAINT CK_DevVenta_Estado        CHECK (Estado IN ('PROCESADA','ANULADA'))
    );
END;
GO

-- ── Tabla DetalleDevolucionVenta ─────────────────────────────
IF OBJECT_ID('Ventas.DetalleDevolucionVenta', 'U') IS NULL
BEGIN
    CREATE TABLE Ventas.DetalleDevolucionVenta (
        Id             INT IDENTITY(1,1) NOT NULL,
        DevolucionId   INT               NOT NULL,
        ProductoId     INT               NOT NULL,
        Cantidad       DECIMAL(18,4)     NOT NULL,
        PrecioUnitario DECIMAL(18,4)     NOT NULL,
        Subtotal       DECIMAL(18,4)     NOT NULL,
        CONSTRAINT PK_DetalleDevVenta       PRIMARY KEY (Id),
        CONSTRAINT FK_DetalleDevVenta_Dev   FOREIGN KEY (DevolucionId) REFERENCES Ventas.DevolucionesVenta(Id),
        CONSTRAINT FK_DetalleDevVenta_Prod  FOREIGN KEY (ProductoId)   REFERENCES Inventario.Productos(Id)
    );
END;
GO

-- Secuencia DEV (devoluciones de ventas)
IF NOT EXISTS (SELECT 1 FROM Configuracion.SecuenciasDocumento WHERE TipoDocumento = 'DEV')
    INSERT INTO Configuracion.SecuenciasDocumento
        (TipoDocumento, Descripcion, Prefijo, Longitud, ValorActual, Activo)
    VALUES ('DEV', 'Devoluciones de Venta', 'DEV', 6, 0, 1);
GO

-- =============================================================
-- Ventas.sp_DevolucionVenta_GetAll
-- =============================================================
IF OBJECT_ID('Ventas.sp_DevolucionVenta_GetAll', 'P') IS NOT NULL
    DROP PROCEDURE Ventas.sp_DevolucionVenta_GetAll;
GO

CREATE PROCEDURE Ventas.sp_DevolucionVenta_GetAll
    @Desde     DATETIME     = NULL,
    @Hasta     DATETIME     = NULL,
    @ClienteId INT          = NULL,
    @Estado    NVARCHAR(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        d.Id,
        d.NumeroDevolucion,
        d.FacturaId,
        f.NumeroFactura,
        d.ClienteId,
        ISNULL(cl.NombreCompleto,'')  AS ClienteNombre,
        ISNULL(cl.Identificacion,'')  AS ClienteIdentificacion,
        d.BodegaId,
        ISNULL(b.Nombre,'')           AS BodegaNombre,
        d.FechaDevolucion,
        d.Motivo,
        d.Total,
        d.Estado,
        d.UsuarioId,
        u.NombreUsuario             AS UsuarioNombre,
        d.FechaCreacion
    FROM Ventas.DevolucionesVenta d
    INNER JOIN Ventas.Facturas        f  ON f.Id  = d.FacturaId
    LEFT  JOIN Clientes.Clientes      cl ON cl.Id = d.ClienteId
    LEFT  JOIN Inventario.Bodegas     b  ON b.Id  = d.BodegaId
    INNER JOIN Seguridad.Usuarios     u  ON u.Id  = d.UsuarioId
    WHERE (@Desde     IS NULL OR d.FechaDevolucion >= @Desde)
      AND (@Hasta     IS NULL OR d.FechaDevolucion <  DATEADD(DAY,1,@Hasta))
      AND (@ClienteId IS NULL OR d.ClienteId       = @ClienteId)
      AND (@Estado    IS NULL OR d.Estado           = @Estado)
    ORDER BY d.FechaDevolucion DESC;
END;
GO

-- =============================================================
-- Ventas.sp_DevolucionVenta_GetById
-- =============================================================
IF OBJECT_ID('Ventas.sp_DevolucionVenta_GetById', 'P') IS NOT NULL
    DROP PROCEDURE Ventas.sp_DevolucionVenta_GetById;
GO

CREATE PROCEDURE Ventas.sp_DevolucionVenta_GetById
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        d.Id, d.NumeroDevolucion, d.FacturaId, f.NumeroFactura,
        d.ClienteId, ISNULL(cl.NombreCompleto,'') AS ClienteNombre,
        ISNULL(cl.Identificacion,'') AS ClienteIdentificacion,
        d.BodegaId, ISNULL(b.Nombre,'') AS BodegaNombre,
        d.FechaDevolucion, d.Motivo, d.Total, d.Estado,
        d.UsuarioId, u.NombreUsuario AS UsuarioNombre, d.FechaCreacion
    FROM Ventas.DevolucionesVenta d
    INNER JOIN Ventas.Facturas        f  ON f.Id  = d.FacturaId
    LEFT  JOIN Clientes.Clientes      cl ON cl.Id = d.ClienteId
    LEFT  JOIN Inventario.Bodegas     b  ON b.Id  = d.BodegaId
    INNER JOIN Seguridad.Usuarios     u  ON u.Id  = d.UsuarioId
    WHERE d.Id = @Id;

    SELECT
        dd.Id, dd.DevolucionId, dd.ProductoId,
        p.Nombre AS ProductoNombre, p.Codigo AS ProductoCodigo,
        dd.Cantidad, dd.PrecioUnitario, dd.Subtotal
    FROM Ventas.DetalleDevolucionVenta dd
    INNER JOIN Inventario.Productos p ON p.Id = dd.ProductoId
    WHERE dd.DevolucionId = @Id;
END;
GO

-- =============================================================
-- Ventas.sp_DevolucionVenta_GetDetalle
-- =============================================================
IF OBJECT_ID('Ventas.sp_DevolucionVenta_GetDetalle', 'P') IS NOT NULL
    DROP PROCEDURE Ventas.sp_DevolucionVenta_GetDetalle;
GO

CREATE PROCEDURE Ventas.sp_DevolucionVenta_GetDetalle
    @DevolucionId INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        dd.Id, dd.DevolucionId, dd.ProductoId,
        p.Nombre AS ProductoNombre, p.Codigo AS ProductoCodigo,
        dd.Cantidad, dd.PrecioUnitario, dd.Subtotal
    FROM Ventas.DetalleDevolucionVenta dd
    INNER JOIN Inventario.Productos p ON p.Id = dd.ProductoId
    WHERE dd.DevolucionId = @DevolucionId;
END;
GO

-- =============================================================
-- Ventas.sp_DevolucionVenta_Insert
-- @Detalle : JSON  [{"ProductoId":1,"Cantidad":2,"PrecioUnitario":10.00}, ...]
-- =============================================================
IF OBJECT_ID('Ventas.sp_DevolucionVenta_Insert', 'P') IS NOT NULL
    DROP PROCEDURE Ventas.sp_DevolucionVenta_Insert;
GO

CREATE PROCEDURE Ventas.sp_DevolucionVenta_Insert
    @FacturaId  INT,
    @ClienteId  INT,
    @BodegaId   INT,
    @Motivo     NVARCHAR(500),
    @UsuarioId  INT,
    @Detalle    NVARCHAR(MAX)   -- JSON
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM Ventas.Facturas WHERE Id = @FacturaId AND Estado = 'EMITIDA')
            THROW 50060, 'La factura no existe o no está emitida.', 1;

        IF ISNULL(@Detalle, '[]') = '[]' OR LEN(@Detalle) < 5
            THROW 50061, 'Debe seleccionar al menos un producto a devolver.', 1;

        -- Número secuencial
        DECLARE @NumDev NVARCHAR(20);
        EXEC Configuracion.sp_SecuenciaDocumento_SiguienteNumero 'DEV', @NumDev OUTPUT;

        -- Total
        DECLARE @Total DECIMAL(18,2);
        SELECT @Total = ISNULL(SUM(CAST(j.Cantidad AS DECIMAL(18,4)) * CAST(j.PrecioUnitario AS DECIMAL(18,4))), 0)
        FROM OPENJSON(@Detalle)
        WITH (Cantidad DECIMAL(18,4), PrecioUnitario DECIMAL(18,4)) j;

        -- Cabecera
        INSERT INTO Ventas.DevolucionesVenta
            (NumeroDevolucion, FacturaId, ClienteId, BodegaId, FechaDevolucion, Motivo, Total, Estado, UsuarioId, FechaCreacion)
        VALUES
            (@NumDev, @FacturaId, @ClienteId, @BodegaId, GETDATE(), @Motivo, @Total, 'PROCESADA', @UsuarioId, GETDATE());

        DECLARE @DevId INT = SCOPE_IDENTITY();

        -- Detalle + Kardex
        DECLARE @ProdId    INT;
        DECLARE @Cant      DECIMAL(18,4);
        DECLARE @Precio    DECIMAL(18,4);

        DECLARE cur CURSOR LOCAL FAST_FORWARD FOR
            SELECT CAST(j.ProductoId AS INT), CAST(j.Cantidad AS DECIMAL(18,4)), CAST(j.PrecioUnitario AS DECIMAL(18,4))
            FROM OPENJSON(@Detalle)
            WITH (ProductoId INT, Cantidad DECIMAL(18,4), PrecioUnitario DECIMAL(18,4)) j;
        OPEN cur;
        FETCH NEXT FROM cur INTO @ProdId, @Cant, @Precio;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            INSERT INTO Ventas.DetalleDevolucionVenta (DevolucionId, ProductoId, Cantidad, PrecioUnitario, Subtotal)
            VALUES (@DevId, @ProdId, @Cant, @Precio, @Cant * @Precio);

            EXEC Inventario.sp_Kardex_Registrar
                @ProductoId          = @ProdId,
                @BodegaId            = @BodegaId,
                @TipoMovimiento      = 'ENT',
                @Cantidad            = @Cant,
                @CostoUnitario       = @Precio,
                @Concepto            = 'DEVOLUCION',
                @DocumentoReferencia = @NumDev,
                @AfectaCosto         = 0,
                @UsuarioId           = @UsuarioId;

            FETCH NEXT FROM cur INTO @ProdId, @Cant, @Precio;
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
-- Ventas.sp_DevolucionVenta_Anular
-- =============================================================
IF OBJECT_ID('Ventas.sp_DevolucionVenta_Anular', 'P') IS NOT NULL
    DROP PROCEDURE Ventas.sp_DevolucionVenta_Anular;
GO

CREATE PROCEDURE Ventas.sp_DevolucionVenta_Anular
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
        FROM Ventas.DevolucionesVenta WHERE Id = @Id;

        IF @Estado IS NULL THROW 50065, 'Devolución no encontrada.', 1;
        IF @Estado = 'ANULADA' THROW 50066, 'La devolución ya está anulada.', 1;

        -- Revertir kardex: SAL de lo que había ingresado
        DECLARE @ProdId INT, @Cant DECIMAL(18,4), @Precio DECIMAL(18,4);
        DECLARE cur CURSOR LOCAL FAST_FORWARD FOR
            SELECT ProductoId, Cantidad, PrecioUnitario
            FROM Ventas.DetalleDevolucionVenta WHERE DevolucionId = @Id;
        OPEN cur;
        FETCH NEXT FROM cur INTO @ProdId, @Cant, @Precio;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            EXEC Inventario.sp_Kardex_Registrar
                @ProductoId          = @ProdId,
                @BodegaId            = @BodegaId,
                @TipoMovimiento      = 'SAL',
                @Cantidad            = @Cant,
                @CostoUnitario       = @Precio,
                @Concepto            = 'AJUSTE_SAL',
                @DocumentoReferencia = @NumDev,
                @AfectaCosto         = 0,
                @UsuarioId           = @UsuarioId;
            FETCH NEXT FROM cur INTO @ProdId, @Cant, @Precio;
        END;
        CLOSE cur; DEALLOCATE cur;

        UPDATE Ventas.DevolucionesVenta SET Estado = 'ANULADA' WHERE Id = @Id;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO
