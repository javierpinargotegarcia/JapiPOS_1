# 🏪 ANÁLISIS COMPLETO: PROCESO DE APERTURA DE CAJA, POS E INTEGRACIÓN

---

## 📋 TABLA DE CONTENIDOS
1. [Proceso de Apertura de Caja](#1-proceso-de-apertura-de-caja)
2. [Proceso de Punto de Venta (POS)](#2-proceso-de-punto-de-venta-pos)
3. [Integración Caja-Ventas](#3-integración-caja-ventas)
4. [Diagrama de Flujo General](#4-diagrama-de-flujo-general)

---

## 1. PROCESO DE APERTURA DE CAJA

### 1.1 Modelos de Datos (Domain)

#### **SesionCaja.cs** - Entidad principal
```csharp
public class SesionCaja : EntityBase
{
    public int       UsuarioId              { get; set; }  // Usuario que abre
    public string    UsuarioNombre          { get; set; }
    
    public int       BodegaId               { get; set; }  // Bodega donde opera
    public string?   BodegaNombre           { get; set; }

    public string    Estado                 { get; set; }  // ABIERTA | CERRADA
    
    public DateTime  FechaApertura          { get; set; }
    public DateTime? FechaCierre            { get; set; }

    public decimal   MontoApertura          { get; set; }  // $ inicial en caja
    public decimal   TotalEfectivo          { get; set; }  // Sum(Ventas EFECTIVO)
    public decimal   TotalTarjeta           { get; set; }  // Sum(Ventas TARJETA)
    public decimal   TotalTransferencia     { get; set; }  // Sum(Ventas TRANSFERENCIA)
    public decimal   MontoDeclarado         { get; set; }  // $ contado al cerrar
    public decimal   Diferencia             { get; set; }  // MontoDeclarado - NetoEfectivo
    public string?   ObservacionCierre      { get; set; }

    public List<MovimientoCaja> Movimientos { get; set; }  // Ventas, ingresos, egresos
}
```

#### **MovimientoCaja.cs** - Registro de operaciones
```csharp
public class MovimientoCaja
{
    public int      Id            { get; set; }
    public int      SesionCajaId  { get; set; }
    
    // Tipo: VENTA | INGRESO | EGRESO
    public string   Tipo          { get; set; }
    
    // Forma de pago: EFECTIVO | TARJETA | TRANSFERENCIA
    public string   FormaPago     { get; set; }
    
    public decimal  Monto         { get; set; }
    public string   Concepto      { get; set; }  // Descripción del movimiento
    
    public int?     FacturaId     { get; set; }  // Si es venta, referencia a factura
    public string?  FacturaNumero { get; set; }
    
    public int      UsuarioId     { get; set; }
    public DateTime FechaCreacion { get; set; }
}
```

---

### 1.2 Capa de Aplicación (Application)

#### **SesionCajaService.cs** - Lógica de negocio
```csharp
public class SesionCajaService : ServiceBase
{
    private readonly ISesionCajaRepository _repo;

    // Obtener sesión abierta del usuario actual
    public async Task<ServiceResult<SesionCaja?>> GetSesionActivaAsync(int usuarioId)
        => await ExecuteAsync(() => _repo.GetSesionActivaAsync(usuarioId));

    // ABRIR CAJA
    public async Task<ServiceResult<int>> AbrirAsync(int usuarioId, int bodegaId, decimal montoApertura)
    {
        return await ExecuteAsync(async () =>
        {
            if (usuarioId <= 0)
                throw new InvalidOperationException("Usuario no válido.");
            if (bodegaId <= 0)
                throw new InvalidOperationException("Debe seleccionar una bodega.");
            if (montoApertura < 0)
                throw new InvalidOperationException("El monto de apertura no puede ser negativo.");

            // Llamar al repositorio (que ejecuta sp_Caja_Abrir)
            return await _repo.AbrirAsync(usuarioId, bodegaId, montoApertura);
        });
    }

    // CERRAR CAJA
    public async Task<ServiceResult> CerrarAsync(int id, decimal montoDeclarado, string? observacion)
    {
        return await ExecuteAsync(async () =>
        {
            if (montoDeclarado < 0)
                throw new InvalidOperationException("El monto declarado no puede ser negativo.");
            
            // Llamar al repositorio (sp_Caja_Cerrar calcula diferencia)
            await _repo.CerrarAsync(id, montoDeclarado, observacion);
        });
    }

    // Obtener movimientos de una sesión
    public async Task<ServiceResult<List<MovimientoCaja>>> GetMovimientosAsync(int sesionCajaId)
        => await ExecuteAsync(() => _repo.GetMovimientosAsync(sesionCajaId));

    // Registrar movimiento manual (ingreso/egreso)
    public async Task<ServiceResult> InsertMovimientoAsync(MovimientoCaja m)
    {
        return await ExecuteAsync(async () =>
        {
            if (m.Monto <= 0)
                throw new InvalidOperationException("El monto debe ser mayor a cero.");
            if (string.IsNullOrWhiteSpace(m.Concepto))
                throw new InvalidOperationException("Debe indicar el concepto del movimiento.");
            
            await _repo.InsertMovimientoAsync(m);
        });
    }

    // Historial de sesiones (reportes)
    public async Task<ServiceResult<List<SesionCaja>>> GetHistorialAsync(
        DateTime desde, DateTime hasta, int? usuarioId = null)
        => await ExecuteAsync(() => _repo.GetHistorialAsync(desde, hasta, usuarioId));
}
```

---

### 1.3 Capa de Infraestructura (Infrastructure)

#### **SesionCajaRepository.cs** - Acceso a datos
```csharp
public class SesionCajaRepository : RepositoryBase, ISesionCajaRepository
{
    public SesionCajaRepository(IDbConnectionFactory connectionFactory) 
        : base(connectionFactory) { }

    // OBTENER SESIÓN ACTIVA
    public async Task<SesionCaja?> GetSesionActivaAsync(int usuarioId)
    {
        var p = new[] { new SqlParameter("@UsuarioId", usuarioId) };
        return await ExecuteReaderSingleAsync(
            "Caja.sp_Caja_GetSesionActiva",  // ← Stored Procedure
            MapSesion,                        // ← Mapeo de datos
            p
        );
    }

    // ABRIR CAJA
    public async Task<int> AbrirAsync(int usuarioId, int bodegaId, decimal montoApertura)
    {
        var p = new[]
        {
            new SqlParameter("@UsuarioId",     usuarioId),
            new SqlParameter("@BodegaId",      bodegaId),
            new SqlParameter("@MontoApertura", montoApertura)
        };
        
        // Retorna el ID de la nueva sesión
        var id = await ExecuteScalarAsync<int>("Caja.sp_Caja_Abrir", p);
        return id;
    }

    // CERRAR CAJA
    public async Task CerrarAsync(int id, decimal montoDeclarado, string? observacion)
    {
        var p = new[]
        {
            new SqlParameter("@Id",                id),
            new SqlParameter("@MontoDeclarado",    montoDeclarado),
            new SqlParameter("@ObservacionCierre", 
                (object?)observacion ?? DBNull.Value)
        };
        await ExecuteNonQueryAsync("Caja.sp_Caja_Cerrar", p);
    }

    // OBTENER MOVIMIENTOS
    public async Task<List<MovimientoCaja>> GetMovimientosAsync(int sesionCajaId)
    {
        var p = new[] { new SqlParameter("@SesionCajaId", sesionCajaId) };
        return await ExecuteReaderAsync(
            "Caja.sp_Caja_GetMovimientos",
            MapMovimiento,
            p
        );
    }

    // INSERTAR MOVIMIENTO MANUAL
    public async Task InsertMovimientoAsync(MovimientoCaja m)
    {
        var p = new[]
        {
            new SqlParameter("@SesionCajaId", m.SesionCajaId),
            new SqlParameter("@Tipo",         m.Tipo),           // INGRESO|EGRESO
            new SqlParameter("@FormaPago",    m.FormaPago),      // EFECTIVO|TARJETA
            new SqlParameter("@Monto",        m.Monto),
            new SqlParameter("@Concepto",     m.Concepto),
            new SqlParameter("@UsuarioId",    m.UsuarioId)
        };
        await ExecuteNonQueryAsync("Caja.sp_Caja_InsertMovimiento", p);
    }

    // Mapper
    private static SesionCaja MapSesion(SqlDataReader r) => new()
    {
        Id                  = GetInt(r, "Id"),
        UsuarioId           = GetInt(r, "UsuarioId"),
        UsuarioNombre       = GetString(r, "UsuarioNombre"),
        BodegaId            = GetInt(r, "BodegaId"),
        BodegaNombre        = GetStringNullable(r, "BodegaNombre"),
        Estado              = GetString(r, "Estado"),
        FechaApertura       = GetDateTime(r, "FechaApertura"),
        FechaCierre         = GetDateTimeNullable(r, "FechaCierre"),
        MontoApertura       = GetDecimal(r, "MontoApertura"),
        TotalEfectivo       = GetDecimal(r, "TotalEfectivo"),
        TotalTarjeta        = GetDecimal(r, "TotalTarjeta"),
        TotalTransferencia  = GetDecimal(r, "TotalTransferencia"),
        MontoDeclarado      = GetDecimal(r, "MontoDeclarado"),
        Diferencia          = GetDecimal(r, "Diferencia"),
        ObservacionCierre   = GetStringNullable(r, "ObservacionCierre"),
        Activo              = GetBool(r, "Activo"),
        FechaCreacion       = GetDateTime(r, "FechaCreacion")
    };
}
```

---

### 1.4 Stored Procedures (Database Layer)

#### **Caja.sp_Caja_Abrir** - Crear sesión
```sql
CREATE PROCEDURE Caja.sp_Caja_Abrir
    @UsuarioId     INT,
    @BodegaId      INT,
    @MontoApertura DECIMAL(18,4)
AS
BEGIN
    SET NOCOUNT ON;

    -- Validar que no haya sesión abierta
    IF EXISTS (
        SELECT 1 FROM Caja.SesionesCaja
        WHERE UsuarioId = @UsuarioId AND Estado = 'ABIERTA' AND Activo = 1
    )
        THROW 50030, 'El usuario ya tiene una sesión de caja abierta.', 1;

    -- Insertar nueva sesión
    INSERT INTO Caja.SesionesCaja
        (UsuarioId, BodegaId, Estado, FechaApertura, MontoApertura,
         TotalEfectivo, TotalTarjeta, TotalTransferencia, MontoDeclarado, Diferencia,
         Activo, FechaCreacion)
    VALUES
        (@UsuarioId, @BodegaId, 'ABIERTA', GETDATE(), @MontoApertura,
         0, 0, 0, 0, 0,
         1, GETDATE());

    -- Retornar el ID de la nueva sesión
    SELECT CAST(SCOPE_IDENTITY() AS INT) AS Id;
END;
```

**Estados iniciales:**
- `Estado = 'ABIERTA'`
- `TotalEfectivo, TotalTarjeta, TotalTransferencia = 0` (se van sumando)
- `MontoDeclarado, Diferencia = 0` (se calculan en cierre)

---

#### **Caja.sp_Caja_Cerrar** - Cierre y cálculo de diferencia
```sql
CREATE PROCEDURE Caja.sp_Caja_Cerrar
    @Id                INT,
    @MontoDeclarado    DECIMAL(18,4),  -- Lo que dice el vendedor que hay
    @ObservacionCierre NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @MontoApertura DECIMAL(18,4);
    DECLARE @Estado        NVARCHAR(15);

    -- Obtener estado actual
    SELECT @MontoApertura = MontoApertura, @Estado = Estado
    FROM Caja.SesionesCaja
    WHERE Id = @Id;

    IF @MontoApertura IS NULL
        THROW 50040, 'Sesión de caja no encontrada.', 1;

    IF @Estado <> 'ABIERTA'
        THROW 50041, 'La sesión de caja no está abierta.', 1;

    -- PASO 1: Calcular totales de VENTAS por forma de pago
    DECLARE @TotalEfectivo      DECIMAL(18,4);
    DECLARE @TotalTarjeta       DECIMAL(18,4);
    DECLARE @TotalTransferencia DECIMAL(18,4);

    -- Se suman solo los movimientos de tipo VENTA (no ingresos/egresos manuales)
    SELECT
        @TotalEfectivo      = ISNULL(SUM(CASE WHEN FormaPago = 'EFECTIVO'      AND Tipo = 'VENTA' THEN Monto ELSE 0 END), 0),
        @TotalTarjeta       = ISNULL(SUM(CASE WHEN FormaPago = 'TARJETA'       AND Tipo = 'VENTA' THEN Monto ELSE 0 END), 0),
        @TotalTransferencia = ISNULL(SUM(CASE WHEN FormaPago = 'TRANSFERENCIA' AND Tipo = 'VENTA' THEN Monto ELSE 0 END), 0)
    FROM Caja.MovimientosCaja
    WHERE SesionCajaId = @Id;

    -- PASO 2: Calcular ingresos/egresos manuales en EFECTIVO
    DECLARE @IngresosEfectivo DECIMAL(18,4);
    DECLARE @EgresosEfectivo  DECIMAL(18,4);

    SELECT
        @IngresosEfectivo = ISNULL(SUM(CASE WHEN Tipo = 'INGRESO' AND FormaPago = 'EFECTIVO' THEN Monto ELSE 0 END), 0),
        @EgresosEfectivo  = ISNULL(SUM(CASE WHEN Tipo = 'EGRESO'  AND FormaPago = 'EFECTIVO' THEN Monto ELSE 0 END), 0)
    FROM Caja.MovimientosCaja
    WHERE SesionCajaId = @Id;

    -- PASO 3: Calcular NetoEfectivo (lo que debe haber físicamente)
    DECLARE @NetoEfectivo DECIMAL(18,4);
    SET @NetoEfectivo = @MontoApertura + @TotalEfectivo + @IngresosEfectivo - @EgresosEfectivo;

    -- FÓRMULA: NetoEfectivo = Apertura + VentasEfectivo + IngresosEfectivo - EgresosEfectivo

    -- PASO 4: Calcular DIFERENCIA
    DECLARE @Diferencia DECIMAL(18,4);
    SET @Diferencia = @MontoDeclarado - @NetoEfectivo;
    -- Positiva: SOBRANTE
    -- Negativa: FALTANTE

    -- PASO 5: Actualizar sesión con estado CERRADA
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
```

**Campos clave:**
- `@NetoEfectivo`: Lo que *debería* haber en efectivo (cálculo esperado)
- `@MontoDeclarado`: Lo que el usuario cuenta (efectivo físico)
- `@Diferencia = @MontoDeclarado - @NetoEfectivo`
  - **> 0**: Sobrante (el usuario tiene más de lo esperado)
  - **< 0**: Faltante (el usuario tiene menos de lo esperado)
  - **= 0**: Caja cuadrada ✓

---

#### **Caja.sp_Caja_InsertMovimiento** - Registrar movimiento manual
```sql
CREATE PROCEDURE Caja.sp_Caja_InsertMovimiento
    @SesionCajaId INT,
    @Tipo         NVARCHAR(20),      -- INGRESO | EGRESO
    @FormaPago    NVARCHAR(20),      -- EFECTIVO | TARJETA | TRANSFERENCIA
    @Monto        DECIMAL(18,4),
    @Concepto     NVARCHAR(200),
    @UsuarioId    INT
AS
BEGIN
    SET NOCOUNT ON;

    -- Validar sesión abierta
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
```

---

### 1.5 Interfaz de Usuario (Blazor)

#### **GestionCaja.razor** - Componente principal
```razor
@page "/ventas/caja"
@using global::Inventario.Application.Services
@inject SesionCajaService CajaSvc
@inject BodegaService BodegaSvc
@inject Pos.Web.Core.SessionContext Session

<PageTitle>Gestión de Caja</PageTitle>

<!-- VER COMPONENTE COMPLETO... -->

@code {
    private SesionCaja?  _sesion;
    private List<MovimientoCaja> _movimientos = new();
    private List<Bodega> _bodegas = new();

    // Apertura
    private int     _bodegaApertura = 0;
    private decimal _montoApertura  = 0;

    // MÉTODO: ABRIR CAJA
    private async Task AbrirCaja()
    {
        _msg = string.Empty; 
        _error = false;

        if (_bodegaApertura <= 0) 
        { 
            _msg = "Seleccione una bodega."; 
            _error = true; 
            return; 
        }

        _procesando = true;
        
        // Llamar servicio de aplicación
        var r = await CajaSvc.AbrirAsync(
            Session.UsuarioId,      // Usuario actual
            _bodegaApertura,        // Bodega seleccionada
            _montoApertura          // Monto inicial
        );
        
        _procesando = false;

        if (r.IsSuccess) 
        { 
            _msg = "Caja abierta correctamente."; 
            await CargarSesion();            // Recargar datos
        }
        else 
        { 
            _msg = r.ErrorMessage; 
            _error = true; 
        }
    }

    // MÉTODO: REGISTRAR MOVIMIENTO MANUAL (INGRESO/EGRESO)
    private async Task RegistrarMovimiento()
    {
        _msg = string.Empty; 
        _error = false;

        // Validaciones básicas
        if (_mvMonto <= 0)                          
        { 
            _msg = "El monto debe ser mayor a cero."; 
            _error = true; 
            return; 
        }
        if (string.IsNullOrWhiteSpace(_mvConcepto)) 
        { 
            _msg = "Ingrese el concepto."; 
            _error = true; 
            return; 
        }
        if (_sesion == null) return;

        _procesando = true;

        // Crear objeto movimiento
        var mov = new MovimientoCaja
        {
            SesionCajaId = _sesion.Id,
            Tipo         = _mvTipo,              // INGRESO o EGRESO
            FormaPago    = _mvFormaPago,         // EFECTIVO, TARJETA, TRANSFERENCIA
            Monto        = _mvMonto,
            Concepto     = _mvConcepto,
            UsuarioId    = Session.UsuarioId
        };

        var r = await CajaSvc.InsertMovimientoAsync(mov);
        _procesando = false;

        if (r.IsSuccess)
        {
            _msg = "Movimiento registrado.";
            _mvMonto    = 0;                    // Limpiar formulario
            _mvConcepto = string.Empty;
            await CargarMovimientos();          // Recargar lista
        }
        else 
        { 
            _msg = r.ErrorMessage; 
            _error = true; 
        }
    }

    // MÉTODO: CERRAR CAJA
    private async Task CerrarCaja()
    {
        _msg = string.Empty; 
        _error = false;

        if (_montoCierre < 0) 
        { 
            _msg = "El monto declarado no puede ser negativo."; 
            _error = true; 
            return; 
        }
        
        if (_sesion == null) return;

        _procesando = true;

        // Llamar servicio
        var r = await CajaSvc.CerrarAsync(
            _sesion.Id,             // ID de la sesión a cerrar
            _montoCierre,           // Monto físico contado
            _obsCierre.Length > 0 ? _obsCierre : null  // Observación opcional
        );

        _procesando = false;

        if (r.IsSuccess)
        {
            _msg         = "Caja cerrada correctamente.";
            _sesion      = null;                // Limpiar sesión
            _movimientos = new();
            _montoCierre = 0;
            _obsCierre   = string.Empty;
        }
        else 
        { 
            _msg = r.ErrorMessage; 
            _error = true; 
        }
    }

    // CÁLCULO: Neto esperado en efectivo
    private decimal NetoEfectivo => _sesion == null ? 0
        : _sesion.MontoApertura                              // Apertura
          + TotalVentasEfectivo                              // + Ventas en efectivo
          + _movimientos.Where(m => m.Tipo == "INGRESO" 
                                    && m.FormaPago == "EFECTIVO")
                        .Sum(m => m.Monto)                   // + Ingresos efectivo
          - _movimientos.Where(m => m.Tipo == "EGRESO" 
                                    && m.FormaPago == "EFECTIVO")
                        .Sum(m => m.Monto);                  // - Egresos efectivo

    // Ventana de cierre: muestra comparación
    // Diferencia = @_montoCierre - NetoEfectivo
}
```

---

## 2. PROCESO DE PUNTO DE VENTA (POS)

### 2.1 Modelos de Facturación

#### **Factura.cs** - Entidad factura
```csharp
public class Factura : EntityBase
{
    // Identificación
    public string  NumeroFactura              { get; set; } = string.Empty;
    
    // Estados: PENDIENTE | EMITIDA | ANULADA
    public string  Estado                     { get; set; } = "EMITIDA";
    
    // Origen: DIRECTA | PEDIDO | POS
    public string  Origen                     { get; set; } = "POS";

    // Cliente
    public int     ClienteId                  { get; set; }
    public string  ClienteNombre              { get; set; } = string.Empty;
    public string  ClienteIdentificacion     { get; set; } = string.Empty;

    // Usuario y ubicación
    public int     UsuarioId                  { get; set; }
    public string  UsuarioNombre              { get; set; } = string.Empty;
    
    // CLAVE: Vinculación con sesión de caja (NULL si es venta directa)
    public int?    SesionCajaId               { get; set; }
    
    public int     BodegaId                   { get; set; }
    public string  BodegaNombre               { get; set; } = string.Empty;

    // Sucursal (para facturación electrónica SRI)
    public int?    SucursalId                 { get; set; }
    public string  SucursalNombre             { get; set; } = string.Empty;
    public string  SucursalRUC                { get; set; } = string.Empty;
    public string  SucursalRazonSocial        { get; set; } = string.Empty;

    // Datos SRI (electrónica)
    public string? ClaveAcceso                { get; set; }
    public string? NumeroAutorizacion         { get; set; }
    public DateTime? FechaAutorizacion        { get; set; }
    public string EstadoSRI                   { get; set; } = "NO_ENVIADA";

    // Fechas e importes
    public DateTime FechaEmision               { get; set; } = DateTime.Now;
    public decimal Subtotal                   { get; set; }
    public decimal TotalDescuento             { get; set; }
    public decimal TotalImpuesto              { get; set; }
    public decimal Total                      { get; set; }

    // Forma de pago: EFECTIVO | TARJETA | TRANSFERENCIA | MIXTO
    public string  FormaPago                  { get; set; } = "EFECTIVO";
    
    // Tipo pago: CONTADO | CREDITO
    public string  TipoPago                   { get; set; } = "CONTADO";
    
    public int     DiasCredito                { get; set; }
    public decimal MontoPagado                { get; set; }
    public decimal Cambio                     { get; set; }
    public string? Observacion                { get; set; }

    // Detalle de líneas
    public List<DetalleFactura> Detalle { get; set; } = new();
    public List<Pago>           Pagos   { get; set; } = new();
}
```

#### **DetalleFactura.cs** - Líneas de factura
```csharp
public class DetalleFactura
{
    public int     Id                   { get; set; }
    public int     FacturaId            { get; set; }
    public int     ProductoId           { get; set; }
    public string  ProductoCodigo       { get; set; } = string.Empty;
    public string  ProductoNombre       { get; set; } = string.Empty;
    
    public decimal Cantidad             { get; set; }
    public decimal PrecioUnitario       { get; set; }
    public decimal CostoUnitario        { get; set; }
    
    public decimal PorcentajeDescuento  { get; set; }
    public decimal ValorDescuento       { get; set; }
    
    public decimal PorcentajeImpuesto   { get; set; }
    public decimal ValorImpuesto        { get; set; }
    
    public decimal Subtotal             { get; set; }
    public decimal Total                { get; set; }

    // Utilidad bruta por línea
    public decimal UtilidadBruta => (PrecioUnitario - CostoUnitario) * Cantidad;
}
```

---

### 2.2 Servicio de Facturación

#### **FacturaService.cs**
```csharp
public class FacturaService : ServiceBase
{
    private readonly IFacturaRepository _repo;

    public FacturaService(IFacturaRepository repo) => _repo = repo;

    // Obtener facturas en rango de fechas
    public async Task<ServiceResult<List<Factura>>> GetAllAsync(
        DateTime desde, DateTime hasta, string? origen = null, int? clienteId = null)
        => await ExecuteAsync(() => _repo.GetAllAsync(desde, hasta, origen, clienteId));

    // Obtener una factura
    public async Task<ServiceResult<Factura?>> GetByIdAsync(int id)
        => await ExecuteAsync(() => _repo.GetByIdAsync(id));

    // Obtener detalle de una factura
    public async Task<ServiceResult<List<DetalleFactura>>> GetDetalleAsync(int facturaId)
        => await ExecuteAsync(() => _repo.GetDetalleAsync(facturaId));

    // ⭐ INSERTAR FACTURA (POS)
    public async Task<ServiceResult<(int Id, string Numero)>> InsertAsync(Factura f)
    {
        return await ExecuteAsync(async () =>
        {
            // Validaciones
            if (f.ClienteId <= 0)
                throw new InvalidOperationException("Debe seleccionar un cliente.");
            if (f.BodegaId <= 0)
                throw new InvalidOperationException("Debe seleccionar una bodega.");
            if (f.Detalle == null || f.Detalle.Count == 0)
                throw new InvalidOperationException("Debe agregar al menos un producto al detalle.");
            if (f.Detalle.Any(d => d.Cantidad <= 0))
                throw new InvalidOperationException("Todas las cantidades deben ser mayores a cero.");
            if (f.Detalle.Any(d => d.PrecioUnitario <= 0))
                throw new InvalidOperationException("Todos los precios deben ser mayores a cero.");
            if (f.MontoPagado < 0)
                throw new InvalidOperationException("El monto pagado no puede ser negativo.");

            // Llamar repositorio → sp_Factura_Insert
            return await _repo.InsertAsync(f);
        });
    }

    // Anular factura (y revertir kardex)
    public async Task<ServiceResult> AnularAsync(int id, int usuarioId, string motivo)
    {
        return await ExecuteAsync(async () =>
        {
            if (string.IsNullOrWhiteSpace(motivo))
                throw new InvalidOperationException("Debe indicar el motivo de anulación.");
            await _repo.AnularAsync(id, usuarioId, motivo);
        });
    }
}
```

---

### 2.3 Repositorio de Facturas

#### **FacturaRepository.cs** - Método InsertAsync
```csharp
public async Task<(int Id, string Numero)> InsertAsync(Factura f)
{
    // Serializar detalle a JSON
    var detalleItems = f.Detalle.Select(d => new
    {
        d.ProductoId,
        d.Cantidad,
        d.PrecioUnitario,
        d.CostoUnitario,
        d.PorcentajeDescuento,
        d.PorcentajeImpuesto
    });
    var detalleJson = JsonSerializer.Serialize(detalleItems);

    // Parámetros para sp_Factura_Insert
    var p = new[]
    {
        new SqlParameter("@ClienteId",    f.ClienteId),
        new SqlParameter("@UsuarioId",    f.UsuarioId),
        new SqlParameter("@BodegaId",     f.BodegaId),
        
        // CLAVE: Pasar SesionCajaId (NULL si es venta directa)
        new SqlParameter("@SesionCajaId", (object?)f.SesionCajaId ?? DBNull.Value),
        
        new SqlParameter("@SucursalId",   (object?)f.SucursalId   ?? DBNull.Value),
        new SqlParameter("@Origen",       f.Origen),
        new SqlParameter("@TipoPago",     f.TipoPago),
        new SqlParameter("@DiasCredito",  f.DiasCredito),
        new SqlParameter("@FormaPago",    f.FormaPago),
        new SqlParameter("@MontoPagado",  f.MontoPagado),
        new SqlParameter("@Observacion",  (object?)f.Observacion ?? DBNull.Value),
        new SqlParameter("@Detalle",      detalleJson)  // JSON con líneas
    };

    var result = await ExecuteReaderSingleAsync(
        "Ventas.sp_Factura_Insert",
        r => (
            Id:     GetInt(r, "Id"),
            Numero: GetString(r, "Numero")
        ),
        p
    );

    return result;
}
```

---

### 2.4 Stored Procedure de Inserción

#### **Ventas.sp_Factura_Insert** - Lógica completa de venta
```sql
CREATE PROCEDURE Ventas.sp_Factura_Insert
    @ClienteId    INT,
    @UsuarioId    INT,
    @BodegaId     INT            = NULL,
    @SesionCajaId INT            = NULL,      -- ← CLAVE
    @SucursalId   INT            = NULL,
    @Origen       NVARCHAR(10),
    @TipoPago     NVARCHAR(10),
    @DiasCredito  INT            = 0,
    @FormaPago    NVARCHAR(15),
    @MontoPagado  DECIMAL(18,4),
    @Observacion  NVARCHAR(500)  = NULL,
    @Detalle      NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Id             INT;
    DECLARE @NumeroFactura  NVARCHAR(20);
    DECLARE @FechaEmision   DATETIME2 = GETDATE();
    DECLARE @BodegaEfectiva INT = @BodegaId;

    DECLARE @Subtotal       DECIMAL(18,4) = 0;
    DECLARE @TotalDescuento DECIMAL(18,4) = 0;
    DECLARE @TotalImpuesto  DECIMAL(18,4) = 0;
    DECLARE @Total          DECIMAL(18,4) = 0;
    DECLARE @Cambio         DECIMAL(18,4) = 0;

    BEGIN TRY
        BEGIN TRANSACTION;

        -- PASO 0: Derivar bodega desde sucursal si es necesario
        IF @SucursalId IS NOT NULL AND (@BodegaEfectiva IS NULL OR @BodegaEfectiva = 0)
        BEGIN
            SELECT @BodegaEfectiva = BodegaPrincipalId
            FROM Ventas.Sucursales WHERE Id = @SucursalId;
        END;

        IF @BodegaEfectiva IS NULL OR @BodegaEfectiva = 0
            THROW 50003, 'No se pudo determinar la bodega.', 1;

        -- PASO 1: Generar número correlativo de factura
        DECLARE @Secuencia      INT;
        DECLARE @CodigoEstab    NVARCHAR(3) = '001';
        DECLARE @CodPuntoEmis   NVARCHAR(3) = '001';

        IF @SucursalId IS NOT NULL
        BEGIN
            SELECT @CodigoEstab  = CodigoEstablecimiento,
                   @CodPuntoEmis = PuntoEmision
            FROM   Ventas.Sucursales WHERE Id = @SucursalId;

            -- Secuencial: 001-001-000000001
            SELECT @Secuencia = ISNULL(MAX(
                TRY_CAST(SUBSTRING(NumeroFactura, 9, LEN(NumeroFactura)) AS BIGINT)
            ), 0) + 1
            FROM Ventas.Facturas
            WHERE SucursalId = @SucursalId;

            SET @NumeroFactura = @CodigoEstab + '-' + @CodPuntoEmis + '-'
                               + RIGHT('000000000' + CAST(@Secuencia AS NVARCHAR(9)), 9);
        END
        ELSE
        BEGIN
            -- Formato alternativo: FAC-00001
            SELECT @Secuencia = ISNULL(MAX(
                CAST(SUBSTRING(NumeroFactura, 5, LEN(NumeroFactura)) AS INT)
            ), 0) + 1
            FROM   Ventas.Facturas WHERE SucursalId IS NULL;
            SET @NumeroFactura = 'FAC-' + RIGHT('00000' + CAST(@Secuencia AS NVARCHAR(10)), 5);
        END

        -- PASO 2: Insertar cabecera de factura (estado EMITIDA, totales en 0)
        INSERT INTO Ventas.Facturas
            (NumeroFactura, Estado, ClienteId, UsuarioId, SesionCajaId, 
             BodegaId, SucursalId, Origen, TipoPago, DiasCredito,
             FechaEmision, FormaPago, MontoPagado, Observacion,
             Subtotal, TotalDescuento, TotalImpuesto, Total, Cambio,
             Activo, FechaCreacion)
        VALUES
            (@NumeroFactura, 'EMITIDA', @ClienteId, @UsuarioId, @SesionCajaId,
             @BodegaEfectiva, @SucursalId, @Origen, @TipoPago, @DiasCredito,
             @FechaEmision, @FormaPago, @MontoPagado, @Observacion,
             0, 0, 0, 0, 0,
             1, GETDATE());

        SET @Id = SCOPE_IDENTITY();

        -- PASO 3: Parsear JSON e insertar líneas de detalle
        SELECT
            CAST(j.ProductoId          AS INT)          AS ProductoId,
            CAST(j.Cantidad            AS DECIMAL(18,4)) AS Cantidad,
            CAST(j.PrecioUnitario      AS DECIMAL(18,4)) AS PrecioUnitario,
            CAST(j.CostoUnitario       AS DECIMAL(18,4)) AS CostoUnitario,
            CAST(j.PorcentajeDescuento AS DECIMAL(5,2))  AS PorcentajeDescuento,
            CAST(j.PorcentajeImpuesto  AS DECIMAL(5,2))  AS PorcentajeImpuesto,
            p.Codigo AS ProductoCodigo,
            p.Nombre AS ProductoNombre
        INTO #Detalle
        FROM OPENJSON(@Detalle) WITH (
            ProductoId          INT            '$.ProductoId',
            Cantidad            DECIMAL(18,4)  '$.Cantidad',
            PrecioUnitario      DECIMAL(18,4)  '$.PrecioUnitario',
            CostoUnitario       DECIMAL(18,4)  '$.CostoUnitario',
            PorcentajeDescuento DECIMAL(5,2)   '$.PorcentajeDescuento',
            PorcentajeImpuesto  DECIMAL(5,2)   '$.PorcentajeImpuesto'
        ) j
        INNER JOIN Inventario.Productos p ON p.Id = j.ProductoId;

        -- Procesar cada línea
        DECLARE @CurProductoId         INT;
        DECLARE @CurCantidad           DECIMAL(18,4);
        DECLARE @CurPrecioUnitario     DECIMAL(18,4);
        DECLARE @CurCostoUnitario      DECIMAL(18,4);
        DECLARE @CurPorcentajeDesc     DECIMAL(5,2);
        DECLARE @CurPorcentajeImp      DECIMAL(5,2);
        DECLARE @CurProductoCodigo     NVARCHAR(50);
        DECLARE @CurProductoNombre     NVARCHAR(150);

        DECLARE @CurValorDescuento     DECIMAL(18,4);
        DECLARE @CurSubtotal           DECIMAL(18,4);
        DECLARE @CurValorImpuesto      DECIMAL(18,4);
        DECLARE @CurTotal              DECIMAL(18,4);

        DECLARE cur CURSOR LOCAL FAST_FORWARD FOR
            SELECT ProductoId, Cantidad, PrecioUnitario, CostoUnitario,
                   PorcentajeDescuento, PorcentajeImpuesto, ProductoCodigo, ProductoNombre
            FROM #Detalle;

        OPEN cur;
        FETCH NEXT FROM cur INTO
            @CurProductoId, @CurCantidad, @CurPrecioUnitario, @CurCostoUnitario,
            @CurPorcentajeDesc, @CurPorcentajeImp, @CurProductoCodigo, @CurProductoNombre;

        -- Procesar cada línea
        WHILE @@FETCH_STATUS = 0
        BEGIN
            -- Cálculos
            SET @CurValorDescuento  = ROUND(@CurPrecioUnitario * @CurCantidad * @CurPorcentajeDesc / 100, 4);
            SET @CurSubtotal        = ROUND(@CurPrecioUnitario * @CurCantidad - @CurValorDescuento, 4);
            SET @CurValorImpuesto   = ROUND(@CurSubtotal * @CurPorcentajeImp / 100, 4);
            SET @CurTotal           = @CurSubtotal + @CurValorImpuesto;

            -- Insertar línea en DetallesFactura
            INSERT INTO Ventas.DetallesFactura
                (FacturaId, ProductoId, ProductoCodigo, ProductoNombre,
                 Cantidad, PrecioUnitario, CostoUnitario,
                 PorcentajeDescuento, ValorDescuento,
                 PorcentajeImpuesto, ValorImpuesto,
                 Subtotal, Total)
            VALUES
                (@Id, @CurProductoId, @CurProductoCodigo, @CurProductoNombre,
                 @CurCantidad, @CurPrecioUnitario, @CurCostoUnitario,
                 @CurPorcentajeDesc, @CurValorDescuento,
                 @CurPorcentajeImp, @CurValorImpuesto,
                 @CurSubtotal, @CurTotal);

            -- Acumular totales
            SET @Subtotal       = @Subtotal       + @CurSubtotal;
            SET @TotalDescuento = @TotalDescuento + @CurValorDescuento;
            SET @TotalImpuesto  = @TotalImpuesto  + @CurValorImpuesto;
            SET @Total          = @Total          + @CurTotal;

            -- ⭐ REGISTRAR EN KARDEX: SAL VENTA (descuenta stock)
            EXEC Inventario.sp_Kardex_Registrar
                @ProductoId          = @CurProductoId,
                @BodegaId            = @BodegaEfectiva,
                @TipoMovimiento      = 'SAL',           -- SALIDA
                @Cantidad            = @CurCantidad,
                @CostoUnitario       = @CurCostoUnitario,
                @Observacion         = @NumeroFactura,
                @DocumentoReferencia = @NumeroFactura,
                @Concepto            = 'VENTA',
                @AfectaCosto         = 0,
                @UsuarioId           = @UsuarioId;

            FETCH NEXT FROM cur INTO
                @CurProductoId, @CurCantidad, @CurPrecioUnitario, @CurCostoUnitario,
                @CurPorcentajeDesc, @CurPorcentajeImp, @CurProductoCodigo, @CurProductoNombre;
        END;

        CLOSE cur;
        DEALLOCATE cur;
        DROP TABLE #Detalle;

        -- PASO 4: Calcular cambio
        SET @Cambio = CASE WHEN @MontoPagado > @Total THEN @MontoPagado - @Total ELSE 0 END;

        -- PASO 5: Actualizar totales en cabecera
        UPDATE Ventas.Facturas
        SET Subtotal       = @Subtotal,
            TotalDescuento = @TotalDescuento,
            TotalImpuesto  = @TotalImpuesto,
            Total          = @Total,
            Cambio         = @Cambio
        WHERE Id = @Id;

        -- ⭐ PASO 6: Si hay sesión de caja, registrar movimiento automáticamente
        IF @SesionCajaId IS NOT NULL
        BEGIN
            INSERT INTO Caja.MovimientosCaja
                (SesionCajaId, Tipo, FormaPago, Monto, Concepto, FacturaId, UsuarioId, FechaCreacion)
            VALUES
                (@SesionCajaId, 'VENTA', @FormaPago, @Total,
                 'Venta ' + @NumeroFactura, @Id, @UsuarioId, GETDATE());
        END;

        -- PASO 7: Si es crédito, actualizar saldo deudor del cliente
        IF @TipoPago = 'CREDITO'
        BEGIN
            UPDATE Clientes.Clientes
            SET SaldoDeudor = ISNULL(SaldoDeudor, 0) + @Total
            WHERE Id = @ClienteId;
        END;

        COMMIT TRANSACTION;

        -- Retornar resultado
        SELECT @Id AS Id, @NumeroFactura AS Numero;

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        IF OBJECT_ID('tempdb..#Detalle') IS NOT NULL DROP TABLE #Detalle;
        THROW;
    END CATCH;
END;
```

**Pasos clave del SP:**
1. Genera número correlativo de factura
2. Inserta cabecera (Estado = EMITIDA)
3. Procesa cada línea del detalle (JSON parsing)
4. **Registra kardex (SAL VENTA)** ← Descuenta stock automáticamente
5. Calcula cambio
6. Actualiza totales en cabecera
7. **Si @SesionCajaId ≠ NULL: registra movimiento en Caja.MovimientosCaja** ← Vinculación automática
8. Si es crédito: actualiza saldo deudor del cliente

---

### 2.5 Componente POS (Blazor)

#### **POS.razor** - Interface de punto de venta
```razor
@page "/ventas/pos"
@using global::Ventas.Application.Services
@inject FacturaService FacturaSvc
@inject ProductoService ProductoSvc
@inject BodegaService BodegaSvc
@inject SesionCajaService CajaSvc
@inject ClienteService ClienteSvc

<PageTitle>Punto de Venta</PageTitle>

<!-- Verificar sesión abierta -->
@if (_sesion == null)
{
    <div class="card" style="padding:48px;text-align:center">
        <div style="font-size:20px;font-weight:600;margin-bottom:8px">
            No hay caja abierta
        </div>
        <a href="/ventas/caja" class="btn btn-primary">Abrir Caja</a>
    </div>
}
else
{
    <!-- POS activo -->
    <div style="display:grid;grid-template-columns:60% 40%;gap:16px">
        
        <!-- COLUMNA IZQUIERDA: Selección de productos + carrito -->
        <div>
            <!-- Búsqueda de cliente -->
            <div class="card mb-2">
                <label>Cliente</label>
                <input class="form-control" placeholder="Buscar cliente..."
                       @bind="_busquedaCliente" @oninput="BuscarCliente" />
                @if (_clienteSeleccionado != null)
                {
                    <small class="text-success">✔ @_clienteSeleccionado.NombreCompleto</small>
                }
            </div>

            <!-- Búsqueda de producto -->
            <div class="card mb-2">
                <label>Buscar producto</label>
                <input class="form-control" placeholder="Código o nombre..."
                       @bind="_busquedaProd" @oninput="BuscarProducto"
                       @onkeydown="OnBusquedaKeyDown" />
                @if (_productosBusq.Count > 0)
                {
                    <ul class="list-group mt-1">
                        @foreach (var p in _productosBusq)
                        {
                            <li class="list-group-item" style="cursor:pointer"
                                @onclick="() => AgregarProducto(p)">
                                <strong>@p.Codigo</strong> — @p.Nombre
                                <span class="badge">Stock: @p.StockActual</span>
                            </li>
                        }
                    </ul>
                }
            </div>

            <!-- Carrito de compras -->
            <div class="card">
                <div class="card-header"><strong>Carrito (@_carrito.Count)</strong></div>
                <table>
                    <thead>
                        <tr>
                            <th>Producto</th>
                            <th style="width:80px">Cant.</th>
                            <th style="width:100px">Precio</th>
                            <th style="width:100px">Total</th>
                            <th style="width:40px"></th>
                        </tr>
                    </thead>
                    <tbody>
                        @foreach (var d in _carrito)
                        {
                            <tr>
                                <td>@d.ProductoNombre</td>
                                <td><input type="number" value="@d.Cantidad" 
                                           @onchange="e => ActualizarCantidad(d, e)" 
                                           style="width:60px" /></td>
                                <td style="text-align:right">$@d.PrecioUnitario.ToString("N2")</td>
                                <td style="text-align:right;font-weight:600">
                                    $@(d.Cantidad * d.PrecioUnitario).ToString("N2")
                                </td>
                                <td><button class="btn btn-sm btn-danger" 
                                           @onclick="() => EliminarDelCarrito(d)">✕</button></td>
                            </tr>
                        }
                    </tbody>
                </table>
            </div>
        </div>

        <!-- COLUMNA DERECHA: Resumen y pago -->
        <div>
            <div class="card">
                <div class="card-header"><strong>Resumen de Venta</strong></div>
                <div style="padding:16px">
                    <div style="display:flex;justify-content:space-between;margin-bottom:8px">
                        <span>Subtotal:</span>
                        <strong>$@_carrito.Sum(d => d.Cantidad * d.PrecioUnitario).ToString("N2")</strong>
                    </div>
                    <div style="display:flex;justify-content:space-between;margin-bottom:8px">
                        <span>Impuesto:</span>
                        <strong>$@_carrito.Sum(d => d.Cantidad * d.PrecioUnitario * d.PorcentajeImpuesto / 100).ToString("N2")</strong>
                    </div>
                    <div style="border-top:1px solid var(--border);padding-top:8px;display:flex;justify-content:space-between;font-size:18px;font-weight:700">
                        <span>TOTAL:</span>
                        <span>$@_totalVenta.ToString("N2")</span>
                    </div>
                </div>

                <!-- Forma de pago -->
                <div style="padding:0 16px 16px">
                    <label>Forma de Pago</label>
                    <select class="form-control" @bind="_formaPago">
                        <option value="EFECTIVO">EFECTIVO</option>
                        <option value="TARJETA">TARJETA</option>
                        <option value="TRANSFERENCIA">TRANSFERENCIA</option>
                    </select>
                </div>

                <!-- Monto pagado / Cambio -->
                @if (_formaPago == "EFECTIVO")
                {
                    <div style="padding:0 16px 16px">
                        <label>Monto a cobrar</label>
                        <input type="number" class="form-control" @bind="_montoPagado" 
                               min="0" step="0.01" @oninput="StateHasChanged" />
                        
                        @if (_montoPagado > 0 && _montoPagado > _totalVenta)
                        {
                            var cambio = _montoPagado - _totalVenta;
                            <div style="margin-top:8px;background:rgba(40,167,69,0.1);border:1px solid var(--success);border-radius:8px;padding:12px">
                                <div style="font-size:11px;color:var(--text-muted)">CAMBIO</div>
                                <div style="font-size:18px;font-weight:700;color:var(--success)">
                                    $@cambio.ToString("N2")
                                </div>
                            </div>
                        }
                    </div>
                }

                <!-- Botón finalizar -->
                <div style="padding:0 16px 16px">
                    <button class="btn btn-primary" style="width:100%" 
                            @onclick="FinalizarVenta" disabled="@(_carrito.Count == 0 || _procesando)">
                        @(_procesando ? "Procesando..." : "Finalizar Venta")
                    </button>
                </div>
            </div>
        </div>
    </div>
}

@code {
    private SesionCaja? _sesion;
    private Cliente? _clienteSeleccionado;
    private List<DetalleFactura> _carrito = new();

    private string _formaPago = "EFECTIVO";
    private decimal _montoPagado;

    protected override async Task OnInitializedAsync()
    {
        // Obtener sesión abierta
        var r = await CajaSvc.GetSesionActivaAsync(Session.UsuarioId);
        if (r.IsSuccess)
            _sesion = r.Data;
    }

    private decimal _totalVenta => _carrito.Sum(d => 
        d.Cantidad * d.PrecioUnitario * (1 + d.PorcentajeImpuesto / 100));

    private async Task FinalizarVenta()
    {
        if (_carrito.Count == 0 || _clienteSeleccionado == null)
            return;

        _procesando = true;

        // Crear factura
        var factura = new Factura
        {
            ClienteId      = _clienteSeleccionado.Id,
            UsuarioId      = Session.UsuarioId,
            BodegaId       = _sesion!.BodegaId,
            SesionCajaId   = _sesion.Id,              // ← VINCULACIÓN CON CAJA
            Origen         = "POS",
            FormaPago      = _formaPago,
            MontoPagado    = _montoPagado > 0 ? _montoPagado : _totalVenta,
            Detalle        = _carrito
        };

        var r = await FacturaSvc.InsertAsync(factura);
        _procesando = false;

        if (r.IsSuccess)
        {
            _msg = $"✔ Factura {r.Data.Numero} emitida. Total: ${_totalVenta:N2}";
            
            // Limpiar carrito
            _carrito.Clear();
            _montoPagado = 0;
            _clienteSeleccionado = null;
            
            // Recargar sesión para ver movimiento refrescado
            var r2 = await CajaSvc.GetSesionActivaAsync(Session.UsuarioId);
            if (r2.IsSuccess)
                _sesion = r2.Data;

            await Task.Delay(2000);
        }
        else
        {
            _msg = $"❌ Error: {r.ErrorMessage}";
        }
    }
}
```

---

## 3. INTEGRACIÓN CAJA-VENTAS

### 3.1 Flujo de Integración Automática

```
VENDEDOR ABRE CAJA
        ↓
    sp_Caja_Abrir
        ↓
    SesionCaja.Id = 1 (ABIERTA)
        ↓
        
VENDEDOR REGISTRA VENTA EN POS
        ↓
    FacturaSvc.InsertAsync(factura)
        ↓
    factura.SesionCajaId = 1  ← VINCULACIÓN
        ↓
    sp_Factura_Insert
        ├─ Inserta Factura
        ├─ Inserta DetallesFactura
        ├─ LLAMA sp_Kardex_Registrar (descuenta stock)
        └─ IF @SesionCajaId IS NOT NULL:
           INSERT INTO Caja.MovimientosCaja
               (SesionCajaId=1, Tipo='VENTA', FormaPago='EFECTIVO', 
                Monto=Total, FacturaId=NumFactura)
        ↓
MovimientoCaja creado automáticamente
        ↓
        
VENDEDOR VE EN GESTIÓN CAJA
        ├─ La venta aparece como movimiento tipo VENTA
        ├─ Se suma a TotalEfectivo automáticamente
        └─ Se recalcula NetoEfectivo
        ↓
        
VENDEDOR CIERRA CAJA
        ↓
    sp_Caja_Cerrar
        ├─ Suma todos los MovimientosCaja con Tipo='VENTA'
        ├─ Suma ingresos/egresos manuales por forma de pago
        ├─ Calcula NetoEfectivo = Apertura + VentasEfectivo + Ingresos - Egresos
        ├─ Diferencia = MontoDeclarado - NetoEfectivo
        └─ Estado = CERRADA
```

---

### 3.2 Cálculo de NetoEfectivo (Fórmula)

```
NetoEfectivo = MontoApertura + VentasEfectivo + IngresosEfectivo - EgresosEfectivo

Donde:
  MontoApertura   = Lo que se abrió (ej: $100)
  VentasEfectivo  = SUM(MovimientosCaja.Monto WHERE Tipo='VENTA' AND FormaPago='EFECTIVO')
  IngresosEfectivo = SUM(MovimientosCaja.Monto WHERE Tipo='INGRESO' AND FormaPago='EFECTIVO')
  EgresosEfectivo = SUM(MovimientosCaja.Monto WHERE Tipo='EGRESO' AND FormaPago='EFECTIVO')

Ejemplo:
  Apertura:              $   100.00
  + Ventas (efectivo):   $ 1,250.00
  + Ingresos (efectivo): $    50.00
  - Egresos (efectivo):  $   (25.00)
  ─────────────────────────────────
  = NetoEfectivo:        $ 1,375.00  (lo que DEBE haber físicamente)

Después el vendedor cuenta el dinero y dice:
  MontoDeclarado:        $ 1,375.50
  - NetoEfectivo:        $ 1,375.00
  ─────────────────────────────────
  = Diferencia:          $     0.50  (SOBRANTE ✓)
```

---

### 3.3 Registro de Transacciones en la Caja

```sql
-- Cuando se registra una venta POS:
INSERT INTO Caja.MovimientosCaja
    (SesionCajaId, Tipo, FormaPago, Monto, Concepto, FacturaId, UsuarioId, FechaCreacion)
VALUES
    (1, 'VENTA', 'EFECTIVO', 245.50, 'Venta FAC-001', 42, 5, GETDATE());

-- Cuando se registra ingreso manual:
INSERT INTO Caja.MovimientosCaja
    (SesionCajaId, Tipo, FormaPago, Monto, Concepto, FacturaId, UsuarioId, FechaCreacion)
VALUES
    (1, 'INGRESO', 'EFECTIVO', 50.00, 'Cambio billete roto', NULL, 5, GETDATE());

-- Cuando se registra egreso manual:
INSERT INTO Caja.MovimientosCaja
    (SesionCajaId, Tipo, FormaPago, Monto, Concepto, FacturaId, UsuarioId, FechaCreacion)
VALUES
    (1, 'EGRESO', 'EFECTIVO', 25.00, 'Pago encomienda', NULL, 5, GETDATE());
```

**Resultado en la vista de GestionCaja.razor:**
```
MOVIMIENTOS
───────────────────────────────────────────────────────────────
Hora    │ Tipo    │ Forma Pago  │ Concepto              │ Monto
───────────────────────────────────────────────────────────────
10:25   │ VENTA   │ EFECTIVO    │ Venta FAC-001         │ $245.50
10:30   │ VENTA   │ EFECTIVO    │ Venta FAC-002         │ $189.75
10:45   │ INGRESO │ EFECTIVO    │ Cambio billete roto   │ $50.00
11:00   │ VENTA   │ TARJETA     │ Venta FAC-003         │ $310.25
11:15   │ EGRESO  │ EFECTIVO    │ Pago encomienda       │ $25.00

RESUMEN DE CAJA
┌─────────────────────────┬──────────────┐
│ Ventas Efectivo         │ $  435.25    │
│ Ventas Tarjeta          │ $  310.25    │
│ Ventas Transferencia    │ $    0.00    │
│ + Ingresos (efectivo)   │ $   50.00    │
│ - Egresos (efectivo)    │ $  (25.00)   │
├─────────────────────────┼──────────────┤
│ NETO EN EFECTIVO        │ $ 1,375.00   │  ← Fórmula automática
└─────────────────────────┴──────────────┘
```

---

### 3.4 Impacto en Stock (Automático)

Cuando se registra una venta en POS:

```sql
-- sp_Factura_Insert llama automáticamente:
EXEC Inventario.sp_Kardex_Registrar
    @ProductoId          = 5,              -- Ej: Coca-Cola
    @BodegaId            = 2,              -- Bodega donde se vendió
    @TipoMovimiento      = 'SAL',          -- SALIDA
    @Cantidad            = 6,              -- 6 unidades vendidas
    @CostoUnitario       = 0.80,
    @Observacion         = 'FAC-001',      -- Referencia a factura
    @DocumentoReferencia = 'FAC-001',
    @Concepto            = 'VENTA',
    @UsuarioId           = 5;
```

**Resultado en Stock:**
```
ANTES:  Coca-Cola (Bodega 2) = 100 unidades
VENTA:  -6 unidades
DESPUÉS: Coca-Cola (Bodega 2) = 94 unidades
```

---

### 3.5 Cierre y Diferencia

```csharp
// En GestionCaja.razor - Property NetoEfectivo
private decimal NetoEfectivo => _sesion == null ? 0
    : _sesion.MontoApertura  
      + TotalVentasEfectivo  
      + _movimientos.Where(m => m.Tipo == "INGRESO" && m.FormaPago == "EFECTIVO").Sum(m => m.Monto)
      - _movimientos.Where(m => m.Tipo == "EGRESO"  && m.FormaPago == "EFECTIVO").Sum(m => m.Monto);

// Al cerrar:
var diferencia = _montoCierre - NetoEfectivo;

// Mostraar resultado:
if (diferencia == 0) {
    // ✓ Caja cuadrada
} else if (diferencia > 0) {
    // ⚠ Sobrante
} else {
    // ⚠ Faltante
}
```

---

## 4. DIAGRAMA DE FLUJO GENERAL

```
╔════════════════════════════════════════════════════════════════════════════════╗
║                          SISTEMA DE CAJA Y VENTAS                              ║
╚════════════════════════════════════════════════════════════════════════════════╝

┌─────────────────────┐
│  GESTIÓN DE CAJA    │
│  (GestionCaja.razor)│
└──────────┬──────────┘
           │
      ┌────┴────┬──────────┬──────────┐
      │          │          │          │
   ABRIR      MOVIMIENTO CERRAR    HISTORIAL
      │       MANUAL        │          │
      │          │          │          │
      ▼          ▼          ▼          ▼
   ┌────────────────────────────────────────┐
   │    SesionCajaService (Application)     │
   │  - AbrirAsync()                        │
   │  - InsertMovimientoAsync()             │
   │  - CerrarAsync()                       │
   │  - GetHistorialAsync()                 │
   └────────┬─────────────────────────────┘
            │
            ▼
   ┌────────────────────────────────────────┐
   │  SesionCajaRepository (Infrastructure) │
   │  Ejecuta Stored Procedures             │
   └────────┬─────────────────────────────┘
            │
            ├─ sp_Caja_Abrir
            │    ↓ INSERT SesionesCaja
            │    ↓ Retorna ID sesión abierta
            │    
            ├─ sp_Caja_InsertMovimiento
            │    ↓ INSERT MovimientosCaja
            │    ↓ (VENTA|INGRESO|EGRESO)
            │    
            └─ sp_Caja_Cerrar
                 ↓ Suma MovimientosCaja por FormaPago
                 ↓ Calcula NetoEfectivo
                 ↓ Diferencia = MontoDeclarado - NetoEfectivo
                 ↓ UPDATE SesionesCaja → CERRADA


┌─────────────────────┐
│   PUNTO DE VENTA    │
│   (POS.razor)       │
└──────────┬──────────┘
           │
           ├─ Buscar cliente
           ├─ Agregar productos al carrito
           ├─ Seleccionar forma pago
           │
           ▼ FINALIZAR VENTA
   ┌────────────────────────────────────────┐
   │    FacturaService (Application)        │
   │  - InsertAsync(Factura)                │
   │    Validaciones:                       │
   │    ✓ ClienteId válido                  │
   │    ✓ BodegaId válido                   │
   │    ✓ Detalle con productos             │
   │    ✓ Cantidades > 0                    │
   └────────┬─────────────────────────────┘
            │
            ▼
   ┌────────────────────────────────────────┐
   │  FacturaRepository (Infrastructure)    │
   │  Serializa Detalle a JSON              │
   │  Pasa SesionCajaId                     │
   └────────┬─────────────────────────────┘
            │
            ▼
   ┌────────────────────────────────────────┐
   │   sp_Factura_Insert (Stored Procedure) │
   │                                        │
   │  PASO 1: Generar NumeroFactura         │
   │  PASO 2: INSERT Facturas (EMITIDA)     │
   │  PASO 3: Parsear JSON → INSERT líneas  │
   │  PASO 4: Calcular totales              │
   │  PASO 5: UPDATE Facturas con totales   │
   │  PASO 6: ⭐ INSERT MovimientosCaja     │
   │          (si @SesionCajaId ≠ NULL)    │
   │  PASO 7: sp_Kardex_Registrar (SALIDA) │
   │          ↓ Descuenta stock             │
   │  PASO 8: Si CREDITO → Update cliente   │
   │                                        │
   │  COMMIT TRANSACTION                    │
   └────────┬─────────────────────────────┘
            │
            ├─ Factura creada
            ├─ MovimientoCaja registrado automáticamente
            │   (aparece en GestionCaja.razor)
            ├─ Stock descuento
            └─ Saldo cliente actualizado (si crédito)


┌─────────────────────────────────────────┐
│       SINCRONIZACIÓN CAJA ↔ VENTAS      │
├─────────────────────────────────────────┤
│                                         │
│  Factura.SesionCajaId = 1               │
│            ↓                            │
│  INSERT INTO Caja.MovimientosCaja       │
│  WHERE SesionCajaId = 1                 │
│            ↓                            │
│  GestionCaja.razor recarga              │
│  _movimientos = GetMovimientosAsync(1)  │
│            ↓                            │
│  Muestra venta en tabla de movimientos  │
│  Recalcula NetoEfectivo automáticamente │
│            ↓                            │
│  En cierre: sp_Caja_Cerrar suma ventas  │
│  y calcula Diferencia                   │
│                                         │
└─────────────────────────────────────────┘
```

---

## 5. RESUMEN EJECUTIVO

| Aspecto | Detalles |
|---------|----------|
| **Apertura de Caja** | Se abre sesión con monto inicial, solo un usuario puede tener una sesión abierta a la vez |
| **Movimientos** | VENTA (automático al vender), INGRESO (manual), EGRESO (manual) |
| **Formas de Pago** | EFECTIVO, TARJETA, TRANSFERENCIA (se registran por separado) |
| **Vinculación** | Factura.SesionCajaId vincula automáticamente la venta a la sesión |
| **Stock** | Se descuenta automáticamente via Kardex al registrar factura |
| **Neto Esperado** | Apertura + VentasEfectivo + Ingresos - Egresos |
| **Diferencia** | MontoDeclarado - NetoEfectivo (sobrante/faltante) |
| **Cierre** | Se calcula diferencia y sesión pasa a CERRADA |
| **Historial** | Permite consultar sesiones cerradas y auditar operaciones |

---

