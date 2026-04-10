-- =============================================================
-- SPs: Módulo de Informes Contables
-- Informes: SaldosCuenta, LibroMayor, LibroDiario,
--           BalanceGeneral, EstadoResultados,
--           BalanceComparativo, EstadoResultadosComparativo
-- NOTA: Todos operan sobre Contabilidad.AsientoDetalle + Asientos
--       filtrados por rango de fechas (y opcionalmente cuenta/sucursal)
-- =============================================================
USE Ventas;
GO

-- =============================================================
-- 1. sp_Informe_SaldosCuenta
-- Saldo por cuenta: Debe acumulado, Haber acumulado, Saldo según naturaleza
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_Informe_SaldosCuenta', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_Informe_SaldosCuenta;
GO

CREATE PROCEDURE Contabilidad.sp_Informe_SaldosCuenta
    @Desde     DATE         = NULL,
    @Hasta     DATE         = NULL,
    @CuentaId  INT          = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        pc.Id           AS CuentaId,
        pc.Codigo       AS CuentaCodigo,
        pc.Nombre       AS CuentaNombre,
        pc.Tipo,
        pc.Naturaleza,
        pc.Nivel,
        ISNULL(SUM(CASE WHEN d.Lado = 'DEBE'  THEN d.Monto ELSE 0 END), 0) AS TotalDebe,
        ISNULL(SUM(CASE WHEN d.Lado = 'HABER' THEN d.Monto ELSE 0 END), 0) AS TotalHaber,
        -- Saldo según naturaleza contable:
        -- DEUDORA  → Saldo = Debe − Haber (positivo = activo/gasto)
        -- ACREEDORA → Saldo = Haber − Debe (positivo = pasivo/ingreso)
        CASE pc.Naturaleza
            WHEN 'DEUDORA'   THEN ISNULL(SUM(CASE WHEN d.Lado='DEBE' THEN d.Monto ELSE -d.Monto END), 0)
            WHEN 'ACREEDORA' THEN ISNULL(SUM(CASE WHEN d.Lado='HABER' THEN d.Monto ELSE -d.Monto END), 0)
            ELSE              ISNULL(SUM(CASE WHEN d.Lado='DEBE' THEN d.Monto ELSE -d.Monto END), 0)
        END AS Saldo
    FROM Contabilidad.PlanCuentas pc
    INNER JOIN Contabilidad.AsientoDetalle d  ON d.CuentaId = pc.Id
    INNER JOIN Contabilidad.Asientos       a  ON a.Id = d.AsientoId AND a.Estado = 'ACTIVO'
    WHERE (@Desde    IS NULL OR CAST(a.Fecha AS DATE) >= @Desde)
      AND (@Hasta    IS NULL OR CAST(a.Fecha AS DATE) <= @Hasta)
      AND (@CuentaId IS NULL OR pc.Id = @CuentaId)
    GROUP BY pc.Id, pc.Codigo, pc.Nombre, pc.Tipo, pc.Naturaleza, pc.Nivel
    ORDER BY pc.Codigo;
END;
GO

-- =============================================================
-- 2. sp_Informe_LibroMayor
-- Movimientos de una cuenta con saldo acumulado
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_Informe_LibroMayor', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_Informe_LibroMayor;
GO

CREATE PROCEDURE Contabilidad.sp_Informe_LibroMayor
    @CuentaId  INT,
    @Desde     DATE = NULL,
    @Hasta     DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;

    -- Naturaleza para calcular saldo acumulado
    DECLARE @Naturaleza NVARCHAR(20);
    SELECT @Naturaleza = Naturaleza FROM Contabilidad.PlanCuentas WHERE Id = @CuentaId;

    SELECT
        a.Id            AS AsientoId,
        a.Fecha,
        a.NumeroDocumento,
        a.TipoEvento,
        a.RubroNombre,
        d.Lado,
        d.Monto,
        -- Saldo acumulado con SUM sobre ventana
        CASE @Naturaleza
            WHEN 'DEUDORA'
                THEN SUM(CASE WHEN d.Lado='DEBE' THEN d.Monto ELSE -d.Monto END)
                         OVER (ORDER BY a.Fecha, a.Id, d.Id ROWS UNBOUNDED PRECEDING)
            ELSE
                SUM(CASE WHEN d.Lado='HABER' THEN d.Monto ELSE -d.Monto END)
                         OVER (ORDER BY a.Fecha, a.Id, d.Id ROWS UNBOUNDED PRECEDING)
        END AS SaldoAcumulado
    FROM Contabilidad.AsientoDetalle d
    INNER JOIN Contabilidad.Asientos a ON a.Id = d.AsientoId AND a.Estado = 'ACTIVO'
    WHERE d.CuentaId  = @CuentaId
      AND (@Desde IS NULL OR CAST(a.Fecha AS DATE) >= @Desde)
      AND (@Hasta IS NULL OR CAST(a.Fecha AS DATE) <= @Hasta)
    ORDER BY a.Fecha, a.Id, d.Id;
