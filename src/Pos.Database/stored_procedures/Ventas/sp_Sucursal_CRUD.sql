-- =============================================================
-- SPs CRUD: Ventas.Sucursales (Facturación Electrónica SRI)
-- =============================================================
USE Ventas;
GO

-- =============================================================
-- Ventas.sp_Sucursal_GetAll
-- No retorna CertificadoP12Base64 ni ClaveCertificado por seguridad.
-- Usar GetById para obtenerlos cuando se necesite firmar.
-- =============================================================
IF OBJECT_ID('Ventas.sp_Sucursal_GetAll', 'P') IS NOT NULL
    DROP PROCEDURE Ventas.sp_Sucursal_GetAll;
GO

CREATE PROCEDURE Ventas.sp_Sucursal_GetAll
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        s.Id,
        s.Nombre,
        s.RUC,
        s.RazonSocial,
        s.NombreComercial,
        s.Direccion,
        s.Telefono,
        s.CodigoEstablecimiento,
        s.PuntoEmision,
        s.TipoAmbiente,
        s.TipoEmision,
        CASE WHEN s.CertificadoP12Base64 IS NOT NULL AND s.CertificadoP12Base64 <> '' THEN 1 ELSE 0 END AS TieneCertificado,
        s.BodegaPrincipalId,
        ISNULL(b.Nombre, '') AS BodegaPrincipalNombre,
        s.EsPrincipal,
        s.Activo,
        s.FechaCreacion
    FROM Ventas.Sucursales s
    LEFT JOIN Inventario.Bodegas b ON b.Id = s.BodegaPrincipalId
    ORDER BY s.EsPrincipal DESC, s.Nombre ASC;
END;
GO

-- =============================================================
-- Ventas.sp_Sucursal_GetById
-- Retorna TODOS los campos incluyendo certificado (para firma).
-- =============================================================
IF OBJECT_ID('Ventas.sp_Sucursal_GetById', 'P') IS NOT NULL
    DROP PROCEDURE Ventas.sp_Sucursal_GetById;
GO

CREATE PROCEDURE Ventas.sp_Sucursal_GetById
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        s.Id, s.Nombre, s.RUC, s.RazonSocial, s.NombreComercial,
        s.Direccion, s.Telefono, s.CodigoEstablecimiento, s.PuntoEmision,
        s.TipoAmbiente, s.TipoEmision,
        s.CertificadoP12Base64, s.ClaveCertificado,
        CASE WHEN s.CertificadoP12Base64 IS NOT NULL AND s.CertificadoP12Base64 <> '' THEN 1 ELSE 0 END AS TieneCertificado,
        s.BodegaPrincipalId,
        ISNULL(b.Nombre, '') AS BodegaPrincipalNombre,
        s.EsPrincipal, s.Activo, s.FechaCreacion
    FROM Ventas.Sucursales s
    LEFT JOIN Inventario.Bodegas b ON b.Id = s.BodegaPrincipalId
    WHERE s.Id = @Id;
END;
GO

-- =============================================================
-- Ventas.sp_Sucursal_Insert
-- =============================================================
IF OBJECT_ID('Ventas.sp_Sucursal_Insert', 'P') IS NOT NULL
    DROP PROCEDURE Ventas.sp_Sucursal_Insert;
GO

CREATE PROCEDURE Ventas.sp_Sucursal_Insert
    @Nombre                NVARCHAR(100),
    @RUC                   NVARCHAR(13),
    @RazonSocial           NVARCHAR(300),
    @NombreComercial       NVARCHAR(300) = NULL,
    @Direccion             NVARCHAR(400),
    @Telefono              NVARCHAR(30)  = NULL,
    @CodigoEstablecimiento NVARCHAR(3),
    @PuntoEmision          NVARCHAR(3),
    @TipoAmbiente          TINYINT       = 1,
    @TipoEmision           TINYINT       = 1,
    @CertificadoP12Base64  NVARCHAR(MAX) = NULL,
    @ClaveCertificado      NVARCHAR(200) = NULL,
    @BodegaPrincipalId     INT           = NULL,
    @EsPrincipal           BIT           = 0
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM Ventas.Sucursales
               WHERE CodigoEstablecimiento = @CodigoEstablecimiento
                 AND PuntoEmision          = @PuntoEmision)
        THROW 50001, 'Ya existe una sucursal con ese código de establecimiento y punto de emisión.', 1;

    IF @EsPrincipal = 1
        UPDATE Ventas.Sucursales SET EsPrincipal = 0;

    INSERT INTO Ventas.Sucursales
        (Nombre, RUC, RazonSocial, NombreComercial, Direccion, Telefono,
         CodigoEstablecimiento, PuntoEmision, TipoAmbiente, TipoEmision,
         CertificadoP12Base64, ClaveCertificado, BodegaPrincipalId, EsPrincipal, Activo, FechaCreacion)
    VALUES
        (@Nombre, @RUC, @RazonSocial, @NombreComercial, @Direccion, @Telefono,
         @CodigoEstablecimiento, @PuntoEmision, @TipoAmbiente, @TipoEmision,
         @CertificadoP12Base64, @ClaveCertificado, @BodegaPrincipalId, @EsPrincipal, 1, GETDATE());

    SELECT SCOPE_IDENTITY() AS Id;
END;
GO

-- =============================================================
-- Ventas.sp_Sucursal_Update
-- =============================================================
IF OBJECT_ID('Ventas.sp_Sucursal_Update', 'P') IS NOT NULL
    DROP PROCEDURE Ventas.sp_Sucursal_Update;
GO

CREATE PROCEDURE Ventas.sp_Sucursal_Update
    @Id                    INT,
    @Nombre                NVARCHAR(100),
    @RUC                   NVARCHAR(13),
    @RazonSocial           NVARCHAR(300),
    @NombreComercial       NVARCHAR(300) = NULL,
    @Direccion             NVARCHAR(400),
    @Telefono              NVARCHAR(30)  = NULL,
    @CodigoEstablecimiento NVARCHAR(3),
    @PuntoEmision          NVARCHAR(3),
    @TipoAmbiente          TINYINT,
    @TipoEmision           TINYINT,
    @CertificadoP12Base64  NVARCHAR(MAX) = NULL,
    @ClaveCertificado      NVARCHAR(200) = NULL,
    @BodegaPrincipalId     INT           = NULL,
    @EsPrincipal           BIT,
    @Activo                BIT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM Ventas.Sucursales
               WHERE CodigoEstablecimiento = @CodigoEstablecimiento
                 AND PuntoEmision          = @PuntoEmision
                 AND Id                   <> @Id)
        THROW 50001, 'Ya existe otra sucursal con ese código de establecimiento y punto de emisión.', 1;

    IF @EsPrincipal = 1
        UPDATE Ventas.Sucursales SET EsPrincipal = 0 WHERE Id <> @Id;

    UPDATE Ventas.Sucursales
    SET Nombre                = @Nombre,
        RUC                   = @RUC,
        RazonSocial           = @RazonSocial,
        NombreComercial       = @NombreComercial,
        Direccion             = @Direccion,
        Telefono              = @Telefono,
        CodigoEstablecimiento = @CodigoEstablecimiento,
        PuntoEmision          = @PuntoEmision,
        TipoAmbiente          = @TipoAmbiente,
        TipoEmision           = @TipoEmision,
        CertificadoP12Base64  = CASE WHEN @CertificadoP12Base64 IS NOT NULL AND @CertificadoP12Base64 <> '' THEN @CertificadoP12Base64 ELSE CertificadoP12Base64 END,
        ClaveCertificado      = CASE WHEN @ClaveCertificado IS NOT NULL AND @ClaveCertificado <> '' THEN @ClaveCertificado ELSE ClaveCertificado END,
        BodegaPrincipalId     = @BodegaPrincipalId,
        EsPrincipal           = @EsPrincipal,
        Activo                = @Activo,
        FechaModificacion     = GETDATE()
    WHERE Id = @Id;
END;
GO

-- =============================================================
-- Ventas.sp_Sucursal_Delete  (soft-delete)
-- =============================================================
IF OBJECT_ID('Ventas.sp_Sucursal_Delete', 'P') IS NOT NULL
    DROP PROCEDURE Ventas.sp_Sucursal_Delete;
GO

CREATE PROCEDURE Ventas.sp_Sucursal_Delete
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM Ventas.Facturas WHERE SucursalId = @Id)
        THROW 50002, 'No se puede eliminar la sucursal porque tiene facturas asociadas.', 1;

    UPDATE Ventas.Sucursales SET Activo = 0, FechaModificacion = GETDATE() WHERE Id = @Id;
END;
GO

-- =============================================================
-- Ventas.sp_Factura_ActualizarSRI
-- Actualiza el estado de autorización SRI de una factura.
-- Llamar desde el proceso de envío al WS del SRI.
-- =============================================================
IF OBJECT_ID('Ventas.sp_Factura_ActualizarSRI', 'P') IS NOT NULL
    DROP PROCEDURE Ventas.sp_Factura_ActualizarSRI;
GO

CREATE PROCEDURE Ventas.sp_Factura_ActualizarSRI
    @FacturaId           INT,
    @ClaveAcceso         NVARCHAR(49),
    @NumeroAutorizacion  NVARCHAR(49)  = NULL,
    @FechaAutorizacion   DATETIME      = NULL,
    @EstadoSRI           NVARCHAR(20)  -- PENDIENTE | AUTORIZADA | RECHAZADA
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Ventas.Facturas
    SET ClaveAcceso        = @ClaveAcceso,
        NumeroAutorizacion = @NumeroAutorizacion,
        FechaAutorizacion  = @FechaAutorizacion,
        EstadoSRI          = @EstadoSRI
    WHERE Id = @FacturaId;
END;
GO
