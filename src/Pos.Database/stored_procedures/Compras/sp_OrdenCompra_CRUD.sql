-- =============================================================
-- SPs CRUD: Compras.OrdenesCompra
-- REGLA: El Kardex solo se afecta cuando la OC pasa a RECIBIDA.
-- =============================================================
USE Ventas;
GO

-- =============================================================
-- sp_OrdenCompra_GetAll
-- =============================================================
IF OBJECT_ID('Compras.sp_OrdenCompra_GetAll', 'P') IS NOT NULL
    DROP PROCEDURE Compras.sp_OrdenCompra_GetAll;
GO

CREATE PROCEDURE Compras.sp_OrdenCompra_GetAll
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        oc.Id, oc.Numero, oc.Estado, oc.NumeroFactura, oc.Observacion,
        oc.FechaCreacion, oc.FechaRecepcion,
        oc.ProveedorId, p.Nombre  AS ProveedorNombre,
        oc.BodegaId,    b.Nombre  AS BodegaNombre,
        oc.SucursalId,  ISNULL(s.Nombre, '') AS SucursalNombre,
        oc.UsuarioId,   u.NombreUsuario AS UsuarioNombre,
        ISNULL(SUM(d.Cantidad * d.CostoUnitario), 0) AS TotalImporte
    FROM Compras.OrdenesCompra oc
    INNER JOIN Compras.Proveedores    p ON p.Id = oc.ProveedorId
    LEFT  JOIN Inventario.Bodegas     b ON b.Id = oc.BodegaId
    LEFT  JOIN Ventas.Sucursales      s ON s.Id = oc.SucursalId
    INNER JOIN Seguridad.Usuarios     u ON u.Id = oc.UsuarioId
    LEFT  JOIN Compras.DetalleOrdenCompra d ON d.OrdenCompraId = oc.Id
    GROUP BY
        oc.Id, oc.Numero, oc.Estado, oc.NumeroFactura, oc.Observacion,
        oc.FechaCreacion, oc.FechaRecepcion,
        oc.ProveedorId, p.Nombre,
        oc.BodegaId,    b.Nombre,
        oc.SucursalId,  s.Nombre,
        oc.UsuarioId,   u.NombreUsuario
    ORDER BY oc.FechaCreacion DESC;
END;
GO

-- =============================================================
-- sp_OrdenCompra_GetById
-- =============================================================
IF OBJECT_ID('Compras.sp_OrdenCompra_GetById', 'P') IS NOT NULL
    DROP PROCEDURE Compras.sp_OrdenCompra_GetById;
GO

CREATE PROCEDURE Compras.sp_OrdenCompra_GetById
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        oc.Id, oc.Numero, oc.Estado, oc.NumeroFactura, oc.Observacion,
        oc.FechaCreacion, oc.FechaRecepcion,
        oc.ProveedorId, p.Nombre  AS ProveedorNombre,
        oc.BodegaId,    b.Nombre  AS BodegaNombre,
        oc.SucursalId,  ISNULL(s.Nombre, '') AS SucursalNombre,
        oc.UsuarioId,   u.NombreUsuario AS UsuarioNombre,
        ISNULL(SUM(d.Cantidad * d.CostoUnitario), 0) AS TotalImporte
    FROM Compras.OrdenesCompra oc
    INNER JOIN Compras.Proveedores    p ON p.Id = oc.ProveedorId
    LEFT  JOIN Inventario.Bodegas     b ON b.Id = oc.BodegaId
    LEFT  JOIN Ventas.Sucursales      s ON s.Id = oc.SucursalId
    INNER JOIN Seguridad.Usuarios     u ON u.Id = oc.UsuarioId
    LEFT  JOIN Compras.DetalleOrdenCompra d ON d.OrdenCompraId = oc.Id
    WHERE oc.Id = @Id
    GROUP BY
        oc.Id, oc.Numero, oc.Estado, oc.NumeroFactura, oc.Observacion,
        oc.FechaCreacion, oc.FechaRecepcion,
        oc.ProveedorId, p.Nombre,
        oc.BodegaId,    b.Nombre,
        oc.SucursalId,  s.Nombre,
        oc.UsuarioId,   u.NombreUsuario;
END;
GO