END;
GO

-- =============================================================
-- 3. sp_Informe_LibroDiario
-- Lista de todos los asientos (cabecera agrupada con líneas DEBE/HABER)
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_Informe_LibroDiario', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_Informe_LibroDiario;
GO

CREATE PROCEDURE Contabilidad.sp_Informe_LibroDiario
    @Desde    DATE = NULL,
    @Hasta    DATE = NULL,
    @CuentaId INT  = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        a.Id            AS AsientoId,
        a.Fecha,
        a.TipoEvento,
        a.NumeroDocumento,
        a.RubroNombre   AS Descripcion,
        d.Id            AS LineaId,
        d.CuentaCodigo,
        d.CuentaNombre,
        d.Lado,
        d.Monto
    FROM Contabilidad.Asientos a
    INNER JOIN Contabilidad.AsientoDetalle d ON d.AsientoId = a.Id
    WHERE a.Estado = 'ACTIVO'
      AND (@Desde    IS NULL OR CAST(a.Fecha AS DATE) >= @Desde)
      AND (@Hasta    IS NULL OR CAST(a.Fecha AS DATE) <= @Hasta)
      AND (@CuentaId IS NULL OR d.CuentaId = @CuentaId)
    ORDER BY a.Fecha, a.Id, d.Lado DESC, d.Id;
END;
GO

-- =============================================================
-- 4. sp_Informe_BalanceGeneral
-- Agrupa cuentas por ACTIVO | PASIVO | PATRIMONIO con totales
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_Informe_BalanceGeneral', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_Informe_BalanceGeneral;
GO

CREATE PROCEDURE Contabilidad.sp_Informe_BalanceGeneral
    @Hasta DATE = NULL   -- "al cierre de" esta fecha
AS
BEGIN
    SET NOCOUNT ON;

    IF @Hasta IS NULL SET @Hasta = CAST(GETDATE() AS DATE);

    SELECT
        pc.Tipo,
        pc.Id           AS CuentaId,
        pc.Codigo       AS CuentaCodigo,
        pc.Nombre       AS CuentaNombre,
        pc.Nivel,
        pc.Naturaleza,
        ISNULL(SUM(CASE WHEN d.Lado='DEBE'  THEN d.Monto ELSE 0 END), 0) AS TotalDebe,
        ISNULL(SUM(CASE WHEN d.Lado='HABER' THEN d.Monto ELSE 0 END), 0) AS TotalHaber,
        CASE pc.Naturaleza
            WHEN 'DEUDORA'   THEN ISNULL(SUM(CASE WHEN d.Lado='DEBE' THEN d.Monto ELSE -d.Monto END), 0)
            WHEN 'ACREEDORA' THEN ISNULL(SUM(CASE WHEN d.Lado='HABER' THEN d.Monto ELSE -d.Monto END), 0)
            ELSE              ISNULL(SUM(CASE WHEN d.Lado='DEBE' THEN d.Monto ELSE -d.Monto END), 0)
        END AS Saldo
    FROM Contabilidad.PlanCuentas pc
    INNER JOIN Contabilidad.AsientoDetalle d ON d.CuentaId = pc.Id
    INNER JOIN Contabilidad.Asientos       a ON a.Id = d.AsientoId AND a.Estado = 'ACTIVO'
    WHERE pc.Tipo IN ('ACTIVO','PASIVO','PATRIMONIO')
      AND CAST(a.Fecha AS DATE) <= @Hasta
    GROUP BY pc.Tipo, pc.Id, pc.Codigo, pc.Nombre, pc.Nivel, pc.Naturaleza
    HAVING CASE pc.Naturaleza
               WHEN 'DEUDORA'   THEN ABS(SUM(CASE WHEN d.Lado='DEBE' THEN d.Monto ELSE -d.Monto END))
               WHEN 'ACREEDORA' THEN ABS(SUM(CASE WHEN d.Lado='HABER' THEN d.Monto ELSE -d.Monto END))
               ELSE ABS(SUM(CASE WHEN d.Lado='DEBE' THEN d.Monto ELSE -d.Monto END))
           END > 0
    ORDER BY pc.Tipo,  pc.Codigo;
END;
GO

-- =============================================================
-- 5. sp_Informe_EstadoResultados
-- Ingresos, Costos, Gastos → Utilidad / Pérdida
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_Informe_EstadoResultados', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_Informe_EstadoResultados;
GO

CREATE PROCEDURE Contabilidad.sp_Informe_EstadoResultados
    @Desde DATE = NULL,
    @Hasta DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @Desde IS NULL SET @Desde = DATEFROMPARTS(YEAR(GETDATE()), 1, 1);
    IF @Hasta IS NULL SET @Hasta = CAST(GETDATE() AS DATE);

    SELECT
        pc.Tipo,
        pc.Id           AS CuentaId,
        pc.Codigo       AS CuentaCodigo,
        pc.Nombre       AS CuentaNombre,
        pc.Nivel,
        pc.Naturaleza,
        ISNULL(SUM(CASE WHEN d.Lado='DEBE'  THEN d.Monto ELSE 0 END), 0) AS TotalDebe,
        ISNULL(SUM(CASE WHEN d.Lado='HABER' THEN d.Monto ELSE 0 END), 0) AS TotalHaber,
        CASE pc.Naturaleza
            WHEN 'DEUDORA'   THEN ISNULL(SUM(CASE WHEN d.Lado='DEBE' THEN d.Monto ELSE -d.Monto END), 0)
            WHEN 'ACREEDORA' THEN ISNULL(SUM(CASE WHEN d.Lado='HABER' THEN d.Monto ELSE -d.Monto END), 0)
            ELSE              ISNULL(SUM(CASE WHEN d.Lado='DEBE' THEN d.Monto ELSE -d.Monto END), 0)
        END AS Saldo
    FROM Contabilidad.PlanCuentas pc
    INNER JOIN Contabilidad.AsientoDetalle d ON d.CuentaId = pc.Id
    INNER JOIN Contabilidad.Asientos       a ON a.Id = d.AsientoId AND a.Estado = 'ACTIVO'
    WHERE pc.Tipo IN ('INGRESO','COSTO','GASTO')
      AND CAST(a.Fecha AS DATE) >= @Desde
      AND CAST(a.Fecha AS DATE) <= @Hasta
    GROUP BY pc.Tipo, pc.Id, pc.Codigo, pc.Nombre, pc.Nivel, pc.Naturaleza
    HAVING CASE pc.Naturaleza
               WHEN 'DEUDORA'   THEN ABS(SUM(CASE WHEN d.Lado='DEBE' THEN d.Monto ELSE -d.Monto END))
               WHEN 'ACREEDORA' THEN ABS(SUM(CASE WHEN d.Lado='HABER' THEN d.Monto ELSE -d.Monto END))
               ELSE ABS(SUM(CASE WHEN d.Lado='DEBE' THEN d.Monto ELSE -d.Monto END))
           END > 0
    ORDER BY pc.Tipo, pc.Codigo;
END;
GO

-- =============================================================
-- 6. sp_Informe_BalanceComparativo
-- Balance General comparando dos períodos (Hasta1 vs Hasta2)
-- Devuelve las cuentas con Saldo1/Saldo2 y variación
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_Informe_BalanceComparativo', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_Informe_BalanceComparativo;
GO

