-- =============================================================
-- SPs CRUD: Contabilidad.RubroEvento + Contabilidad.Asientos
-- Incluye: tablas, sp_RubroEvento_GetAll, sp_RubroEvento_Save,
--          sp_Asiento_GenerarDesdeEvento, sp_Asiento_GetByDocumento
--          sp_Asiento_GetAll
-- CONCEPTO:
--   RubroEvento = tabla de configuración que dice:
--     "el evento VENTA usa el Rubro X para generar asientos"
--   Así, cada módulo (Ventas, Compras, Inventario) llama
--   sp_Asiento_GenerarDesdeEvento con su TipoEvento y el SP
--   busca automáticamente el Rubro configurado.
-- =============================================================
USE Ventas;
GO

-- ── Tabla RubroEvento ─────────────────────────────────────────
-- Cada fila = un tipo de evento del sistema (VENTA, COMPRA, etc.)
-- RubroId: qué plantilla de asiento usar (NULL = no genera asiento)
IF OBJECT_ID('Contabilidad.RubroEvento', 'U') IS NULL
BEGIN
    CREATE TABLE Contabilidad.RubroEvento (
        TipoEvento    NVARCHAR(30)   NOT NULL,
        RubroId       INT            NULL,
        Descripcion   NVARCHAR(200)  NOT NULL DEFAULT '',
        Activo        BIT            NOT NULL DEFAULT 1,
        CONSTRAINT PK_RubroEvento       PRIMARY KEY (TipoEvento),
        CONSTRAINT FK_RubroEvento_Rubro FOREIGN KEY (RubroId)
            REFERENCES Contabilidad.Rubro(Id)
    );

    -- Eventos predefinidos del sistema (sin Rubro asignado aún)
    INSERT INTO Contabilidad.RubroEvento (TipoEvento, Descripcion) VALUES
        ('VENTA',      'Factura de venta al cliente'),
        ('COMPRA',     'Factura de compra a proveedor'),
        ('DEV_VENTA',  'Nota de crédito / devolución de venta'),
        ('DEV_COMPRA', 'Nota de crédito / devolución de compra'),
        ('KAR_ENT',    'Entrada de inventario (ajuste/ingreso)'),
        ('KAR_SAL',    'Salida de inventario (ajuste/egreso)');
END;
GO

-- ── Tabla Asientos ────────────────────────────────────────────
-- Cabecera del asiento contable generado automáticamente
IF OBJECT_ID('Contabilidad.Asientos', 'U') IS NULL
BEGIN
    CREATE TABLE Contabilidad.Asientos (
        Id              INT IDENTITY(1,1) NOT NULL,
        TipoEvento      NVARCHAR(30)      NOT NULL,
        DocumentoId     INT               NOT NULL,
        NumeroDocumento NVARCHAR(50)      NOT NULL,
        RubroId         INT               NOT NULL,
        RubroCodigo     NVARCHAR(20)      NOT NULL,
        RubroNombre     NVARCHAR(200)     NOT NULL,
        Fecha           DATETIME          NOT NULL DEFAULT GETDATE(),
        Subtotal        DECIMAL(18,4)     NOT NULL DEFAULT 0,
        TotalIVA        DECIMAL(18,4)     NOT NULL DEFAULT 0,
        Total           DECIMAL(18,4)     NOT NULL DEFAULT 0,
        CostoTotal      DECIMAL(18,4)     NOT NULL DEFAULT 0,
        Estado          NVARCHAR(20)      NOT NULL DEFAULT 'ACTIVO',
        UsuarioId       INT               NULL,
        FechaCreacion   DATETIME          NOT NULL DEFAULT GETDATE(),
        CONSTRAINT PK_Asientos       PRIMARY KEY (Id),
        CONSTRAINT FK_Asientos_Rubro FOREIGN KEY (RubroId)
            REFERENCES Contabilidad.Rubro(Id),
        CONSTRAINT CK_Asientos_TipoEvento CHECK (
            TipoEvento IN ('VENTA','COMPRA','DEV_VENTA','DEV_COMPRA','KAR_ENT','KAR_SAL'))
    );
END;
GO

-- ── Tabla AsientoDetalle ──────────────────────────────────────
-- Cada línea DEBE / HABER del asiento
IF OBJECT_ID('Contabilidad.AsientoDetalle', 'U') IS NULL
BEGIN
    CREATE TABLE Contabilidad.AsientoDetalle (
        Id           INT IDENTITY(1,1) NOT NULL,
        AsientoId    INT               NOT NULL,
        CuentaId     INT               NOT NULL,
        CuentaCodigo NVARCHAR(20)      NOT NULL,
        CuentaNombre NVARCHAR(200)     NOT NULL,
        Lado         NVARCHAR(10)      NOT NULL,
        Monto        DECIMAL(18,4)     NOT NULL DEFAULT 0,
        CONSTRAINT PK_AsientoDetalle        PRIMARY KEY (Id),
        CONSTRAINT FK_AsientoDetalle_Asient FOREIGN KEY (AsientoId)
            REFERENCES Contabilidad.Asientos(Id),
        CONSTRAINT FK_AsientoDetalle_Cuenta FOREIGN KEY (CuentaId)
            REFERENCES Contabilidad.PlanCuentas(Id),
        CONSTRAINT CK_AsientoDetalle_Lado   CHECK (Lado IN ('DEBE','HABER'))
    );
