-- =============================================================
-- MIGRACIÓN: Stock por Bodega / Sucursal
-- Ejecutar UNA sola vez en BD existente.
-- Orden: después de 13_migration_sri_electronica.sql
-- =============================================================
USE Ventas;
GO

-- ── 1. BODEGAS: vincular a Sucursal ──────────────────────────────────────────

IF NOT EXISTS (SELECT 1 FROM sys.columns
               WHERE object_id = OBJECT_ID('Inventario.Bodegas') AND name = 'SucursalId')
BEGIN
    ALTER TABLE Inventario.Bodegas ADD SucursalId INT NULL;
    PRINT 'Columna SucursalId agregada a Inventario.Bodegas.';
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Bodegas_Sucursal')
BEGIN
    ALTER TABLE Inventario.Bodegas
        ADD CONSTRAINT FK_Bodegas_Sucursal
        FOREIGN KEY (SucursalId) REFERENCES Ventas.Sucursales(Id);
    PRINT 'FK FK_Bodegas_Sucursal creada.';
END
GO

-- ── 2. SUCURSALES: bodega principal ──────────────────────────────────────────

IF NOT EXISTS (SELECT 1 FROM sys.columns
               WHERE object_id = OBJECT_ID('Ventas.Sucursales') AND name = 'BodegaPrincipalId')
BEGIN
    ALTER TABLE Ventas.Sucursales ADD BodegaPrincipalId INT NULL;
    PRINT 'Columna BodegaPrincipalId agregada a Ventas.Sucursales.';
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_Sucursales_BodegaPrincipal')
BEGIN
    ALTER TABLE Ventas.Sucursales
        ADD CONSTRAINT FK_Sucursales_BodegaPrincipal
        FOREIGN KEY (BodegaPrincipalId) REFERENCES Inventario.Bodegas(Id);
    PRINT 'FK FK_Sucursales_BodegaPrincipal creada.';
END
GO

-- ── 3. TABLA: Inventario.StockBodega ─────────────────────────────────────────
-- Fuente de verdad del stock por (Producto, Bodega).
-- Productos.StockActual pasa a ser el total agregado (suma de todas las bodegas).

IF NOT EXISTS (SELECT 1 FROM sys.objects
               WHERE object_id = OBJECT_ID('Inventario.StockBodega') AND type = 'U')
BEGIN
    CREATE TABLE Inventario.StockBodega
    (
        ProductoId    INT            NOT NULL,
        BodegaId      INT            NOT NULL,
        StockActual   DECIMAL(18,4)  NOT NULL DEFAULT 0,
        CostoPromedio DECIMAL(18,4)  NOT NULL DEFAULT 0,
        FechaUltMov   DATETIME       NOT NULL DEFAULT GETDATE(),

        CONSTRAINT PK_StockBodega       PRIMARY KEY (ProductoId, BodegaId),
        CONSTRAINT FK_StockBodega_Prod  FOREIGN KEY (ProductoId) REFERENCES Inventario.Productos(Id),
        CONSTRAINT FK_StockBodega_Bod   FOREIGN KEY (BodegaId)   REFERENCES Inventario.Bodegas(Id)
    );
    PRINT 'Tabla Inventario.StockBodega creada.';
END
GO

-- ── 4. MIGRAR stock actual → StockBodega ────────────────────────────────────
-- Asigna el stock actual de cada producto a la bodega principal global
-- (EsBodegaPrincipal = 1). Si no existe bodega principal, toma la primera.

DECLARE @BodegaDefaultId INT;

SELECT TOP 1 @BodegaDefaultId = Id
FROM Inventario.Bodegas
ORDER BY EsBodegaPrincipal DESC, Id ASC;

IF @BodegaDefaultId IS NOT NULL
BEGIN
    INSERT INTO Inventario.StockBodega (ProductoId, BodegaId, StockActual, CostoPromedio, FechaUltMov)
    SELECT
        p.Id,
        @BodegaDefaultId,
        ISNULL(p.StockActual,  0),
        ISNULL(p.CostoPromedio, 0),
        GETDATE()
    FROM Inventario.Productos p
    WHERE NOT EXISTS (
        SELECT 1 FROM Inventario.StockBodega sb
        WHERE sb.ProductoId = p.Id AND sb.BodegaId = @BodegaDefaultId
    );
    PRINT 'Stock migrado a Inventario.StockBodega.';
END
GO

-- ── 5. ORDENES DE COMPRA: agregar SucursalId ─────────────────────────────────

IF NOT EXISTS (SELECT 1 FROM sys.columns
               WHERE object_id = OBJECT_ID('Compras.OrdenesCompra') AND name = 'SucursalId')
BEGIN
    ALTER TABLE Compras.OrdenesCompra ADD SucursalId INT NULL;
    PRINT 'Columna SucursalId agregada a Compras.OrdenesCompra.';
END
GO

PRINT 'Migración Stock por Bodega completada.';
GO
