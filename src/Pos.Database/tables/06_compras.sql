-- =============================================================
-- MÓDULO: Compras
-- Tablas: Proveedores, OrdenesCompra, DetalleOrdenCompra
-- REGLA: El Kardex solo se afecta cuando la OC pasa a RECIBIDA.
-- =============================================================

CREATE SCHEMA Compras;
GO

-- -------------------------------------------------------------
-- PROVEEDORES
-- -------------------------------------------------------------
CREATE TABLE Compras.Proveedores (
    Id              INT IDENTITY(1,1) NOT NULL,
    Nombre          NVARCHAR(150)     NOT NULL,
    RUC             NVARCHAR(20)      NOT NULL,
    Telefono        NVARCHAR(20)      NOT NULL DEFAULT '',
    Email           NVARCHAR(100)     NOT NULL DEFAULT '',
    Direccion       NVARCHAR(300)     NOT NULL DEFAULT '',
    Activo          BIT               NOT NULL DEFAULT 1,
    FechaCreacion   DATETIME          NOT NULL DEFAULT GETDATE(),

    CONSTRAINT PK_Proveedores     PRIMARY KEY (Id),
    CONSTRAINT UQ_Proveedores_RUC UNIQUE (RUC)
);
GO

-- -------------------------------------------------------------
-- ÓRDENES DE COMPRA
-- Estado: PENDIENTE → RECIBIDA (genera Kardex) | ANULADA
-- -------------------------------------------------------------
CREATE TABLE Compras.OrdenesCompra (
    Id              INT IDENTITY(1,1) NOT NULL,
    Numero          NVARCHAR(20)      NOT NULL,   -- OC-00001 (generado por SP)
    ProveedorId     INT               NOT NULL,
    NumeroFactura   NVARCHAR(50)      NULL,        -- Factura del proveedor
    BodegaId        INT               NOT NULL,
    Estado          NVARCHAR(20)      NOT NULL DEFAULT 'PENDIENTE',
    Observacion     NVARCHAR(500)     NOT NULL DEFAULT '',
    UsuarioId       INT               NOT NULL,
    FechaCreacion   DATETIME          NOT NULL DEFAULT GETDATE(),
    FechaRecepcion  DATETIME          NULL,        -- Cuando pasa a RECIBIDA

    CONSTRAINT PK_OrdenesCompra        PRIMARY KEY (Id),
    CONSTRAINT UQ_OrdenesCompra_Numero UNIQUE (Numero),
    CONSTRAINT FK_OC_Proveedor  FOREIGN KEY (ProveedorId) REFERENCES Compras.Proveedores(Id),
    CONSTRAINT FK_OC_Bodega     FOREIGN KEY (BodegaId)    REFERENCES Inventario.Bodegas(Id),
    CONSTRAINT FK_OC_Usuario    FOREIGN KEY (UsuarioId)   REFERENCES Seguridad.Usuarios(Id),
    CONSTRAINT CK_OC_Estado     CHECK (Estado IN ('PENDIENTE','RECIBIDA','ANULADA'))
);
GO

-- -------------------------------------------------------------
-- DETALLE DE ÓRDENES DE COMPRA
-- -------------------------------------------------------------
CREATE TABLE Compras.DetalleOrdenCompra (
    Id              INT IDENTITY(1,1) NOT NULL,
    OrdenCompraId   INT               NOT NULL,
    ProductoId      INT               NOT NULL,
    Cantidad        DECIMAL(18,4)     NOT NULL,
    CostoUnitario   DECIMAL(18,4)     NOT NULL,

    CONSTRAINT PK_DetalleOC          PRIMARY KEY (Id),
    CONSTRAINT FK_DOC_OrdenCompra    FOREIGN KEY (OrdenCompraId) REFERENCES Compras.OrdenesCompra(Id),
    CONSTRAINT FK_DOC_Producto       FOREIGN KEY (ProductoId)    REFERENCES Inventario.Productos(Id),
    CONSTRAINT CK_DOC_Cantidad       CHECK (Cantidad > 0),
    CONSTRAINT CK_DOC_Costo          CHECK (CostoUnitario >= 0)
);
GO

CREATE INDEX IX_DetalleOC_OrdenCompra ON Compras.DetalleOrdenCompra (OrdenCompraId);
GO
