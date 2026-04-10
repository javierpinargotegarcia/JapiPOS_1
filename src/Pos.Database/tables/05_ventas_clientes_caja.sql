-- =============================================================
-- TABLAS: Clientes, Caja (SesionesCaja), Ventas (Facturas)
-- =============================================================

-- CLIENTES
CREATE TABLE Clientes.Clientes (
    Id                  INT IDENTITY(1,1)  NOT NULL,
    Identificacion      NVARCHAR(20)        NOT NULL,
    TipoIdentificacion  NVARCHAR(5)         NOT NULL DEFAULT 'CF',  -- CF, RUC, CED, PAS
    NombreCompleto      NVARCHAR(150)       NOT NULL,
    RazonSocial         NVARCHAR(150)       NULL,
    Email               NVARCHAR(100)       NULL,
    Telefono            NVARCHAR(20)        NULL,
    Direccion           NVARCHAR(300)       NULL,
    Ciudad              NVARCHAR(60)        NULL,
    LimiteCredito       DECIMAL(18,2)       NOT NULL DEFAULT 0,
    SaldoDeudor         DECIMAL(18,2)       NOT NULL DEFAULT 0,
    Categoria           NVARCHAR(20)        NOT NULL DEFAULT 'REGULAR',  -- REGULAR, VIP, MAYORISTA
    Activo              BIT                 NOT NULL DEFAULT 1,
    FechaCreacion       DATETIME            NOT NULL DEFAULT GETDATE(),
    FechaModificacion   DATETIME            NULL,

    CONSTRAINT PK_Clientes PRIMARY KEY (Id),
    CONSTRAINT UQ_Clientes_Identificacion UNIQUE (Identificacion),
    CONSTRAINT CK_Clientes_TipoId CHECK (TipoIdentificacion IN ('CF','RUC','CED','PAS'))
);
GO

-- SESIONES DE CAJA
CREATE TABLE Caja.SesionesCaja (
    Id                  INT IDENTITY(1,1)  NOT NULL,
    UsuarioId           INT                NOT NULL,
    Estado              NVARCHAR(10)       NOT NULL DEFAULT 'ABIERTA',  -- ABIERTA, CERRADA
    FechaApertura       DATETIME           NOT NULL DEFAULT GETDATE(),
    FechaCierre         DATETIME           NULL,
    MontoApertura       DECIMAL(18,2)      NOT NULL DEFAULT 0,
    TotalEfectivo       DECIMAL(18,2)      NOT NULL DEFAULT 0,
    TotalTarjeta        DECIMAL(18,2)      NOT NULL DEFAULT 0,
    TotalTransferencia  DECIMAL(18,2)      NOT NULL DEFAULT 0,
    MontoDeclarado      DECIMAL(18,2)      NOT NULL DEFAULT 0,
    Diferencia          DECIMAL(18,2)      NOT NULL DEFAULT 0,
    ObservacionCierre   NVARCHAR(500)      NULL,
    Activo              BIT                NOT NULL DEFAULT 1,
    FechaCreacion       DATETIME           NOT NULL DEFAULT GETDATE(),

    CONSTRAINT PK_SesionesCaja PRIMARY KEY (Id),
    CONSTRAINT FK_SesionesCaja_Usuarios FOREIGN KEY (UsuarioId)
        REFERENCES Seguridad.Usuarios(Id),
    CONSTRAINT CK_SesionesCaja_Estado CHECK (Estado IN ('ABIERTA','CERRADA'))
);
GO