CREATE PROCEDURE Contabilidad.sp_Informe_BalanceComparativo
    @HastaActual   DATE = NULL,
    @HastaAnterior DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @HastaActual   IS NULL SET @HastaActual   = CAST(GETDATE() AS DATE);
    IF @HastaAnterior IS NULL SET @HastaAnterior = DATEADD(YEAR, -1, @HastaActual);

    WITH Periodo1 AS (
        SELECT d.CuentaId,
               CASE pc.Naturaleza
                   WHEN 'DEUDORA'   THEN SUM(CASE WHEN d.Lado='DEBE' THEN d.Monto ELSE -d.Monto END)
                   WHEN 'ACREEDORA' THEN SUM(CASE WHEN d.Lado='HABER' THEN d.Monto ELSE -d.Monto END)
                   ELSE              SUM(CASE WHEN d.Lado='DEBE' THEN d.Monto ELSE -d.Monto END)
               END AS Saldo
        FROM Contabilidad.AsientoDetalle d
        INNER JOIN Contabilidad.Asientos a       ON a.Id = d.AsientoId AND a.Estado = 'ACTIVO'
        INNER JOIN Contabilidad.PlanCuentas pc   ON pc.Id = d.CuentaId
        WHERE pc.Tipo IN ('ACTIVO','PASIVO','PATRIMONIO')
          AND CAST(a.Fecha AS DATE) <= @HastaActual
        GROUP BY d.CuentaId, pc.Naturaleza
    ),
    Periodo2 AS (
        SELECT d.CuentaId,
               CASE pc.Naturaleza
                   WHEN 'DEUDORA'   THEN SUM(CASE WHEN d.Lado='DEBE' THEN d.Monto ELSE -d.Monto END)
                   WHEN 'ACREEDORA' THEN SUM(CASE WHEN d.Lado='HABER' THEN d.Monto ELSE -d.Monto END)
                   ELSE              SUM(CASE WHEN d.Lado='DEBE' THEN d.Monto ELSE -d.Monto END)
               END AS Saldo
        FROM Contabilidad.AsientoDetalle d
        INNER JOIN Contabilidad.Asientos a       ON a.Id = d.AsientoId AND a.Estado = 'ACTIVO'
        INNER JOIN Contabilidad.PlanCuentas pc   ON pc.Id = d.CuentaId
        WHERE pc.Tipo IN ('ACTIVO','PASIVO','PATRIMONIO')
          AND CAST(a.Fecha AS DATE) <= @HastaAnterior
        GROUP BY d.CuentaId, pc.Naturaleza
    )
    SELECT
        pc.Tipo,
        pc.Id           AS CuentaId,
        pc.Codigo       AS CuentaCodigo,
        pc.Nombre       AS CuentaNombre,
        pc.Nivel,
        ISNULL(p1.Saldo, 0)                                       AS SaldoActual,
        ISNULL(p2.Saldo, 0)                                       AS SaldoAnterior,
        ISNULL(p1.Saldo, 0) - ISNULL(p2.Saldo, 0)                AS Variacion,
        CASE WHEN ISNULL(p2.Saldo, 0) <> 0
             THEN CAST(((ISNULL(p1.Saldo,0) - ISNULL(p2.Saldo,0)) / ABS(ISNULL(p2.Saldo,0)) * 100) AS DECIMAL(10,2))
             ELSE NULL
        END AS PorcentajeVariacion
    FROM Contabilidad.PlanCuentas pc
    LEFT JOIN Periodo1 p1 ON p1.CuentaId = pc.Id
    LEFT JOIN Periodo2 p2 ON p2.CuentaId = pc.Id
    WHERE pc.Tipo IN ('ACTIVO','PASIVO','PATRIMONIO')
      AND (ISNULL(p1.Saldo,0) <> 0 OR ISNULL(p2.Saldo,0) <> 0)
    ORDER BY pc.Tipo, pc.Codigo;
END;
GO

-- =============================================================
-- 7. sp_Informe_EstadoResultadosComparativo
-- Estado de Resultados comparando dos períodos
-- =============================================================
IF OBJECT_ID('Contabilidad.sp_Informe_EstadoResultadosComparativo', 'P') IS NOT NULL
    DROP PROCEDURE Contabilidad.sp_Informe_EstadoResultadosComparativo;
GO

