-- =============================================================
-- SPs CRUD: Ventas.Facturas
-- Incluye: GetAll, GetById, GetDetalle, Insert, Anular,
--          CambiarEstado, Emitir, UpdatePedido
-- =============================================================

-- Columna FechaEntrega (pedidos)
IF NOT EXISTS (
    SELECT 1 FROM sys.columns
    WHERE object_id = OBJECT_ID('Ventas.Facturas') AND name = 'FechaEntrega')
    ALTER TABLE Ventas.Facturas ADD FechaEntrega DATE NULL;
GO

-- Columna FechaModificacion (auditoría de cambios)
IF NOT EXISTS (
    SELECT 1 FROM sys.columns
    WHERE object_id = OBJECT_ID('Ventas.Facturas') AND name = 'FechaModificacion')
    ALTER TABLE Ventas.Facturas ADD FechaModificacion DATETIME NULL;
GO

-- Secuencia VTA (facturas sin sucursal)
IF NOT EXISTS (SELECT 1 FROM Configuracion.SecuenciasDocumento WHERE TipoDocumento = 'VTA')
BEGIN
    DECLARE @ValVTA INT = ISNULL((
        SELECT MAX(CAST(SUBSTRING(NumeroFactura, 5, LEN(NumeroFactura)) AS INT))
        FROM Ventas.Facturas WHERE NumeroFactura LIKE 'FAC-%'), 0);
    INSERT INTO Configuracion.SecuenciasDocumento
        (TipoDocumento, Descripcion, Prefijo, Longitud, ValorActual, Activo)
    VALUES ('VTA', 'Ventas / Facturas', 'VTA', 6, @ValVTA, 1);
END;
GO
USE Ventas;
GO

-- =============================================================
-- Ventas.sp_Factura_GetAll
-- =============================================================
IF OBJECT_ID('Ventas.sp_Factura_GetAll', 'P') IS NOT NULL
    DROP PROCEDURE Ventas.sp_Factura_GetAll;
GO

CREATE PROCEDURE Ventas.sp_Factura_GetAll
    @Desde      DATETIME      = NULL,
    @Hasta      DATETIME      = NULL,
    @Origen     NVARCHAR(10)  = NULL,
    @ClienteId  INT           = NULL,
    @ProductoId INT           = NULL,
    @Estado     NVARCHAR(20)  = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        f.Id,
        f.NumeroFactura,
        f.Estado,
        f.Origen,
        f.TipoPago,
        f.DiasCredito,
        f.ClienteId,
        c.NombreCompleto AS ClienteNombre,
        c.Identificacion AS ClienteIdentificacion,
        f.UsuarioId,
        u.NombreUsuario AS UsuarioNombre,
        f.SesionCajaId,
        f.BodegaId,
        ISNULL(b.Nombre, '') AS BodegaNombre,
        f.PedidoId,
        f.FechaEmision,
        f.FechaEntrega,
        f.Subtotal,
        f.TotalDescuento,
        f.TotalImpuesto,
        f.Total,
        f.FormaPago,
        f.MontoPagado,
        f.Cambio,
        ISNULL(f.SaldoPendiente, 0) AS SaldoPendiente,
        f.Observacion,
        f.FechaCreacion,
        f.SucursalId,
        ISNULL(s.Nombre, '')      AS SucursalNombre,
        ISNULL(s.RUC, '')         AS SucursalRUC,
        ISNULL(s.RazonSocial, '') AS SucursalRazonSocial,
        ISNULL(f.EstadoSRI, 'NO_ENVIADA') AS EstadoSRI,
        f.ClaveAcceso,
        f.NumeroAutorizacion,
        f.FechaAutorizacion,
        ISNULL(f.DocNumero, f.NumeroFactura) AS DocNumero
    FROM Ventas.Facturas f
    INNER JOIN Clientes.Clientes      c ON c.Id = f.ClienteId
    INNER JOIN Seguridad.Usuarios     u ON u.Id = f.UsuarioId
    LEFT  JOIN Inventario.Bodegas     b ON b.Id = f.BodegaId
    LEFT  JOIN Ventas.Sucursales      s ON s.Id = f.SucursalId
    WHERE (@Desde     IS NULL OR f.FechaCreacion >= @Desde)
      AND (@Hasta     IS NULL OR f.FechaCreacion <  DATEADD(DAY, 1, @Hasta))
      AND (@Origen    IS NULL OR f.Origen        = @Origen)
      AND (@Estado    IS NULL OR f.Estado        = @Estado)
      AND (@ClienteId IS NULL OR f.ClienteId     = @ClienteId)
      AND (@ProductoId IS NULL OR EXISTS (
              SELECT 1 FROM Ventas.DetallesFactura df
              WHERE df.FacturaId = f.Id AND df.ProductoId = @ProductoId
          ))
    ORDER BY f.FechaCreacion DESC;
END;
GO

-- =============================================================
-- Ventas.sp_Factura_GetById
-- =============================================================
IF OBJECT_ID('Ventas.sp_Factura_GetById', 'P') IS NOT NULL
    DROP PROCEDURE Ventas.sp_Factura_GetById;
GO

CREATE PROCEDURE Ventas.sp_Factura_GetById
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        f.Id,
        f.NumeroFactura,
        f.Estado,
        f.Origen,
        f.TipoPago,
        f.DiasCredito,
        f.ClienteId,
        c.NombreCompleto AS ClienteNombre,
        c.Identificacion AS ClienteIdentificacion,
        f.UsuarioId,
        u.NombreUsuario AS UsuarioNombre,
        f.SesionCajaId,
        f.BodegaId,
        ISNULL(b.Nombre, '') AS BodegaNombre,
        f.PedidoId,
        f.FechaEmision,
        f.FechaEntrega,
        f.Subtotal,
        f.TotalDescuento,
        f.TotalImpuesto,
        f.Total,
        f.FormaPago,
        f.MontoPagado,
        f.Cambio,
        ISNULL(f.SaldoPendiente, 0) AS SaldoPendiente,
        f.Observacion,
        f.FechaCreacion,
        f.SucursalId,
        ISNULL(s.Nombre, '')      AS SucursalNombre,
        ISNULL(s.RUC, '')         AS SucursalRUC,
        ISNULL(s.RazonSocial, '') AS SucursalRazonSocial,
        ISNULL(f.EstadoSRI, 'NO_ENVIADA') AS EstadoSRI,
        f.ClaveAcceso,
        f.NumeroAutorizacion,
        f.FechaAutorizacion,
        ISNULL(f.DocNumero, f.NumeroFactura) AS DocNumero
    FROM Ventas.Facturas f
    INNER JOIN Clientes.Clientes   c ON c.Id = f.ClienteId
    INNER JOIN Seguridad.Usuarios  u ON u.Id = f.UsuarioId
    LEFT  JOIN Inventario.Bodegas  b ON b.Id = f.BodegaId
    LEFT  JOIN Ventas.Sucursales   s ON s.Id = f.SucursalId
    WHERE f.Id = @Id;
END;
GO

-- =============================================================
-- Ventas.sp_Factura_GetDetalle
-- =============================================================
IF OBJECT_ID('Ventas.sp_Factura_GetDetalle', 'P') IS NOT NULL
    DROP PROCEDURE Ventas.sp_Factura_GetDetalle;
GO

CREATE PROCEDURE Ventas.sp_Factura_GetDetalle
    @FacturaId INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        d.Id,
        d.FacturaId,
        d.ProductoId,
        d.ProductoCodigo,
        d.ProductoNombre,
        d.Cantidad,
        d.PrecioUnitario,
        d.CostoUnitario,
        d.PorcentajeDescuento,
        d.ValorDescuento,
        d.PorcentajeImpuesto,
        d.ValorImpuesto,
        d.Subtotal,
        d.Total
    FROM Ventas.DetallesFactura d
    WHERE d.FacturaId = @FacturaId
    ORDER BY d.Id;
END;
GO

-- =============================================================
-- Ventas.sp_Factura_Insert
-- JSON Detalle: [{"ProductoId":1,"Cantidad":1,"PrecioUnitario":10,
--                 "PorcentajeDescuento":0,"PorcentajeImpuesto":15,
--                 "CostoUnitario":7}]
-- =============================================================
IF OBJECT_ID('Ventas.sp_Factura_Insert', 'P') IS NOT NULL
    DROP PROCEDURE Ventas.sp_Factura_Insert;
GO

