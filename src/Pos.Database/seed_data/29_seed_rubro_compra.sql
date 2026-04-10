-- ============================================================
-- Seed 29: Rubro de compra para asiento automático
-- P.1: Habilita la generación de asiento al recibir una OC.
--
-- INSTRUCCIÓN: Ejecutar DESPUÉS de tener configurado el Plan de
-- Cuentas. Ajustar los CuentaId según el plan de cuentas real.
--
-- Asiento modelo para COMPRA:
--   Dr Inventario de Mercaderías    (SUBTOTAL)
--   Dr IVA Crédito Tributario       (IVA)      ← opcional, si aplica
--   Cr Cuentas por Pagar Proveedor  (TOTAL)
-- ============================================================
USE Ventas;
GO

-- ── 1. Crear el Rubro COMPRA si no existe ──────────────────
DECLARE @RubroId INT;

IF NOT EXISTS (SELECT 1 FROM Contabilidad.Rubro WHERE Codigo = 'COMPRA-AUTO')
BEGIN
    INSERT INTO Contabilidad.Rubro (Codigo, Nombre, Activo, FechaCreacion)
    VALUES ('COMPRA-AUTO', 'Recepción de Compra Automática', 1, GETDATE());
END;

SELECT @RubroId = Id FROM Contabilidad.Rubro WHERE Codigo = 'COMPRA-AUTO';

-- ── 2. Vincular el Rubro al evento COMPRA ──────────────────
IF NOT EXISTS (SELECT 1 FROM Contabilidad.RubroEvento WHERE TipoEvento = 'COMPRA' AND Activo = 1)
BEGIN
    INSERT INTO Contabilidad.RubroEvento (RubroId, TipoEvento, Activo)
    VALUES (@RubroId, 'COMPRA', 1);
END;

-- ── 3. Líneas del Rubro (ajustar CuentaId según Plan de Cuentas real) ──
-- NOTA: Reemplaza los CuentaId (9001, 9002, 9003) con los Ids reales
--       de tu Plan de Cuentas antes de ejecutar este script.

-- Línea 1: Dr Inventario de Mercaderías — SUBTOTAL
IF NOT EXISTS (
    SELECT 1 FROM Contabilidad.RubroDetalle
    WHERE RubroId = @RubroId AND OrigenValor = 'SUBTOTAL' AND Lado = 'DEBE'
)
BEGIN
    -- CuentaId: Id de "Inventario de Mercaderías" en tu Plan de Cuentas
    INSERT INTO Contabilidad.RubroDetalle (RubroId, CuentaId, Lado, OrigenValor, Orden)
    SELECT @RubroId, pc.Id, 'DEBE', 'SUBTOTAL', 1
    FROM Contabilidad.PlanCuentas pc
    WHERE pc.Nombre LIKE '%inventario%' AND pc.Tipo = 'ACTIVO' AND pc.Activo = 1
    ORDER BY pc.Nivel DESC;  -- Tomar la cuenta más específica
    -- Si no encuentra automáticamente, insertar manualmente:
    -- INSERT INTO Contabilidad.RubroDetalle (RubroId, CuentaId, Lado, OrigenValor, Orden)
    -- VALUES (@RubroId, <CuentaId_Inventario>, 'DEBE', 'SUBTOTAL', 1);
END;

-- Línea 2: Cr Cuentas por Pagar Proveedor — TOTAL
IF NOT EXISTS (
    SELECT 1 FROM Contabilidad.RubroDetalle
    WHERE RubroId = @RubroId AND OrigenValor = 'TOTAL' AND Lado = 'HABER'
)
BEGIN
    -- CuentaId: Id de "Cuentas por Pagar Proveedores" en tu Plan de Cuentas
    INSERT INTO Contabilidad.RubroDetalle (RubroId, CuentaId, Lado, OrigenValor, Orden)
    SELECT @RubroId, pc.Id, 'HABER', 'TOTAL', 2
    FROM Contabilidad.PlanCuentas pc
    WHERE pc.Nombre LIKE '%proveedores%' AND pc.Tipo = 'PASIVO' AND pc.Activo = 1
    ORDER BY pc.Nivel DESC;
    -- Si no encuentra automáticamente, insertar manualmente:
    -- INSERT INTO Contabilidad.RubroDetalle (RubroId, CuentaId, Lado, OrigenValor, Orden)
    -- VALUES (@RubroId, <CuentaId_Proveedores>, 'HABER', 'TOTAL', 2);
END;

PRINT 'Rubro COMPRA-AUTO configurado correctamente.';
PRINT 'Verificar y ajustar CuentaId si el INSERT automático no encontró cuentas.';
GO
