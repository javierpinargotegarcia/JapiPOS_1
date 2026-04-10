-- =============================================================
-- Mueve "Historial de Ventas" al grupo Informes (Orden=11)
-- y actualiza los órdenes de Ventas por Día y Utilidades
-- Ejecutar si el menú ya fue insertado por 07_seed_ventas_menu.sql
-- =============================================================
USE Ventas;
GO

DECLARE @IdVentas INT = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Ventas' AND ParentId IS NULL);

-- Cambiar orden de Historial: quitar de posición 4, poner en sección Informes (11)
UPDATE Seguridad.Menu
SET Titulo = 'Historial de Ventas',
    Orden  = 11
WHERE ViewModelTarget = 'HistorialVentasViewModel'
  AND ModuloCodigo = 'VENTAS';

-- Corrimiento hacia abajo de Ventas por Día y Utilidades
UPDATE Seguridad.Menu SET Orden = 12 WHERE ViewModelTarget = 'InformeVentasDiaViewModel'  AND ModuloCodigo = 'VENTAS';
UPDATE Seguridad.Menu SET Orden = 13 WHERE ViewModelTarget = 'InformeUtilidadesViewModel' AND ModuloCodigo = 'VENTAS';
UPDATE Seguridad.Menu SET Orden = 99 WHERE ViewModelTarget = 'ConfigVentasViewModel'      AND ModuloCodigo = 'VENTAS';

-- Quitar el ítem en posición 4 que ya no debe existir
-- (si quedó alguno duplicado con Orden=4 y Titulo='Historial')
DELETE FROM Seguridad.Menu
WHERE ModuloCodigo = 'VENTAS'
  AND Titulo = 'Historial'
  AND Orden  = 4
  AND ViewModelTarget = 'HistorialVentasViewModel'
  AND Id NOT IN (SELECT MIN(Id) FROM Seguridad.Menu WHERE ViewModelTarget = 'HistorialVentasViewModel');

PRINT 'Menú Historial de Ventas reubicado en sección Informes.';
GO
