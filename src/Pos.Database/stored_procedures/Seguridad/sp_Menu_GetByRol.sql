-- =============================================================
-- SPs: Menú dinámico y verificación de permisos por pantalla
-- =============================================================
USE Ventas;
GO

-- =============================================================
-- Seguridad.sp_Menu_GetByRol
-- Retorna los ítems de menú que un rol puede ver, en lista plana.
-- La jerarquía se construye en C# (MenuRepository.ConstruirArbolMenu).
-- =============================================================
IF OBJECT_ID('Seguridad.sp_Menu_GetByRol', 'P') IS NOT NULL
    DROP PROCEDURE Seguridad.sp_Menu_GetByRol;
GO

CREATE PROCEDURE Seguridad.sp_Menu_GetByRol
    @RolId INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        m.Id,
        m.ParentId,
        m.Titulo,
        m.Icono,
        m.ViewModelTarget,
        m.ModuloCodigo,
        m.Orden
    FROM Seguridad.Menu m
    INNER JOIN Seguridad.RolMenu rm ON rm.MenuId = m.Id
    WHERE rm.RolId  = @RolId
      AND rm.Activo = 1
      AND m.Activo  = 1
    ORDER BY
        ISNULL(m.ParentId, 0),  -- Primero los padres
        m.Orden;
END;
GO

-- =============================================================
-- Seguridad.sp_Permiso_GetByRolYMenu
-- Retorna el permiso de un rol sobre una pantalla específica (MenuId).
-- Usado para verificar autorización en tiempo de ejecución.
-- =============================================================
IF OBJECT_ID('Seguridad.sp_Permiso_GetByRolYMenu', 'P') IS NOT NULL
    DROP PROCEDURE Seguridad.sp_Permiso_GetByRolYMenu;
GO

CREATE PROCEDURE Seguridad.sp_Permiso_GetByRolYMenu
    @RolId  INT,
    @MenuId INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        p.Id,
        p.RolId,
        p.MenuId,
        m.Titulo    AS PantallaTitulo,
        m.ModuloCodigo,
        p.PuedeLeer,
        p.PuedeCrear,
        p.PuedeEditar,
        p.PuedeEliminar,
        p.PuedeExportar
    FROM Seguridad.Permisos p
    INNER JOIN Seguridad.Menu m ON m.Id = p.MenuId
    WHERE p.RolId  = @RolId
      AND p.MenuId = @MenuId
      AND p.Activo = 1;
END;
GO