CREATE PROCEDURE Ventas.sp_Factura_Insert
    @ClienteId    INT,
    @UsuarioId    INT,
    @BodegaId     INT            = NULL,
    @SesionCajaId INT            = NULL,
    @SucursalId   INT            = NULL,
    @Origen       NVARCHAR(10),
    @Estado       NVARCHAR(20)   = 'EMITIDA',
    @TipoPago     NVARCHAR(10)   = 'CONTADO',
    @DiasCredito  INT            = 0,
    @FormaPago    NVARCHAR(15)   = 'EFECTIVO',
    @MontoPagado  DECIMAL(18,4)  = 0,
    @Observacion  NVARCHAR(500)  = NULL,
    @FechaEntrega DATE           = NULL,
    @Detalle      NVARCHAR(MAX),
    @OutId        INT            = NULL OUTPUT,
    @OutNumero    NVARCHAR(20)   = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    -- Variables cabecera
    DECLARE @Id              INT;
    DECLARE @DocNumero       NVARCHAR(20);   -- número interno del sistema (DOC/VTA-XXXXXX)
    DECLARE @NumeroFactura   NVARCHAR(20);   -- número fiscal real (001-001-000000001)
    DECLARE @FechaEmision    DATETIME2 = GETDATE();
    DECLARE @BodegaEfectiva  INT = @BodegaId;

    DECLARE @Subtotal        DECIMAL(18,4) = 0;
    DECLARE @TotalDescuento  DECIMAL(18,4) = 0;
    DECLARE @TotalImpuesto   DECIMAL(18,4) = 0;
    DECLARE @Total           DECIMAL(18,4) = 0;
    DECLARE @Cambio          DECIMAL(18,4) = 0;
    DECLARE @SaldoPendiente  DECIMAL(18,4) = 0;
    -- P.2: acumulador de costo real de venta (suma de CostoPromedio × Cantidad por línea)
    DECLARE @CostoTotalVenta DECIMAL(18,4) = 0;

    BEGIN TRY
        BEGIN TRANSACTION;

        -- 0. Derivar bodega desde sucursal cuando no se especifica explícitamente
        IF @SucursalId IS NOT NULL AND (@BodegaEfectiva IS NULL OR @BodegaEfectiva = 0)
            SELECT @BodegaEfectiva = BodegaPrincipalId
            FROM Ventas.Sucursales WHERE Id = @SucursalId;

        IF @BodegaEfectiva IS NULL OR @BodegaEfectiva = 0
            THROW 50003, 'No se pudo determinar la bodega. Configure la Bodega Principal de la sucursal.', 1;

        -- 1a. Generar DocNumero interno (siempre, independiente de sucursal)
        EXEC Configuracion.sp_SecuenciaDocumento_SiguienteNumero 'DOC', @DocNumero OUTPUT;

        -- 1b. Generar NumeroFactura fiscal según sucursal
        DECLARE @Secuencia    INT;
        DECLARE @CodigoEstab  NVARCHAR(3) = '001';
        DECLARE @CodPuntoEmis NVARCHAR(3) = '001';

        IF @SucursalId IS NOT NULL
        BEGIN
            SELECT @CodigoEstab  = CodigoEstablecimiento,
                   @CodPuntoEmis = PuntoEmision
            FROM   Ventas.Sucursales WHERE Id = @SucursalId;

            -- Secuencial fiscal por sucursal: formato 001-001-000000001
            SELECT @Secuencia = ISNULL(MAX(
                TRY_CAST(SUBSTRING(NumeroFactura, 9, LEN(NumeroFactura)) AS BIGINT)
            ), 0) + 1
            FROM Ventas.Facturas
            WHERE SucursalId = @SucursalId
              AND NumeroFactura LIKE '[0-9][0-9][0-9]-[0-9][0-9][0-9]-%';

            SET @NumeroFactura = @CodigoEstab + '-' + @CodPuntoEmis + '-'
                               + RIGHT('000000000' + CAST(@Secuencia AS NVARCHAR(9)), 9);
        END
        ELSE
        BEGIN
            -- Sin sucursal: el número fiscal es el mismo DocNumero
            SET @NumeroFactura = @DocNumero;
        END;

        -- 2. INSERT cabecera
        INSERT INTO Ventas.Facturas
            (DocNumero, NumeroFactura, Estado, ClienteId, UsuarioId, SesionCajaId, BodegaId, SucursalId,
             Origen, TipoPago, DiasCredito, FechaEmision, FechaEntrega, FormaPago, MontoPagado,
             Observacion, Subtotal, TotalDescuento, TotalImpuesto, Total, Cambio, SaldoPendiente,
             Activo, FechaCreacion)
        VALUES
            (@DocNumero, @NumeroFactura, @Estado, @ClienteId, @UsuarioId, @SesionCajaId,
             @BodegaEfectiva, @SucursalId,
             @Origen, @TipoPago, @DiasCredito, @FechaEmision, @FechaEntrega, @FormaPago, @MontoPagado,
             @Observacion, 0, 0, 0, 0, 0, 0,
             1, GETDATE());

        SET @Id = SCOPE_IDENTITY();

        -- 3. Parsear JSON e insertar líneas de detalle
        SELECT
            CAST(j.ProductoId         AS INT)          AS ProductoId,
            CAST(j.Cantidad           AS DECIMAL(18,4)) AS Cantidad,
            CAST(j.PrecioUnitario     AS DECIMAL(18,4)) AS PrecioUnitario,
            CAST(j.CostoUnitario      AS DECIMAL(18,4)) AS CostoUnitario,
            CAST(j.PorcentajeDescuento AS DECIMAL(5,2)) AS PorcentajeDescuento,
            CAST(j.PorcentajeImpuesto  AS DECIMAL(5,2)) AS PorcentajeImpuesto,
            p.Codigo AS ProductoCodigo,
            p.Nombre AS ProductoNombre
        INTO #Detalle
        FROM OPENJSON(@Detalle) WITH (
            ProductoId          INT            '$.ProductoId',
            Cantidad            DECIMAL(18,4)  '$.Cantidad',
            PrecioUnitario      DECIMAL(18,4)  '$.PrecioUnitario',
            CostoUnitario       DECIMAL(18,4)  '$.CostoUnitario',
            PorcentajeDescuento DECIMAL(5,2)   '$.PorcentajeDescuento',
            PorcentajeImpuesto  DECIMAL(5,2)   '$.PorcentajeImpuesto'
        ) j
        INNER JOIN Inventario.Productos p ON p.Id = j.ProductoId;

        -- D.2: Pre-validar stock de TODOS los ítems con UPDLOCK, ROWLOCK
        -- • Adquiere todos los locks de fila en una sola sentencia SET-BASED
        --   antes de insertar cualquier dato, evitando rollbacks tardíos
        --   y reduciendo riesgo de deadlock al tener orden predecible de locks.
        -- • Solo aplica a facturas EMITIDAS (BORRADOR no descuenta stock).
        IF @Estado = 'EMITIDA'
        BEGIN
            DECLARE @ProdSinStock NVARCHAR(400);

            SELECT TOP 1 @ProdSinStock =
                CONCAT(d.ProductoNombre,
                       ' (solicitado: ', CAST(d.Cantidad AS NVARCHAR(20)),
                       ', disponible: ', CAST(ISNULL(sb.StockActual, 0) AS NVARCHAR(20)), ')')
            FROM #Detalle d
            LEFT JOIN Inventario.StockBodega sb WITH (UPDLOCK, ROWLOCK)
                ON sb.ProductoId = d.ProductoId
               AND sb.BodegaId   = @BodegaEfectiva
            WHERE ISNULL(sb.StockActual, 0) < d.Cantidad
            ORDER BY d.ProductoNombre;   -- orden determinístico → menor riesgo de deadlock

            IF @ProdSinStock IS NOT NULL
            BEGIN
                DECLARE @MsgStock NVARCHAR(2048) = CONCAT('Stock insuficiente - ', @ProdSinStock);
                THROW 50010, @MsgStock, 1;
            END;
        END;

        -- Calcular valores por línea e insertar en DetallesFactura
        DECLARE @CurProductoId         INT;
        DECLARE @CurCantidad           DECIMAL(18,4);
        DECLARE @CurPrecioUnitario     DECIMAL(18,4);
        DECLARE @CurCostoUnitario      DECIMAL(18,4);
        DECLARE @CurPorcentajeDesc     DECIMAL(5,2);
        DECLARE @CurPorcentajeImp      DECIMAL(5,2);
        DECLARE @CurProductoCodigo     NVARCHAR(50);
        DECLARE @CurProductoNombre     NVARCHAR(150);

        DECLARE @CurValorDescuento     DECIMAL(18,4);
        DECLARE @CurSubtotal           DECIMAL(18,4);
        DECLARE @CurValorImpuesto      DECIMAL(18,4);
        DECLARE @CurTotal              DECIMAL(18,4);
        -- P.2: costo promedio leído desde la DB (no confiar en dato del frontend)
        DECLARE @CurCostoPromDB        DECIMAL(18,4);
        DECLARE @CurCostoTotalLinea    DECIMAL(18,4);

        DECLARE cur CURSOR LOCAL FAST_FORWARD FOR
            SELECT ProductoId, Cantidad, PrecioUnitario, CostoUnitario,
                   PorcentajeDescuento, PorcentajeImpuesto, ProductoCodigo, ProductoNombre
            FROM #Detalle;

        OPEN cur;
        FETCH NEXT FROM cur INTO
            @CurProductoId, @CurCantidad, @CurPrecioUnitario, @CurCostoUnitario,
            @CurPorcentajeDesc, @CurPorcentajeImp, @CurProductoCodigo, @CurProductoNombre;

        WHILE @@FETCH_STATUS = 0
        BEGIN
            -- P.2: leer costo promedio real desde la DB (READ COMMITTED, sin dirty reads)
            -- D.2: removido WITH (NOLOCK) → se respeta el nivel de aislamiento READ COMMITTED
            --      Los locks ya fueron adquiridos en la pre-validación con UPDLOCK, ROWLOCK.
            SELECT @CurCostoPromDB = ISNULL(CostoPromedio, 0)
            FROM Inventario.StockBodega
            WHERE ProductoId = @CurProductoId AND BodegaId = @BodegaEfectiva;

            -- Fallback: si no hay fila en StockBodega, usar CostoPromedio del producto
            IF @CurCostoPromDB = 0
                SELECT @CurCostoPromDB = ISNULL(CostoPromedio, 0)
                FROM Inventario.Productos WHERE Id = @CurProductoId;

            SET @CurCostoTotalLinea = ROUND(@CurCostoPromDB * @CurCantidad, 4);

            -- Calcular
            SET @CurValorDescuento  = ROUND(@CurPrecioUnitario * @CurCantidad * @CurPorcentajeDesc / 100, 4);
            SET @CurSubtotal        = ROUND(@CurPrecioUnitario * @CurCantidad - @CurValorDescuento, 4);
            SET @CurValorImpuesto   = ROUND(@CurSubtotal * @CurPorcentajeImp / 100, 4);
            SET @CurTotal           = @CurSubtotal + @CurValorImpuesto;

            -- Insertar detalle
            INSERT INTO Ventas.DetallesFactura
                (FacturaId, ProductoId, ProductoCodigo, ProductoNombre,
                 Cantidad, PrecioUnitario, CostoUnitario,
                 PorcentajeDescuento, ValorDescuento,
                 PorcentajeImpuesto,  ValorImpuesto,
                 Subtotal, Total)
            VALUES
                (@Id, @CurProductoId, @CurProductoCodigo, @CurProductoNombre,
                 @CurCantidad, @CurPrecioUnitario, @CurCostoUnitario,
                 @CurPorcentajeDesc, @CurValorDescuento,
                 @CurPorcentajeImp,  @CurValorImpuesto,
                 @CurSubtotal, @CurTotal);

            -- Acumular totales cabecera
            SET @Subtotal           = @Subtotal       + @CurSubtotal;
            SET @TotalDescuento     = @TotalDescuento + @CurValorDescuento;
            SET @TotalImpuesto      = @TotalImpuesto  + @CurValorImpuesto;
            SET @Total              = @Total          + @CurTotal;
            -- P.2: acumular costo real de la venta para el asiento contable
            SET @CostoTotalVenta    = @CostoTotalVenta + @CurCostoTotalLinea;

            -- Kardex SAL solo cuando ya es EMITIDA
            IF @Estado = 'EMITIDA'
                EXEC Inventario.sp_Kardex_Registrar
                    @ProductoId = @CurProductoId, @BodegaId = @BodegaEfectiva,
                    @TipoMovimiento = 'SAL', @Cantidad = @CurCantidad,
                    @CostoUnitario = @CurCostoUnitario, @Observacion = @NumeroFactura,
                    @DocumentoReferencia = @NumeroFactura, @Concepto = 'VENTA',
                    @AfectaCosto = 0, @UsuarioId = @UsuarioId;

            FETCH NEXT FROM cur INTO
                @CurProductoId, @CurCantidad, @CurPrecioUnitario, @CurCostoUnitario,
                @CurPorcentajeDesc, @CurPorcentajeImp, @CurProductoCodigo, @CurProductoNombre;
        END;

        CLOSE cur;
        DEALLOCATE cur;
        DROP TABLE #Detalle;

        -- 4. Calcular cambio y saldo pendiente
        SET @Cambio         = CASE WHEN @Estado = 'EMITIDA' AND @MontoPagado > @Total
                                   THEN @MontoPagado - @Total ELSE 0 END;
        SET @SaldoPendiente = CASE WHEN @Estado = 'EMITIDA' AND @TipoPago = 'CONTADO' AND @MontoPagado < @Total
                                   THEN @Total - @MontoPagado ELSE 0 END;

        -- Validación: contado no permite pago parcial (monto insuficiente bloquea la transacción)
        IF @Estado = 'EMITIDA' AND @TipoPago = 'CONTADO' AND @MontoPagado > 0 AND @MontoPagado < @Total
            THROW 50005, 'Monto pagado insuficiente para venta al contado. Use Crédito para pagos parciales.', 1;

        -- 5. Actualizar totales en cabecera
        UPDATE Ventas.Facturas
        SET Subtotal        = @Subtotal,
            TotalDescuento  = @TotalDescuento,
            TotalImpuesto   = @TotalImpuesto,
            Total           = @Total,
            Cambio          = @Cambio,
            SaldoPendiente  = @SaldoPendiente
        WHERE Id = @Id;

        -- 6. Caja y crédito: solo si EMITIDA
        IF @Estado = 'EMITIDA'
        BEGIN
            -- Alerta: POS sin sesión de caja (no bloquea, pero registra observación)
            IF @Origen = 'POS' AND @SesionCajaId IS NULL
                UPDATE Ventas.Facturas
                SET Observacion = ISNULL(Observacion + ' | ', '') + 'SIN_SESION_CAJA'
                WHERE Id = @Id;

            IF @SesionCajaId IS NOT NULL
                INSERT INTO Caja.MovimientosCaja
                    (SesionCajaId, Tipo, FormaPago, Monto, Concepto, FacturaId, UsuarioId)
                VALUES (@SesionCajaId, 'VENTA', @FormaPago, @Total, 'Venta ' + @DocNumero, @Id, @UsuarioId);

            IF @TipoPago = 'CREDITO'
                UPDATE Clientes.Clientes
                SET SaldoDeudor = ISNULL(SaldoDeudor, 0) + @Total WHERE Id = @ClienteId;
        END;

        -- 7. Generar asiento contable automático (solo si hay Rubro configurado para VENTA)
        -- P.2: @CostoTotal ahora lleva el costo real acumulado (CostoPromedio × Cantidad por línea)
        --      Esto permite que OrigenValor='COSTO' en el Rubro genere el asiento correcto:
        --      Dr. Costo de Ventas  $@CostoTotalVenta
        --      Cr. Inventario       $@CostoTotalVenta
        IF @Estado = 'EMITIDA'
            EXEC Contabilidad.sp_Asiento_GenerarDesdeEvento
                @TipoEvento      = 'VENTA',
                @DocumentoId     = @Id,
                @NumeroDocumento = @DocNumero,
                @Subtotal        = @Subtotal,
                @TotalIVA        = @TotalImpuesto,
                @Total           = @Total,
                @CostoTotal      = @CostoTotalVenta,
                @UsuarioId       = @UsuarioId;

        COMMIT TRANSACTION;

        -- 8. Retornar resultado
        SET @OutId     = @Id;
        SET @OutNumero = @NumeroFactura;
        SELECT @Id AS Id, @NumeroFactura AS Numero, @DocNumero AS DocNumero;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        IF OBJECT_ID('tempdb..#Detalle') IS NOT NULL DROP TABLE #Detalle;
        THROW;
    END CATCH;
