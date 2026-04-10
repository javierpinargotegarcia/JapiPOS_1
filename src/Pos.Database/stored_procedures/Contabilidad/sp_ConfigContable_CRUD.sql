-- =============================================================
-- SPs: Configuración Contable Unificada — Ecuador (A.5)
-- Tablas: ConfigGlobal, TasaIva, EjercicioFiscal, PeriodoContable,
--         CuentaPredeterminada
-- =============================================================
USE Ventas;
GO

-- ─────────────────────────────────────────────────────────────
-- TABLA: Contabilidad.ConfigGlobal  (registro único — singleton)
-- ─────────────────────────────────────────────────────────────
IF OBJECT_ID('Contabilidad.ConfigGlobal', 'U') IS NULL
BEGIN
    CREATE TABLE Contabilidad.ConfigGlobal (
        Id                    INT           NOT NULL DEFAULT 1,
        -- Datos SRI
        RUC                   VARCHAR(13)   NOT NULL DEFAULT '',
        RazonSocial           NVARCHAR(200) NOT NULL DEFAULT '',
        NombreComercial       NVARCHAR(200) NULL,
        Regimen               VARCHAR(30)   NOT NULL DEFAULT 'GENERAL',
            -- GENERAL | RIMPE_EMPRENDEDOR | RIMPE_POPULAR
        TipoContribuyente     VARCHAR(30)   NOT NULL DEFAULT 'SOCIEDAD',
            -- PERSONA_NATURAL | SOCIEDAD
        ObligadoContabilidad  BIT           NOT NULL DEFAULT 1,
        AgenteRetencion       BIT           NOT NULL DEFAULT 0,
        NumeroResolAgente     NVARCHAR(50)  NULL,
        -- Ejercicio activo
        EjercicioActivo       INT           NOT NULL DEFAULT 2026,
        -- Moneda y decimales
        MonedaCodigo          VARCHAR(5)    NOT NULL DEFAULT 'USD',
        DecimalesPrecio       INT           NOT NULL DEFAULT 4,
        DecimalesTotal        INT           NOT NULL DEFAULT 2,
        -- Auditoría
        FechaModificacion     DATETIME      NULL,
        UsuarioModificacion   NVARCHAR(100) NULL,
        CONSTRAINT PK_ConfigGlobal PRIMARY KEY (Id),
        CONSTRAINT CK_ConfigGlobal_Id     CHECK (Id = 1),
        CONSTRAINT CK_ConfigGlobal_Reg    CHECK (Regimen IN ('GENERAL','RIMPE_EMPRENDEDOR','RIMPE_POPULAR')),
        CONSTRAINT CK_ConfigGlobal_Tipo   CHECK (TipoContribuyente IN ('PERSONA_NATURAL','SOCIEDAD'))
    );
    -- Fila única inicial
    INSERT INTO Contabilidad.ConfigGlobal (Id) VALUES (1);
END;
GO

-- ─────────────────────────────────────────────────────────────
-- TABLA: Contabilidad.TasaIva  (tasas vigentes Ecuador)
-- IVA 15% (cod SRI: 4), IVA 5% (cod SRI: 5),
-- IVA 0% (cod SRI: 2), No objeto (cod SRI: 6), Exento (cod SRI: 7)
-- ─────────────────────────────────────────────────────────────
IF OBJECT_ID('Contabilidad.TasaIva', 'U') IS NULL
BEGIN
    CREATE TABLE Contabilidad.TasaIva (
        Id             INT IDENTITY(1,1) NOT NULL,
        Codigo         VARCHAR(10)       NOT NULL,  -- IVA15, IVA5, IVA0, NOOBJ, EXENTO
        Descripcion    NVARCHAR(100)     NOT NULL,
        Porcentaje     DECIMAL(5,2)      NOT NULL,
        CodigoSRI      VARCHAR(5)        NOT NULL,  -- código numérico formulario SRI
        Predeterminado BIT               NOT NULL DEFAULT 0,
        Activo         BIT               NOT NULL DEFAULT 1,
        FechaVigencia  DATE              NOT NULL DEFAULT GETDATE(),
        CONSTRAINT PK_TasaIva          PRIMARY KEY (Id),
        CONSTRAINT UQ_TasaIva_Codigo   UNIQUE (Codigo)
    );
    -- Tasas vigentes Ecuador 2025–2026
    INSERT INTO Contabilidad.TasaIva (Codigo, Descripcion, Porcentaje, CodigoSRI, Predeterminado, Activo)
    VALUES
        ('IVA15', 'IVA 15% — Tarifa general',                    15.00, '4', 1, 1),
        ('IVA5',  'IVA 5% — Bienes de uso masivo',                5.00, '5', 0, 1),
        ('IVA0',  'IVA 0% — Tarifa cero',                         0.00, '2', 0, 1),
        ('NOOBJ', 'No objeto de IVA',                              0.00, '6', 0, 1),
        ('EXENTO','Exento de IVA',                                 0.00, '7', 0, 1);
END;
GO

-- ─────────────────────────────────────────────────────────────
-- TABLA: Contabilidad.EjercicioFiscal
-- ─────────────────────────────────────────────────────────────
IF OBJECT_ID('Contabilidad.EjercicioFiscal', 'U') IS NULL
BEGIN
    CREATE TABLE Contabilidad.EjercicioFiscal (
        Id              INT IDENTITY(1,1) NOT NULL,
        Anio            INT               NOT NULL,
        Descripcion     NVARCHAR(100)     NOT NULL,
        Estado          VARCHAR(10)       NOT NULL DEFAULT 'ABIERTO',
            -- ABIERTO | CERRADO
        FechaInicio     DATE              NOT NULL,
        FechaFin        DATE              NOT NULL,
        FechaCierre     DATETIME          NULL,
        UsuarioCierre   NVARCHAR(100)     NULL,
        CONSTRAINT PK_EjercicioFiscal      PRIMARY KEY (Id),
        CONSTRAINT UQ_EjercicioFiscal_Anio UNIQUE (Anio),
        CONSTRAINT CK_EjercicioFiscal_Est  CHECK (Estado IN ('ABIERTO','CERRADO'))
    );
    -- Ejercicios disponibles
    INSERT INTO Contabilidad.EjercicioFiscal (Anio, Descripcion, Estado, FechaInicio, FechaFin)
    VALUES
        (2025, 'Ejercicio Fiscal 2025', 'ABIERTO', '2025-01-01', '2025-12-31'),
        (2026, 'Ejercicio Fiscal 2026', 'ABIERTO', '2026-01-01', '2026-12-31');
END;
GO

-- ─────────────────────────────────────────────────────────────
-- TABLA: Contabilidad.PeriodoContable
-- ─────────────────────────────────────────────────────────────
IF OBJECT_ID('Contabilidad.PeriodoContable', 'U') IS NULL
BEGIN
    CREATE TABLE Contabilidad.PeriodoContable (
        Id              INT IDENTITY(1,1) NOT NULL,
        EjercicioId     INT               NOT NULL,
        Anio            INT               NOT NULL,
        Mes             INT               NOT NULL,
        Descripcion     NVARCHAR(50)      NOT NULL,  -- 'Enero 2026'
        Estado          VARCHAR(10)       NOT NULL DEFAULT 'ABIERTO',
            -- ABIERTO | CERRADO
        FechaCierre     DATETIME          NULL,
        UsuarioCierre   NVARCHAR(100)     NULL,
        CONSTRAINT PK_PeriodoContable      PRIMARY KEY (Id),
        CONSTRAINT UQ_PeriodoContable_AM   UNIQUE (Anio, Mes),
        CONSTRAINT CK_PeriodoContable_Mes  CHECK (Mes BETWEEN 1 AND 12),
        CONSTRAINT CK_PeriodoContable_Est  CHECK (Estado IN ('ABIERTO','CERRADO')),
        CONSTRAINT FK_Periodo_Ejercicio    FOREIGN KEY (EjercicioId)
            REFERENCES Contabilidad.EjercicioFiscal(Id)
    );
    -- Generar 12 períodos para 2025 y 2026
    DECLARE @nombres TABLE (Mes INT, Nombre NVARCHAR(20));
    INSERT INTO @nombres VALUES
        (1,'Enero'),(2,'Febrero'),(3,'Marzo'),(4,'Abril'),
        (5,'Mayo'),(6,'Junio'),(7,'Julio'),(8,'Agosto'),
        (9,'Septiembre'),(10,'Octubre'),(11,'Noviembre'),(12,'Diciembre');

    INSERT INTO Contabilidad.PeriodoContable (EjercicioId, Anio, Mes, Descripcion, Estado)
    SELECT e.Id, e.Anio, n.Mes, n.Nombre + ' ' + CAST(e.Anio AS VARCHAR), 'ABIERTO'
    FROM Contabilidad.EjercicioFiscal e
    CROSS JOIN @nombres n
    WHERE e.Anio IN (2025, 2026);
END;
GO

-- ─────────────────────────────────────────────────────────────
-- TABLA: Contabilidad.CuentaPredeterminada
-- ─────────────────────────────────────────────────────────────
IF OBJECT_ID('Contabilidad.CuentaPredeterminada', 'U') IS NULL
BEGIN
    CREATE TABLE Contabilidad.CuentaPredeterminada (
        Id          INT IDENTITY(1,1) NOT NULL,
        Clave       VARCHAR(50)       NOT NULL,   -- Identificador único del parámetro
        Descripcion NVARCHAR(200)     NOT NULL,   -- Etiqueta visible
        CuentaId    INT               NULL,        -- FK opcional a PlanCuentas
        Activo      BIT               NOT NULL DEFAULT 1,
        CONSTRAINT PK_CuentaPred       PRIMARY KEY (Id),
        CONSTRAINT UQ_CuentaPred_Clave UNIQUE (Clave)
    );
    -- Parámetros predeterminados para Ecuador
    INSERT INTO Contabilidad.CuentaPredeterminada (Clave, Descripcion)
    VALUES
        ('IVA_VENTAS',          'IVA en Ventas (IVA cobrado — pasivo)'),
        ('IVA_COMPRAS',         'IVA en Compras (crédito tributario — activo)'),
        ('RET_FUENTE_PAG',      'Retención en la Fuente por Pagar'),
        ('RET_IVA_PAG',         'Retención de IVA por Pagar'),
        ('RET_FUENTE_REC',      'Retenciones en la Fuente Recibidas (activo)'),
        ('DESCUENTOS_VENTAS',   'Descuentos en Ventas'),
        ('DESCUENTOS_COMPRAS',  'Descuentos en Compras'),
        ('FLETES_VENTAS',       'Fletes en Ventas'),
        ('FLETES_COMPRAS',      'Fletes en Compras'),
        ('INTERESES_GANADOS',   'Intereses Ganados'),
        ('INTERESES_PAGADOS',   'Intereses Pagados'),
        ('COSTO_VENTAS',        'Costo de Ventas'),
        ('INVENTARIO',          'Inventario de Mercaderías'),
        ('CXP_PROVEEDORES',     'Cuentas por Pagar — Proveedores'),
        ('CXC_CLIENTES',        'Cuentas por Cobrar — Clientes'),
        ('CAJA_GENERAL',        'Caja General'),
        ('VENTAS',              'Ventas (Ingresos)'),
        ('COMPRAS',             'Compras'),
        ('ICE_VENTAS',          'Impuesto a los Consumos Especiales (ICE) por Pagar');
END;
GO

-- =============================================================
-- sp_ConfigGlobal_Get
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_ConfigGlobal_Get', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_ConfigGlobal_Get;
GO
CREATE PROCEDURE Contabilidad.sp_ConfigGlobal_Get
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, RUC, RazonSocial, NombreComercial, Regimen, TipoContribuyente,
           ObligadoContabilidad, AgenteRetencion, NumeroResolAgente,
           EjercicioActivo, MonedaCodigo, DecimalesPrecio, DecimalesTotal,
           FechaModificacion, UsuarioModificacion
    FROM Contabilidad.ConfigGlobal WHERE Id = 1;
END;
GO

-- =============================================================
-- sp_ConfigGlobal_Upsert
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_ConfigGlobal_Upsert', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_ConfigGlobal_Upsert;
GO
CREATE PROCEDURE Contabilidad.sp_ConfigGlobal_Upsert
    @RUC                   VARCHAR(13),
    @RazonSocial           NVARCHAR(200),
    @NombreComercial       NVARCHAR(200)  = NULL,
    @Regimen               VARCHAR(30),
    @TipoContribuyente     VARCHAR(30),
    @ObligadoContabilidad  BIT,
    @AgenteRetencion       BIT,
    @NumeroResolAgente     NVARCHAR(50)   = NULL,
    @EjercicioActivo       INT,
    @MonedaCodigo          VARCHAR(5)     = 'USD',
    @DecimalesPrecio       INT            = 4,
    @DecimalesTotal        INT            = 2,
    @Usuario               NVARCHAR(100)  = NULL
AS
BEGIN
    SET NOCOUNT ON;
    -- Validar RUC Ecuador: 10 dígitos (persona natural) o 13 (sociedad/RUC completo)
    IF LEN(@RUC) NOT IN (10, 13)
        THROW 50001, 'RUC debe tener 10 o 13 dígitos.', 1;

    IF NOT EXISTS (SELECT 1 FROM Contabilidad.EjercicioFiscal WHERE Anio = @EjercicioActivo)
        THROW 50002, 'El ejercicio fiscal indicado no existe.', 1;

    UPDATE Contabilidad.ConfigGlobal
    SET RUC = @RUC, RazonSocial = @RazonSocial, NombreComercial = @NombreComercial,
        Regimen = @Regimen, TipoContribuyente = @TipoContribuyente,
        ObligadoContabilidad = @ObligadoContabilidad,
        AgenteRetencion = @AgenteRetencion, NumeroResolAgente = @NumeroResolAgente,
        EjercicioActivo = @EjercicioActivo, MonedaCodigo = @MonedaCodigo,
        DecimalesPrecio = @DecimalesPrecio, DecimalesTotal = @DecimalesTotal,
        FechaModificacion = GETDATE(), UsuarioModificacion = @Usuario
    WHERE Id = 1;
END;
GO

-- =============================================================
-- sp_TasaIva_GetAll
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_TasaIva_GetAll', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_TasaIva_GetAll;
GO
CREATE PROCEDURE Contabilidad.sp_TasaIva_GetAll
    @SoloActivas BIT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, Codigo, Descripcion, Porcentaje, CodigoSRI, Predeterminado, Activo, FechaVigencia
    FROM Contabilidad.TasaIva
    WHERE (@SoloActivas IS NULL OR Activo = @SoloActivas)
    ORDER BY Porcentaje DESC;
END;
GO

-- =============================================================
-- sp_TasaIva_Update  (no se crean ni eliminan tasas por SP; solo se editan)
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_TasaIva_Update', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_TasaIva_Update;
GO
CREATE PROCEDURE Contabilidad.sp_TasaIva_Update
    @Id             INT,
    @Descripcion    NVARCHAR(100),
    @Porcentaje     DECIMAL(5,2),
    @CodigoSRI      VARCHAR(5),
    @Predeterminado BIT,
    @Activo         BIT,
    @FechaVigencia  DATE
AS
BEGIN
    SET NOCOUNT ON;
    -- Solo una puede ser predeterminada
    IF @Predeterminado = 1
        UPDATE Contabilidad.TasaIva SET Predeterminado = 0 WHERE Id <> @Id;

    UPDATE Contabilidad.TasaIva
    SET Descripcion = @Descripcion, Porcentaje = @Porcentaje,
        CodigoSRI = @CodigoSRI, Predeterminado = @Predeterminado,
        Activo = @Activo, FechaVigencia = @FechaVigencia
    WHERE Id = @Id;
END;
GO

-- =============================================================
-- sp_EjercicioFiscal_GetAll
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_EjercicioFiscal_GetAll', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_EjercicioFiscal_GetAll;
GO
CREATE PROCEDURE Contabilidad.sp_EjercicioFiscal_GetAll
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, Anio, Descripcion, Estado, FechaInicio, FechaFin,
           FechaCierre, UsuarioCierre
    FROM Contabilidad.EjercicioFiscal
    ORDER BY Anio DESC;
