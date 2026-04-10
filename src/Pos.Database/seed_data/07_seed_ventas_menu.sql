-- =============================================================
-- SEED: Módulo Ventas — ítems del menú
-- Ejecutar después de 04_seed_informes_modulos.sql
-- =============================================================
USE Ventas;
GO

-- ── Obtener/crear grupo Ventas ─────────────────────────────────
DECLARE @IdVentas INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Ventas' AND ParentId IS NULL);

IF @IdVentas IS NULL
BEGIN
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (NULL, 'Ventas', '', '', 'VENTAS', 30);
    SET @IdVentas = SCOPE_IDENTITY();
END;

-- ── Punto de Venta ────────────────────────────────────────────
IF NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'PuntoVentaViewModel')
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (@IdVentas, 'Punto de Venta', '', 'PuntoVentaViewModel', 'VENTAS', 1);

-- ── Venta Directa ─────────────────────────────────────────────
IF NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'FacturaDirectaViewModel')
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (@IdVentas, 'Venta Directa', '', 'FacturaDirectaViewModel', 'VENTAS', 2);

-- ── Pedidos ───────────────────────────────────────────────────
IF NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'PedidosViewModel')
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (@IdVentas, 'Pedidos', '', 'PedidosViewModel', 'VENTAS', 3);

-- (Historial de Ventas se ubica en la sección Informes — ver Orden=13 abajo)

-- ── Caja ──────────────────────────────────────────────────────
IF NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'SesionCajaViewModel')
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (@IdVentas, 'Caja', '', 'SesionCajaViewModel', 'VENTAS', 5);

-- ── Separador Informes (si aún no existe para Ventas) ─────────
IF NOT EXISTS (
    SELECT 1 FROM Seguridad.Menu
    WHERE ParentId = @IdVentas AND Titulo = 'Informes' AND ViewModelTarget = ''
)
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (@IdVentas, 'Informes', '', '', 'VENTAS', 10);

-- ── Informes Ventas ───────────────────────────────────────────
IF NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'HistorialVentasViewModel')
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (@IdVentas, 'Historial de Ventas', '', 'HistorialVentasViewModel', 'VENTAS', 11);

IF NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'InformeVentasDiaViewModel')
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (@IdVentas, N'Ventas por Día', N'', 'InformeVentasDiaViewModel', 'VENTAS', 12);

IF NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'InformeUtilidadesViewModel')
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (@IdVentas, N'Utilidades', N'', 'InformeUtilidadesViewModel', 'VENTAS', 13);

-- ── Configuración ─────────────────────────────────────────────
IF NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE ViewModelTarget = 'ConfigVentasViewModel')
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (@IdVentas, N'Configuración', N'⚙', 'ConfigVentasViewModel', 'VENTAS', 99);
GO

-- ── Permisos: Administrador ───────────────────────────────────
INSERT INTO Seguridad.RolMenu (RolId, MenuId)
SELECT r.Id, m.Id
FROM Seguridad.Roles r
CROSS JOIN Seguridad.Menu m
WHERE r.Nombre = 'Administrador'
  AND m.ModuloCodigo = 'VENTAS'
  AND NOT EXISTS (
      SELECT 1 FROM Seguridad.RolMenu rm
      WHERE rm.RolId = r.Id AND rm.MenuId = m.Id
  );
GO

-- ── Permisos: Supervisor ──────────────────────────────────────
INSERT INTO Seguridad.RolMenu (RolId, MenuId)
SELECT r.Id, m.Id
FROM Seguridad.Roles r
CROSS JOIN Seguridad.Menu m
WHERE r.Nombre = 'Supervisor'
  AND m.ModuloCodigo = 'VENTAS'
  AND NOT EXISTS (
      SELECT 1 FROM Seguridad.RolMenu rm
      WHERE rm.RolId = r.Id AND rm.MenuId = m.Id
  );
GO

PRINT 'Ventas menu seed completado.';
GO
