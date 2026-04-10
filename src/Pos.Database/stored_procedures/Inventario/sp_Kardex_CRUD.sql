-- ============================================================
-- STORED PROCEDURES: Inventario.Kardex
-- REGLA: Solo INSERT. Nunca UPDATE ni DELETE.
-- ============================================================
USE Ventas;
GO

-- ============================================================
-- sp_Kardex_GetByProducto
-- ============================================================
IF OBJECT_ID('Inventario.sp_Kardex_GetByProducto', 'P') IS NOT NULL
    DROP PROCEDURE Inventario.sp_Kardex_GetByProducto;
GO

CREATE PROCEDURE Inventario.sp_Kardex_GetByProducto
    @ProductoId INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        k.Id, k.ProductoId, p.Nombre AS ProductoNombre,
        k.BodegaId, b.Nombre AS BodegaNombre, k.TipoMovimiento, k.Concepto,
        k.Cantidad, k.CostoUnitario, k.StockAnterior, k.StockPosterior,
        k.DocumentoReferencia, k.Observacion,
        k.UsuarioId, u.NombreUsuario AS UsuarioNombre, k.FechaCreacion
    FROM Inventario.Kardex k
    INNER JOIN Inventario.Productos p  ON p.Id = k.ProductoId
    LEFT  JOIN Inventario.Bodegas   b  ON b.Id = k.BodegaId
    LEFT  JOIN Seguridad.Usuarios   u  ON u.Id = k.UsuarioId
    WHERE k.ProductoId = @ProductoId
    ORDER BY k.FechaCreacion ASC;
END;
GO

-- ============================================================
-- sp_Kardex_GetByFechas
-- ============================================================
IF OBJECT_ID('Inventario.sp_Kardex_GetByFechas', 'P') IS NOT NULL
    DROP PROCEDURE Inventario.sp_Kardex_GetByFechas;
GO

CREATE PROCEDURE Inventario.sp_Kardex_GetByFechas
    @Desde DATETIME,
    @Hasta DATETIME
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        k.Id, k.ProductoId, p.Nombre AS ProductoNombre,
        k.BodegaId, b.Nombre AS BodegaNombre, k.TipoMovimiento, k.Concepto,
        k.Cantidad, k.CostoUnitario, k.StockAnterior, k.StockPosterior,
        k.DocumentoReferencia, k.Observacion,
        k.UsuarioId, u.NombreUsuario AS UsuarioNombre, k.FechaCreacion
    FROM Inventario.Kardex k
    INNER JOIN Inventario.Productos p  ON p.Id = k.ProductoId
    LEFT  JOIN Inventario.Bodegas   b  ON b.Id = k.BodegaId
    LEFT  JOIN Seguridad.Usuarios   u  ON u.Id = k.UsuarioId
    WHERE k.FechaCreacion >= @Desde
      AND k.FechaCreacion <  DATEADD(DAY, 1, @Hasta)
    ORDER BY k.FechaCreacion ASC;
END;
GO

-- ============================================================
-- sp_Kardex_GetUltimos
-- ============================================================
IF OBJECT_ID('Inventario.sp_Kardex_GetUltimos', 'P') IS NOT NULL
    DROP PROCEDURE Inventario.sp_Kardex_GetUltimos;
GO

CREATE PROCEDURE Inventario.sp_Kardex_GetUltimos
    @Cantidad INT = 200
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP (@Cantidad)
        k.Id, k.ProductoId, p.Nombre AS ProductoNombre,
        k.BodegaId, b.Nombre AS BodegaNombre, k.TipoMovimiento, k.Concepto,
        k.Cantidad, k.CostoUnitario, k.StockAnterior, k.StockPosterior,
        k.DocumentoReferencia, k.Observacion,
        k.UsuarioId, u.NombreUsuario AS UsuarioNombre, k.FechaCreacion
    FROM Inventario.Kardex k
    INNER JOIN Inventario.Productos p  ON p.Id = k.ProductoId
    LEFT  JOIN Inventario.Bodegas   b  ON b.Id = k.BodegaId
    LEFT  JOIN Seguridad.Usuarios   u  ON u.Id = k.UsuarioId
    ORDER BY k.FechaCreacion ASC;
END;
GO

-- ============================================================
-- sp_Kardex_Registrar
-- Registra un movimiento y actualiza StockBodega (stock por bodega).
-- También actualiza Productos.StockActual como total agregado.
-- @Concepto    : COMPRA | AJUSTE_ENT | AJUSTE_SAL | VENTA | DEVOLUCION
-- @AfectaCosto : 1 = recalcula Costo Promedio Ponderado (solo COMPRA)
--                0 = no cambia el costo (ajustes manuales)
-- ============================================================
IF OBJECT_ID('Inventario.sp_Kardex_Registrar', 'P') IS NOT NULL
    DROP PROCEDURE Inventario.sp_Kardex_Registrar;
GO