END;
GO

-- =============================================================
-- Ventas.sp_Factura_Anular
-- =============================================================
IF OBJECT_ID('Ventas.sp_Factura_Anular', 'P') IS NOT NULL
    DROP PROCEDURE Ventas.sp_Factura_Anular;
GO

CREATE PROCEDURE Ventas.sp_Factura_Anular
    @Id        INT,
    @UsuarioId INT,
    @Motivo    NVARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        -- S.3: Motivo obligatorio — no se puede anular sin justificación
        IF LTRIM(RTRIM(ISNULL(@Motivo, ''))) = ''
            THROW 50010, 'El motivo de anulación es obligatorio.', 1;

        -- Verificar que existe y no está ya anulada
        DECLARE @Estado    NVARCHAR(15);
        DECLARE @TipoPago  NVARCHAR(10);
        DECLARE @Total     DECIMAL(18,4);
        DECLARE @ClienteId INT;
        DECLARE @BodegaId  INT;
        DECLARE @NumFac    NVARCHAR(20);

        SELECT
            @Estado    = f.Estado,
            @TipoPago  = f.TipoPago,
            @Total     = f.Total,
            @ClienteId = f.ClienteId,
            @BodegaId  = f.BodegaId,
            @NumFac    = f.NumeroFactura
        FROM Ventas.Facturas f
        WHERE f.Id = @Id;

        IF @Estado IS NULL
            THROW 50001, 'Factura no encontrada.', 1;

        IF @Estado = 'ANULADA'
            THROW 50002, 'La factura ya está anulada.', 1;

        -- S.3: Anular cabecera con campos de auditoría dedicados
        -- MotivoAnulacion, AnuladoPorId, FechaAnulacion guardan el trail de negocio.
        -- Observacion queda intacta (no se contamina con datos de auditoría).
        UPDATE Ventas.Facturas
        SET Estado           = 'ANULADA',
            MotivoAnulacion  = @Motivo,
            AnuladoPorId     = @UsuarioId,
            FechaAnulacion   = GETDATE(),
            FechaModificacion = GETDATE()
        WHERE Id = @Id;

        -- Revertir Kardex solo si estaba EMITIDA (no revertir pedidos no facturados)
        IF @Estado = 'EMITIDA'
        BEGIN
            DECLARE @ProdId    INT;
            DECLARE @Cantidad  DECIMAL(18,4);
            DECLARE @Costo     DECIMAL(18,4);

            DECLARE curAnular CURSOR LOCAL FAST_FORWARD FOR
                SELECT ProductoId, Cantidad, CostoUnitario
                FROM Ventas.DetallesFactura WHERE FacturaId = @Id;

            OPEN curAnular;
            FETCH NEXT FROM curAnular INTO @ProdId, @Cantidad, @Costo;
            WHILE @@FETCH_STATUS = 0
            BEGIN
                EXEC Inventario.sp_Kardex_Registrar
                    @ProductoId = @ProdId, @BodegaId = @BodegaId,
                    @TipoMovimiento = 'ENT', @Cantidad = @Cantidad, @CostoUnitario = @Costo,
                    @Observacion = @NumFac, @DocumentoReferencia = @NumFac,
                    @Concepto = 'DEVOLUCION', @AfectaCosto = 0, @UsuarioId = @UsuarioId;
                FETCH NEXT FROM curAnular INTO @ProdId, @Cantidad, @Costo;
            END;
            CLOSE curAnular; DEALLOCATE curAnular;

            IF @TipoPago = 'CREDITO'
                UPDATE Clientes.Clientes
                SET SaldoDeudor = CASE WHEN ISNULL(SaldoDeudor,0) - @Total < 0 THEN 0
                                       ELSE SaldoDeudor - @Total END
                WHERE Id = @ClienteId;
        END;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- =============================================================