-- FACTURAS DE VENTA
CREATE TABLE Ventas.Facturas (
    Id                      INT IDENTITY(1,1)  NOT NULL,
    NumeroFactura           NVARCHAR(20)        NOT NULL,
    Estado                  NVARCHAR(12)        NOT NULL DEFAULT 'PENDIENTE',  -- PENDIENTE, EMITIDA, ANULADA
    ClienteId               INT                 NOT NULL,
    UsuarioId               INT                 NOT NULL,
    SesionCajaId            INT                 NOT NULL,
    FechaEmision            DATETIME            NOT NULL DEFAULT GETDATE(),
    Subtotal                DECIMAL(18,4)       NOT NULL DEFAULT 0,
    TotalDescuento          DECIMAL(18,4)       NOT NULL DEFAULT 0,
    TotalImpuesto           DECIMAL(18,4)       NOT NULL DEFAULT 0,
    Total                   DECIMAL(18,4)       NOT NULL DEFAULT 0,
    FormaPago               NVARCHAR(15)        NOT NULL DEFAULT 'EFECTIVO',
    MontoPagado             DECIMAL(18,4)       NOT NULL DEFAULT 0,
    Cambio                  DECIMAL(18,4)       NOT NULL DEFAULT 0,
    Observacion             NVARCHAR(500)       NULL,
    Activo                  BIT                 NOT NULL DEFAULT 1,
    FechaCreacion           DATETIME            NOT NULL DEFAULT GETDATE(),

    CONSTRAINT PK_Facturas PRIMARY KEY (Id),
    CONSTRAINT UQ_Facturas_Numero UNIQUE (NumeroFactura),
    CONSTRAINT FK_Facturas_Clientes     FOREIGN KEY (ClienteId)     REFERENCES Clientes.Clientes(Id),
    CONSTRAINT FK_Facturas_Usuarios     FOREIGN KEY (UsuarioId)     REFERENCES Seguridad.Usuarios(Id),
    CONSTRAINT FK_Facturas_SesionesCaja FOREIGN KEY (SesionCajaId) REFERENCES Caja.SesionesCaja(Id),
    CONSTRAINT CK_Facturas_Estado       CHECK (Estado IN ('PENDIENTE','EMITIDA','ANULADA')),
    CONSTRAINT CK_Facturas_FormaPago    CHECK (FormaPago IN ('EFECTIVO','TARJETA','TRANSFERENCIA','MIXTO'))
);
GO

-- DETALLE DE FACTURAS
CREATE TABLE Ventas.DetallesFactura (
    Id                  INT IDENTITY(1,1)  NOT NULL,
    FacturaId           INT                NOT NULL,
    ProductoId          INT                NOT NULL,
    ProductoCodigo      NVARCHAR(50)       NOT NULL,   -- Snapshot al momento de venta
    ProductoNombre      NVARCHAR(150)      NOT NULL,   -- Snapshot al momento de venta
    Cantidad            DECIMAL(18,4)      NOT NULL,
    PrecioUnitario      DECIMAL(18,4)      NOT NULL,
    CostoUnitario       DECIMAL(18,4)      NOT NULL DEFAULT 0,
    PorcentajeDescuento DECIMAL(5,2)       NOT NULL DEFAULT 0,
    ValorDescuento      DECIMAL(18,4)      NOT NULL DEFAULT 0,
    PorcentajeImpuesto  DECIMAL(5,2)       NOT NULL DEFAULT 0,
    ValorImpuesto       DECIMAL(18,4)      NOT NULL DEFAULT 0,
    Subtotal            DECIMAL(18,4)      NOT NULL,
    Total               DECIMAL(18,4)      NOT NULL,

    CONSTRAINT PK_DetallesFactura PRIMARY KEY (Id),
    CONSTRAINT FK_DetallesFactura_Facturas  FOREIGN KEY (FacturaId)  REFERENCES Ventas.Facturas(Id),
    CONSTRAINT FK_DetallesFactura_Productos FOREIGN KEY (ProductoId) REFERENCES Inventario.Productos(Id),
    CONSTRAINT CK_DetallesFactura_Cantidad  CHECK (Cantidad > 0)
);
GO

CREATE NONCLUSTERED INDEX IX_Facturas_Fecha
    ON Ventas.Facturas (FechaEmision DESC)
    WHERE Activo = 1;

CREATE NONCLUSTERED INDEX IX_Facturas_Cliente
    ON Ventas.Facturas (ClienteId, FechaEmision DESC);

CREATE NONCLUSTERED INDEX IX_DetallesFactura_Factura
    ON Ventas.DetallesFactura (FacturaId);
GO
