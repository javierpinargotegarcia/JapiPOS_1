-- =============================================================================
-- Migración 32: D.2 — Manejo de concurrencia en POS (UPDLOCK + ROWLOCK)
-- =============================================================================
-- PROBLEMA: dos cajeros podían vender el mismo producto al mismo tiempo;
--   ambos leían stock disponible antes de que el otro confirmara, resultando
--   en stock negativo si el stock era exactamente 1 (o N < suma de los pedidos).
--
-- SOLUCIÓN aplicada en sp_Factura_Insert:
--   1. Pre-validación SET-BASED con UPDLOCK, ROWLOCK antes del cursor:
--      → Adquiere todos los locks de fila en una sola sentencia.
--      → Detecta stock insuficiente anticipadamente (mensaje claro por producto).
--      → Orden determinístico (ORDER BY ProductoNombre) reduce deadlocks.
--   2. Removido WITH (NOLOCK) del read de CostoPromedio dentro del cursor:
--      → Se respeta READ COMMITTED (default del sistema).
--      → Con el UPDLOCK ya tomado, el read es consistente y no engaña al asiento.
--
-- NOTA: sp_Kardex_Registrar ya tenía UPDLOCK, ROWLOCK como segunda línea de
--   defensa. Estos cambios agregan una primera línea de defensa más temprana
--   y con mejor mensaje de error para el operador.
-- =============================================================================

SET NOCOUNT ON;
GO

-- Nada que ALTER aquí: el SP se reemplaza completamente al ejecutar
-- sp_Factura_CRUD.sql (DROP + CREATE). Este script sólo registra la versión.

-- Verificar que la tabla existe antes de registrar
IF OBJECT_ID('Sistema.SchemaVersion', 'U') IS NOT NULL
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Sistema.SchemaVersion WHERE Version = '32')
    BEGIN
        INSERT INTO Sistema.SchemaVersion (Version, Descripcion, FechaAplicado, AplicadoPor)
        VALUES (
            '32',
            'D.2 Concurrencia POS: UPDLOCK+ROWLOCK pre-validación en sp_Factura_Insert, remove NOLOCK',
            GETDATE(),
            SYSTEM_USER
        );
        PRINT 'Versión 32 registrada: D.2 Concurrencia POS';
    END
    ELSE
        PRINT 'Versión 32 ya estaba registrada.';
END
ELSE
    PRINT 'AVISO: Sistema.SchemaVersion no existe. Ejecute primero 30_migration_schema_version.sql';
GO
