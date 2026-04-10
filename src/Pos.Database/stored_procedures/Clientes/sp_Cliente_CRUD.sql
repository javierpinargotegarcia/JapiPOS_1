-- ============================================================
-- STORED PROCEDURES: Clientes.Cliente
-- ============================================================
USE Ventas;
GO

-- ============================================================
-- sp_Cliente_GetAll
-- ============================================================
IF OBJECT_ID('Clientes.sp_Cliente_GetAll', 'P') IS NOT NULL
    DROP PROCEDURE Clientes.sp_Cliente_GetAll;
GO

CREATE PROCEDURE Clientes.sp_Cliente_GetAll
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        Id, Identificacion, TipoIdentificacion, NombreCompleto,
        Email, Telefono, Direccion, Ciudad,
        LimiteCredito, SaldoDeudor, Categoria, Activo,
        FechaCreacion, FechaModificacion
    FROM Clientes.Clientes
    WHERE Activo = 1
    ORDER BY NombreCompleto;
END;
GO

-- ============================================================
-- sp_Cliente_GetById
-- ============================================================
IF OBJECT_ID('Clientes.sp_Cliente_GetById', 'P') IS NOT NULL
    DROP PROCEDURE Clientes.sp_Cliente_GetById;
GO

CREATE PROCEDURE Clientes.sp_Cliente_GetById
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        Id, Identificacion, TipoIdentificacion, NombreCompleto,
        Email, Telefono, Direccion, Ciudad,
        LimiteCredito, SaldoDeudor, Categoria, Activo,
        FechaCreacion, FechaModificacion
    FROM Clientes.Clientes
    WHERE Id = @Id AND Activo = 1;
END;
GO

-- ============================================================
-- sp_Cliente_GetByIdentificacion
-- ============================================================
IF OBJECT_ID('Clientes.sp_Cliente_GetByIdentificacion', 'P') IS NOT NULL
    DROP PROCEDURE Clientes.sp_Cliente_GetByIdentificacion;
GO

CREATE PROCEDURE Clientes.sp_Cliente_GetByIdentificacion
    @Identificacion NVARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 1
        Id, Identificacion, TipoIdentificacion, NombreCompleto,
        Email, Telefono, Direccion, Ciudad,
        LimiteCredito, SaldoDeudor, Categoria, Activo,
        FechaCreacion, FechaModificacion
    FROM Clientes.Clientes
    WHERE Identificacion = @Identificacion AND Activo = 1;
END;
GO

-- ============================================================
-- sp_Cliente_Search
-- ============================================================
IF OBJECT_ID('Clientes.sp_Cliente_Search', 'P') IS NOT NULL
    DROP PROCEDURE Clientes.sp_Cliente_Search;
GO

CREATE PROCEDURE Clientes.sp_Cliente_Search
    @Termino NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        Id, Identificacion, TipoIdentificacion, NombreCompleto,
        Email, Telefono, Direccion, Ciudad,
        LimiteCredito, SaldoDeudor, Categoria, Activo,
        FechaCreacion, FechaModificacion
    FROM Clientes.Clientes
    WHERE Activo = 1
      AND (
            NombreCompleto LIKE @Termino
         OR Identificacion LIKE @Termino
         OR Email          LIKE @Termino
         OR Telefono       LIKE @Termino
      )
    ORDER BY NombreCompleto;
END;
GO

-- ============================================================
-- sp_Cliente_Insert
-- ============================================================
IF OBJECT_ID('Clientes.sp_Cliente_Insert', 'P') IS NOT NULL
    DROP PROCEDURE Clientes.sp_Cliente_Insert;
GO

CREATE PROCEDURE Clientes.sp_Cliente_Insert
    @Identificacion     NVARCHAR(20),
    @TipoIdentificacion NVARCHAR(5),
    @NombreCompleto     NVARCHAR(200),
    @Email              NVARCHAR(150) = NULL,
    @Telefono           NVARCHAR(20)  = NULL,
    @Direccion          NVARCHAR(300) = NULL,
    @Ciudad             NVARCHAR(100) = NULL,
    @LimiteCredito      DECIMAL(18,2) = 0,
    @Categoria          NVARCHAR(20)  = 'REGULAR'
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Clientes.Clientes
        (Identificacion, TipoIdentificacion, NombreCompleto,
         Email, Telefono, Direccion, Ciudad,
         LimiteCredito, SaldoDeudor, Categoria, Activo, FechaCreacion)
    VALUES
        (@Identificacion, @TipoIdentificacion, @NombreCompleto,
         @Email, @Telefono, @Direccion, @Ciudad,
         @LimiteCredito, 0, @Categoria, 1, GETDATE());

    SELECT CAST(SCOPE_IDENTITY() AS INT) AS Id;
END;
GO

-- ============================================================
-- sp_Cliente_Update
-- ============================================================
IF OBJECT_ID('Clientes.sp_Cliente_Update', 'P') IS NOT NULL
    DROP PROCEDURE Clientes.sp_Cliente_Update;
GO

CREATE PROCEDURE Clientes.sp_Cliente_Update
    @Id                 INT,
    @Identificacion     NVARCHAR(20),
    @TipoIdentificacion NVARCHAR(5),
    @NombreCompleto     NVARCHAR(200),
    @Email              NVARCHAR(150) = NULL,
    @Telefono           NVARCHAR(20)  = NULL,
    @Direccion          NVARCHAR(300) = NULL,
    @Ciudad             NVARCHAR(100) = NULL,
    @LimiteCredito      DECIMAL(18,2) = 0,
    @Categoria          NVARCHAR(20)  = 'REGULAR',
    @Activo             BIT           = 1
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Clientes.Clientes
    SET
        Identificacion     = @Identificacion,
        TipoIdentificacion = @TipoIdentificacion,
        NombreCompleto     = @NombreCompleto,
        Email              = @Email,
        Telefono           = @Telefono,
        Direccion          = @Direccion,
        Ciudad             = @Ciudad,
        LimiteCredito      = @LimiteCredito,
        Categoria          = @Categoria,
        Activo             = @Activo,
        FechaModificacion  = GETDATE()
    WHERE Id = @Id;
END;
GO

-- ============================================================
-- sp_Cliente_Delete (soft-delete)
-- ============================================================
IF OBJECT_ID('Clientes.sp_Cliente_Delete', 'P') IS NOT NULL
    DROP PROCEDURE Clientes.sp_Cliente_Delete;
GO

CREATE PROCEDURE Clientes.sp_Cliente_Delete
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Clientes.Clientes
    SET Activo = 0, FechaModificacion = GETDATE()
    WHERE Id = @Id;
END;
GO