-- Ventas.sp_InformeVentas_TopProductos
-- Top N productos más vendidos en el período (facturas EMITIDAS)
-- =============================================================
IF OBJECT_ID('Ventas.sp_InformeVentas_TopProductos', 'P') IS NOT NULL
    DROP PROCEDURE Ventas.sp_InformeVentas_TopProductos;
GO

CREATE PROCEDURE Ventas.sp_InformeVentas_TopProductos
    @Desde DATETIME,
    @Hasta DATETIME,
    @Top   INT = 10
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP (@Top)
        d.ProductoId,
        d.ProductoCodigo,
        d.ProductoNombre,
        SUM(d.Cantidad)                                              AS TotalCantidad,
        SUM(d.Total)                                                 AS TotalVendido,
        SUM(d.Cantidad * (d.PrecioUnitario - d.CostoUnitario))       AS UtilidadBruta,
        COUNT(DISTINCT d.FacturaId)                                  AS NumFacturas
    FROM Ventas.DetallesFactura d
    INNER JOIN Ventas.Facturas  f ON f.Id = d.FacturaId
    WHERE f.FechaEmision >= @Desde
      AND f.FechaEmision <  DATEADD(DAY, 1, @Hasta)
      AND f.Estado = 'EMITIDA'
    GROUP BY d.ProductoId, d.ProductoCodigo, d.ProductoNombre
    ORDER BY TotalVendido DESC;
