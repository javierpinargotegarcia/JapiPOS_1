-- =============================================================
-- SEED 24: Separación DocNumero / NumeroFactura en Ventas.Facturas
--
-- DocNumero   = número interno de trazabilidad (FAC-000001, PED-000001)
-- NumeroFactura = número fiscal real (001-001-000000001) basado en sucursal
--
-- Para registros sin sucursal, NumeroFactura = DocNumero (sin número fiscal)
-- =============================================================
USE Ventas;
GO

-- ── 1. Agregar columna DocNumero ──────────────────────────────
IF NOT EXISTS (
    SELECT 1 FROM sys.columns
    WHERE object_id = OBJECT_ID('Ventas.Facturas') AND name = 'DocNumero')
BEGIN
    ALTER TABLE Ventas.Facturas ADD DocNumero NVARCHAR(20) NULL;
    PRINT 'Columna DocNumero agregada.';
END
ELSE
    PRINT 'Columna DocNumero ya existe.';
GO

-- ── 2. Backfill: DocNumero = NumeroFactura para registros existentes ──
UPDATE Ventas.Facturas
SET DocNumero = NumeroFactura
WHERE DocNumero IS NULL;
PRINT 'Backfill DocNumero completado: ' + CAST(@@ROWCOUNT AS VARCHAR) + ' filas.';
GO

-- ── 3. Agregar columna SaldoPendiente ─────────────────────────
-- Diferencia entre Total y MontoPagado cuando TipoPago=CONTADO
-- Permite rastrear pagos parciales sin usar crédito formal
IF NOT EXISTS (
    SELECT 1 FROM sys.columns
    WHERE object_id = OBJECT_ID('Ventas.Facturas') AND name = 'SaldoPendiente')
BEGIN
    ALTER TABLE Ventas.Facturas ADD SaldoPendiente DECIMAL(18,4) NOT NULL DEFAULT 0;
    PRINT 'Columna SaldoPendiente agregada.';
END
GO

-- ── 4. Recalcular SaldoPendiente en registros existentes ──────
UPDATE Ventas.Facturas
SET SaldoPendiente = CASE
    WHEN Estado = 'EMITIDA' AND TipoPago = 'CONTADO' AND Total > MontoPagado
        THEN Total - MontoPagado
    ELSE 0
END;
PRINT 'SaldoPendiente recalculado.';
GO

-- ── 5. Secuencia interna para DocNumero (si no existe) ────────
IF NOT EXISTS (SELECT 1 FROM Configuracion.SecuenciasDocumento WHERE TipoDocumento = 'DOC')
BEGIN
    DECLARE @MaxDoc INT = ISNULL((
        SELECT MAX(TRY_CAST(SUBSTRING(NumeroFactura, 5, 20) AS INT))
        FROM Ventas.Facturas WHERE NumeroFactura LIKE 'FAC-%'), 0);
    INSERT INTO Configuracion.SecuenciasDocumento
        (TipoDocumento, Descripcion, Prefijo, Longitud, ValorActual, Activo)
    VALUES ('DOC', 'Documentos internos', 'DOC', 6, ISNULL(@MaxDoc, 0), 1);
    PRINT 'Secuencia DOC creada.';
END
GO

PRINT 'SEED 24 completado.';
GO
