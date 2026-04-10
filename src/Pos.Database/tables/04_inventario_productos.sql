-- =============================================================
-- TABLAS DEL MÓDULO: Inventario
-- Categorias, UnidadesMedida, Productos, Bodegas, Kardex
-- =============================================================

CREATE TABLE Inventario.Categorias (
    Id              INT IDENTITY(1,1) NOT NULL,
    Nombre          NVARCHAR(80)      NOT NULL,
    Descripcion     NVARCHAR(200)     NOT NULL DEFAULT '',
    Activo          BIT               NOT NULL DEFAULT 1,
    FechaCreacion   DATETIME          NOT NULL DEFAULT GETDATE(),
    CONSTRAINT PK_Categorias PRIMARY KEY (Id),
    CONSTRAINT UQ_Categorias_Nombre UNIQUE (Nombre)
);
GO

CREATE TABLE Inventario.UnidadesMedida (
    Id           INT IDENTITY(1,1) NOT NULL,
    Nombre       NVARCHAR(40)      NOT NULL,
    Abreviatura  NVARCHAR(10)      NOT NULL,
    Equivalencia DECIMAL(18,4)     NOT NULL DEFAULT 1,  -- Cuántas unidades base equivale (ej: Caja=12)
    Activo       BIT               NOT NULL DEFAULT 1,
    CONSTRAINT PK_UnidadesMedida PRIMARY KEY (Id)
);
GO

CREATE TABLE Inventario.Bodegas (
    Id                  INT IDENTITY(1,1) NOT NULL,
    Nombre              NVARCHAR(100)     NOT NULL,
    Ubicacion           NVARCHAR(200)     NOT NULL DEFAULT '',
    EsBodegaPrincipal   BIT               NOT NULL DEFAULT 0,
    Activo              BIT               NOT NULL DEFAULT 1,
    FechaCreacion       DATETIME          NOT NULL DEFAULT GETDATE(),
    FechaModificacion   DATETIME          NULL,
    CONSTRAINT PK_Bodegas PRIMARY KEY (Id)
);
GO

CREATE TABLE Inventario.Productos (
    Id                  INT IDENTITY(1,1)  NOT NULL,
    Codigo              NVARCHAR(50)        NOT NULL,
    Nombre              NVARCHAR(150)       NOT NULL,
    Descripcion         NVARCHAR(500)       NOT NULL DEFAULT '',
    CategoriaId         INT                 NOT NULL,
    UnidadMedidaId      INT                 NOT NULL,
    PrecioCosto         DECIMAL(18,4)       NOT NULL DEFAULT 0,
    CostoPromedio       DECIMAL(18,4)       NOT NULL DEFAULT 0,
    PrecioVenta         DECIMAL(18,4)       NOT NULL DEFAULT 0,
    StockActual         DECIMAL(18,4)       NOT NULL DEFAULT 0,
    StockMinimo         DECIMAL(18,4)       NOT NULL DEFAULT 0,
    AplicaImpuesto      BIT                 NOT NULL DEFAULT 1,
    PorcentajeImpuesto  DECIMAL(5,2)        NOT NULL DEFAULT 15.00,
    ImagenUrl           NVARCHAR(500)       NULL,
    Activo              BIT                 NOT NULL DEFAULT 1,
    FechaCreacion       DATETIME            NOT NULL DEFAULT GETDATE(),
    FechaModificacion   DATETIME            NULL,

    CONSTRAINT PK_Productos PRIMARY KEY (Id),
    CONSTRAINT UQ_Productos_Codigo UNIQUE (Codigo),
    CONSTRAINT FK_Productos_Categorias     FOREIGN KEY (CategoriaId)    REFERENCES Inventario.Categorias(Id),
    CONSTRAINT FK_Productos_UnidadesMedida FOREIGN KEY (UnidadMedidaId) REFERENCES Inventario.UnidadesMedida(Id),
    CONSTRAINT CK_Productos_PrecioVenta    CHECK (PrecioVenta >= 0),
    CONSTRAINT CK_Productos_PrecioCosto    CHECK (PrecioCosto >= 0),
    CONSTRAINT CK_Productos_StockMinimo    CHECK (StockMinimo >= 0)
);
GO

CREATE NONCLUSTERED INDEX IX_Productos_Codigo
    ON Inventario.Productos (Codigo)
    WHERE Activo = 1;

CREATE NONCLUSTERED INDEX IX_Productos_Nombre
    ON Inventario.Productos (Nombre)
    WHERE Activo = 1;

CREATE NONCLUSTERED INDEX IX_Productos_StockBajo
    ON Inventario.Productos (StockActual, StockMinimo)
    WHERE Activo = 1;
GO

-- =============================================================
-- KARDEX: Movimientos de inventario (SOLO INSERT, nunca UPDATE/DELETE)
-- =============================================================
CREATE TABLE Inventario.Kardex (
    Id                  INT IDENTITY(1,1) NOT NULL,
    ProductoId          INT               NOT NULL,
    BodegaId            INT               NOT NULL,
    TipoMovimiento      CHAR(3)           NOT NULL,  -- ENT, SAL, TRF
    Concepto            NVARCHAR(20)      NOT NULL DEFAULT 'AJUSTE_ENT',  -- COMPRA, AJUSTE_ENT, AJUSTE_SAL, VENTA, DEVOLUCION
    Cantidad            DECIMAL(18,4)     NOT NULL,
    CostoUnitario       DECIMAL(18,4)     NOT NULL DEFAULT 0,
    StockAnterior       DECIMAL(18,4)     NOT NULL,
    StockPosterior      DECIMAL(18,4)     NOT NULL,
    DocumentoReferencia NVARCHAR(50)      NULL,
    Observacion         NVARCHAR(300)     NOT NULL DEFAULT '',
    UsuarioId           INT               NOT NULL,
    FechaCreacion       DATETIME          NOT NULL DEFAULT GETDATE(),
    Activo              BIT               NOT NULL DEFAULT 1,

    CONSTRAINT PK_Kardex PRIMARY KEY (Id),
    CONSTRAINT FK_Kardex_Productos FOREIGN KEY (ProductoId) REFERENCES Inventario.Productos(Id),
    CONSTRAINT FK_Kardex_Bodegas   FOREIGN KEY (BodegaId)   REFERENCES Inventario.Bodegas(Id),
    CONSTRAINT FK_Kardex_Usuarios  FOREIGN KEY (UsuarioId)  REFERENCES Seguridad.Usuarios(Id),
    CONSTRAINT CK_Kardex_Tipo      CHECK (TipoMovimiento IN ('ENT', 'SAL', 'TRF')),
    CONSTRAINT CK_Kardex_Concepto  CHECK (Concepto IN ('COMPRA', 'AJUSTE_ENT', 'AJUSTE_SAL', 'VENTA', 'DEVOLUCION'))
);
GO

CREATE NONCLUSTERED INDEX IX_Kardex_ProductoFecha
    ON Inventario.Kardex (ProductoId, FechaCreacion DESC);
GO