CREATE PROCEDURE Inventario.sp_Kardex_Registrar
    @ProductoId          INT,
    @BodegaId            INT,
    @TipoMovimiento      CHAR(3),
    @Cantidad            DECIMAL(18,4),
    @CostoUnitario       DECIMAL(18,4) = 0,
    @Observacion         NVARCHAR(300) = '',
    @DocumentoReferencia NVARCHAR(50)  = NULL,
    @Concepto            NVARCHAR(20)  = 'AJUSTE_ENT',
    @AfectaCosto         BIT           = 0,
    @UsuarioId           INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    BEGIN TRY
        -- ── Auto-generar número de documento para ajustes manuales ────────────
        IF @DocumentoReferencia IS NULL AND @Concepto IN ('AJUSTE_ENT', 'AJUSTE_SAL')
        BEGIN
            DECLARE @TipoSeq NVARCHAR(10) = CASE @Concepto WHEN 'AJUSTE_ENT' THEN 'ING' ELSE 'EGR' END;
            EXEC Configuracion.sp_SecuenciaDocumento_SiguienteNumero @TipoSeq, @DocumentoReferencia OUTPUT;
        END;

        DECLARE @StockAnterior   DECIMAL(18,4);
        DECLARE @StockPosterior  DECIMAL(18,4);
        DECLARE @CostoPromActual DECIMAL(18,4);
        DECLARE @CostoPromNuevo  DECIMAL(18,4);
        DECLARE @CostoRegistro   DECIMAL(18,4);

        -- ── Garantizar fila en StockBodega (MERGE = upsert sin carrera) ──────
        MERGE Inventario.StockBodega WITH (HOLDLOCK) AS tgt
        USING (SELECT @ProductoId AS ProductoId, @BodegaId AS BodegaId) AS src
            ON tgt.ProductoId = src.ProductoId AND tgt.BodegaId = src.BodegaId
        WHEN NOT MATCHED THEN
            INSERT (ProductoId, BodegaId, StockActual, CostoPromedio, FechaUltMov)
            VALUES (@ProductoId, @BodegaId, 0,
                    ISNULL((SELECT CostoPromedio FROM Inventario.Productos WHERE Id = @ProductoId), 0),
                    GETDATE());

        -- ── Leer stock y costo de ESA bodega con bloqueo de fila ────────────
        -- UPDLOCK: bloquea para escritura sin esperar commit (evita dirty read)
        -- ROWLOCK: fuerza bloqueo a nivel de fila, no de página (concurrencia máxima)
        SELECT @StockAnterior   = StockActual,
               @CostoPromActual = CostoPromedio
        FROM Inventario.StockBodega WITH (UPDLOCK, ROWLOCK)
        WHERE ProductoId = @ProductoId AND BodegaId = @BodegaId;

        IF @TipoMovimiento = 'ENT'
        BEGIN
            SET @StockPosterior = @StockAnterior + @Cantidad;

            IF @AfectaCosto = 1
            BEGIN
                -- Promedio Ponderado por bodega:
                IF @StockPosterior > 0
                    SET @CostoPromNuevo = (@StockAnterior * @CostoPromActual + @Cantidad * @CostoUnitario)
                                          / @StockPosterior;
                ELSE
                    SET @CostoPromNuevo = @CostoUnitario;
                SET @CostoRegistro = @CostoUnitario;
            END
            ELSE
            BEGIN
                SET @CostoPromNuevo = @CostoPromActual;
                SET @CostoRegistro  = @CostoPromActual;
            END;
        END
        ELSE -- SAL
        BEGIN
            IF @StockAnterior < @Cantidad
                THROW 50002, 'Stock insuficiente en la bodega seleccionada.', 1;

            SET @StockPosterior = @StockAnterior - @Cantidad;
            SET @CostoPromNuevo = @CostoPromActual;
            SET @CostoRegistro  = @CostoPromActual;
        END;

        -- ── Actualizar stock de ESA bodega ────────────────────────────────────
        UPDATE Inventario.StockBodega
        SET StockActual   = @StockPosterior,
            CostoPromedio = @CostoPromNuevo,
            FechaUltMov   = GETDATE()
        WHERE ProductoId = @ProductoId AND BodegaId = @BodegaId;

        -- ── Actualizar Productos: total agregado + costo promedio global ──────
        UPDATE Inventario.Productos
        SET StockActual   = (SELECT ISNULL(SUM(StockActual), 0)
                             FROM Inventario.StockBodega
                             WHERE ProductoId = @ProductoId),
            CostoPromedio = @CostoPromNuevo,
            FechaModificacion = GETDATE()
        WHERE Id = @ProductoId;

        -- ── Insertar movimiento en Kardex (inmutable) ─────────────────────────
        INSERT INTO Inventario.Kardex
            (ProductoId, BodegaId, TipoMovimiento, Concepto, Cantidad, CostoUnitario,
             StockAnterior, StockPosterior, DocumentoReferencia, Observacion,
             UsuarioId, FechaCreacion, Activo)
        VALUES
            (@ProductoId, @BodegaId, @TipoMovimiento, @Concepto, @Cantidad, @CostoRegistro,
             @StockAnterior, @StockPosterior, @DocumentoReferencia, @Observacion,
             @UsuarioId, GETDATE(), 1);

        DECLARE @KardexId INT = SCOPE_IDENTITY();

        -- ── Asiento contable automático (solo ajustes manuales) ──────────────
        -- AJUSTE_ENT / AJUSTE_SAL provienen de pantallas de inventario.
        -- VENTA y COMPRA ya generan su propio asiento en sp_Factura_Insert /
        -- sp_Compra_Insert -> no duplicar.
        IF @Concepto IN ('AJUSTE_ENT', 'AJUSTE_SAL')
        BEGIN
            DECLARE @TipoEventoKar NVARCHAR(30) =
                CASE @Concepto WHEN 'AJUSTE_ENT' THEN 'KAR_ENT' ELSE 'KAR_SAL' END;

            DECLARE @CostoTotalKar DECIMAL(18,4) = @Cantidad * @CostoRegistro;

            EXEC Contabilidad.sp_Asiento_GenerarDesdeEvento
                @TipoEvento      = @TipoEventoKar,
                @DocumentoId     = @KardexId,
                @NumeroDocumento = @DocumentoReferencia,
                @Subtotal        = @CostoTotalKar,
                @TotalIVA        = 0,
                @Total           = @CostoTotalKar,
                @CostoTotal      = @CostoTotalKar,
                @UsuarioId       = @UsuarioId;
        END;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO
