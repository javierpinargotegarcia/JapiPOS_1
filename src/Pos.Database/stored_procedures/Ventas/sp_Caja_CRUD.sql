-- =============================================================
-- SPs CRUD: Caja.SesionesCaja y Caja.MovimientosCaja
-- =============================================================
USE Ventas;
GO

-- =============================================================
-- Caja.sp_Caja_GetSesionActiva
-- =============================================================
IF OBJECT_ID('Caja.sp_Caja_GetSesionActiva', 'P') IS NOT NULL
    DROP PROCEDURE Caja.sp_Caja_GetSesionActiva;
GO

CREATE PROCEDURE Caja.sp_Caja_GetSesionActiva
    @UsuarioId INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 1
        s.Id,
        s.UsuarioId,
        u.NombreUsuario              AS UsuarioNombre,
        s.BodegaId,
        ISNULL(b.Nombre, '')         AS BodegaNombre,
        s.TerminalPOSId,
        ISNULL(t.Nombre, '')         AS TerminalNombre,
        s.SucursalId,
        ISNULL(su.Nombre, '')        AS SucursalNombre,
        s.Estado,
        s.FechaApertura,
        s.FechaCierre,
        s.MontoApertura,
        ISNULL(s.TotalEfectivo, 0)      AS TotalEfectivo,
        ISNULL(s.TotalTarjeta, 0)       AS TotalTarjeta,
        ISNULL(s.TotalTransferencia, 0) AS TotalTransferencia,
        ISNULL(s.MontoDeclarado, 0)     AS MontoDeclarado,
        ISNULL(s.Diferencia, 0)         AS Diferencia,
        s.ObservacionCierre,
        s.Activo,
        s.FechaCreacion
    FROM Caja.SesionesCaja s
    INNER JOIN Seguridad.Usuarios   u  ON u.Id  = s.UsuarioId
    LEFT  JOIN Inventario.Bodegas   b  ON b.Id  = s.BodegaId
    LEFT  JOIN Ventas.TerminalPOS   t  ON t.Id  = s.TerminalPOSId
    LEFT  JOIN Ventas.Sucursales    su ON su.Id = s.SucursalId
    WHERE s.UsuarioId = @UsuarioId
      AND s.Estado    = 'ABIERTA'
      AND s.Activo    = 1
    ORDER BY s.FechaApertura DESC;
END;
GO

-- =============================================================
-- Caja.sp_Caja_Abrir
-- =============================================================
IF OBJECT_ID('Caja.sp_Caja_Abrir', 'P') IS NOT NULL
    DROP PROCEDURE Caja.sp_Caja_Abrir;
GO

CREATE PROCEDURE Caja.sp_Caja_Abrir
    @UsuarioId     INT,
    @BodegaId      INT,
    @MontoApertura DECIMAL(18,4),
    @TerminalPOSId INT  = NULL,
    @SucursalId    INT  = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1 FROM Caja.SesionesCaja
        WHERE UsuarioId = @UsuarioId AND Estado = 'ABIERTA' AND Activo = 1
    )
        THROW 50030, 'El usuario ya tiene una sesión de caja abierta.', 1;

    INSERT INTO Caja.SesionesCaja
        (UsuarioId, BodegaId, TerminalPOSId, SucursalId, Estado, FechaApertura, MontoApertura,
         TotalEfectivo, TotalTarjeta, TotalTransferencia, MontoDeclarado, Diferencia,
         Activo, FechaCreacion)
    VALUES
        (@UsuarioId, @BodegaId, @TerminalPOSId, @SucursalId, 'ABIERTA', GETDATE(), @MontoApertura,
         0, 0, 0, 0, 0,
         1, GETDATE());

    SELECT CAST(SCOPE_IDENTITY() AS INT) AS Id;
END;
GO

-- =============================================================
-- Caja.sp_Caja_Cerrar
-- Diferencia: MontoDeclarado vs (Apertura + VentasEfectivo + IngresosEfectivo - EgresosEfectivo)
-- =============================================================
IF OBJECT_ID('Caja.sp_Caja_Cerrar', 'P') IS NOT NULL
    DROP PROCEDURE Caja.sp_Caja_Cerrar;
GO

