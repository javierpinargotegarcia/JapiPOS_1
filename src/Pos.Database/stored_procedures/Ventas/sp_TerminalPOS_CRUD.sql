-- =============================================================
-- SPs CRUD: Ventas.TerminalPOS
-- =============================================================
USE Ventas;
GO

-- =============================================================
-- Ventas.sp_TerminalPOS_GetAll
-- =============================================================
IF OBJECT_ID('Ventas.sp_TerminalPOS_GetAll', 'P') IS NOT NULL
    DROP PROCEDURE Ventas.sp_TerminalPOS_GetAll;
GO

CREATE PROCEDURE Ventas.sp_TerminalPOS_GetAll
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        t.Id,
        t.Nombre,
        t.SucursalId,
        ISNULL(s.Nombre, '')  AS SucursalNombre,
        t.BodegaId,
        ISNULL(b.Nombre, '')  AS BodegaNombre,
        t.Descripcion,
        t.Activa,
        t.Activo,
        t.FechaCreacion
    FROM Ventas.TerminalPOS t
    INNER JOIN Ventas.Sucursales  s ON s.Id = t.SucursalId
    INNER JOIN Inventario.Bodegas b ON b.Id = t.BodegaId
    WHERE t.Activo = 1
    ORDER BY s.Nombre, t.Nombre;
END;
GO

-- =============================================================
-- Ventas.sp_TerminalPOS_GetById
-- =============================================================
IF OBJECT_ID('Ventas.sp_TerminalPOS_GetById', 'P') IS NOT NULL
    DROP PROCEDURE Ventas.sp_TerminalPOS_GetById;
GO

CREATE PROCEDURE Ventas.sp_TerminalPOS_GetById
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        t.Id,
        t.Nombre,
        t.SucursalId,
        ISNULL(s.Nombre, '')  AS SucursalNombre,
        t.BodegaId,
        ISNULL(b.Nombre, '')  AS BodegaNombre,
        t.Descripcion,
        t.Activa,
        t.Activo,
        t.FechaCreacion
    FROM Ventas.TerminalPOS t
    INNER JOIN Ventas.Sucursales  s ON s.Id = t.SucursalId
    INNER JOIN Inventario.Bodegas b ON b.Id = t.BodegaId
    WHERE t.Id = @Id AND t.Activo = 1;
END;
GO

-- =============================================================
-- Ventas.sp_TerminalPOS_Insert
-- =============================================================
IF OBJECT_ID('Ventas.sp_TerminalPOS_Insert', 'P') IS NOT NULL
    DROP PROCEDURE Ventas.sp_TerminalPOS_Insert;
GO

CREATE PROCEDURE Ventas.sp_TerminalPOS_Insert
    @Nombre      NVARCHAR(100),
    @SucursalId  INT,
    @BodegaId    INT,
    @Descripcion NVARCHAR(300) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM Ventas.TerminalPOS WHERE Nombre = @Nombre AND Activo = 1)
        THROW 50080, 'Ya existe una terminal con ese nombre.', 1;

    INSERT INTO Ventas.TerminalPOS (Nombre, SucursalId, BodegaId, Descripcion, Activa, Activo, FechaCreacion)
    VALUES (@Nombre, @SucursalId, @BodegaId, @Descripcion, 1, 1, GETDATE());

    SELECT CAST(SCOPE_IDENTITY() AS INT) AS Id;
END;
GO

-- =============================================================
-- Ventas.sp_TerminalPOS_Update
-- =============================================================
IF OBJECT_ID('Ventas.sp_TerminalPOS_Update', 'P') IS NOT NULL
    DROP PROCEDURE Ventas.sp_TerminalPOS_Update;
GO

CREATE PROCEDURE Ventas.sp_TerminalPOS_Update
    @Id          INT,
    @Nombre      NVARCHAR(100),
    @SucursalId  INT,
    @BodegaId    INT,
    @Descripcion NVARCHAR(300) = NULL,
    @Activa      BIT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM Ventas.TerminalPOS WHERE Id = @Id AND Activo = 1)
        THROW 50081, 'Terminal no encontrada.', 1;

    IF EXISTS (SELECT 1 FROM Ventas.TerminalPOS WHERE Nombre = @Nombre AND Id <> @Id AND Activo = 1)
        THROW 50082, 'Ya existe otra terminal con ese nombre.', 1;

    UPDATE Ventas.TerminalPOS
    SET Nombre      = @Nombre,
        SucursalId  = @SucursalId,
        BodegaId    = @BodegaId,
        Descripcion = @Descripcion,
        Activa      = @Activa
    WHERE Id = @Id;
END;
GO

-- =============================================================
-- Ventas.sp_TerminalPOS_Delete
-- =============================================================
IF OBJECT_ID('Ventas.sp_TerminalPOS_Delete', 'P') IS NOT NULL
    DROP PROCEDURE Ventas.sp_TerminalPOS_Delete;
GO

CREATE PROCEDURE Ventas.sp_TerminalPOS_Delete
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM Ventas.TerminalPOS WHERE Id = @Id AND Activo = 1)
        THROW 50083, 'Terminal no encontrada.', 1;

    UPDATE Ventas.TerminalPOS SET Activo = 0 WHERE Id = @Id;
END;
GO