-- =============================================================
-- sp_OrdenCompra_GetDetalle
-- =============================================================
IF OBJECT_ID('Compras.sp_OrdenCompra_GetDetalle', 'P') IS NOT NULL
    DROP PROCEDURE Compras.sp_OrdenCompra_GetDetalle;
GO

CREATE PROCEDURE Compras.sp_OrdenCompra_GetDetalle
    @OrdenCompraId INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        d.Id, d.OrdenCompraId, d.ProductoId,
        pr.Nombre   AS ProductoNombre,
        pr.Codigo   AS ProductoCodigo,
        um.Abreviatura AS UnidadAbreviatura,
        d.Cantidad, d.CostoUnitario,
        d.Cantidad * d.CostoUnitario AS Subtotal
    FROM Compras.DetalleOrdenCompra d
    INNER JOIN Inventario.Productos      pr ON pr.Id = d.ProductoId
    INNER JOIN Inventario.UnidadesMedida um ON um.Id = pr.UnidadMedidaId
    WHERE d.OrdenCompraId = @OrdenCompraId
    ORDER BY d.Id;
END;
GO

-- =============================================================
-- sp_OrdenCompra_Insert
-- Genera numero auto (OC-00001). Retorna Id y Numero.
-- =============================================================
IF OBJECT_ID('Compras.sp_OrdenCompra_Insert', 'P') IS NOT NULL
    DROP PROCEDURE Compras.sp_OrdenCompra_Insert;
GO

CREATE PROCEDURE Compras.sp_OrdenCompra_Insert
    @ProveedorId    INT,
    @NumeroFactura  NVARCHAR(50)  = NULL,
    @SucursalId     INT           = NULL,
    @BodegaId       INT           = NULL,  -- se deriva de Sucursal si es NULL
    @Observacion    NVARCHAR(500) = '',
    @UsuarioId      INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    BEGIN TRY
        -- Derivar bodega desde sucursal cuando no se especifica
        DECLARE @BodegaEfectiva INT = @BodegaId;
        IF @SucursalId IS NOT NULL AND (@BodegaEfectiva IS NULL OR @BodegaEfectiva = 0)
        BEGIN
            SELECT @BodegaEfectiva = BodegaPrincipalId
            FROM Ventas.Sucursales WHERE Id = @SucursalId;
        END;

        -- Generar número correlativo desde secuencias centralizadas
        DECLARE @Numero NVARCHAR(20);
        EXEC Configuracion.sp_SecuenciaDocumento_SiguienteNumero 'OC', @Numero OUTPUT;

        INSERT INTO Compras.OrdenesCompra
            (Numero, ProveedorId, NumeroFactura, SucursalId, BodegaId, Observacion, UsuarioId)
        VALUES
            (@Numero, @ProveedorId, @NumeroFactura, @SucursalId, @BodegaEfectiva, @Observacion, @UsuarioId);

        DECLARE @Id INT = CAST(SCOPE_IDENTITY() AS INT);
        SELECT @Id AS Id, @Numero AS Numero;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- =============================================================
-- sp_OrdenCompra_Update
-- Solo actualizable mientras Estado = PENDIENTE
-- =============================================================
IF OBJECT_ID('Compras.sp_OrdenCompra_Update', 'P') IS NOT NULL
    DROP PROCEDURE Compras.sp_OrdenCompra_Update;
GO

CREATE PROCEDURE Compras.sp_OrdenCompra_Update
    @Id            INT,
    @ProveedorId   INT,
    @NumeroFactura NVARCHAR(50)  = NULL,
    @SucursalId    INT           = NULL,
    @BodegaId      INT           = NULL,
    @Observacion   NVARCHAR(500) = ''
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Compras.OrdenesCompra WHERE Id = @Id AND Estado = 'PENDIENTE')
        THROW 50020, 'Solo se pueden modificar órdenes en estado PENDIENTE.', 1;

    DECLARE @BodegaEfectiva INT = @BodegaId;
    IF @SucursalId IS NOT NULL AND (@BodegaEfectiva IS NULL OR @BodegaEfectiva = 0)
    BEGIN
        SELECT @BodegaEfectiva = BodegaPrincipalId
        FROM Ventas.Sucursales WHERE Id = @SucursalId;
    END;

    UPDATE Compras.OrdenesCompra
    SET ProveedorId   = @ProveedorId,
        NumeroFactura = @NumeroFactura,
        SucursalId    = @SucursalId,
        BodegaId      = @BodegaEfectiva,
        Observacion   = @Observacion
    WHERE Id = @Id;
END;
GO

-- =============================================================
-- sp_OrdenCompra_InsertDetalle
-- =============================================================
IF OBJECT_ID('Compras.sp_OrdenCompra_InsertDetalle', 'P') IS NOT NULL
    DROP PROCEDURE Compras.sp_OrdenCompra_InsertDetalle;
GO

CREATE PROCEDURE Compras.sp_OrdenCompra_InsertDetalle
    @OrdenCompraId  INT,
    @ProductoId     INT,
    @Cantidad       DECIMAL(18,4),
    @CostoUnitario  DECIMAL(18,4)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Compras.OrdenesCompra WHERE Id = @OrdenCompraId AND Estado = 'PENDIENTE')
        THROW 50021, 'Solo se pueden agregar líneas a órdenes en estado PENDIENTE.', 1;

    -- Si el producto ya existe en esta OC, actualiza la cantidad
    IF EXISTS (SELECT 1 FROM Compras.DetalleOrdenCompra WHERE OrdenCompraId = @OrdenCompraId AND ProductoId = @ProductoId)
    BEGIN
        UPDATE Compras.DetalleOrdenCompra
        SET Cantidad = @Cantidad, CostoUnitario = @CostoUnitario
        WHERE OrdenCompraId = @OrdenCompraId AND ProductoId = @ProductoId;
    END
    ELSE
    BEGIN
        INSERT INTO Compras.DetalleOrdenCompra (OrdenCompraId, ProductoId, Cantidad, CostoUnitario)
        VALUES (@OrdenCompraId, @ProductoId, @Cantidad, @CostoUnitario);
    END;

    SELECT CAST(SCOPE_IDENTITY() AS INT) AS Id;
END;
GO

-- =============================================================
-- sp_OrdenCompra_DeleteDetalle
-- =============================================================
IF OBJECT_ID('Compras.sp_OrdenCompra_DeleteDetalle', 'P') IS NOT NULL
    DROP PROCEDURE Compras.sp_OrdenCompra_DeleteDetalle;
GO

CREATE PROCEDURE Compras.sp_OrdenCompra_DeleteDetalle
    @DetalleId INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @OrdenCompraId INT;
    SELECT @OrdenCompraId = OrdenCompraId FROM Compras.DetalleOrdenCompra WHERE Id = @DetalleId;

    IF NOT EXISTS (SELECT 1 FROM Compras.OrdenesCompra WHERE Id = @OrdenCompraId AND Estado = 'PENDIENTE')
        THROW 50022, 'Solo se pueden eliminar líneas de órdenes en estado PENDIENTE.', 1;

    DELETE FROM Compras.DetalleOrdenCompra WHERE Id = @DetalleId;
END;
GO

-- =============================================================
-- sp_OrdenCompra_Anular
-- =============================================================
IF OBJECT_ID('Compras.sp_OrdenCompra_Anular', 'P') IS NOT NULL
    DROP PROCEDURE Compras.sp_OrdenCompra_Anular;
GO

CREATE PROCEDURE Compras.sp_OrdenCompra_Anular
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Compras.OrdenesCompra WHERE Id = @Id AND Estado = 'PENDIENTE')
        THROW 50023, 'Solo se pueden anular órdenes en estado PENDIENTE.', 1;

    UPDATE Compras.OrdenesCompra SET Estado = 'ANULADA' WHERE Id = @Id;
END;
GO

-- =============================================================
-- sp_OrdenCompra_Recibir
-- Cambia estado a RECIBIDA y registra Kardex (COMPRA) por cada
-- línea de detalle, recalculando el Costo Promedio Ponderado.
-- =============================================================
IF OBJECT_ID('Compras.sp_OrdenCompra_Recibir', 'P') IS NOT NULL
    DROP PROCEDURE Compras.sp_OrdenCompra_Recibir;
GO

