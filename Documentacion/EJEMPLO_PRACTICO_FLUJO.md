# 🔄 FLUJO PASO A PASO: EJEMPLO PRÁCTICO

## Escenario: María trabaja en el POS el 15/03/2024

---

## PASO 1: MARÍA ABRE CAJA (09:00 AM)

### En la UI (GestionCaja.razor):
```
┌─ Gestión de Caja ─────────────┐
│                               │
│  [ABIERTA] CERRADA            │
│                               │
│  Bodega: [▼ Bodega Matriz]    │
│  Monto inicial: [100.00]      │
│                               │
│  [ABRIR CAJA] ───┐            │
└───────────────────────────────┘
                    │
                    ▼
        • Selecciona: Bodega Matriz
        • Ingresa: $100.00
        • Click: ABRIR CAJA
```

### En el Backend:
```csharp
// GestionCaja.razor.cs
private async Task AbrirCaja()
{
    var r = await CajaSvc.AbrirAsync(
        usuarioId: 5,           // ID de María
        bodegaId: 2,            // Bodega Matriz
        montoApertura: 100m     // $100.00
    );
    // Retorna: r.Data = 123 (ID nueva sesión)
}

// SesionCajaService.cs
public async Task<ServiceResult<int>> AbrirAsync(int usuarioId, int bodegaId, decimal montoApertura)
{
    return await ExecuteAsync(async () =>
    {
        // Validaciones...
        return await _repo.AbrirAsync(usuarioId, bodegaId, montoApertura);
    });
}

// SesionCajaRepository.cs
public async Task<int> AbrirAsync(int usuarioId, int bodegaId, decimal montoApertura)
{
    var p = new[]
    {
        new SqlParameter("@UsuarioId", 5),
        new SqlParameter("@BodegaId", 2),
        new SqlParameter("@MontoApertura", 100m)
    };
    var id = await ExecuteScalarAsync<int>("Caja.sp_Caja_Abrir", p);
    return id;  // 123
}
```

### En la Base de Datos:

**SQL ejecutado:**
```sql
EXEC Caja.sp_Caja_Abrir
    @UsuarioId = 5,
    @BodegaId = 2,
    @MontoApertura = 100.0000;
```

**Resultado en tabla `Caja.SesionesCaja`:**
```
Id   │ UsuarioId │ UsuarioNombre │ BodegaId │ BodegaNombre     │ Estado  │ FechaApertura        │ MontoApertura │ TotalEfectivo │ ...
─────┼───────────┼───────────────┼──────────┼──────────────────┼─────────┼──────────────────────┼───────────────┼───────────────┼─────
123  │ 5         │ María García  │ 2        │ Bodega Matriz    │ ABIERTA │ 2024-03-15 09:00:00  │ 100.0000      │ 0.0000        │ ...
```

**Retorno:**
```
SesionCajaId = 123 ✓
```

---

## PASO 2: MARÍA ATIENDE PRIMER CLIENTE (10:15 AM)

### Cliente: Juan Pérez
### Productos:
- 2x Coca-Cola 500ml
- 3x Doritos

### En la UI (POS.razor):
```
┌─ Punto de Venta ───────────────────┐
│                                    │
│ Cliente: [Juan Pérez ✓]            │
│ Buscar producto: [Coca-Cola]       │
│                                    │
│ CARRITO                            │
│ ─────────────────────────────────  │
│ Producto          │ Cant. │ Total  │
│ Coca-Cola 500ml   │  2    │ 2.40   │
│ Doritos           │  3    │ 5.70   │
│ ─────────────────────────────────  │
│ Subtotal: $8.10                    │
│ Impuesto: $1.22 (15%)              │
│ TOTAL: $9.32                       │
│                                    │
│ Forma Pago: [▼ EFECTIVO]           │
│ Monto a cobrar: [10.00]            │
│ CAMBIO: $0.68                      │
│                                    │
│          [FINALIZAR VENTA]         │
└────────────────────────────────────┘
```

### En el Backend:

