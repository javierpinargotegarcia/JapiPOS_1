-- =============================================================
-- MIGRACIÓN: Campos de Facturación Electrónica SRI
-- Ejecutar UNA sola vez en BD existente.
-- =============================================================
USE Ventas;
GO

-- ── 1. SUCURSALES: datos del certificado digital ──────────────────────────────

IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID('Ventas.Sucursales') AND name = 'CertificadoP12Base64')
BEGIN
    -- Certificado .p12 en Base64 (puede ser varios KB)
    ALTER TABLE Ventas.Sucursales ADD CertificadoP12Base64 NVARCHAR(MAX) NULL;
    PRINT 'Columna CertificadoP12Base64 agregada a Sucursales.';
END

IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID('Ventas.Sucursales') AND name = 'ClaveCertificado')
BEGIN
    -- Clave/contraseña del .p12
    ALTER TABLE Ventas.Sucursales ADD ClaveCertificado NVARCHAR(200) NULL;
    PRINT 'Columna ClaveCertificado agregada a Sucursales.';
END

IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID('Ventas.Sucursales') AND name = 'TipoAmbiente')
BEGIN
    -- 1 = Pruebas (certificación SRI), 2 = Producción
    ALTER TABLE Ventas.Sucursales ADD TipoAmbiente TINYINT NOT NULL DEFAULT 1;
    PRINT 'Columna TipoAmbiente agregada a Sucursales.';
END

IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID('Ventas.Sucursales') AND name = 'TipoEmision')
BEGIN
    -- 1 = Emisión normal
    ALTER TABLE Ventas.Sucursales ADD TipoEmision TINYINT NOT NULL DEFAULT 1;
    PRINT 'Columna TipoEmision agregada a Sucursales.';
END

-- ── 2. FACTURAS: datos de autorización SRI ───────────────────────────────────

IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID('Ventas.Facturas') AND name = 'ClaveAcceso')
BEGIN
    -- 49 dígitos: fecha(8)+tipoDoc(2)+RUC(13)+ambiente(1)+estab(3)+pto(3)+seq(9)+cod(8)+emision(1)+dv(1)
    ALTER TABLE Ventas.Facturas ADD ClaveAcceso NVARCHAR(49) NULL;
    PRINT 'Columna ClaveAcceso agregada a Facturas.';
END

IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID('Ventas.Facturas') AND name = 'NumeroAutorizacion')
BEGIN
    ALTER TABLE Ventas.Facturas ADD NumeroAutorizacion NVARCHAR(49) NULL;
    PRINT 'Columna NumeroAutorizacion agregada a Facturas.';
END

IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID('Ventas.Facturas') AND name = 'FechaAutorizacion')
BEGIN
    ALTER TABLE Ventas.Facturas ADD FechaAutorizacion DATETIME NULL;
    PRINT 'Columna FechaAutorizacion agregada a Facturas.';
END

IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID('Ventas.Facturas') AND name = 'EstadoSRI')
BEGIN
    -- NO_ENVIADA | PENDIENTE | AUTORIZADA | RECHAZADA | ANULADA_SRI
    ALTER TABLE Ventas.Facturas ADD EstadoSRI NVARCHAR(20) NOT NULL DEFAULT 'NO_ENVIADA';
    PRINT 'Columna EstadoSRI agregada a Facturas.';
END
GO

-- Índice para consultar facturas pendientes de envío
-- (GO anterior necesario: el parser valida la columna del WHERE antes de ejecutar)
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Facturas_EstadoSRI' AND object_id = OBJECT_ID('Ventas.Facturas'))
    CREATE NONCLUSTERED INDEX IX_Facturas_EstadoSRI
        ON Ventas.Facturas (EstadoSRI)
        WHERE EstadoSRI IN ('PENDIENTE', 'RECHAZADA');
GO

PRINT 'Migración SRI Electrónica completada.';
GO