CREATE PROCEDURE Compras.sp_OrdenCompra_Recibir
    @Id        INT,
    @UsuarioId INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    BEGIN TRY
        -- Validar que esté en PENDIENTE y obtener bodega/sucursal
        DECLARE @BodegaId   INT;
        DECLARE @SucursalId INT;
        DECLARE @Numero     NVARCHAR(20);

        SELECT @BodegaId   = BodegaId,
               @SucursalId = SucursalId,
               @Numero     = Numero
        FROM Compras.OrdenesCompra
        WHERE Id = @Id AND Estado = 'PENDIENTE';

        IF @Numero IS NULL
            THROW 50024, 'Solo se pueden recibir órdenes en estado PENDIENTE.', 1;

        -- Derivar bodega desde sucursal si no está asignada directamente
        IF (@BodegaId IS NULL OR @BodegaId = 0) AND @SucursalId IS NOT NULL
        BEGIN
            SELECT @BodegaId = BodegaPrincipalId
            FROM Ventas.Sucursales WHERE Id = @SucursalId;
        END;

        IF @BodegaId IS NULL OR @BodegaId = 0
            THROW 50026, 'No se puede recibir: configure la Bodega Principal de la sucursal.', 1;

        IF NOT EXISTS (SELECT 1 FROM Compras.DetalleOrdenCompra WHERE OrdenCompraId = @Id)
            THROW 50025, 'La orden no tiene líneas de detalle.', 1;

        -- Cambiar estado
        UPDATE Compras.OrdenesCompra
        SET Estado = 'RECIBIDA', FechaRecepcion = GETDATE()
        WHERE Id = @Id;

        -- Registrar Kardex por cada línea (COMPRA → afecta costo promedio)
        -- P.1: acumular total de compra para generar el asiento contable
        DECLARE @ProductoId    INT;
        DECLARE @Cantidad      DECIMAL(18,4);
        DECLARE @CostoUnitario DECIMAL(18,4);
        DECLARE @TotalCompra   DECIMAL(18,4) = 0;

        DECLARE cur CURSOR LOCAL FAST_FORWARD FOR
            SELECT ProductoId, Cantidad, CostoUnitario
            FROM Compras.DetalleOrdenCompra
            WHERE OrdenCompraId = @Id;

        OPEN cur;
        FETCH NEXT FROM cur INTO @ProductoId, @Cantidad, @CostoUnitario;

        WHILE @@FETCH_STATUS = 0
        BEGIN
            EXEC Inventario.sp_Kardex_Registrar
                @ProductoId          = @ProductoId,
                @BodegaId            = @BodegaId,
                @TipoMovimiento      = 'ENT',
                @Cantidad            = @Cantidad,
                @CostoUnitario       = @CostoUnitario,
                @Observacion         = N'Compra recibida',
                @DocumentoReferencia = @Numero,
                @Concepto            = N'COMPRA',
                @AfectaCosto         = 1,
                @UsuarioId           = @UsuarioId;

            -- P.1: acumular costo real de la recepción
            SET @TotalCompra = @TotalCompra + ROUND(@Cantidad * @CostoUnitario, 4);

            FETCH NEXT FROM cur INTO @ProductoId, @Cantidad, @CostoUnitario;
        END;

        CLOSE cur;
        DEALLOCATE cur;

        -- P.1: Generar asiento contable automático de la recepción de compra
        -- Dr Inventario      @TotalCompra  (OrigenValor = SUBTOTAL o TOTAL)
        -- Cr Proveedores     @TotalCompra  (OrigenValor = TOTAL)
        -- El Rubro 'COMPRA' define las cuentas; si no está configurado, silenciosamente no genera.
        EXEC Contabilidad.sp_Asiento_GenerarDesdeEvento
            @TipoEvento      = 'COMPRA',
            @DocumentoId     = @Id,
            @NumeroDocumento = @Numero,
            @Subtotal        = @TotalCompra,
            @TotalIVA        = 0,
            @Total           = @TotalCompra,
            @CostoTotal      = @TotalCompra,
            @UsuarioId       = @UsuarioId;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF CURSOR_STATUS('local', 'cur') >= 0
        BEGIN
            CLOSE cur;
            DEALLOCATE cur;
        END;
        ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO
