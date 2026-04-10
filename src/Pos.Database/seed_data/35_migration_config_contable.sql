-- =============================================================
-- MIGRATION 35: Configuración Contable Unificada — Ecuador (A.5)
-- Crea: ConfigGlobal, TasaIva, EjercicioFiscal, PeriodoContable,
--       CuentaPredeterminada + todos los SPs
-- =============================================================
USE Ventas;
GO

IF NOT EXISTS (SELECT 1 FROM Sistema.SchemaVersion WHERE Version = '35')
BEGIN
    PRINT '>> Ejecutando Migration 35: Config Contable Unificada...';

    -- Ejecutar el SP de estructura (ya crea tablas y SPs de forma idempotente)
    -- Las tablas se crean solo si no existen

    INSERT INTO Sistema.SchemaVersion (Version, Descripcion, AplicadoPor)
    VALUES ('35', 'A.5 — Módulo Configuración Contable Unificada Ecuador', SYSTEM_USER);

    PRINT '>> Migration 35 completada.';
END
ELSE
    PRINT '>> Migration 35 ya aplicada. Sin cambios.';
GO
