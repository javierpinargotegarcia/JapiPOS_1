-- =============================================================
-- SPs CRUD: Ventas.Pedidos
-- =============================================================
USE Ventas;
GO

-- =============================================================
-- Ventas.sp_Pedido_GetAll
-- =============================================================
IF OBJECT_ID('Ventas.sp_Pedido_GetAll', 'P') IS NOT NULL
    DROP PROCEDURE Ventas.sp_Pedido_GetAll;
GO

CREATE PROCEDURE Ventas.sp_Pedido_GetAll
    @Estado NVARCHAR(15) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        p.Id,
        p.Numero,
        p.Estado,
        p.ClienteId,
        c.NombreCompleto AS ClienteNombre,
        p.BodegaId,
        b.Nombre AS BodegaNombre,
        p.Observacion,
        p.Subtotal,
        p.TotalImpuesto,
        p.Total,
        p.FacturaId,
        f.NumeroFactura AS FacturaNumero,
        p.UsuarioId,
        u.NombreUsuario AS UsuarioNombre,
        p.FechaCreacion,
        p.FechaEntrega
    FROM Ventas.Pedidos p
    INNER JOIN Clientes.Clientes     c ON c.Id = p.ClienteId
    INNER JOIN Inventario.Bodegas    b ON b.Id = p.BodegaId
    INNER JOIN Seguridad.Usuarios    u ON u.Id = p.UsuarioId
    LEFT  JOIN Ventas.Facturas       f ON f.Id = p.FacturaId
    WHERE (@Estado IS NULL OR p.Estado = @Estado)
    ORDER BY p.FechaCreacion DESC;
END;
GO

-- =============================================================
-- Ventas.sp_Pedido_GetDetalle
-- =============================================================
IF OBJECT_ID('Ventas.sp_Pedido_GetDetalle', 'P') IS NOT NULL
    DROP PROCEDURE Ventas.sp_Pedido_GetDetalle;
GO

CREATE PROCEDURE Ventas.sp_Pedido_GetDetalle
    @PedidoId INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        d.Id,
        d.PedidoId,
        d.ProductoId,
        d.ProductoCodigo,
        d.ProductoNombre,
        d.Cantidad,
        d.PrecioUnitario,
        d.PorcentajeImpuesto,
        d.ValorImpuesto,
        d.Subtotal,
        d.Total
    FROM Ventas.PedidosDetalle d
    WHERE d.PedidoId = @PedidoId
    ORDER BY d.Id;
END;
GO

-- =============================================================
-- Ventas.sp_Pedido_Insert
-- JSON Detalle: [{"ProductoId":1,"Cantidad":2,"PrecioUnitario":10,
--                 "PorcentajeImpuesto":15}]
-- =============================================================
IF OBJECT_ID('Ventas.sp_Pedido_Insert', 'P') IS NOT NULL
    DROP PROCEDURE Ventas.sp_Pedido_Insert;
GO

