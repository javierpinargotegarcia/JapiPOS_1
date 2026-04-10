-- ============================================================
-- SEED: Configuracion.SecuenciasDocumento
-- Secuencias iniciales del sistema. Ejecutar después de
-- 07_configuracion_secuencias.sql.
-- ============================================================
USE Ventas;
GO

-- Insertar solo si no existen (idempotente)
IF NOT EXISTS (SELECT 1 FROM Configuracion.SecuenciasDocumento WHERE TipoDocumento = 'ING')
    INSERT INTO Configuracion.SecuenciasDocumento (TipoDocumento, Descripcion, Prefijo, Longitud, ValorActual, Activo)
    VALUES ('ING', 'Ingreso de Mercadería', 'ING', 6, 0, 1);

IF NOT EXISTS (SELECT 1 FROM Configuracion.SecuenciasDocumento WHERE TipoDocumento = 'EGR')
    INSERT INTO Configuracion.SecuenciasDocumento (TipoDocumento, Descripcion, Prefijo, Longitud, ValorActual, Activo)
    VALUES ('EGR', 'Egreso de Mercadería', 'EGR', 6, 0, 1);

IF NOT EXISTS (SELECT 1 FROM Configuracion.SecuenciasDocumento WHERE TipoDocumento = 'TRF')
    INSERT INTO Configuracion.SecuenciasDocumento (TipoDocumento, Descripcion, Prefijo, Longitud, ValorActual, Activo)
    VALUES ('TRF', 'Transferencia entre Bodegas', 'TRF', 6, 0, 1);

IF NOT EXISTS (SELECT 1 FROM Configuracion.SecuenciasDocumento WHERE TipoDocumento = 'OC')
    INSERT INTO Configuracion.SecuenciasDocumento (TipoDocumento, Descripcion, Prefijo, Longitud, ValorActual, Activo)
    VALUES ('OC', 'Orden de Compra', 'OC', 6, 0, 1);

-- Si ya existen transferencias en el sistema, sincronizar el valor actual
-- para evitar colisiones con registros previos.
DECLARE @MaxTRF INT = ISNULL(
    (SELECT MAX(CAST(SUBSTRING(Numero, CHARINDEX('-', Numero) + 1, 20) AS INT))
     FROM Inventario.Transferencias
     WHERE Numero LIKE 'TRF-%'), 0);

IF @MaxTRF > 0
    UPDATE Configuracion.SecuenciasDocumento
    SET ValorActual = @MaxTRF
    WHERE TipoDocumento = 'TRF' AND ValorActual < @MaxTRF;

-- Sincronizar OC
DECLARE @MaxOC INT = ISNULL(
    (SELECT MAX(CAST(SUBSTRING(Numero, CHARINDEX('-', Numero) + 1, 20) AS INT))
     FROM Compras.OrdenesCompra
     WHERE Numero LIKE 'OC-%'), 0);

IF @MaxOC > 0
    UPDATE Configuracion.SecuenciasDocumento
    SET ValorActual = @MaxOC
    WHERE TipoDocumento = 'OC' AND ValorActual < @MaxOC;

PRINT 'Seed secuencias OK — ING, EGR, TRF, OC';
GO
