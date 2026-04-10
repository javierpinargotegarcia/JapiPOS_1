-- =============================================================
-- TABLAS + STORED PROCEDURES: Inventario.Transferencias
-- Transferencia de productos entre bodegas.
-- Genera 2 movimientos Kardex por producto:
--   TRANSF_SAL  (salida de bodega origen)
--   TRANSF_ENT  (entrada a bodega destino)
-- =============================================================
USE Ventas;
GO

-- ── 1. Ampliar constraint de Concepto en Kardex ───────────────
ALTER TABLE Inventario.Kardex DROP CONSTRAINT CK_Kardex_Concepto;
GO
ALTER TABLE Inventario.Kardex ADD CONSTRAINT CK_Kardex_Concepto
    CHECK (Concepto IN ('COMPRA','AJUSTE_ENT','AJUSTE_SAL','VENTA','DEVOLUCION','TRANSF_ENT','TRANSF_SAL'));
GO

-- ── 2. Tabla cabecera ─────────────────────────────────────────
IF NOT EXISTS (SELECT 1 FROM sys.tables t
               INNER JOIN sys.schemas s ON t.schema_id = s.schema_id
               WHERE s.name = 'Inventario' AND t.name = 'Transferencias')
BEGIN
    CREATE TABLE Inventario.Transferencias (
        Id              INT IDENTITY(1,1) NOT NULL,
        Numero          NVARCHAR(20)      NOT NULL,
        BodegaOrigenId  INT               NOT NULL REFERENCES Inventario.Bodegas(Id),
        BodegaDestinoId INT               NOT NULL REFERENCES Inventario.Bodegas(Id),
        Observacion     NVARCHAR(500)     NULL,
        UsuarioId       INT               NOT NULL REFERENCES Seguridad.Usuarios(Id),
        FechaCreacion   DATETIME2         NOT NULL DEFAULT GETDATE(),
        CONSTRAINT PK_Transferencias PRIMARY KEY (Id),
        CONSTRAINT UQ_Transferencias_Numero UNIQUE (Numero),
        CONSTRAINT CK_Transferencias_Bodegas CHECK (BodegaOrigenId <> BodegaDestinoId)
    );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.tables t
               INNER JOIN sys.schemas s ON t.schema_id = s.schema_id
               WHERE s.name = 'Inventario' AND t.name = 'TransferenciasDetalle')
BEGIN
    CREATE TABLE Inventario.TransferenciasDetalle (
        Id              INT IDENTITY(1,1) NOT NULL,
        TransferenciaId INT               NOT NULL REFERENCES Inventario.Transferencias(Id),
        ProductoId      INT               NOT NULL REFERENCES Inventario.Productos(Id),
        Cantidad        DECIMAL(18,4)     NOT NULL,
        CONSTRAINT PK_TransferenciasDetalle PRIMARY KEY (Id),
        CONSTRAINT CK_TransfDetalle_Cantidad CHECK (Cantidad > 0)
    );
END
GO

-- ── sp_Transferencia_GetAll ───────────────────────────────────
IF OBJECT_ID('Inventario.sp_Transferencia_GetAll', 'P') IS NOT NULL
    DROP PROCEDURE Inventario.sp_Transferencia_GetAll;
GO

CREATE PROCEDURE Inventario.sp_Transferencia_GetAll
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        t.Id, t.Numero,
        t.BodegaOrigenId,  bo.Nombre AS BodegaOrigenNombre,
        t.BodegaDestinoId, bd.Nombre AS BodegaDestinoNombre,
        t.Observacion, t.UsuarioId,
        u.NombreUsuario AS UsuarioNombre,
        t.FechaCreacion,
        (SELECT COUNT(*) FROM Inventario.TransferenciasDetalle d WHERE d.TransferenciaId = t.Id) AS TotalProductos
    FROM Inventario.Transferencias t
    INNER JOIN Inventario.Bodegas bo ON bo.Id = t.BodegaOrigenId
    INNER JOIN Inventario.Bodegas bd ON bd.Id = t.BodegaDestinoId
    LEFT  JOIN Seguridad.Usuarios u  ON u.Id  = t.UsuarioId
    ORDER BY t.FechaCreacion DESC;
END;
GO

-- ── sp_Transferencia_GetDetalle ───────────────────────────────
IF OBJECT_ID('Inventario.sp_Transferencia_GetDetalle', 'P') IS NOT NULL
    DROP PROCEDURE Inventario.sp_Transferencia_GetDetalle;
GO

CREATE PROCEDURE Inventario.sp_Transferencia_GetDetalle
    @TransferenciaId INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        d.Id, d.TransferenciaId, d.ProductoId,
        p.Codigo AS ProductoCodigo, p.Nombre AS ProductoNombre,
        um.Abreviatura AS UnidadAbreviatura,
        d.Cantidad, p.StockActual
    FROM Inventario.TransferenciasDetalle d
    INNER JOIN Inventario.Productos     p  ON p.Id  = d.ProductoId
    INNER JOIN Inventario.UnidadesMedida um ON um.Id = p.UnidadMedidaId
    WHERE d.TransferenciaId = @TransferenciaId
    ORDER BY p.Nombre;
END;
GO

-- ── sp_Transferencia_Registrar ────────────────────────────────
-- Registra la transferencia completa:
--   1. Inserta cabecera y detalles
--   2. Por cada producto: TRANSF_SAL (origen) + TRANSF_ENT (destino)
IF OBJECT_ID('Inventario.sp_Transferencia_Registrar', 'P') IS NOT NULL
    DROP PROCEDURE Inventario.sp_Transferencia_Registrar;
GO

CREATE PROCEDURE Inventario.sp_Transferencia_Registrar
    @BodegaOrigenId  INT,
    @BodegaDestinoId INT,
    @Observacion     NVARCHAR(500),
    @UsuarioId       INT,
    @Detalle         NVARCHAR(MAX)   -- JSON: [{"ProductoId":1,"Cantidad":5.0}, ...]
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    BEGIN TRY

        -- Generar número correlativo desde secuencias centralizadas
        DECLARE @Numero NVARCHAR(20);
        EXEC Configuracion.sp_SecuenciaDocumento_SiguienteNumero 'TRF', @Numero OUTPUT;

        -- Insertar cabecera
        INSERT INTO Inventario.Transferencias
            (Numero, BodegaOrigenId, BodegaDestinoId, Observacion, UsuarioId)
        VALUES
            (@Numero, @BodegaOrigenId, @BodegaDestinoId, @Observacion, @UsuarioId);

        DECLARE @TransfId INT = SCOPE_IDENTITY();

        -- Parsear JSON y procesar cada línea
        DECLARE @ProductoId INT;
        DECLARE @Cantidad   DECIMAL(18,4);
        DECLARE @CostoActual DECIMAL(18,4);
        DECLARE @Obs        NVARCHAR(300);

        DECLARE cur CURSOR LOCAL FAST_FORWARD FOR
            SELECT
                CAST(j.[ProductoId] AS INT),
                CAST(j.[Cantidad]   AS DECIMAL(18,4))
            FROM OPENJSON(@Detalle)
            WITH (
                ProductoId INT           '$.ProductoId',
                Cantidad   DECIMAL(18,4) '$.Cantidad'
            ) j;

        OPEN cur;
        FETCH NEXT FROM cur INTO @ProductoId, @Cantidad;

        WHILE @@FETCH_STATUS = 0
        BEGIN
            -- Obtener costo actual del producto
            SELECT @CostoActual = CostoPromedio FROM Inventario.Productos WHERE Id = @ProductoId;
            SET @Obs = 'Transferencia ' + @Numero;

            -- Insertar detalle
            INSERT INTO Inventario.TransferenciasDetalle (TransferenciaId, ProductoId, Cantidad)
            VALUES (@TransfId, @ProductoId, @Cantidad);

            -- Kardex: SALIDA de bodega origen
            EXEC Inventario.sp_Kardex_Registrar
                @ProductoId          = @ProductoId,
                @BodegaId            = @BodegaOrigenId,
                @TipoMovimiento      = 'SAL',
                @Cantidad            = @Cantidad,
                @CostoUnitario       = @CostoActual,
                @Observacion         = @Obs,
                @DocumentoReferencia = @Numero,
                @Concepto            = 'TRANSF_SAL',
                @AfectaCosto         = 0,
                @UsuarioId           = @UsuarioId;

            -- Kardex: ENTRADA a bodega destino
            EXEC Inventario.sp_Kardex_Registrar
                @ProductoId          = @ProductoId,
                @BodegaId            = @BodegaDestinoId,
                @TipoMovimiento      = 'ENT',
                @Cantidad            = @Cantidad,
                @CostoUnitario       = @CostoActual,
                @Observacion         = @Obs,
                @DocumentoReferencia = @Numero,
                @Concepto            = 'TRANSF_ENT',
                @AfectaCosto         = 0,
                @UsuarioId           = @UsuarioId;

            FETCH NEXT FROM cur INTO @ProductoId, @Cantidad;
        END;

        CLOSE cur; DEALLOCATE cur;

        -- Devolver el número generado
        SELECT @TransfId AS Id, @Numero AS Numero;

        COMMIT;
    END TRY
    BEGIN CATCH
        IF CURSOR_STATUS('local', 'cur') >= 0
        BEGIN CLOSE cur; DEALLOCATE cur; END;
        ROLLBACK;
        THROW;
    END CATCH;
END;
GO

-- ── Agregar al menú de Inventario ─────────────────────────────
DECLARE @IdInv INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Inventario' AND ParentId IS NULL);

IF NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'TransferenciasViewModel')
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (@IdInv, N'Transferencias', '', 'TransferenciasViewModel', 'INVENTARIO', 8);

-- Reasignar permisos
INSERT INTO Seguridad.RolMenu (RolId, MenuId)
SELECT r.Id, m.Id
FROM Seguridad.Roles r
CROSS JOIN Seguridad.Menu m
WHERE r.Nombre IN ('Administrador','Supervisor')
  AND m.ViewModelTarget = 'TransferenciasViewModel'
  AND NOT EXISTS (SELECT 1 FROM Seguridad.RolMenu rm WHERE rm.RolId = r.Id AND rm.MenuId = m.Id);
GO