CREATE PROCEDURE Ventas.sp_Pedido_Insert
    @ClienteId    INT,
    @BodegaId     INT,
    @UsuarioId    INT,
    @FechaEntrega DATETIME2    = NULL,
    @Observacion  NVARCHAR(500) = NULL,
    @Detalle      NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Id            INT;
    DECLARE @Numero        NVARCHAR(20);
    DECLARE @Subtotal      DECIMAL(18,4) = 0;
    DECLARE @TotalImpuesto DECIMAL(18,4) = 0;
    DECLARE @Total         DECIMAL(18,4) = 0;

    BEGIN TRY
        BEGIN TRANSACTION;

        -- Generar número
        DECLARE @Seq INT;
        SELECT @Seq = ISNULL(MAX(CAST(SUBSTRING(Numero, 5, LEN(Numero)) AS INT)), 0) + 1
        FROM Ventas.Pedidos;
        SET @Numero = 'PED-' + RIGHT('00000' + CAST(@Seq AS NVARCHAR(10)), 5);

        -- INSERT cabecera
        INSERT INTO Ventas.Pedidos
            (Numero, Estado, ClienteId, BodegaId, Observacion,
             Subtotal, TotalImpuesto, Total, UsuarioId, FechaCreacion, FechaEntrega)
        VALUES
            (@Numero, 'PENDIENTE', @ClienteId, @BodegaId, @Observacion,
             0, 0, 0, @UsuarioId, GETDATE(), @FechaEntrega);

        SET @Id = SCOPE_IDENTITY();

        -- Parsear JSON
        SELECT
            CAST(j.ProductoId         AS INT)           AS ProductoId,
            CAST(j.Cantidad           AS DECIMAL(18,4)) AS Cantidad,
            CAST(j.PrecioUnitario     AS DECIMAL(18,4)) AS PrecioUnitario,
            CAST(j.PorcentajeImpuesto AS DECIMAL(5,2))  AS PorcentajeImpuesto,
            p.Codigo AS ProductoCodigo,
            p.Nombre AS ProductoNombre
        INTO #PedDetalle
        FROM OPENJSON(@Detalle) WITH (
            ProductoId         INT           '$.ProductoId',
            Cantidad           DECIMAL(18,4) '$.Cantidad',
            PrecioUnitario     DECIMAL(18,4) '$.PrecioUnitario',
            PorcentajeImpuesto DECIMAL(5,2)  '$.PorcentajeImpuesto'
        ) j
        INNER JOIN Inventario.Productos p ON p.Id = j.ProductoId;

        DECLARE @ProdId      INT;
        DECLARE @Cant        DECIMAL(18,4);
        DECLARE @Precio      DECIMAL(18,4);
        DECLARE @PorcImp     DECIMAL(5,2);
        DECLARE @CodProd     NVARCHAR(50);
        DECLARE @NomProd     NVARCHAR(150);
        DECLARE @LinSubtotal DECIMAL(18,4);
        DECLARE @LinImpuesto DECIMAL(18,4);
        DECLARE @LinTotal    DECIMAL(18,4);

        DECLARE curP CURSOR LOCAL FAST_FORWARD FOR
            SELECT ProductoId, Cantidad, PrecioUnitario, PorcentajeImpuesto, ProductoCodigo, ProductoNombre
            FROM #PedDetalle;

        OPEN curP;
        FETCH NEXT FROM curP INTO @ProdId, @Cant, @Precio, @PorcImp, @CodProd, @NomProd;

        WHILE @@FETCH_STATUS = 0
        BEGIN
            SET @LinSubtotal = ROUND(@Cant * @Precio, 4);
            SET @LinImpuesto = ROUND(@LinSubtotal * @PorcImp / 100, 4);
            SET @LinTotal    = @LinSubtotal + @LinImpuesto;

            INSERT INTO Ventas.PedidosDetalle
                (PedidoId, ProductoId, ProductoCodigo, ProductoNombre,
                 Cantidad, PrecioUnitario, PorcentajeImpuesto, ValorImpuesto, Subtotal, Total)
            VALUES
                (@Id, @ProdId, @CodProd, @NomProd,
                 @Cant, @Precio, @PorcImp, @LinImpuesto, @LinSubtotal, @LinTotal);

            SET @Subtotal      = @Subtotal      + @LinSubtotal;
            SET @TotalImpuesto = @TotalImpuesto + @LinImpuesto;
            SET @Total         = @Total         + @LinTotal;

            FETCH NEXT FROM curP INTO @ProdId, @Cant, @Precio, @PorcImp, @CodProd, @NomProd;
        END;

        CLOSE curP;
        DEALLOCATE curP;
        DROP TABLE #PedDetalle;

        -- Actualizar totales
        UPDATE Ventas.Pedidos
        SET Subtotal = @Subtotal, TotalImpuesto = @TotalImpuesto, Total = @Total
        WHERE Id = @Id;

        COMMIT TRANSACTION;

        SELECT @Id AS Id, @Numero AS Numero;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        IF OBJECT_ID('tempdb..#PedDetalle') IS NOT NULL DROP TABLE #PedDetalle;
        THROW;
    END CATCH;
END;
GO

-- =============================================================
-- Ventas.sp_Pedido_UpdateEstado
-- Transiciones válidas:
--   PENDIENTE  -> APROBADO | ANULADO
--   APROBADO   -> PENDIENTE | ANULADO
--   FACTURADO  -> (sin cambio manual)
--   ANULADO    -> (sin cambio manual)
-- =============================================================
IF OBJECT_ID('Ventas.sp_Pedido_UpdateEstado', 'P') IS NOT NULL
    DROP PROCEDURE Ventas.sp_Pedido_UpdateEstado;
GO

CREATE PROCEDURE Ventas.sp_Pedido_UpdateEstado
    @Id        INT,
    @Estado    NVARCHAR(15),
    @UsuarioId INT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @EstadoActual NVARCHAR(15);
    SELECT @EstadoActual = Estado FROM Ventas.Pedidos WHERE Id = @Id;

    IF @EstadoActual IS NULL
        THROW 50010, 'Pedido no encontrado.', 1;

    IF @EstadoActual IN ('FACTURADO','ANULADO')
        THROW 50011, 'No se puede cambiar el estado de un pedido FACTURADO o ANULADO.', 1;

    IF NOT (
        (@EstadoActual = 'PENDIENTE' AND @Estado IN ('APROBADO','ANULADO')) OR
        (@EstadoActual = 'APROBADO'  AND @Estado IN ('PENDIENTE','ANULADO'))
    )
    BEGIN
        DECLARE @MsgErr NVARCHAR(200) = 'Transición inválida: ' + @EstadoActual + ' -> ' + @Estado;
        THROW 50012, @MsgErr, 1;
    END;

    UPDATE Ventas.Pedidos SET Estado = @Estado WHERE Id = @Id;
END;
GO

-- =============================================================
-- Ventas.sp_Pedido_UpdateDetalle
-- Reemplaza el detalle de un pedido PENDIENTE o APROBADO
-- JSON Detalle: [{"ProductoId":1,"Cantidad":2,"PrecioUnitario":10,"PorcentajeImpuesto":15}]
-- =============================================================
IF OBJECT_ID('Ventas.sp_Pedido_UpdateDetalle', 'P') IS NOT NULL
    DROP PROCEDURE Ventas.sp_Pedido_UpdateDetalle;
GO

CREATE PROCEDURE Ventas.sp_Pedido_UpdateDetalle
    @PedidoId  INT,
    @UsuarioId INT,
    @Detalle   NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Estado NVARCHAR(15);
    SELECT @Estado = Estado FROM Ventas.Pedidos WHERE Id = @PedidoId;

    IF @Estado IS NULL
        THROW 50030, 'Pedido no encontrado.', 1;

    IF @Estado NOT IN ('PENDIENTE','APROBADO')
        THROW 50031, 'Solo se puede editar el detalle de pedidos PENDIENTE o APROBADO.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        DELETE FROM Ventas.PedidosDetalle WHERE PedidoId = @PedidoId;

        DECLARE @Subtotal      DECIMAL(18,4) = 0;
        DECLARE @TotalImpuesto DECIMAL(18,4) = 0;
        DECLARE @Total         DECIMAL(18,4) = 0;

        DECLARE @ProdId  INT;
        DECLARE @Cant    DECIMAL(18,4);
        DECLARE @Precio  DECIMAL(18,4);
        DECLARE @PorcImp DECIMAL(5,2);
        DECLARE @CodProd NVARCHAR(50);
        DECLARE @NomProd NVARCHAR(150);
        DECLARE @LinSub  DECIMAL(18,4);
        DECLARE @LinImp  DECIMAL(18,4);
        DECLARE @LinTot  DECIMAL(18,4);

        SELECT
            CAST(j.ProductoId         AS INT)           AS ProductoId,
            CAST(j.Cantidad           AS DECIMAL(18,4)) AS Cantidad,
            CAST(j.PrecioUnitario     AS DECIMAL(18,4)) AS PrecioUnitario,
            CAST(j.PorcentajeImpuesto AS DECIMAL(5,2))  AS PorcentajeImpuesto,
            p.Codigo AS ProductoCodigo,
            p.Nombre AS ProductoNombre
        INTO #UpdDetalle
        FROM OPENJSON(@Detalle) WITH (
            ProductoId         INT           '$.ProductoId',
            Cantidad           DECIMAL(18,4) '$.Cantidad',
            PrecioUnitario     DECIMAL(18,4) '$.PrecioUnitario',
            PorcentajeImpuesto DECIMAL(5,2)  '$.PorcentajeImpuesto'
        ) j
        INNER JOIN Inventario.Productos p ON p.Id = j.ProductoId;

        DECLARE curU CURSOR LOCAL FAST_FORWARD FOR
            SELECT ProductoId, Cantidad, PrecioUnitario, PorcentajeImpuesto, ProductoCodigo, ProductoNombre
            FROM #UpdDetalle;

        OPEN curU;
        FETCH NEXT FROM curU INTO @ProdId, @Cant, @Precio, @PorcImp, @CodProd, @NomProd;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            SET @LinSub = ROUND(@Cant * @Precio, 4);
            SET @LinImp = ROUND(@LinSub * @PorcImp / 100, 4);
            SET @LinTot = @LinSub + @LinImp;

            INSERT INTO Ventas.PedidosDetalle
                (PedidoId, ProductoId, ProductoCodigo, ProductoNombre,
                 Cantidad, PrecioUnitario, PorcentajeImpuesto, ValorImpuesto, Subtotal, Total)
            VALUES
                (@PedidoId, @ProdId, @CodProd, @NomProd,
                 @Cant, @Precio, @PorcImp, @LinImp, @LinSub, @LinTot);

            SET @Subtotal      = @Subtotal      + @LinSub;
            SET @TotalImpuesto = @TotalImpuesto + @LinImp;
            SET @Total         = @Total         + @LinTot;

            FETCH NEXT FROM curU INTO @ProdId, @Cant, @Precio, @PorcImp, @CodProd, @NomProd;
        END;
        CLOSE curU; DEALLOCATE curU;
        DROP TABLE #UpdDetalle;

        UPDATE Ventas.Pedidos
        SET Subtotal = @Subtotal, TotalImpuesto = @TotalImpuesto, Total = @Total
        WHERE Id = @PedidoId;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        IF OBJECT_ID('tempdb..#UpdDetalle') IS NOT NULL DROP TABLE #UpdDetalle;
        THROW;
    END CATCH;
