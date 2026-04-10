# 🎯 GUÍA RÁPIDA: COMPONENTES Y FUNCIONES CLAVE

---

## ARQUITECTURA MULTICAPA

```
┌─────────────────────────────────────────────────────────────┐
│                     PRESENTATION LAYER                      │
│  (Blazor Components: GestionCaja.razor, POS.razor)          │
│                                                             │
│  GestionCaja.razor:           POS.razor:                   │
│  • AbrirCaja()                • FinalizarVenta()           │
│  • RegistrarMovimiento()      • BuscarCliente()            │
│  • CerrarCaja()               • BuscarProducto()           │
│  • CargarMovimientos()        • AgregarProducto()          │
│  • NetoEfectivo (property)    • ActualizarCantidad()       │
└──────────────────────────────┬────────────────────────────┘
                               │
┌──────────────────────────────▼────────────────────────────┐
│                  APPLICATION LAYER                        │
│  (Services: SesionCajaService, FacturaService)           │
│                                                          │
│  SesionCajaService:          FacturaService:            │
│  • AbrirAsync()              • InsertAsync()            │
│  • CerrarAsync()             • GetAllAsync()            │
│  • InsertMovimientoAsync()   • GetDetalleAsync()        │
│  • GetMovimientosAsync()     • AnularAsync()            │
│  • GetHistorialAsync()                                  │
│  • GetSesionActivaAsync()                               │
│                                                          │
│  Validaciones de negocio aquí                           │
└──────────────────────────────┬───────────────────────────┘
                               │
┌──────────────────────────────▼───────────────────────────┐
│              INFRASTRUCTURE LAYER                        │
│  (Repositories: SesionCajaRepository, FacturaRepository)│
│                                                         │
│  SesionCajaRepository:      FacturaRepository:         │
│  • AbrirAsync()             • InsertAsync()            │
│  • CerrarAsync()            • GetAllAsync()            │
│  • InsertMovimientoAsync()  • GetDetalleAsync()        │
│  • GetMovimientosAsync()    • AnularAsync()            │
│  • GetHistorialAsync()      • MapFactura()             │
│  • GetSesionActivaAsync()   • MapDetalle()             │
│  • MapSesion()                                         │
│  • MapMovimiento()                                     │
│                                                        │
│  Ejecuta Stored Procedures                            │
└──────────────────────────────┬──────────────────────────┘
                               │
┌──────────────────────────────▼──────────────────────────┐
│                  DATABASE LAYER                        │
│  (SQL Server: Stored Procedures & Tables)              │
│                                                        │
│  ┌─ Caja ────────────────────┐                         │
│  │ • sp_Caja_Abrir           │                         │
│  │ • sp_Caja_Cerrar          │                         │
│  │ • sp_Caja_InsertMovimiento│                         │
│  │ • sp_Caja_GetMovimientos  │                         │
│  │ • sp_Caja_GetSesionActiva │                         │
│  │ • sp_Caja_GetHistorial    │                         │
│  └───────────────────────────┘                         │
│                                                        │
│  ┌─ Ventas ──────────────────┐                         │
│  │ • sp_Factura_Insert       │                         │
│  │ • sp_Factura_Anular       │                         │
│  │ • sp_Factura_GetAll       │                         │
│  │ • sp_Factura_GetById      │                         │
│  │ • sp_Factura_GetDetalle   │                         │
│  └───────────────────────────┘                         │
│                                                        │
│  ┌─ Tablas ──────────────────┐                         │
│  │ • Caja.SesionesCaja       │                         │
│  │ • Caja.MovimientosCaja    │                         │
│  │ • Ventas.Facturas         │                         │
│  │ • Ventas.DetallesFactura  │                         │
│  │ • Inventario.Kardex       │                         │
│  │ • Clientes.Clientes       │                         │
│  └───────────────────────────┘                         │
└────────────────────────────────────────────────────────┘
```

---

## MODELOS DE DOMINIO (Domain Layer)

### SesionCaja.cs
```csharp
public class SesionCaja : EntityBase
{
    public int       UsuarioId              // Usuario abridor
    public string    UsuarioNombre
    public int       BodegaId               // Bodega operativa
    public string    BodegaNombre
    
    public string    Estado                 // ABIERTA | CERRADA
    public DateTime  FechaApertura
    public DateTime? FechaCierre
    
    public decimal   MontoApertura          // $ inicial
    public decimal   TotalEfectivo          // Suma de ventas en efectivo
    public decimal   TotalTarjeta           // Suma de ventas en tarjeta
    public decimal   TotalTransferencia     // Suma de ventas en transferencia
    
    public decimal   MontoDeclarado         // $ contado al cerrar
    public decimal   Diferencia             // MontoDeclarado - NetoEfectivo
    public string    ObservacionCierre
    
    public List<MovimientoCaja> Movimientos // Relación uno-a-muchos
}
```

### MovimientoCaja.cs
```csharp
public class MovimientoCaja
{
    public int      Id
    public int      SesionCajaId           // FK a SesionesCaja
    public string   Tipo                   // VENTA | INGRESO | EGRESO
    public string   FormaPago              // EFECTIVO | TARJETA | TRANSFERENCIA
    public decimal  Monto
    public string   Concepto
    public int?     FacturaId              // FK a Facturas (si es VENTA)
    public string   FacturaNumero
    public int      UsuarioId
    public DateTime FechaCreacion
}
```

### Factura.cs
```csharp
public class Factura : EntityBase
{
    public string    NumeroFactura          // Generado
    public string    Estado                 // EMITIDA | ANULADA
    public string    Origen                 // DIRECTA | PEDIDO | POS
    
    public int       ClienteId              // FK a Clientes
    public int       UsuarioId              // Vendedor
    public int?      SesionCajaId           // ← VINCULACIÓN CON CAJA
    public int       BodegaId               // Bodega de salida
    public int?      SucursalId             // (opcional)
    
    public DateTime  FechaEmision
    public decimal   Subtotal
    public decimal   TotalDescuento
    public decimal   TotalImpuesto
    public decimal   Total
    
    public string    FormaPago              // EFECTIVO | TARJETA | etc.
    public string    TipoPago               // CONTADO | CREDITO
    public int       DiasCredito
    public decimal   MontoPagado
    public decimal   Cambio
    public string    Observacion
    
    public List<DetalleFactura> Detalle     // Líneas de factura
}
```

### DetalleFactura.cs
```csharp
public class DetalleFactura
{
    public int     Id
    public int     FacturaId              // FK a Facturas
    public int     ProductoId
    public string  ProductoCodigo
    public string  ProductoNombre
    
    public decimal Cantidad
    public decimal PrecioUnitario
    public decimal CostoUnitario
    
    public decimal PorcentajeDescuento
    public decimal ValorDescuento
    public decimal PorcentajeImpuesto
    public decimal ValorImpuesto
    
    public decimal Subtotal
    public decimal Total
    
    public decimal UtilidadBruta => (PrecioUnitario - CostoUnitario) * Cantidad
}
```

---

## MÉTODOS PRINCIPALES

### 1️⃣ ABRIR CAJA

**Flujo:**
```
UI (GestionCaja.razor)
  ↓ AbrirCaja()
  ↓
SesionCajaService.AbrirAsync(usuarioId, bodegaId, montoApertura)
  ↓ Valida parámetros
  ↓
SesionCajaRepository.AbrirAsync(usuarioId, bodegaId, montoApertura)
  ↓ Ejecuta SP
  ↓
Caja.sp_Caja_Abrir
  ├─ Valida: Usuario no tenga sesión abierta
  ├─ INSERT INTO Caja.SesionesCaja
  │   Estado = 'ABIERTA'
  │   TotalEfectivo = 0
  │   TotalTarjeta = 0
  │   TotalTransferencia = 0
  └─ SELECT SCOPE_IDENTITY()
    ↓ Retorna ID = 123
  ↓
return 123
```

**Parámetros:**
- `usuarioId` (int): ID del usuario que abre
- `bodegaId` (int): Bodega donde opera
- `montoApertura` (decimal): Monto inicial en caja

**Retorna:** ID de nueva sesión (int)

**Errores:**
- Usuario no válido
- Bodega no válida
- Usuario ya tiene sesión abierta

---

### 2️⃣ REGISTRAR MOVIMIENTO MANUAL

**Flujo:**
```
UI (GestionCaja.razor)
  ↓ RegistrarMovimiento()
  ↓
SesionCajaService.InsertMovimientoAsync(MovimientoCaja mov)
  ↓ Valida: Tipo, Monto, Concepto
  ↓
SesionCajaRepository.InsertMovimientoAsync(mov)
  ↓
Caja.sp_Caja_InsertMovimiento
  ├─ Valida: Sesión está ABIERTA
  ├─ INSERT INTO Caja.MovimientosCaja
  │   Tipo = 'INGRESO' o 'EGRESO'
  │   FormaPago = 'EFECTIVO', 'TARJETA', 'TRANSFERENCIA'
  │   FacturaId = NULL (no es venta automática)
  └─ Done
```