END;
GO

-- =============================================================
-- sp_EjercicioFiscal_Insert
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_EjercicioFiscal_Insert', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_EjercicioFiscal_Insert;
GO
CREATE PROCEDURE Contabilidad.sp_EjercicioFiscal_Insert
    @Anio    INT,
    @Usuario NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM Contabilidad.EjercicioFiscal WHERE Anio = @Anio)
        THROW 50003, 'El ejercicio fiscal ya existe para ese año.', 1;

    DECLARE @Desc NVARCHAR(100) = 'Ejercicio Fiscal ' + CAST(@Anio AS VARCHAR);
    DECLARE @Inicio DATE = CAST(CAST(@Anio AS VARCHAR) + '-01-01' AS DATE);
    DECLARE @Fin    DATE = CAST(CAST(@Anio AS VARCHAR) + '-12-31' AS DATE);

    DECLARE @NuevoId INT;
    INSERT INTO Contabilidad.EjercicioFiscal (Anio, Descripcion, Estado, FechaInicio, FechaFin)
    VALUES (@Anio, @Desc, 'ABIERTO', @Inicio, @Fin);
    SET @NuevoId = SCOPE_IDENTITY();

    -- Generar 12 períodos automáticamente
    DECLARE @Mes INT = 1;
    DECLARE @NombresMes TABLE (Num INT, Nombre NVARCHAR(20));
    INSERT INTO @NombresMes VALUES
        (1,'Enero'),(2,'Febrero'),(3,'Marzo'),(4,'Abril'),
        (5,'Mayo'),(6,'Junio'),(7,'Julio'),(8,'Agosto'),
        (9,'Septiembre'),(10,'Octubre'),(11,'Noviembre'),(12,'Diciembre');

    INSERT INTO Contabilidad.PeriodoContable (EjercicioId, Anio, Mes, Descripcion, Estado)
    SELECT @NuevoId, @Anio, Num, Nombre + ' ' + CAST(@Anio AS VARCHAR), 'ABIERTO'
    FROM @NombresMes;

    SELECT @NuevoId AS NuevoId;
END;
GO

-- =============================================================
-- sp_EjercicioFiscal_Cerrar
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_EjercicioFiscal_Cerrar', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_EjercicioFiscal_Cerrar;
GO
CREATE PROCEDURE Contabilidad.sp_EjercicioFiscal_Cerrar
    @Anio    INT,
    @Usuario NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Id INT;
    SELECT @Id = Id FROM Contabilidad.EjercicioFiscal WHERE Anio = @Anio AND Estado = 'ABIERTO';

    IF @Id IS NULL
        THROW 50004, 'El ejercicio no existe o ya está cerrado.', 1;

    -- Verificar períodos abiertos con movimientos contables
    IF EXISTS (
        SELECT 1 FROM Contabilidad.PeriodoContable pc
        INNER JOIN Contabilidad.Asientos a
            ON MONTH(a.Fecha) = pc.Mes AND YEAR(a.Fecha) = pc.Anio
        WHERE pc.EjercicioId = @Id AND pc.Estado = 'ABIERTO'
    )
    BEGIN
        -- Cerrar todos los períodos del ejercicio
        UPDATE Contabilidad.PeriodoContable
        SET Estado = 'CERRADO', FechaCierre = GETDATE(), UsuarioCierre = @Usuario
        WHERE EjercicioId = @Id AND Estado = 'ABIERTO';
    END;

    UPDATE Contabilidad.EjercicioFiscal
    SET Estado = 'CERRADO', FechaCierre = GETDATE(), UsuarioCierre = @Usuario
    WHERE Id = @Id;
END;
GO

