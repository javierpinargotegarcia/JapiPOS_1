-- =============================================================
-- GUÍA: CÓMO AGREGAR UN NUEVO MÓDULO AL SISTEMA
-- Ejemplo: Módulo "Proveedores"
--
-- PASOS EN BASE DE DATOS (este archivo):
--   1. Agregar ítem al menú
--   2. Asignar al rol correspondiente
--   3. Asignar permisos
--
-- PASOS EN C# (sin tocar código existente):
--   1. Crear entidad en Pos.Domain/Proveedores/Proveedor.cs
--   2. Crear interfaz en Pos.Application/Interfaces/Proveedores/IProveedorRepository.cs
--   3. Crear servicio en Pos.Application/Services/Proveedores/ProveedorService.cs
--   4. Crear repositorio en Pos.Infrastructure/Repositories/Proveedores/ProveedorRepository.cs
--   5. Crear ViewModel en Pos.UI/ViewModels/Proveedores/ProveedoresViewModel.cs
--   6. Crear vista en Pos.UI/Views/Proveedores/ProveedoresView.xaml
--   7. Registrar en App.xaml.cs (3 líneas)
--   8. Agregar DataTemplate en MainShellView.xaml (3 líneas)
-- =============================================================

-- PASO 1: Agregar ítem al menú
DECLARE @IdPadreCompras INT;

-- Insertar grupo padre si no existe
IF NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE Titulo = 'Compras' AND ParentId IS NULL)
BEGIN
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (NULL, 'Compras', '🚚', '', 'COMPRAS', 60);
END

SET @IdPadreCompras = (SELECT Id FROM Seguridad.Menu WHERE Titulo = 'Compras' AND ParentId IS NULL);

-- Insertar subítem Proveedores
IF NOT EXISTS (SELECT 1 FROM Seguridad.Menu WHERE Titulo = 'Proveedores')
BEGIN
    INSERT INTO Seguridad.Menu (ParentId, Titulo, Icono, ViewModelTarget, ModuloCodigo, Orden)
    VALUES (@IdPadreCompras, 'Proveedores', '▸', 'ProveedoresViewModel', 'COMPRAS', 1);
END
GO

-- PASO 2: Asignar al Administrador y Supervisor
INSERT INTO Seguridad.RolMenu (RolId, MenuId)
SELECT r.Id, m.Id
FROM Seguridad.Roles r
CROSS JOIN Seguridad.Menu m
WHERE r.Nombre IN ('Administrador', 'Supervisor')
  AND m.Titulo = 'Proveedores'
  AND NOT EXISTS (
      SELECT 1 FROM Seguridad.RolMenu rm
      WHERE rm.RolId = r.Id AND rm.MenuId = m.Id
  );
GO

-- PASO 3: Permisos
INSERT INTO Seguridad.Permisos (RolId, Modulo, PuedeLeer, PuedeCrear, PuedeEditar, PuedeEliminar, PuedeExportar)
SELECT r.Id, 'COMPRAS', 1, 1, 1, 1, 1
FROM Seguridad.Roles r
WHERE r.Nombre = 'Administrador'
  AND NOT EXISTS (
      SELECT 1 FROM Seguridad.Permisos p
      WHERE p.RolId = r.Id AND p.Modulo = 'COMPRAS'
  );

INSERT INTO Seguridad.Permisos (RolId, Modulo, PuedeLeer, PuedeCrear, PuedeEditar, PuedeEliminar, PuedeExportar)
SELECT r.Id, 'COMPRAS', 1, 1, 1, 0, 1
FROM Seguridad.Roles r
WHERE r.Nombre = 'Supervisor'
  AND NOT EXISTS (
      SELECT 1 FROM Seguridad.Permisos p
      WHERE p.RolId = r.Id AND p.Modulo = 'COMPRAS'
  );
GO

PRINT 'Módulo Proveedores agregado al menú y permisos asignados.';
PRINT 'Recuerde crear la tabla, SPs y clases C# correspondientes.';
GO