CREATE PROCEDURE Caja.sp_Caja_Cerrar
    @Id                INT,
    @MontoDeclarado    DECIMAL(18,4),
    @ObservacionCierre NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @MontoApertura DECIMAL(18,4);
    DECLARE @Estado        NVARCHAR(15);

    SELECT @MontoApertura = MontoApertura, @Estado = Estado
    FROM Caja.SesionesCaja
    WHERE Id = @Id;

    IF @MontoApertura IS NULL
        THROW 50040, 'Sesión de caja no encontrada.', 1;

    IF @Estado <> 'ABIERTA'
        THROW 50041, 'La sesión de caja no está abierta.', 1;

    -- Totales de ventas por forma de pago
    DECLARE @TotalEfectivo      DECIMAL(18,4);
    DECLARE @TotalTarjeta       DECIMAL(18,4);
    DECLARE @TotalTransferencia DECIMAL(18,4);

    SELECT
        @TotalEfectivo      = ISNULL(SUM(CASE WHEN FormaPago = 'EFECTIVO'      AND Tipo = 'VENTA' THEN Monto ELSE 0 END), 0),
        @TotalTarjeta       = ISNULL(SUM(CASE WHEN FormaPago = 'TARJETA'       AND Tipo = 'VENTA' THEN Monto ELSE 0 END), 0),
        @TotalTransferencia = ISNULL(SUM(CASE WHEN FormaPago = 'TRANSFERENCIA' AND Tipo = 'VENTA' THEN Monto ELSE 0 END), 0)
    FROM Caja.MovimientosCaja
    WHERE SesionCajaId = @Id;

    -- Neto efectivo = Apertura + VentasEfectivo + Ingresos(efectivo) - Egresos(efectivo)
    DECLARE @IngresosEfectivo DECIMAL(18,4);
    DECLARE @EgresosEfectivo  DECIMAL(18,4);

    SELECT
        @IngresosEfectivo = ISNULL(SUM(CASE WHEN Tipo = 'INGRESO' AND FormaPago = 'EFECTIVO' THEN Monto ELSE 0 END), 0),
        @EgresosEfectivo  = ISNULL(SUM(CASE WHEN Tipo = 'EGRESO'  AND FormaPago = 'EFECTIVO' THEN Monto ELSE 0 END), 0)
    FROM Caja.MovimientosCaja
    WHERE SesionCajaId = @Id;

    DECLARE @NetoEfectivo DECIMAL(18,4);
    SET @NetoEfectivo = @MontoApertura + @TotalEfectivo + @IngresosEfectivo - @EgresosEfectivo;

    DECLARE @Diferencia DECIMAL(18,4);
    SET @Diferencia = @MontoDeclarado - @NetoEfectivo;

    UPDATE Caja.SesionesCaja
    SET Estado             = 'CERRADA',
        FechaCierre        = GETDATE(),
        TotalEfectivo      = @TotalEfectivo,
        TotalTarjeta       = @TotalTarjeta,
        TotalTransferencia = @TotalTransferencia,
        MontoDeclarado     = @MontoDeclarado,
        Diferencia         = @Diferencia,
        ObservacionCierre  = @ObservacionCierre
    WHERE Id = @Id;
END;
GO

-- =============================================================
-- Caja.sp_Caja_GetMovimientos
-- =============================================================
IF OBJECT_ID('Caja.sp_Caja_GetMovimientos', 'P') IS NOT NULL
    DROP PROCEDURE Caja.sp_Caja_GetMovimientos;
GO

CREATE PROCEDURE Caja.sp_Caja_GetMovimientos
    @SesionCajaId INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        m.Id,
        m.SesionCajaId,
        m.Tipo,
        m.FormaPago,
        m.Monto,
        m.Concepto,
        m.FacturaId,
        f.NumeroFactura AS FacturaNumero,
        m.UsuarioId,
        m.FechaCreacion
    FROM Caja.MovimientosCaja m
    LEFT JOIN Ventas.Facturas f ON f.Id = m.FacturaId
    WHERE m.SesionCajaId = @SesionCajaId
    ORDER BY m.FechaCreacion DESC;
END;
GO

-- =============================================================
-- Caja.sp_Caja_InsertMovimiento
-- =============================================================
IF OBJECT_ID('Caja.sp_Caja_InsertMovimiento', 'P') IS NOT NULL
    DROP PROCEDURE Caja.sp_Caja_InsertMovimiento;
GO

CREATE PROCEDURE Caja.sp_Caja_InsertMovimiento
    @SesionCajaId INT,
    @Tipo         NVARCHAR(20),
    @FormaPago    NVARCHAR(20),
    @Monto        DECIMAL(18,4),
    @Concepto     NVARCHAR(200),
    @UsuarioId    INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (
        SELECT 1 FROM Caja.SesionesCaja
        WHERE Id = @SesionCajaId AND Estado = 'ABIERTA'
    )
        THROW 50050, 'La sesión de caja no está abierta.', 1;

    INSERT INTO Caja.MovimientosCaja
        (SesionCajaId, Tipo, FormaPago, Monto, Concepto, FacturaId, UsuarioId, FechaCreacion)
    VALUES
        (@SesionCajaId, @Tipo, @FormaPago, @Monto, @Concepto, NULL, @UsuarioId, GETDATE());

    SELECT CAST(SCOPE_IDENTITY() AS INT) AS Id;
END;
GO

-- =============================================================
-- Caja.sp_Caja_GetSesionesAbiertas  (para supervisores/admins)
-- =============================================================
IF OBJECT_ID('Caja.sp_Caja_GetSesionesAbiertas', 'P') IS NOT NULL
    DROP PROCEDURE Caja.sp_Caja_GetSesionesAbiertas;
GO

CREATE PROCEDURE Caja.sp_Caja_GetSesionesAbiertas
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        s.Id,
        s.UsuarioId,
        u.NombreUsuario              AS UsuarioNombre,
        s.BodegaId,
        ISNULL(b.Nombre, '')         AS BodegaNombre,
        s.TerminalPOSId,
        ISNULL(t.Nombre, '')         AS TerminalNombre,
        s.SucursalId,
        ISNULL(su.Nombre, '')        AS SucursalNombre,
        s.Estado,
        s.FechaApertura,
        s.FechaCierre,
        s.MontoApertura,
        ISNULL(s.TotalEfectivo, 0)      AS TotalEfectivo,
        ISNULL(s.TotalTarjeta, 0)       AS TotalTarjeta,
        ISNULL(s.TotalTransferencia, 0) AS TotalTransferencia,
        ISNULL(s.MontoDeclarado, 0)     AS MontoDeclarado,
        ISNULL(s.Diferencia, 0)         AS Diferencia,
        s.ObservacionCierre,
        s.Activo,
        s.FechaCreacion
    FROM Caja.SesionesCaja s
    INNER JOIN Seguridad.Usuarios   u  ON u.Id  = s.UsuarioId
    LEFT  JOIN Inventario.Bodegas   b  ON b.Id  = s.BodegaId
    LEFT  JOIN Ventas.TerminalPOS   t  ON t.Id  = s.TerminalPOSId
    LEFT  JOIN Ventas.Sucursales    su ON su.Id = s.SucursalId
    WHERE s.Estado = 'ABIERTA'
      AND s.Activo = 1
    ORDER BY s.FechaApertura DESC;
END;
GO

-- =============================================================
-- Caja.sp_Caja_GetHistorial
-- =============================================================
IF OBJECT_ID('Caja.sp_Caja_GetHistorial', 'P') IS NOT NULL
    DROP PROCEDURE Caja.sp_Caja_GetHistorial;
GO

CREATE PROCEDURE Caja.sp_Caja_GetHistorial
    @Desde     DATETIME,
    @Hasta     DATETIME,
    @UsuarioId INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        s.Id,
        s.UsuarioId,
        u.NombreUsuario              AS UsuarioNombre,
        s.BodegaId,
        ISNULL(b.Nombre, '')         AS BodegaNombre,
        s.TerminalPOSId,
        ISNULL(t.Nombre, '')         AS TerminalNombre,
        s.SucursalId,
        ISNULL(su.Nombre, '')        AS SucursalNombre,
        s.Estado,
        s.FechaApertura,
        s.FechaCierre,
        s.MontoApertura,
        ISNULL(s.TotalEfectivo, 0)      AS TotalEfectivo,
        ISNULL(s.TotalTarjeta, 0)       AS TotalTarjeta,
        ISNULL(s.TotalTransferencia, 0) AS TotalTransferencia,
        ISNULL(s.MontoDeclarado, 0)     AS MontoDeclarado,
        ISNULL(s.Diferencia, 0)         AS Diferencia,
        s.ObservacionCierre,
        s.Activo,
        s.FechaCreacion,
        ISNULL(s.TotalEfectivo,0) + ISNULL(s.TotalTarjeta,0) + ISNULL(s.TotalTransferencia,0) AS TotalVentas
    FROM Caja.SesionesCaja s
    INNER JOIN Seguridad.Usuarios   u  ON u.Id  = s.UsuarioId
    LEFT  JOIN Inventario.Bodegas   b  ON b.Id  = s.BodegaId
    LEFT  JOIN Ventas.TerminalPOS   t  ON t.Id  = s.TerminalPOSId
    LEFT  JOIN Ventas.Sucursales    su ON su.Id = s.SucursalId
    WHERE s.FechaApertura >= @Desde
      AND s.FechaApertura <  DATEADD(DAY, 1, @Hasta)
      AND (@UsuarioId IS NULL OR s.UsuarioId = @UsuarioId)
    ORDER BY s.FechaApertura DESC;
END;
GO