-- =============================================================
-- sp_PeriodoContable_GetByAnio
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_PeriodoContable_GetByAnio', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_PeriodoContable_GetByAnio;
GO
CREATE PROCEDURE Contabilidad.sp_PeriodoContable_GetByAnio
    @Anio INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT pc.Id, pc.EjercicioId, pc.Anio, pc.Mes, pc.Descripcion,
           pc.Estado, pc.FechaCierre, pc.UsuarioCierre
    FROM Contabilidad.PeriodoContable pc
    WHERE pc.Anio = @Anio
    ORDER BY pc.Mes;
END;
GO

-- =============================================================
-- sp_PeriodoContable_GetEstado  (usado por SPs transaccionales)
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_PeriodoContable_GetEstado', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_PeriodoContable_GetEstado;
GO
CREATE PROCEDURE Contabilidad.sp_PeriodoContable_GetEstado
    @Anio INT,
    @Mes  INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ISNULL(Estado, 'ABIERTO') AS Estado
    FROM Contabilidad.PeriodoContable
    WHERE Anio = @Anio AND Mes = @Mes;
END;
GO

-- =============================================================
-- sp_PeriodoContable_Cerrar
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_PeriodoContable_Cerrar', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_PeriodoContable_Cerrar;
GO
CREATE PROCEDURE Contabilidad.sp_PeriodoContable_Cerrar
    @Anio    INT,
    @Mes     INT,
    @Usuario NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Contabilidad.PeriodoContable WHERE Anio = @Anio AND Mes = @Mes AND Estado = 'ABIERTO')
        THROW 50005, 'El período no existe o ya está cerrado.', 1;

    UPDATE Contabilidad.PeriodoContable
    SET Estado = 'CERRADO', FechaCierre = GETDATE(), UsuarioCierre = @Usuario
    WHERE Anio = @Anio AND Mes = @Mes;
END;
GO

-- =============================================================
-- sp_PeriodoContable_Reabrir
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_PeriodoContable_Reabrir', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_PeriodoContable_Reabrir;
GO
CREATE PROCEDURE Contabilidad.sp_PeriodoContable_Reabrir
    @Anio    INT,
    @Mes     INT,
    @Usuario NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    -- Solo puede reabrirse si el ejercicio está abierto
    IF NOT EXISTS (
        SELECT 1 FROM Contabilidad.PeriodoContable pc
        INNER JOIN Contabilidad.EjercicioFiscal ef ON ef.Id = pc.EjercicioId
        WHERE pc.Anio = @Anio AND pc.Mes = @Mes AND ef.Estado = 'ABIERTO'
    )
        THROW 50006, 'No se puede reabrir: el ejercicio fiscal está cerrado.', 1;

    UPDATE Contabilidad.PeriodoContable
    SET Estado = 'ABIERTO', FechaCierre = NULL, UsuarioCierre = NULL
    WHERE Anio = @Anio AND Mes = @Mes;
END;
GO

-- =============================================================
-- sp_CuentaPredeterminada_GetAll
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_CuentaPredeterminada_GetAll', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_CuentaPredeterminada_GetAll;
GO
CREATE PROCEDURE Contabilidad.sp_CuentaPredeterminada_GetAll
AS
BEGIN
    SET NOCOUNT ON;
    SELECT cp.Id, cp.Clave, cp.Descripcion, cp.CuentaId,
           pc.Codigo AS CuentaCodigo, pc.Nombre AS CuentaNombre,
           cp.Activo
    FROM Contabilidad.CuentaPredeterminada cp
    LEFT JOIN Contabilidad.PlanCuentas pc ON pc.Id = cp.CuentaId
    ORDER BY cp.Clave;
END;
GO

-- =============================================================
-- sp_CuentaPredeterminada_Update
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_CuentaPredeterminada_Update', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_CuentaPredeterminada_Update;
GO
CREATE PROCEDURE Contabilidad.sp_CuentaPredeterminada_Update
    @Id       INT,
    @CuentaId INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    -- Validar que la cuenta exista y esté activa
    IF @CuentaId IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM Contabilidad.PlanCuentas WHERE Id = @CuentaId AND Activo = 1)
        THROW 50007, 'La cuenta contable indicada no existe o está inactiva.', 1;

    UPDATE Contabilidad.CuentaPredeterminada
    SET CuentaId = @CuentaId
    WHERE Id = @Id;
END;
GO