**C# - Crear objeto Factura:**
```csharp
var factura = new Factura
{
    ClienteId      = 42,        // Juan Pérez
    UsuarioId      = 5,         // María
    BodegaId       = 2,         // Bodega Matriz
    SesionCajaId   = 123,       // ← VINCULACIÓN CON CAJA
    Origen         = "POS",
    TipoPago       = "CONTADO",
    FormaPago      = "EFECTIVO",
    MontoPagado    = 10m,
    Detalle = new List<DetalleFactura>
    {
        new() {
            ProductoId = 1,           // Coca-Cola
            ProductoNombre = "Coca-Cola 500ml",
            Cantidad = 2,
            PrecioUnitario = 1.20m,
            CostoUnitario = 0.70m,
            PorcentajeImpuesto = 15m
        },
        new() {
            ProductoId = 5,          // Doritos
            ProductoNombre = "Doritos",
            Cantidad = 3,
            PrecioUnitario = 1.90m,
            CostoUnitario = 1.10m,
            PorcentajeImpuesto = 15m
        }
    }
};

// Servicio de Aplicación
var r = await FacturaSvc.InsertAsync(factura);
// Retorna: (Id: 456, Numero: "001-001-000000001")
```

**JSON que se envía al SP:**
```json
{
  "@ClienteId": 42,
  "@UsuarioId": 5,
  "@BodegaId": 2,
  "@SesionCajaId": 123,
  "@SucursalId": null,
  "@Origen": "POS",
  "@TipoPago": "CONTADO",
  "@DiasCredito": 0,
  "@FormaPago": "EFECTIVO",
  "@MontoPagado": 10.0000,
  "@Observacion": null,
  "@Detalle": [
    {
      "ProductoId": 1,
      "Cantidad": 2,
      "PrecioUnitario": 1.20,
      "CostoUnitario": 0.70,
      "PorcentajeDescuento": 0,
      "PorcentajeImpuesto": 15
    },
    {
      "ProductoId": 5,
      "Cantidad": 3,
      "PrecioUnitario": 1.90,
      "CostoUnitario": 1.10,
      "PorcentajeDescuento": 0,
      "PorcentajeImpuesto": 15
    }
  ]
}
```

### En la Base de Datos:

**SP ejecutado:**
```sql
EXEC Ventas.sp_Factura_Insert
    @ClienteId = 42,
    @UsuarioId = 5,
    @BodegaId = 2,
    @SesionCajaId = 123,      -- ← CLAVE
    @SucursalId = NULL,
    @Origen = 'POS',
    @TipoPago = 'CONTADO',
    @DiasCredito = 0,
    @FormaPago = 'EFECTIVO',
    @MontoPagado = 10.0000,
    @Observacion = NULL,
    @Detalle = '[{"ProductoId":1,"Cantidad":2,...}]';
```

**PASO 1: Generar número de factura**
```
Secuencia según sucursal = 1
NumeroFactura = '001-001-000000001'
```

**PASO 2: Insertar cabecera**
```
INSERT INTO Ventas.Facturas (NumeroFactura, Estado, ClienteId, UsuarioId, SesionCajaId, BodegaId, ...)
VALUES ('001-001-000000001', 'EMITIDA', 42, 5, 123, 2, ...);
Id generado = 456
```

**Resultado en tabla `Ventas.Facturas`:**
```
Id  │ NumeroFactura          │ Estado  │ SesionCajaId │ Total  │ ...
────┼────────────────────────┼─────────┼──────────────┼────────┼─────
456 │ 001-001-000000001      │ EMITIDA │ 123          │ 9.32   │ ...
```

**PASO 3: Insertar líneas de detalle**

**Tabla `Ventas.DetallesFactura`:**
```
Id  │ FacturaId │ ProductoId │ ProductoNombre │ Cantidad │ PrecioUnitario │ Total │ ...
────┼───────────┼────────────┼────────────────┼──────────┼────────────────┼───────┼─────
501 │ 456       │ 1          │ Coca-Cola      │ 2        │ 1.20           │ 2.76  │ ...
502 │ 456       │ 5          │ Doritos        │ 3        │ 1.90           │ 6.56  │ ...
```

**Cálculos de línea (automáticos en el SP):**

Línea 1 (Coca-Cola):
```
Subtotal = 2 * 1.20 = 2.40
Descuento = 0
Subtotal neto = 2.40
Impuesto (15%) = 2.40 * 0.15 = 0.36
Total = 2.40 + 0.36 = 2.76
```

Línea 2 (Doritos):
```
Subtotal = 3 * 1.90 = 5.70
Descuento = 0
Subtotal neto = 5.70
Impuesto (15%) = 5.70 * 0.15 = 0.855
Total = 5.70 + 0.855 = 6.555
```

**PASO 4: Acumular totales**
```
Subtotal = 2.40 + 5.70 = 8.10
TotalDescuento = 0 + 0 = 0
TotalImpuesto = 0.36 + 0.855 = 1.215
Total = 2.76 + 6.555 = 9.315 (redondeado: 9.32)
Cambio = 10.00 - 9.32 = 0.68
```

**PASO 5: Actualizar cabecera con totales**
```sql
UPDATE Ventas.Facturas
SET Subtotal = 8.10, TotalImpuesto = 1.215, Total = 9.32, Cambio = 0.68
WHERE Id = 456;
```

**PASO 6: ⚡ REGISTRAR MOVIMIENTO EN CAJA AUTOMÁTICAMENTE**
```sql
-- Esto es AUTOMÁTICO si @SesionCajaId ≠ NULL
INSERT INTO Caja.MovimientosCaja
    (SesionCajaId, Tipo, FormaPago, Monto, Concepto, FacturaId, UsuarioId, FechaCreacion)
VALUES
    (123, 'VENTA', 'EFECTIVO', 9.32, 'Venta 001-001-000000001', 456, 5, GETDATE());
```

**Resultado en tabla `Caja.MovimientosCaja`:**
```
Id  │ SesionCajaId │ Tipo  │ FormaPago │ Monto │ Concepto                    │ FacturaId │ FechaCreacion
────┼──────────────┼───────┼───────────┼───────┼─────────────────────────────┼───────────┼──────────────────────
201 │ 123          │ VENTA │ EFECTIVO  │ 9.32  │ Venta 001-001-000000001    │ 456       │ 2024-03-15 10:15:00
```

**PASO 7: REGISTRAR EN KARDEX - DESCUENTA STOCK**

Para cada línea:
```sql
-- Línea 1: Coca-Cola
EXEC Inventario.sp_Kardex_Registrar
    @ProductoId = 1,
    @BodegaId = 2,
    @TipoMovimiento = 'SAL',    -- SALIDA
    @Cantidad = 2,
    @CostoUnitario = 0.70,
    @Observacion = '001-001-000000001',
    @Concepto = 'VENTA',
    @UsuarioId = 5;

-- Línea 2: Doritos
EXEC Inventario.sp_Kardex_Registrar
    @ProductoId = 5,
    @BodegaId = 2,
    @TipoMovimiento = 'SAL',
    @Cantidad = 3,
    @CostoUnitario = 1.10,
    @Observacion = '001-001-000000001',
    @Concepto = 'VENTA',
    @UsuarioId = 5;
```

**Resultado en tabla `Inventario.Kardex`:**
```
ProductoId │ BodegaId │ TipoMovimiento │ Cantidad │ Concepto │ ...
────────────┼──────────┼────────────────┼──────────┼──────────┼─────
1           │ 2        │ SAL            │ -2       │ VENTA    │ ...
5           │ 2        │ SAL            │ -3       │ VENTA    │ ...
```

**Stock actualizado automáticamente:**
```
Coca-Cola (Bodega Matriz):  ANTES: 50 unidades → DESPUÉS: 48 unidades
Doritos (Bodega Matriz):    ANTES: 100 unidades → DESPUÉS: 97 unidades
```

---

## PASO 3: MARÍA VE LA VENTA EN "GESTIÓN DE CAJA"

### Recarga la página (o automático via WebSocket):

```
┌─ Gestión de Caja ─────────────────────────────┐
│                                               │
│ Status: [✓ ABIERTA]  Usuario: María García    │
│ Bodega: Bodega Matriz                         │
│ Apertura: 15/03/2024 09:00  Monto: $100.00   │
│                                               │
│ ╔═ MOVIMIENTOS (1) ══════════════════════════╗ │
│ ║ Hora    │ Tipo   │ Forma  │ Concepto  │ Mo │ │
│ ╠═════════╪════════╪════════╪═══════════╪════╣ │
│ ║ 10:15   │ VENTA  │ EFECT. │ Venta    │9.32│ │
│ ║         │        │        │ 001...   │    │ │
│ ╚═════════╧════════╧════════╧═══════════╧════╝ │
│                                               │
│ ╔═ RESUMEN DE CAJA ══════════════════════════╗ │
│ ║ Ventas Efectivo:        $ 9.32             ║ │
│ ║ Ventas Tarjeta:         $ 0.00             ║ │
│ ║ Ventas Transferencia:   $ 0.00             ║ │
│ ║ Total Ventas:           $ 9.32             ║ │
│ ║                                            ║ │
│ ║ ► NETO EN EFECTIVO:     $109.32            ║ │
│ ║   (Apertura $100 + Ventas Efect. $9.32)   ║ │
│ ╚════════════════════════════════════════════╝ │
└───────────────────────────────────────────────┘
```