**Parámetros:**
```csharp
var mov = new MovimientoCaja
{
    SesionCajaId = 123,           // Sesión a la que pertenece
    Tipo = "INGRESO",             // INGRESO o EGRESO
    FormaPago = "EFECTIVO",       // Forma de pago
    Monto = 50m,                  // Cantidad
    Concepto = "Cambio billete",  // Descripción
    UsuarioId = 5                 // Quién registra
};
```

**Retorna:** void (se guarda en BD)

**Errores:**
- Monto ≤ 0
- Concepto vacío
- Sesión no abierta

---

### 3️⃣ CERRAR CAJA

**Flujo:**
```
UI (GestionCaja.razor)
  ↓ CerrarCaja()
  ↓
SesionCajaService.CerrarAsync(id, montoDeclarado, observacion)
  ↓ Valida: Monto ≥ 0
  ↓
SesionCajaRepository.CerrarAsync(id, montoDeclarado, observacion)
  ↓
Caja.sp_Caja_Cerrar
  ├─ Obtiene: MontoApertura, Estado
  ├─ Valida: Sesión está ABIERTA
  ├─ SUM(MovimientosCaja) → Totales por FormaPago
  │   @TotalEfectivo = SUM(VENTA + EFECTIVO)
  │   @TotalTarjeta = SUM(VENTA + TARJETA)
  │   @TotalTransferencia = SUM(VENTA + TRANSFERENCIA)
  ├─ SUM(Ingresos/Egresos EFECTIVO)
  ├─ Calcula NetoEfectivo
  │   = Apertura + VentasEfectivo + IngresosEfectivo - EgresosEfectivo
  ├─ Calcula Diferencia
  │   = MontoDeclarado - NetoEfectivo
  └─ UPDATE SesionesCaja
      Estado = 'CERRADA'
      TotalEfectivo = 9.32
      TotalTarjeta = 0
      TotalTransferencia = 0
      MontoDeclarado = 159.50
      Diferencia = +0.18
      ObservacionCierre = '...'
```

**Parámetros:**
- `id` (int): ID de sesión a cerrar
- `montoDeclarado` (decimal): Dinero contado físicamente
- `observacion` (string): Observación opcional

**Retorna:** void

**Diferencia resulta:**
```
Positivo (+):  SOBRANTE ⚠️
Cero (0):      CAJA CUADRADA ✓
Negativo (-):  FALTANTE ⚠️
```

---

### 4️⃣ CREAR FACTURA (POS)

**Flujo:**
```
UI (POS.razor)
  ↓ FinalizarVenta()
  ↓ Crear Factura con SesionCajaId
  ↓
FacturaService.InsertAsync(Factura f)
  ↓ Validaciones:
  │  ✓ ClienteId
  │  ✓ BodegaId
  │  ✓ Detalle no vacío
  │  ✓ Cantidades > 0
  │  ✓ Precios > 0
  ↓
FacturaRepository.InsertAsync(f)
  ├─ Serializa Detalle a JSON
  └─ Ejecuta SP con @SesionCajaId
    ↓
Ventas.sp_Factura_Insert
  ├─ PASO 1: Genera @NumeroFactura
  ├─ PASO 2: INSERT Facturas (Estado='EMITIDA')
  │           @Id = SCOPE_IDENTITY()
  ├─ PASO 3: INSERT DetallesFactura (líneas)
  ├─ PASO 4: Calcula Totales
  │          Subtotal, TotalDescuento, TotalImpuesto, Total, Cambio
  ├─ PASO 5: UPDATE Facturas con totales
  ├─ PASO 6: ⭐ IF @SesionCajaId IS NOT NULL
  │          INSERT INTO Caja.MovimientosCaja
  │          Type='VENTA', FormaPago, Monto=Total
  ├─ PASO 7: EXEC sp_Kardex_Registrar
  │          Para cada línea: TipoMovimiento='SAL' (descuenta stock)
  ├─ PASO 8: IF TipoPago='CREDITO'
  │          UPDATE Clientes.SaldoDeudor
  └─ COMMIT
    ↓
return (Id, NumeroFactura)
```