CREATE PROCEDURE Contabilidad.sp_Informe_EstadoResultadosComparativo
    @DesdeActual   DATE = NULL,
    @HastaActual   DATE = NULL,
    @DesdeAnterior DATE = NULL,
    @HastaAnterior DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @DesdeActual   IS NULL SET @DesdeActual   = DATEFROMPARTS(YEAR(GETDATE()), 1, 1);
    IF @HastaActual   IS NULL SET @HastaActual   = CAST(GETDATE() AS DATE);
    IF @DesdeAnterior IS NULL SET @DesdeAnterior = DATEFROMPARTS(YEAR(GETDATE())-1, 1, 1);
    IF @HastaAnterior IS NULL SET @HastaAnterior = DATEFROMPARTS(YEAR(GETDATE())-1, 12, 31);

    WITH Periodo1 AS (
        SELECT d.CuentaId,
               CASE pc.Naturaleza
                   WHEN 'DEUDORA'   THEN SUM(CASE WHEN d.Lado='DEBE' THEN d.Monto ELSE -d.Monto END)
                   WHEN 'ACREEDORA' THEN SUM(CASE WHEN d.Lado='HABER' THEN d.Monto ELSE -d.Monto END)
                   ELSE              SUM(CASE WHEN d.Lado='DEBE' THEN d.Monto ELSE -d.Monto END)
               END AS Saldo
        FROM Contabilidad.AsientoDetalle d
        INNER JOIN Contabilidad.Asientos a      ON a.Id = d.AsientoId AND a.Estado = 'ACTIVO'
        INNER JOIN Contabilidad.PlanCuentas pc  ON pc.Id = d.CuentaId
        WHERE pc.Tipo IN ('INGRESO','COSTO','GASTO')
          AND CAST(a.Fecha AS DATE) BETWEEN @DesdeActual AND @HastaActual
        GROUP BY d.CuentaId, pc.Naturaleza
    ),
    Periodo2 AS (
        SELECT d.CuentaId,
               CASE pc.Naturaleza
                   WHEN 'DEUDORA'   THEN SUM(CASE WHEN d.Lado='DEBE' THEN d.Monto ELSE -d.Monto END)
                   WHEN 'ACREEDORA' THEN SUM(CASE WHEN d.Lado='HABER' THEN d.Monto ELSE -d.Monto END)
                   ELSE              SUM(CASE WHEN d.Lado='DEBE' THEN d.Monto ELSE -d.Monto END)
               END AS Saldo
        FROM Contabilidad.AsientoDetalle d
        INNER JOIN Contabilidad.Asientos a      ON a.Id = d.AsientoId AND a.Estado = 'ACTIVO'
        INNER JOIN Contabilidad.PlanCuentas pc  ON pc.Id = d.CuentaId
        WHERE pc.Tipo IN ('INGRESO','COSTO','GASTO')
          AND CAST(a.Fecha AS DATE) BETWEEN @DesdeAnterior AND @HastaAnterior
        GROUP BY d.CuentaId, pc.Naturaleza
    )
    SELECT
        pc.Tipo,
        pc.Id           AS CuentaId,
        pc.Codigo       AS CuentaCodigo,
        pc.Nombre       AS CuentaNombre,
        pc.Nivel,
        ISNULL(p1.Saldo, 0)                                       AS SaldoActual,
        ISNULL(p2.Saldo, 0)                                       AS SaldoAnterior,
        ISNULL(p1.Saldo, 0) - ISNULL(p2.Saldo, 0)                AS Variacion,
        CASE WHEN ISNULL(p2.Saldo, 0) <> 0
             THEN CAST(((ISNULL(p1.Saldo,0) - ISNULL(p2.Saldo,0)) / ABS(ISNULL(p2.Saldo,0)) * 100) AS DECIMAL(10,2))
             ELSE NULL
        END AS PorcentajeVariacion
    FROM Contabilidad.PlanCuentas pc
    LEFT JOIN Periodo1 p1 ON p1.CuentaId = pc.Id
    LEFT JOIN Periodo2 p2 ON p2.CuentaId = pc.Id
    WHERE pc.Tipo IN ('INGRESO','COSTO','GASTO')
      AND (ISNULL(p1.Saldo,0) <> 0 OR ISNULL(p2.Saldo,0) <> 0)
    ORDER BY pc.Tipo, pc.Codigo;
END;
GO