**Cálculo realizado en Blazor:**
```csharp
// GestionCaja.razor.cs
private decimal NetoEfectivo => _sesion == null ? 0
    : _sesion.MontoApertura                      // $100.00
      + TotalVentasEfectivo                      // $9.32
      + (ingresos efectivo)                      // $0.00
      - (egresos efectivo);                      // $0.00
    // = $109.32
```

**Datos en la sesión de Caja después de la venta:**
```
SesionCajaId = 123
MontoApertura = 100.00
TotalEfectivo = 9.32    ← Actualizado por el sistema
TotalTarjeta = 0.00
TotalTransferencia = 0.00
Estado = 'ABIERTA'
```

---

## PASO 4: MARÍA REGISTRA MOVIMIENTO MANUAL (11:30 AM)

Un cliente roto un billete:
```
┌─ Registrar Movimiento ─────┐
│ Tipo: [INGRESO]            │
│ Forma Pago: [EFECTIVO]     │
│ Monto: [50.00]             │
│ Concepto: [Cambio billete] │
│                            │
│  [+ AGREGAR]               │
└────────────────────────────┘
```

### En el código:
```csharp
// GestionCaja.razor.cs
private async Task RegistrarMovimiento()
{
    var mov = new MovimientoCaja
    {
        SesionCajaId = 123,
        Tipo         = "INGRESO",
        FormaPago    = "EFECTIVO",
        Monto        = 50m,
        Concepto     = "Cambio billete",
        UsuarioId    = 5
    };
    
    var r = await CajaSvc.InsertMovimientoAsync(mov);
    // Ejecuta: Caja.sp_Caja_InsertMovimiento
}
```

### En la BD:
```sql
INSERT INTO Caja.MovimientosCaja
    (SesionCajaId, Tipo, FormaPago, Monto, Concepto, FacturaId, UsuarioId, FechaCreacion)
VALUES
    (123, 'INGRESO', 'EFECTIVO', 50.00, 'Cambio billete', NULL, 5, GETDATE());
```

**Tabla `Caja.MovimientosCaja` actualizada:**
```
Id  │ SesionCajaId │ Tipo    │ FormaPago │ Monto │ Concepto         │ FacturaId │ ...
────┼──────────────┼─────────┼───────────┼───────┼──────────────────┼───────────┼─────
201 │ 123          │ VENTA   │ EFECTIVO  │ 9.32  │ Venta 001...     │ 456       │ ...
202 │ 123          │ INGRESO │ EFECTIVO  │ 50.00 │ Cambio billete   │ NULL      │ ...
```

### Vista actualizada:
```
│ ╔═ MOVIMIENTOS (2) ══════════════════════════╗ │
│ ║ Hora    │ Tipo    │ Forma │ Concepto      │ Mo│ │
│ ╠═════════╪═════════╪═══════╪═══════════════╪═══╣ │
│ ║ 11:30   │ INGRESO │ EFECT │ Cambio billete│50 │ │
│ ║ 10:15   │ VENTA   │ EFECT │ Venta 001... │9.3│ │
│ ╚═════════╧═════════╧═══════╧═══════════════╧═══╝ │
│                                                   │
│ ╔═ RESUMEN DE CAJA ══════════════════════════╗ │
│ ║ Ventas Efectivo:        $ 9.32             ║ │
│ ║ Ingresos Efectivo:      $50.00             ║ │
│ ║ Egresos Efectivo:       $ 0.00             ║ │
│ ║                                            ║ │
│ ║ ► NETO EN EFECTIVO:     $159.32            ║ │
│ ║   (Apertura $100 + Ventas $9.32 +         ║ │
│ ║    Ingresos $50 - Egresos $0)             ║ │
│ ╚════════════════════════════════════════════╝ │
```

---

## PASO 5: MARÍA CIERRA CAJA (05:00 PM)

### Cuenta el dinero físico:
- Billetes y monedas: $159.50

```
┌─ Cerrar Caja ──────────────────────┐
│                                    │
│ Monto declarado: [159.50]          │
│                                    │
│ ┌─ Comparación ────────────────── │
│ │ Neto esperado:  $159.32         │ │
│ │ Declarado:      $159.50         │ │
│ │ ─────────────────────────────   │ │
│ │ ✓ DIFERENCIA: +$0.18 SOBRANTE  │ │
│ └─ ✓ CAJA CUADRADA (casi) ─────── │
│                                    │
│ Observación: [Sin problemas]       │
│                                    │
│          [CERRAR CAJA]             │
└────────────────────────────────────┘
```

### En el código:
```csharp
// GestionCaja.razor.cs
private async Task CerrarCaja()
{
    var r = await CajaSvc.CerrarAsync(
        id: 123,
        montoDeclarado: 159.50m,
        observacion: "Sin problemas"
    );
    // Ejecuta: Caja.sp_Caja_Cerrar
}
```

### En el SP:
```sql
EXEC Caja.sp_Caja_Cerrar
    @Id = 123,
    @MontoDeclarado = 159.5000,
    @ObservacionCierre = 'Sin problemas';
```

### Lógica del SP:

**1. Obtener datos de la sesión:**
```
@MontoApertura = 100.0000
@Estado = 'ABIERTA'
```

**2. Totalizar ventas por forma de pago:**
```sql
SELECT
    @TotalEfectivo = SUM(Monto WHERE Tipo='VENTA' AND FormaPago='EFECTIVO')
    @TotalTarjeta = ...
    @TotalTransferencia = ...
FROM Caja.MovimientosCaja WHERE SesionCajaId = 123;

Resultado:
@TotalEfectivo = 9.32
@TotalTarjeta = 0.00
@TotalTransferencia = 0.00
```

**3. Totalizar ingresos/egresos en efectivo:**
```sql
SELECT
    @IngresosEfectivo = SUM(Monto WHERE Tipo='INGRESO' AND FormaPago='EFECTIVO')
    @EgresosEfectivo = SUM(Monto WHERE Tipo='EGRESO' AND FormaPago='EFECTIVO')
FROM Caja.MovimientosCaja WHERE SesionCajaId = 123;

Resultado:
@IngresosEfectivo = 50.00
@EgresosEfectivo = 0.00
```

**4. Calcular NetoEfectivo:**
```
NetoEfectivo = MontoApertura + TotalEfectivo + IngresosEfectivo - EgresosEfectivo
             = 100.00 + 9.32 + 50.00 - 0.00
             = 159.32
```

**5. Calcular Diferencia:**
```
Diferencia = MontoDeclarado - NetoEfectivo
           = 159.50 - 159.32
           = +0.18 (SOBRANTE ✓)
```

**6. Actualizar sesión:**
```sql
UPDATE Caja.SesionesCaja
SET Estado = 'CERRADA',
    FechaCierre = GETDATE(),
    TotalEfectivo = 9.32,
    TotalTarjeta = 0.00,
    TotalTransferencia = 0.00,
    MontoDeclarado = 159.50,
    Diferencia = +0.18,
    ObservacionCierre = 'Sin problemas'
WHERE Id = 123;
```

### Resultado final en BD:

**Tabla `Caja.SesionesCaja`:**
```
Id  │ UsuarioId │ Estado  │ FechaApertura        │ FechaCierre          │ MontoApertura │ TotalEfectivo │ MontoDeclarado │ Diferencia │ ...
────┼───────────┼─────────┼──────────────────────┼──────────────────────┼───────────────┼───────────────┼────────────────┼────────────┼─────
123 │ 5         │ CERRADA │ 2024-03-15 09:00:00  │ 2024-03-15 17:00:00  │ 100.0000      │ 9.3200        │ 159.5000       │ +0.1800    │ ...
```

**Movimientos registrados:**
```
MovimientoCaja (SesionCajaId = 123):
  1. VENTA        EFECTIVO  9.32   (Factura 001-001-000000001)
  2. INGRESO      EFECTIVO  50.00  (Cambio billete)

Totales:
  Total Ventas Efectivo:    9.32
  Total Ingresos Efectivo:  50.00
  Total Egresos Efectivo:   0.00
  NetoEfectivo = 100 + 9.32 + 50 - 0 = 159.32
  MontoDeclarado = 159.50
  Diferencia = +0.18

Estado Final: ✓ CERRADA
```

---

## 📊 RESUMEN DEL CICLO COMPLETO

```
┌──────────────────────────────────────────────────────────────┐
│           CICLO COMPLETO DE UNA SESIÓN DE CAJA               │
└──────────────────────────────────────────────────────────────┘

09:00 ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━ 17:00

APERTURA                                                      CIERRE
  │                                                             │
  ├─ Caja: 123                                                 │
  │ Apertura: $100.00                                          │
  │ Estado: ABIERTA                                            │
  │                                                             │
  ├─ 10:15 VENTA $9.32 (Factura 001...001) ───┐              │
  │   └─ MovimientoCaja automático ────┐        │              │
  │                                    ▼        │              │
  │                            TotalEfectivo += 9.32           │
  │                                             │              │
  ├─ 11:30 INGRESO $50.00 (Cambio billete)    │              │
  │        │                                   │              │
  │        └─ MovimientoCaja manual            │              │
  │                                    ▼        │              │
  │                            IngresosEfectivo += 50          │
  │                                             │              │
  │ NetoEfectivo = 100 + 9.32 + 50 = 159.32  │              │
  │                                             │              │
  └─────────────────────────────────────────────┼─────────────┤
                                                │
                                       Cuenta físicamente:
                                       $159.50 ✓
                                                │
                                       Diferencia:
                                       159.50 - 159.32 = +0.18
                                                │
                                       Estado: CERRADA ✓

TABLA: Caja.SesionesCaja
┌──────────────────────────────────────────────────┐
│ Id: 123                                          │
│ Usuario: María García (Id=5)                     │
│ Estado: CERRADA                                  │
│ Apertura: $100.00                               │
│ TotalEfectivo: $9.32                            │
│ TotalTarjeta: $0.00                             │
│ TotalTransferencia: $0.00                       │
│ MontoDeclarado: $159.50                         │
│ Diferencia: +$0.18 (SOBRANTE)                   │
└──────────────────────────────────────────────────┘

TABLA: Caja.MovimientosCaja (SesionCajaId=123)
┌──────────────────────────────────────────────────┐
│ 1. VENTA      EFECTIVO  9.32 (Fact 001...001)  │
│ 2. INGRESO    EFECTIVO  50.00 (Cambio billete) │
└──────────────────────────────────────────────────┘

TABLA: Inventario.Kardex (Stock actualizado)
┌──────────────────────────────────────────────────┐
│ Coca-Cola (Bodega 2): 50 → 48 (venta -2)       │
│ Doritos (Bodega 2): 100 → 97 (venta -3)        │
└──────────────────────────────────────────────────┘

TABLA: Ventas.Facturas (Emitidas)
┌──────────────────────────────────────────────────┐
│ Id: 456                                          │
│ NumeroFactura: 001-001-000000001                │
│ SesionCajaId: 123 (Vinculada a caja)            │
│ Total: $9.32                                    │
│ Estado: EMITIDA                                 │
└──────────────────────────────────────────────────┘
```

---

## 📝 NOTAS IMPORTANTES

### ✓ Automatizaciones:
1. **MovimientoCaja creado automáticamente** cuando se registra factura con SesionCajaId
2. **Stock descuenta automáticamente** → sp_Kardex_Registrar
3. **Neto esperado calculado automáticamente** → en cierre
4. **Diferencia calculada automáticamente** → Diferencia = MontoDeclarado - NetoEfectivo

### ⚠ Validaciones:
1. Solo un usuario puede tener sesión ABIERTA a la vez
2. Movimientos solo se pueden registrar en sesión ABIERTA
3. Stock no se puede vender si no hay cantidad
4. Factura se vincula a caja si SesionCajaId ≠ NULL

### 🔄 Flujo de datos:

```
Usuario (UI) 
    ↓
    Servicio (Application)
    ↓
    Repositorio (Infrastructure)
    ↓
    Stored Procedure (SQL)
    ↓
    Base de Datos (Tablas)
    ↓
    ← Resultados
    
    Componente Blazor se actualiza
    UI refleja cambios en tiempo real
```