**Parámetros:**
```csharp
var factura = new Factura
{
    ClienteId = 42,
    UsuarioId = 5,
    BodegaId = 2,
    SesionCajaId = 123,         // ← CLAVE para vinculación
    Origen = "POS",
    FormaPago = "EFECTIVO",
    MontoPagado = 10m,
    Detalle = new List<DetalleFactura>
    {
        new() {
            ProductoId = 1,
            Cantidad = 2,
            PrecioUnitario = 1.20m,
            PorcentajeImpuesto = 15m
        }
    }
};
```

**Retorna:** `(int Id, string NumeroFactura)`

**Automático:**
- Movimiento en Caja
- Descuento de Stock
- Saldo de Cliente (si crédito)

**Errores:**
- Cliente no válido
- Bodega no válida
- Detalle vacío
- Cantidades/Precios inválidos

---

## FUNCIONES DE CÁLCULO

### En Blazor (GestionCaja.razor)

```csharp
// Totales de ventas por forma de pago
private decimal TotalVentasEfectivo 
    => _movimientos
        .Where(m => m.Tipo == "VENTA" && m.FormaPago == "EFECTIVO")
        .Sum(m => m.Monto);

private decimal TotalVentasTarjeta 
    => _movimientos
        .Where(m => m.Tipo == "VENTA" && m.FormaPago == "TARJETA")
        .Sum(m => m.Monto);

private decimal TotalVentasTransferencia 
    => _movimientos
        .Where(m => m.Tipo == "VENTA" && m.FormaPago == "TRANSFERENCIA")
        .Sum(m => m.Monto);

// Ingresos y Egresos manuales (solo en efectivo)
private decimal TotalIngresos 
    => _movimientos
        .Where(m => m.Tipo == "INGRESO")
        .Sum(m => m.Monto);

private decimal TotalEgresos 
    => _movimientos
        .Where(m => m.Tipo == "EGRESO")
        .Sum(m => m.Monto);

// 🔑 NETO ESPERADO EN EFECTIVO (fórmula principal)
private decimal NetoEfectivo => _sesion == null ? 0
    : _sesion.MontoApertura                    // Apertura
      + TotalVentasEfectivo                    // + Ventas EFECTIVO
      + _movimientos
          .Where(m => m.Tipo == "INGRESO" && m.FormaPago == "EFECTIVO")
          .Sum(m => m.Monto)                   // + Ingresos EFECTIVO
      - _movimientos
          .Where(m => m.Tipo == "EGRESO" && m.FormaPago == "EFECTIVO")
          .Sum(m => m.Monto);                  // - Egresos EFECTIVO

// En la vista de cierre
var diferencia = _montoCierre - NetoEfectivo;
```

### En SQL (sp_Caja_Cerrar)

```sql
DECLARE @NetoEfectivo DECIMAL(18,4);
SET @NetoEfectivo = @MontoApertura 
                  + @TotalEfectivo 
                  + @IngresosEfectivo 
                  - @EgresosEfectivo;

DECLARE @Diferencia DECIMAL(18,4);
SET @Diferencia = @MontoDeclarado - @NetoEfectivo;
```

---

## INTERFAZ DE USUARIO

### GestionCaja.razor - Estados

```
Estado 1: Sin sesión abierta
┌──────────────────────────┐
│ Abrir Caja               │
│ Bodega: [▼]              │
│ Monto: [___]             │
│ [ABRIR CAJA]             │
└──────────────────────────┘

Estado 2: Sesión abierta (ABIERTA)
┌────────────────────────────────────────┐
│ SESIÓN ACTIVA                          │
│ Usuario: María García                  │
│ Bodega: Bodega Matriz                  │
│ ─────────────────────────────────────  │
│                                        │
│ MOVIMIENTOS (3)                        │
│ ┌────────────────────────────────────┐ │
│ │ 10:15 VENTA EFECT. $ 9.32         │ │
│ │ 11:30 INGRESO EFECT. $50.00       │ │
│ │ 14:00 EGRESO EFECT. $5.00         │ │
│ └────────────────────────────────────┘ │
│                                        │
│ RESUMEN DE CAJA                        │
│ ┌────────────────────────────────────┐ │
│ │ Ventas Efectivo: $9.32             │ │
│ │ Ventas Tarjeta: $0.00              │ │
│ │ Neto Efectivo: $154.32             │ │
│ └────────────────────────────────────┘ │
│                                        │
│ CERRAR CAJA                            │
│ Monto declarado: [159.50]              │
│ Diferencia: +$5.18 (SOBRANTE)          │
│ [CERRAR CAJA]                          │
└────────────────────────────────────────┘

Estado 3: Sesión cerrada (CERRADA)
┌──────────────────────────┐
│ Caja cerrada             │
│ Apertura: $100.00        │
│ Efectivo: $9.32          │
│ Declarado: $159.50       │
│ Diferencia: +$0.18       │
│ Estado: ✓ CERRADA        │
└──────────────────────────┘
```

### POS.razor - Flujo

```
INICIO
  ↓
Verificar sesión abierta
  ├─ SÍ: Mostrar POS
  └─ NO: "Abrir Caja"
  ↓
POS ACTIVO
  ├─ Buscar cliente
  ├─ Buscar producto
  ├─ Agregar a carrito
  ├─ Ajustar cantidades
  ├─ Ver resumen
  ├─ Seleccionar forma pago
  ├─ Ingresar monto pagado
  ├─ Ver cambio
  └─ FINALIZAR VENTA
      ↓
      Crear Factura
      Vinculación: SesionCajaId = 123
      ↓
      Movimiento en Caja automático
      Stock descuento automático
      ↓
      Carrito limpio
      ✓ Mensaje éxito
```

---

## REFERENCIA RÁPIDA DE FUNCIONES

| Función | Ubicación | Parámetros | Retorna | Propósito |
|---------|-----------|-----------|---------|-----------|
| `AbrirAsync` | SesionCajaService | (userId, bodegaId, monto) | int (ID sesión) | Abrir caja |
| `CerrarAsync` | SesionCajaService | (id, montoDeclarado, obs) | void | Cerrar caja y calcular diferencia |
| `InsertMovimientoAsync` | SesionCajaService | (MovimientoCaja) | void | Registrar ingreso/egreso manual |
| `GetMovimientosAsync` | SesionCajaService | (sesionCajaId) | List<Movimiento> | Obtener movimientos en sesión |
| `GetSesionActivaAsync` | SesionCajaService | (userId) | SesionCaja? | Obtener sesión abierta |
| `InsertAsync` | FacturaService | (Factura) | (int, string) | Crear factura e integrar con caja |
| `GetDetalleAsync` | FacturaService | (facturaId) | List<Detalle> | Obtener líneas de factura |
| `AnularAsync` | FacturaService | (id, userId, motivo) | void | Anular factura y revertir stock |

---

## VALIDACIONES IMPORTANTES

### En Apertura:
```csharp
if (usuarioId <= 0) throw "Usuario no válido";
if (bodegaId <= 0) throw "Bodega no válida";
if (montoApertura < 0) throw "Monto no puede ser negativo";
// + Validar que usuario no tenga sesión abierta
```

### En Movimiento Manual:
```csharp
if (monto <= 0) throw "Monto debe ser mayor a cero";
if (string.IsNullOrWhiteSpace(concepto)) throw "Concepto requerido";
// + Validar que sesión esté ABIERTA
```

### En Cierre:
```csharp
if (montoDeclarado < 0) throw "Monto negativo";
// + Cálculo automático de Diferencia
// + Validar sesión está ABIERTA
```

### En Factura:
```csharp
if (clienteId <= 0) throw "Cliente requerido";
if (bodegaId <= 0) throw "Bodega requerida";
if (!detalle.Any()) throw "Detalle vacío";
if (detalle.Any(d => d.cantidad <= 0)) throw "Cantidades inválidas";
if (detalle.Any(d => d.precio <= 0)) throw "Precios inválidos";
if (montoPagado < 0) throw "Pago negativo";
```

---

## TABLA DE EQUIVALENCIAS

| Concepto | BD | Aplicación | UI |
|----------|-------|-----------|-------|
| ID sesión | `SesionesCaja.Id` | `SesionCaja.Id` | `_sesion.Id` |
| Estado | `Estado` | `Estado` | Badge color |
| Neto esperado | Calculado en SP | Propiedad | `NetoEfectivo` |
| Diferencia | `Diferencia` | N/A (retorna de SP) | Color código |
| Movimiento | `MovimientosCaja` | `MovimientoCaja` | Tabla lista |
| Factura | `Facturas` | `Factura` | Número enlace |

