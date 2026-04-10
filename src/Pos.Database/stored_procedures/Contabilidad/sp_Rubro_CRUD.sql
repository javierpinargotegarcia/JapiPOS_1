-- =============================================================
-- SPs CRUD: Contabilidad.Rubro + Contabilidad.RubroDetalle
-- Incluye: creación de tablas, GetAll, GetById, Insert, Update,
--          Delete, GetByRubro (detalle), InsertDetalle, DeleteByRubro
-- =============================================================
USE Ventas;
GO

-- ── Tabla Rubro ──────────────────────────────────────────────
IF OBJECT_ID('Contabilidad.Rubro', 'U') IS NULL
BEGIN
    CREATE TABLE Contabilidad.Rubro (
        Id            INT IDENTITY(1,1) NOT NULL,
        Codigo        NVARCHAR(20)      NOT NULL,
        Nombre        NVARCHAR(200)     NOT NULL,
        Activo        BIT               NOT NULL DEFAULT 1,
        FechaCreacion DATETIME          NOT NULL DEFAULT GETDATE(),
        CONSTRAINT PK_Rubro     PRIMARY KEY (Id),
        CONSTRAINT UQ_Rubro_Cod UNIQUE (Codigo)
    );
END;
GO

-- ── Tabla RubroDetalle ───────────────────────────────────────
IF OBJECT_ID('Contabilidad.RubroDetalle', 'U') IS NULL
BEGIN
    CREATE TABLE Contabilidad.RubroDetalle (
        Id          INT IDENTITY(1,1) NOT NULL,
        RubroId     INT               NOT NULL,
        CuentaId    INT               NOT NULL,
        Lado        NVARCHAR(10)      NOT NULL DEFAULT 'DEBE',
        OrigenValor NVARCHAR(20)      NOT NULL DEFAULT 'TOTAL',
        Orden       INT               NOT NULL DEFAULT 0,
        CONSTRAINT PK_RubroDetalle        PRIMARY KEY (Id),
        CONSTRAINT FK_RubroDetalle_Rubro  FOREIGN KEY (RubroId)  REFERENCES Contabilidad.Rubro(Id),
        CONSTRAINT FK_RubroDetalle_Cuenta FOREIGN KEY (CuentaId) REFERENCES Contabilidad.PlanCuentas(Id),
        CONSTRAINT CK_RubroDetalle_Lado   CHECK (Lado IN ('DEBE','HABER')),
        CONSTRAINT CK_RubroDetalle_Orig   CHECK (OrigenValor IN ('TOTAL','SUBTOTAL','IVA','COSTO','VARIABLE'))
    );
END;
GO

-- =============================================================
-- Contabilidad.sp_Rubro_GetAll
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_Rubro_GetAll', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_Rubro_GetAll;
GO

CREATE PROCEDURE Contabilidad.sp_Rubro_GetAll
    @Activo BIT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        r.Id,
        r.Codigo,
        r.Nombre,
        r.Activo,
        r.FechaCreacion,
        (SELECT COUNT(*) FROM Contabilidad.RubroDetalle d WHERE d.RubroId = r.Id) AS NumLineas
    FROM Contabilidad.Rubro r
    WHERE (@Activo IS NULL OR r.Activo = @Activo)
    ORDER BY r.Codigo;
END;
GO

-- =============================================================
-- Contabilidad.sp_Rubro_GetById
-- Retorna 1 result set: cabecera del rubro
-- El detalle se carga via sp_RubroDetalle_GetByRubro
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_Rubro_GetById', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_Rubro_GetById;
GO

CREATE PROCEDURE Contabilidad.sp_Rubro_GetById
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, Codigo, Nombre, Activo, FechaCreacion
    FROM Contabilidad.Rubro
    WHERE Id = @Id;
END;
GO

-- =============================================================
-- Contabilidad.sp_Rubro_Insert
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_Rubro_Insert', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_Rubro_Insert;
GO

CREATE PROCEDURE Contabilidad.sp_Rubro_Insert
    @Codigo NVARCHAR(20),
    @Nombre NVARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM Contabilidad.Rubro WHERE Codigo = @Codigo)
        THROW 50090, 'Ya existe un rubro con ese código.', 1;

    INSERT INTO Contabilidad.Rubro (Codigo, Nombre, Activo, FechaCreacion)
    VALUES (@Codigo, @Nombre, 1, GETDATE());

    SELECT SCOPE_IDENTITY() AS Id;
END;
GO

-- =============================================================
-- Contabilidad.sp_Rubro_Update
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_Rubro_Update', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_Rubro_Update;
GO

CREATE PROCEDURE Contabilidad.sp_Rubro_Update
    @Id     INT,
    @Codigo NVARCHAR(20),
    @Nombre NVARCHAR(200),
    @Activo BIT
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM Contabilidad.Rubro WHERE Codigo = @Codigo AND Id <> @Id)
        THROW 50091, 'Ya existe otro rubro con ese código.', 1;

    UPDATE Contabilidad.Rubro
    SET Codigo = @Codigo,
        Nombre = @Nombre,
        Activo = @Activo
    WHERE Id = @Id;
END;
GO

-- =============================================================
-- Contabilidad.sp_Rubro_Delete
-- Elimina en cascada el detalle antes de borrar la cabecera
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_Rubro_Delete', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_Rubro_Delete;
GO

CREATE PROCEDURE Contabilidad.sp_Rubro_Delete
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM Contabilidad.RubroDetalle WHERE RubroId = @Id;
    DELETE FROM Contabilidad.Rubro        WHERE Id = @Id;
END;
GO

-- =============================================================
-- Contabilidad.sp_RubroDetalle_GetByRubro
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_RubroDetalle_GetByRubro', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_RubroDetalle_GetByRubro;
GO

CREATE PROCEDURE Contabilidad.sp_RubroDetalle_GetByRubro
    @RubroId INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        d.Id,
        d.RubroId,
        d.CuentaId,
        pc.Codigo AS CuentaCodigo,
        pc.Nombre AS CuentaNombre,
        d.Lado,
        d.OrigenValor,
        d.Orden
    FROM Contabilidad.RubroDetalle d
    INNER JOIN Contabilidad.PlanCuentas pc ON pc.Id = d.CuentaId
    WHERE d.RubroId = @RubroId
    ORDER BY d.Orden, d.Id;
END;
GO

-- =============================================================
-- Contabilidad.sp_RubroDetalle_Insert
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_RubroDetalle_Insert', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_RubroDetalle_Insert;
GO

CREATE PROCEDURE Contabilidad.sp_RubroDetalle_Insert
    @RubroId     INT,
    @CuentaId    INT,
    @Lado        NVARCHAR(10),
    @OrigenValor NVARCHAR(20),
    @Orden       INT = 0
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Contabilidad.RubroDetalle (RubroId, CuentaId, Lado, OrigenValor, Orden)
    VALUES (@RubroId, @CuentaId, @Lado, @OrigenValor, @Orden);

    SELECT SCOPE_IDENTITY() AS Id;
END;
GO

-- =============================================================
-- Contabilidad.sp_RubroDetalle_DeleteByRubro
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_RubroDetalle_DeleteByRubro', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_RubroDetalle_DeleteByRubro;
GO

CREATE PROCEDURE Contabilidad.sp_RubroDetalle_DeleteByRubro
    @RubroId INT
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM Contabilidad.RubroDetalle WHERE RubroId = @RubroId;
END;
GO