END;
GO

-- =============================================================
-- Ventas.sp_Pedido_Convertir
-- Convierte pedido a factura (desde PENDIENTE o APROBADO)
-- =============================================================
IF OBJECT_ID('Ventas.sp_Pedido_Convertir', 'P') IS NOT NULL
    DROP PROCEDURE Ventas.sp_Pedido_Convertir;
GO

CREATE PROCEDURE Ventas.sp_Pedido_Convertir
    @PedidoId     INT,
    @UsuarioId    INT,
    @BodegaId     INT,
    @SesionCajaId INT           = NULL,
    @FormaPago    NVARCHAR(15),
    @MontoPagado  DECIMAL(18,4),
    @TipoPago     NVARCHAR(10),
    @DiasCredito  INT           = 0
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @ClienteId   INT;
        DECLARE @EstadoPed   NVARCHAR(15);
        DECLARE @Observacion NVARCHAR(500);

        SELECT
            @ClienteId   = ClienteId,
            @EstadoPed   = Estado,
            @Observacion = Observacion
        FROM Ventas.Pedidos
        WHERE Id = @PedidoId;

        IF @ClienteId IS NULL
            THROW 50020, 'Pedido no encontrado.', 1;

        IF @EstadoPed NOT IN ('PENDIENTE','APROBADO')
            THROW 50021, 'Solo se pueden facturar pedidos en estado PENDIENTE o APROBADO.', 1;

        -- Construir JSON del detalle
        DECLARE @DetalleJson NVARCHAR(MAX);
        SELECT @DetalleJson = (
            SELECT
                ProductoId,
                Cantidad,
                PrecioUnitario,
                CAST(0 AS DECIMAL(5,2))  AS PorcentajeDescuento,
                PorcentajeImpuesto,
                CAST(0 AS DECIMAL(18,4)) AS CostoUnitario
            FROM Ventas.PedidosDetalle
            WHERE PedidoId = @PedidoId
            FOR JSON PATH
        );

        DECLARE @FacturaId     INT;
        DECLARE @FacturaNumero NVARCHAR(20);

        EXEC Ventas.sp_Factura_Insert
            @ClienteId    = @ClienteId,
            @UsuarioId    = @UsuarioId,
            @BodegaId     = @BodegaId,
            @SesionCajaId = @SesionCajaId,
            @Origen       = 'PEDIDO',
            @TipoPago     = @TipoPago,
            @DiasCredito  = @DiasCredito,
            @FormaPago    = @FormaPago,
            @MontoPagado  = @MontoPagado,
            @Observacion  = @Observacion,
            @Detalle      = @DetalleJson,
            @OutId        = @FacturaId     OUTPUT,
            @OutNumero    = @FacturaNumero OUTPUT;

        UPDATE Ventas.Pedidos
        SET Estado    = 'FACTURADO',
            FacturaId = @FacturaId
        WHERE Id = @PedidoId;

        UPDATE Ventas.Facturas
        SET PedidoId = @PedidoId
        WHERE Id = @FacturaId;

        COMMIT TRANSACTION;

        SELECT @FacturaId AS Id, @FacturaNumero AS Numero;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO
