-- =============================================================
-- MIGRACIÓN: Módulo de Ventas — Actualización de esquema
-- 06_ventas_schema_update.sql
-- Ejecutar una sola vez sobre la base de datos Ventas.
-- =============================================================
USE Ventas;
GO

-- =============================================================
-- 1. ALTER TABLE Ventas.Facturas
-- =============================================================

-- 1a. Hacer SesionCajaId nullable (si existe FK, primero la eliminamos)
IF EXISTS (
    SELECT 1 FROM sys.foreign_keys
    WHERE parent_object_id = OBJECT_ID('Ventas.Facturas')
      AND name = 'FK_Facturas_SesionesCaja'
)
BEGIN
    ALTER TABLE Ventas.Facturas DROP CONSTRAINT FK_Facturas_SesionesCaja;
END;
GO

-- Cambiar SesionCajaId a nullable
IF EXISTS (
    SELECT 1 FROM sys.columns
    WHERE object_id = OBJECT_ID('Ventas.Facturas') AND name = 'SesionCajaId'
)
BEGIN
    ALTER TABLE Ventas.Facturas ALTER COLUMN SesionCajaId INT NULL;
END;
GO

-- Re-crear FK con ON DELETE SET NULL
IF NOT EXISTS (
    SELECT 1 FROM sys.foreign_keys
    WHERE parent_object_id = OBJECT_ID('Ventas.Facturas')
      AND name = 'FK_Facturas_SesionesCaja'
)
BEGIN
    ALTER TABLE Ventas.Facturas
    ADD CONSTRAINT FK_Facturas_SesionesCaja
        FOREIGN KEY (SesionCajaId) REFERENCES Caja.SesionesCaja(Id);
END;
GO

-- 1b. Columna Origen
IF NOT EXISTS (
    SELECT 1 FROM sys.columns
    WHERE object_id = OBJECT_ID('Ventas.Facturas') AND name = 'Origen'
)
BEGIN
    ALTER TABLE Ventas.Facturas
    ADD Origen NVARCHAR(10) NOT NULL DEFAULT 'POS';
END;
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.check_constraints
    WHERE parent_object_id = OBJECT_ID('Ventas.Facturas')
      AND name = 'CK_Facturas_Origen'
)
BEGIN
    ALTER TABLE Ventas.Facturas
    ADD CONSTRAINT CK_Facturas_Origen CHECK (Origen IN ('DIRECTA','PEDIDO','POS'));
END;
GO

-- 1c. Columna BodegaId
IF NOT EXISTS (
    SELECT 1 FROM sys.columns
    WHERE object_id = OBJECT_ID('Ventas.Facturas') AND name = 'BodegaId'
)
BEGIN
    ALTER TABLE Ventas.Facturas ADD BodegaId INT NULL;
END;
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.foreign_keys
    WHERE parent_object_id = OBJECT_ID('Ventas.Facturas')
      AND name = 'FK_Facturas_Bodegas'
)
BEGIN
    ALTER TABLE Ventas.Facturas
    ADD CONSTRAINT FK_Facturas_Bodegas
        FOREIGN KEY (BodegaId) REFERENCES Inventario.Bodegas(Id);
END;
GO

-- 1d. Columna PedidoId
IF NOT EXISTS (
    SELECT 1 FROM sys.columns
    WHERE object_id = OBJECT_ID('Ventas.Facturas') AND name = 'PedidoId'
)
BEGIN
    ALTER TABLE Ventas.Facturas ADD PedidoId INT NULL;
END;
GO

-- 1e. Columna TipoPago
IF NOT EXISTS (
    SELECT 1 FROM sys.columns
    WHERE object_id = OBJECT_ID('Ventas.Facturas') AND name = 'TipoPago'
)
BEGIN
    ALTER TABLE Ventas.Facturas
    ADD TipoPago NVARCHAR(10) NOT NULL DEFAULT 'CONTADO';
END;
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.check_constraints
    WHERE parent_object_id = OBJECT_ID('Ventas.Facturas')
      AND name = 'CK_Facturas_TipoPago'
)
BEGIN
    ALTER TABLE Ventas.Facturas
    ADD CONSTRAINT CK_Facturas_TipoPago CHECK (TipoPago IN ('CONTADO','CREDITO'));
END;
GO

-- 1f. Columna DiasCredito
IF NOT EXISTS (
    SELECT 1 FROM sys.columns
    WHERE object_id = OBJECT_ID('Ventas.Facturas') AND name = 'DiasCredito'
)
BEGIN
    ALTER TABLE Ventas.Facturas ADD DiasCredito INT NOT NULL DEFAULT 0;
END;
GO

-- =============================================================
-- 2. ALTER TABLE Caja.SesionesCaja — agregar BodegaId
-- =============================================================
IF NOT EXISTS (
    SELECT 1 FROM sys.columns
    WHERE object_id = OBJECT_ID('Caja.SesionesCaja') AND name = 'BodegaId'
)
BEGIN
    ALTER TABLE Caja.SesionesCaja ADD BodegaId INT NULL;
END;
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.foreign_keys
    WHERE parent_object_id = OBJECT_ID('Caja.SesionesCaja')
      AND name = 'FK_SesionesCaja_Bodegas'
)
BEGIN
    ALTER TABLE Caja.SesionesCaja
    ADD CONSTRAINT FK_SesionesCaja_Bodegas
        FOREIGN KEY (BodegaId) REFERENCES Inventario.Bodegas(Id);
END;
GO

-- =============================================================
-- 3. CREATE TABLE Ventas.Pedidos
-- =============================================================
IF NOT EXISTS (
    SELECT 1 FROM sys.tables t
    INNER JOIN sys.schemas s ON t.schema_id = s.schema_id
    WHERE s.name = 'Ventas' AND t.name = 'Pedidos'
)
BEGIN
    CREATE TABLE Ventas.Pedidos (
        Id            INT IDENTITY(1,1)  NOT NULL,
        Numero        NVARCHAR(20)       NOT NULL,
        Estado        NVARCHAR(15)       NOT NULL DEFAULT 'PENDIENTE',
        ClienteId     INT                NOT NULL,
        BodegaId      INT                NOT NULL,
        Observacion   NVARCHAR(500)      NULL,
        Subtotal      DECIMAL(18,4)      NOT NULL DEFAULT 0,
        TotalImpuesto DECIMAL(18,4)      NOT NULL DEFAULT 0,
        Total         DECIMAL(18,4)      NOT NULL DEFAULT 0,
        FacturaId     INT                NULL,
        UsuarioId     INT                NOT NULL,
        FechaCreacion DATETIME2          NOT NULL DEFAULT GETDATE(),
        FechaEntrega  DATETIME2          NULL,
        CONSTRAINT PK_Pedidos PRIMARY KEY (Id),
        CONSTRAINT UQ_Pedidos_Numero UNIQUE (Numero),
        CONSTRAINT CK_Pedidos_Estado CHECK (Estado IN ('PENDIENTE','APROBADO','DESPACHADO','FACTURADO','ANULADO')),
        CONSTRAINT FK_Pedidos_Clientes  FOREIGN KEY (ClienteId)  REFERENCES Clientes.Clientes(Id),
        CONSTRAINT FK_Pedidos_Bodegas   FOREIGN KEY (BodegaId)   REFERENCES Inventario.Bodegas(Id),
        CONSTRAINT FK_Pedidos_Usuarios  FOREIGN KEY (UsuarioId)  REFERENCES Seguridad.Usuarios(Id),
        CONSTRAINT FK_Pedidos_Facturas  FOREIGN KEY (FacturaId)  REFERENCES Ventas.Facturas(Id)
    );
END;
GO

-- =============================================================
-- 4. CREATE TABLE Ventas.PedidosDetalle
-- =============================================================
IF NOT EXISTS (
    SELECT 1 FROM sys.tables t
    INNER JOIN sys.schemas s ON t.schema_id = s.schema_id
    WHERE s.name = 'Ventas' AND t.name = 'PedidosDetalle'
)
BEGIN
    CREATE TABLE Ventas.PedidosDetalle (
        Id                  INT IDENTITY(1,1) NOT NULL,
        PedidoId            INT               NOT NULL,
        ProductoId          INT               NOT NULL,
        ProductoCodigo      NVARCHAR(50)      NOT NULL,
        ProductoNombre      NVARCHAR(150)     NOT NULL,
        Cantidad            DECIMAL(18,4)     NOT NULL,
        PrecioUnitario      DECIMAL(18,4)     NOT NULL,
        PorcentajeImpuesto  DECIMAL(5,2)      NOT NULL DEFAULT 0,
        ValorImpuesto       DECIMAL(18,4)     NOT NULL DEFAULT 0,
        Subtotal            DECIMAL(18,4)     NOT NULL DEFAULT 0,
        Total               DECIMAL(18,4)     NOT NULL DEFAULT 0,
        CONSTRAINT PK_PedidosDetalle PRIMARY KEY (Id),
        CONSTRAINT FK_PedidosDetalle_Pedidos   FOREIGN KEY (PedidoId)   REFERENCES Ventas.Pedidos(Id),
        CONSTRAINT FK_PedidosDetalle_Productos FOREIGN KEY (ProductoId) REFERENCES Inventario.Productos(Id),
        CONSTRAINT CK_PedidosDetalle_Cantidad  CHECK (Cantidad > 0)
    );
END;
GO

-- =============================================================
-- 5. CREATE TABLE Caja.MovimientosCaja
-- =============================================================
IF NOT EXISTS (
    SELECT 1 FROM sys.tables t
    INNER JOIN sys.schemas s ON t.schema_id = s.schema_id
    WHERE s.name = 'Caja' AND t.name = 'MovimientosCaja'
)
BEGIN
    CREATE TABLE Caja.MovimientosCaja (
        Id            INT IDENTITY(1,1) NOT NULL,
        SesionCajaId  INT               NOT NULL,
        Tipo          NVARCHAR(20)      NOT NULL,
        FormaPago     NVARCHAR(20)      NOT NULL DEFAULT 'EFECTIVO',
        Monto         DECIMAL(18,4)     NOT NULL,
        Concepto      NVARCHAR(200)     NOT NULL,
        FacturaId     INT               NULL,
        UsuarioId     INT               NOT NULL,
        FechaCreacion DATETIME2         NOT NULL DEFAULT GETDATE(),
        CONSTRAINT PK_MovimientosCaja PRIMARY KEY (Id),
        CONSTRAINT CK_MovimientosCaja_Tipo CHECK (Tipo IN ('VENTA','INGRESO','EGRESO')),
        CONSTRAINT FK_MovimientosCaja_Sesion  FOREIGN KEY (SesionCajaId) REFERENCES Caja.SesionesCaja(Id),
        CONSTRAINT FK_MovimientosCaja_Factura FOREIGN KEY (FacturaId)    REFERENCES Ventas.Facturas(Id)
    );
END;
GO

PRINT 'Migración 06_ventas_schema_update completada correctamente.';
GO