END;
GO

-- =============================================================
-- Contabilidad.sp_RubroEvento_GetAll
-- Devuelve todos los eventos con su Rubro asignado (si tiene)
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_RubroEvento_GetAll', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_RubroEvento_GetAll;
GO

CREATE PROCEDURE Contabilidad.sp_RubroEvento_GetAll
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        re.TipoEvento,
        re.Descripcion,
        re.RubroId,
        ISNULL(r.Codigo, '') AS RubroCodigo,
        ISNULL(r.Nombre, '') AS RubroNombre,
        re.Activo
    FROM Contabilidad.RubroEvento re
    LEFT JOIN Contabilidad.Rubro r ON r.Id = re.RubroId
    ORDER BY re.TipoEvento;
END;
GO

-- =============================================================
-- Contabilidad.sp_RubroEvento_Save
-- Actualiza la asignación de Rubro a un TipoEvento
-- RubroId = NULL → desactiva la generación de asientos para ese evento
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_RubroEvento_Save', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_RubroEvento_Save;
GO

CREATE PROCEDURE Contabilidad.sp_RubroEvento_Save
    @TipoEvento NVARCHAR(30),
    @RubroId    INT  = NULL,
    @Activo     BIT  = 1
AS
BEGIN
    SET NOCOUNT ON;

    -- Verificar que el Rubro existe (si se proporciona)
    IF @RubroId IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM Contabilidad.Rubro WHERE Id = @RubroId AND Activo = 1)
        THROW 50010, 'El Rubro especificado no existe o no está activo.', 1;

    UPDATE Contabilidad.RubroEvento
    SET RubroId = @RubroId, Activo = @Activo
    WHERE TipoEvento = @TipoEvento;

    IF @@ROWCOUNT = 0
        THROW 50011, 'Tipo de evento no encontrado.', 1;
END;
GO

-- =============================================================
-- Contabilidad.sp_Asiento_GenerarDesdeEvento
-- Núcleo del sistema contable automático.
-- Llamado desde sp_Factura_Insert, sp_Compra_Insert, etc.
--
-- Parámetros:
--   @TipoEvento      = 'VENTA' | 'COMPRA' | 'DEV_VENTA' | ...
--   @DocumentoId     = Id de la factura/compra/etc.
--   @NumeroDocumento = número visible del documento
--   @Subtotal        = subtotal sin IVA
--   @TotalIVA        = monto total de IVA
--   @Total           = total del documento
--   @CostoTotal      = costo total de los productos (para COSTO)
--   @UsuarioId       = usuario que genera el documento
--
-- OrigenValor mapping:
--   TOTAL    → @Total
--   SUBTOTAL → @Subtotal
--   IVA      → @TotalIVA
--   COSTO    → @CostoTotal
--   VARIABLE → 0  (el contador ajusta manualmente luego)
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_Asiento_GenerarDesdeEvento', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_Asiento_GenerarDesdeEvento;
GO

CREATE PROCEDURE Contabilidad.sp_Asiento_GenerarDesdeEvento
    @TipoEvento      NVARCHAR(30),
    @DocumentoId     INT,
    @NumeroDocumento NVARCHAR(50),
    @Subtotal        DECIMAL(18,4) = 0,
    @TotalIVA        DECIMAL(18,4) = 0,
    @Total           DECIMAL(18,4) = 0,
    @CostoTotal      DECIMAL(18,4) = 0,
    @UsuarioId       INT           = NULL
AS
BEGIN
    SET NOCOUNT ON;

    -- 1. Buscar Rubro configurado para este evento
    DECLARE @RubroId   INT;
    DECLARE @RubCodigo NVARCHAR(20);
    DECLARE @RubNombre NVARCHAR(200);

    SELECT
        @RubroId   = re.RubroId,
        @RubCodigo = r.Codigo,
        @RubNombre = r.Nombre
    FROM Contabilidad.RubroEvento re
    INNER JOIN Contabilidad.Rubro r ON r.Id = re.RubroId
    WHERE re.TipoEvento = @TipoEvento
      AND re.Activo     = 1
      AND r.Activo      = 1;

    -- Si no hay Rubro configurado, salir silenciosamente
    IF @RubroId IS NULL RETURN;

    -- 2. Crear cabecera del asiento
    DECLARE @AsientoId INT;

    INSERT INTO Contabilidad.Asientos
        (TipoEvento, DocumentoId, NumeroDocumento, RubroId, RubroCodigo, RubroNombre,
         Fecha, Subtotal, TotalIVA, Total, CostoTotal, Estado, UsuarioId, FechaCreacion)
    VALUES
        (@TipoEvento, @DocumentoId, @NumeroDocumento, @RubroId, @RubCodigo, @RubNombre,
         GETDATE(), @Subtotal, @TotalIVA, @Total, @CostoTotal, 'ACTIVO', @UsuarioId, GETDATE());

    SET @AsientoId = SCOPE_IDENTITY();

    -- 3. Generar líneas de detalle desde RubroDetalle
    INSERT INTO Contabilidad.AsientoDetalle
        (AsientoId, CuentaId, CuentaCodigo, CuentaNombre, Lado, Monto)
    SELECT
        @AsientoId,
        rd.CuentaId,
        pc.Codigo,
        pc.Nombre,
        rd.Lado,
        CASE rd.OrigenValor
            WHEN 'TOTAL'    THEN @Total
            WHEN 'SUBTOTAL' THEN @Subtotal
            WHEN 'IVA'      THEN @TotalIVA
            WHEN 'COSTO'    THEN @CostoTotal
            ELSE 0   -- VARIABLE: el contador ingresa el monto manualmente
        END
    FROM Contabilidad.RubroDetalle rd
    INNER JOIN Contabilidad.PlanCuentas pc ON pc.Id = rd.CuentaId
    WHERE rd.RubroId = @RubroId
    ORDER BY rd.Orden;
END;
GO

-- =============================================================
-- Contabilidad.sp_Asiento_GetByDocumento
-- Devuelve cabecera + detalle de los asientos de un documento
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_Asiento_GetByDocumento', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_Asiento_GetByDocumento;
GO

CREATE PROCEDURE Contabilidad.sp_Asiento_GetByDocumento
    @TipoEvento  NVARCHAR(30),
    @DocumentoId INT
AS
BEGIN
    SET NOCOUNT ON;

    -- Cabecera
    SELECT
        a.Id,
        a.TipoEvento,
        a.DocumentoId,
        a.NumeroDocumento,
        a.RubroId,
        a.RubroCodigo,
        a.RubroNombre,
        a.Fecha,
        a.Subtotal,
        a.TotalIVA,
        a.Total,
        a.CostoTotal,
        a.Estado,
        a.UsuarioId,
        a.FechaCreacion
    FROM Contabilidad.Asientos a
    WHERE a.TipoEvento  = @TipoEvento
      AND a.DocumentoId = @DocumentoId
      AND a.Estado      = 'ACTIVO';

    -- Detalle (mismo SELECT en segundo result-set)
    SELECT
        d.Id,
        d.AsientoId,
        d.CuentaId,
        d.CuentaCodigo,
        d.CuentaNombre,
        d.Lado,
        d.Monto
    FROM Contabilidad.AsientoDetalle d
    INNER JOIN Contabilidad.Asientos a ON a.Id = d.AsientoId
    WHERE a.TipoEvento  = @TipoEvento
      AND a.DocumentoId = @DocumentoId
      AND a.Estado      = 'ACTIVO'
    ORDER BY d.AsientoId, d.Lado, d.Id;
END;
GO

-- =============================================================
-- Contabilidad.sp_Asiento_GetAll
-- Lista de asientos con filtros (para pantalla de consulta)
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_Asiento_GetAll', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_Asiento_GetAll;
GO

CREATE PROCEDURE Contabilidad.sp_Asiento_GetAll
    @TipoEvento NVARCHAR(30) = NULL,
    @Desde      DATE         = NULL,
    @Hasta      DATE         = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        a.Id,
        a.TipoEvento,
        a.DocumentoId,
        a.NumeroDocumento,
        a.RubroId,
        a.RubroCodigo,
        a.RubroNombre,
        a.Fecha,
        a.Subtotal,
        a.TotalIVA,
        a.Total,
        a.CostoTotal,
        a.Estado,
        a.UsuarioId,
        a.FechaCreacion
    FROM Contabilidad.Asientos a
    WHERE (@TipoEvento IS NULL OR a.TipoEvento  = @TipoEvento)
      AND (@Desde      IS NULL OR CAST(a.Fecha AS DATE) >= @Desde)
      AND (@Hasta      IS NULL OR CAST(a.Fecha AS DATE) <= @Hasta)
      AND a.Estado = 'ACTIVO'
    ORDER BY a.Fecha DESC, a.Id DESC;
END;
GO