END;
GO

-- =============================================================
-- Ventas.sp_Factura_CambiarEstado
-- Transiciones válidas: PENDIENTE↔APROBADO, *→ANULADO (sin kardex)
-- =============================================================
IF OBJECT_ID('Ventas.sp_Factura_CambiarEstado', 'P') IS NOT NULL
    DROP PROCEDURE Ventas.sp_Factura_CambiarEstado;
GO

CREATE PROCEDURE Ventas.sp_Factura_CambiarEstado
    @Id          INT,
    @NuevoEstado NVARCHAR(15),
    @UsuarioId   INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @EstadoAct NVARCHAR(20);
    SELECT @EstadoAct = Estado FROM Ventas.Facturas WHERE Id = @Id;
    IF @EstadoAct IS NULL  THROW 50020, 'Pedido no encontrado.', 1;
    IF @EstadoAct = 'EMITIDA' THROW 50021, 'No se puede cambiar el estado de una factura emitida.', 1;
    IF @EstadoAct = 'ANULADA'  THROW 50022, 'El pedido ya está anulado.', 1;
    IF NOT (
        (@EstadoAct = 'PENDIENTE' AND @NuevoEstado IN ('APROBADO','ANULADO')) OR
        (@EstadoAct = 'APROBADO'  AND @NuevoEstado IN ('PENDIENTE','ANULADO'))
    )   THROW 50023, 'Transición de estado no permitida.', 1;

    UPDATE Ventas.Facturas
    SET Estado = @NuevoEstado, FechaModificacion = GETDATE()
    WHERE Id = @Id;
END;
GO

-- =============================================================
-- Ventas.sp_Factura_Emitir
-- Convierte PENDIENTE/APROBADO → EMITIDA registrando kardex y caja
-- =============================================================
IF OBJECT_ID('Ventas.sp_Factura_Emitir', 'P') IS NOT NULL
    DROP PROCEDURE Ventas.sp_Factura_Emitir;
GO

CREATE PROCEDURE Ventas.sp_Factura_Emitir
    @Id           INT,
    @FormaPago    NVARCHAR(15),
    @TipoPago     NVARCHAR(10)  = 'CONTADO',
    @DiasCredito  INT           = 0,
    @MontoPagado  DECIMAL(18,4) = 0,
    @SesionCajaId INT           = NULL,
    @UsuarioId    INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @EstadoE NVARCHAR(20); DECLARE @ClienteIdE INT;
        DECLARE @BodegaIdE INT; DECLARE @NumFacE NVARCHAR(20); DECLARE @TotalE DECIMAL(18,4);

        SELECT @EstadoE = f.Estado, @ClienteIdE = f.ClienteId, @BodegaIdE = f.BodegaId,
               @NumFacE = f.NumeroFactura, @TotalE = f.Total
        FROM Ventas.Facturas f WHERE f.Id = @Id;

        IF @EstadoE IS NULL THROW 50030, 'Pedido no encontrado.', 1;
        IF @EstadoE NOT IN ('PENDIENTE','APROBADO')
            THROW 50031, 'Solo se puede emitir un pedido en estado PENDIENTE o APROBADO.', 1;

        DECLARE @CambioE DECIMAL(18,4) = CASE WHEN @MontoPagado > @TotalE THEN @MontoPagado - @TotalE ELSE 0 END;

        UPDATE Ventas.Facturas
        SET Estado = 'EMITIDA', FormaPago = @FormaPago, TipoPago = @TipoPago,
            DiasCredito = @DiasCredito, MontoPagado = @MontoPagado, Cambio = @CambioE,
            SesionCajaId = ISNULL(@SesionCajaId, SesionCajaId),
            FechaEmision = GETDATE(), FechaModificacion = GETDATE()
        WHERE Id = @Id;

        DECLARE @EPId INT; DECLARE @ECant DECIMAL(18,4); DECLARE @ECosto DECIMAL(18,4);
        DECLARE curEm CURSOR LOCAL FAST_FORWARD FOR
            SELECT ProductoId, Cantidad, CostoUnitario FROM Ventas.DetallesFactura WHERE FacturaId = @Id;
        OPEN curEm;
        FETCH NEXT FROM curEm INTO @EPId, @ECant, @ECosto;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            EXEC Inventario.sp_Kardex_Registrar
                @ProductoId = @EPId, @BodegaId = @BodegaIdE,
                @TipoMovimiento = 'SAL', @Cantidad = @ECant, @CostoUnitario = @ECosto,
                @Observacion = @NumFacE, @DocumentoReferencia = @NumFacE,
                @Concepto = 'VENTA', @AfectaCosto = 0, @UsuarioId = @UsuarioId;
            FETCH NEXT FROM curEm INTO @EPId, @ECant, @ECosto;
        END;
        CLOSE curEm; DEALLOCATE curEm;

        IF @SesionCajaId IS NOT NULL
            INSERT INTO Caja.MovimientosCaja (SesionCajaId, Tipo, FormaPago, Monto, Concepto, FacturaId, UsuarioId)
            VALUES (@SesionCajaId, 'VENTA', @FormaPago, @TotalE, 'Venta ' + @NumFacE, @Id, @UsuarioId);

        IF @TipoPago = 'CREDITO'
            UPDATE Clientes.Clientes SET SaldoDeudor = ISNULL(SaldoDeudor,0) + @TotalE WHERE Id = @ClienteIdE;

        COMMIT TRANSACTION;
        SELECT @Id AS Id, @NumFacE AS Numero;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- =============================================================
-- Ventas.sp_Factura_UpdatePedido
-- Actualiza encabezado + reemplaza líneas de un pedido PENDIENTE/APROBADO
-- =============================================================
IF OBJECT_ID('Ventas.sp_Factura_UpdatePedido', 'P') IS NOT NULL
    DROP PROCEDURE Ventas.sp_Factura_UpdatePedido;
GO

CREATE PROCEDURE Ventas.sp_Factura_UpdatePedido
    @Id           INT,
    @BodegaId     INT,
    @Observacion  NVARCHAR(500) = NULL,
    @FechaEntrega DATE          = NULL,
    @UsuarioId    INT,
    @Detalle      NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @EstadoU NVARCHAR(20);
        SELECT @EstadoU = Estado FROM Ventas.Facturas WHERE Id = @Id;
        IF @EstadoU IS NULL THROW 50010, 'Pedido no encontrado.', 1;
        IF @EstadoU NOT IN ('PENDIENTE','APROBADO')
            THROW 50011, 'Solo se pueden editar pedidos PENDIENTE o APROBADO.', 1;

        UPDATE Ventas.Facturas
        SET BodegaId = @BodegaId, Observacion = @Observacion,
            FechaEntrega = @FechaEntrega, FechaModificacion = GETDATE()
        WHERE Id = @Id;

        DELETE FROM Ventas.DetallesFactura WHERE FacturaId = @Id;

        SELECT
            CAST(j.ProductoId          AS INT)           AS ProductoId,
            CAST(j.Cantidad            AS DECIMAL(18,4)) AS Cantidad,
            CAST(j.PrecioUnitario      AS DECIMAL(18,4)) AS PrecioUnitario,
            CAST(j.CostoUnitario       AS DECIMAL(18,4)) AS CostoUnitario,
            CAST(j.PorcentajeDescuento AS DECIMAL(5,2))  AS PorcentajeDescuento,
            CAST(j.PorcentajeImpuesto  AS DECIMAL(5,2))  AS PorcentajeImpuesto,
            p.Codigo AS ProductoCodigo, p.Nombre AS ProductoNombre
        INTO #DetU
        FROM OPENJSON(@Detalle) WITH (
            ProductoId INT '$.ProductoId', Cantidad DECIMAL(18,4) '$.Cantidad',
            PrecioUnitario DECIMAL(18,4) '$.PrecioUnitario', CostoUnitario DECIMAL(18,4) '$.CostoUnitario',
            PorcentajeDescuento DECIMAL(5,2) '$.PorcentajeDescuento', PorcentajeImpuesto DECIMAL(5,2) '$.PorcentajeImpuesto'
        ) j INNER JOIN Inventario.Productos p ON p.Id = j.ProductoId;

        DECLARE @USub DECIMAL(18,4)=0; DECLARE @UDesc DECIMAL(18,4)=0;
        DECLARE @UImp DECIMAL(18,4)=0; DECLARE @UTot  DECIMAL(18,4)=0;
        DECLARE @UPId INT; DECLARE @UCant DECIMAL(18,4); DECLARE @UPU DECIMAL(18,4);
        DECLARE @UCU DECIMAL(18,4); DECLARE @UPD DECIMAL(5,2); DECLARE @UPI DECIMAL(5,2);
        DECLARE @UCod NVARCHAR(50); DECLARE @UNom NVARCHAR(150);

        DECLARE curU CURSOR LOCAL FAST_FORWARD FOR
            SELECT ProductoId,Cantidad,PrecioUnitario,CostoUnitario,
                   PorcentajeDescuento,PorcentajeImpuesto,ProductoCodigo,ProductoNombre FROM #DetU;
        OPEN curU;
        FETCH NEXT FROM curU INTO @UPId,@UCant,@UPU,@UCU,@UPD,@UPI,@UCod,@UNom;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            DECLARE @UVD DECIMAL(18,4)=ROUND(@UPU*@UCant*@UPD/100,4);
            DECLARE @US  DECIMAL(18,4)=ROUND(@UPU*@UCant-@UVD,4);
            DECLARE @UVI DECIMAL(18,4)=ROUND(@US*@UPI/100,4);
            DECLARE @UT  DECIMAL(18,4)=@US+@UVI;
            INSERT INTO Ventas.DetallesFactura
                (FacturaId,ProductoId,ProductoCodigo,ProductoNombre,Cantidad,PrecioUnitario,CostoUnitario,
                 PorcentajeDescuento,ValorDescuento,PorcentajeImpuesto,ValorImpuesto,Subtotal,Total)
            VALUES(@Id,@UPId,@UCod,@UNom,@UCant,@UPU,@UCU,@UPD,@UVD,@UPI,@UVI,@US,@UT);
            SET @USub=@USub+@US; SET @UDesc=@UDesc+@UVD; SET @UImp=@UImp+@UVI; SET @UTot=@UTot+@UT;
            FETCH NEXT FROM curU INTO @UPId,@UCant,@UPU,@UCU,@UPD,@UPI,@UCod,@UNom;
        END;
        CLOSE curU; DEALLOCATE curU;
        DROP TABLE #DetU;

        UPDATE Ventas.Facturas
        SET Subtotal=@USub,TotalDescuento=@UDesc,TotalImpuesto=@UImp,Total=@UTot
        WHERE Id=@Id;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        IF OBJECT_ID('tempdb..#DetU') IS NOT NULL DROP TABLE #DetU;
        THROW;
    END CATCH;
END;
GO
