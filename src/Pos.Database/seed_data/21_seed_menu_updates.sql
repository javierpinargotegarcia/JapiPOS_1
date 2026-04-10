-- =============================================================
-- SEED 21: Actualización de menú
--   - Eliminar "Cuenta Corriente" de Clientes
--   - Eliminar "Utilidades" de Ventas
--   - Agregar "Deuda vs Pagos" en Compras
--   - Agregar "Compras por Período" en Compras (si no existe)
-- =============================================================
USE Ventas;
GO

-- ── 1. Quitar Cuenta Corriente de Clientes ───────────────────
DELETE FROM Seguridad.RolMenu
WHERE MenuId IN (SELECT Id FROM Seguridad.Menu WHERE ViewModelTarget = 'CuentaCorrienteViewModel');

DELETE FROM Seguridad.Permisos
WHERE MenuId IN (SELECT Id FROM Seguridad.Menu WHERE ViewModelTarget = 'CuentaCorrienteViewModel');

DELETE FROM Seguridad.Menu
WHERE ViewModelTarget = 'CuentaCorrienteViewModel';
GO

-- ── 2. Quitar Utilidades de Ventas ───────────────────────────
DELETE FROM Seguridad.RolMenu
WHERE MenuId IN (SELECT Id FROM Seguridad.Menu WHERE ViewModelTarget = 'InformeUtilidadesViewModel');

DELETE FROM Seguridad.Permisos
WHERE MenuId IN (SELECT Id FROM Seguridad.Menu WHERE ViewModelTarget = 'InformeUtilidadesViewModel');

DELETE FROM Seguridad.Menu
WHERE ViewModelTarget = 'InformeUtilidadesViewModel';
GO

-- ── 3. Agregar "Deuda vs Pagos" bajo Compras ─────────────────
DECLARE @IdCompras3 INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Compras' AND ParentId IS NULL);

IF @IdCompras3 IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'DeudaVsPagosViewModel')
BEGIN
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (@IdCompras3, N'Deuda vs Pagos', N'💳', 'DeudaVsPagosViewModel', 'COMPRAS', 13);
END;
GO

-- ── 4. Permisos para DeudaVsPagos (Admin y Supervisor) ───────
DECLARE @RolAdmin INT = (SELECT Id FROM Seguridad.Roles WHERE Nombre = 'Administrador');
DECLARE @RolSup   INT = (SELECT Id FROM Seguridad.Roles WHERE Nombre = 'Supervisor');
DECLARE @MDeuda   INT = (SELECT Id FROM Seguridad.Menu WHERE ViewModelTarget = 'DeudaVsPagosViewModel');

IF @MDeuda IS NOT NULL AND @RolAdmin IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.RolMenu WHERE RolId = @RolAdmin AND MenuId = @MDeuda)
    INSERT INTO Seguridad.RolMenu (RolId, MenuId) VALUES (@RolAdmin, @MDeuda);

IF @MDeuda IS NOT NULL AND @RolSup IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.RolMenu WHERE RolId = @RolSup AND MenuId = @MDeuda)
    INSERT INTO Seguridad.RolMenu (RolId, MenuId) VALUES (@RolSup, @MDeuda);
GO

-- ── 5. Asegurar que "Compras por Período" exista ─────────────
DECLARE @IdCompras5 INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Compras' AND ParentId IS NULL);

IF @IdCompras5 IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'InformeComprasPeriodoViewModel')
BEGIN
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (@IdCompras5, N'Compras por Período', N'📅', 'InformeComprasPeriodoViewModel', 'COMPRAS', 12);
END;
GO
