# 📌 RESUMEN EJECUTIVO

## 🎯 ¿QUÉ HACE ESTE SISTEMA?

Este ERP gestiona **operaciones de punto de venta (POS)** con control de caja en tiempo real:

1. **Apertura de Caja**: Un usuario abre con monto inicial
2. **Ventas**: Se registran automáticamente en la caja
3. **Movimientos Manuales**: Ingresos/egresos en caja (cambiar billete, pagar servicios, etc.)
4. **Cierre de Caja**: Se calcula automáticamente si hay faltante/sobrante

---

## 🔗 TRES PROCESOS INTERCONECTADOS

### 1. APERTURA DE CAJA
```
Usuario abre sesión
└─ Ingresa: Bodega + Monto inicial ($100)
   └─ Sistema crea: SesionCaja ID=123 (ABIERTA)
```

**Archivos clave:**
- `GestionCaja.razor` → UI
- `SesionCajaService` → Lógica
- `sp_Caja_Abrir` → BD (SQL)

---

### 2. SISTEMA POS (Punto de Venta)
```
Vendedor:
1. Busca cliente
2. Agrega productos al carrito
3. Selecciona forma pago
4. Finaliza venta

Sistema automáticamente:
├─ Crea factura con SesionCajaId=123
├─ Registra movimiento en Caja
├─ Descuenta stock del inventario
└─ Calcula totales y cambio
```

**Archivos clave:**
- `POS.razor` → UI
- `FacturaService` → Lógica
- `sp_Factura_Insert` → BD (SQL) ⭐ INTEGRACIÓN

---

### 3. CIERRE DE CAJA
```
Usuario:
1. Cuenta el dinero físicamente
2. Declara monto
3. Registra observación

Sistema automáticamente:
├─ Calcula: Neto Esperado
│   = Apertura + VentasEfectivo + Ingresos - Egresos
├─ Calcula: Diferencia
│   = Dinero declarado - Neto esperado
└─ Marca sesión como CERRADA
```

**Archivos clave:**
- `GestionCaja.razor` → UI
- `SesionCajaService` → Lógica
- `sp_Caja_Cerrar` → BD (SQL)

---

## 🔑 INTEGRACIÓN CAJA ↔ VENTAS

**El punto crítico:**
```
Factura.SesionCajaId = 123
         ↓
         Vincula automáticamente
         ↓
Caja.MovimientosCaja
    (Tipo='VENTA', Monto=Total, FacturaId)
         ↓
GestionCaja.razor
    (Recarga tabla de movimientos)
         ↓
NetoEfectivo se actualiza automáticamente
```

**Sin esta vinculación**: La venta no se vería en caja
**Con esta vinculación**: Todo se sincroniza automáticamente

---

## 📊 FÓRMULA DE NETO ESPERADO

```
NetoEfectivo = Apertura + VentasEfectivo + IngresosEfectivo - EgresosEfectivo

Ejemplo:
  $100.00  (Abrió)
+ $   9.32 (Venta 1)
+ $   0.00 (Venta 2 en tarjeta, no cuenta)
+ $  50.00 (Ingreso: cambio billete)
- $   5.00 (Egreso: pago encomienda)
───────────
= $154.32  (Lo que DEBE haber físicamente)

Usuario cuenta: $154.50
Diferencia: $154.50 - $154.32 = +$0.18 (SOBRANTE ✓)
```

---

## 📁 ESTRUCTURA DE CARPETAS

```
Ventas (módulo principal)
├── Domain/
│   └── Ventas/
│       ├── SesionCaja.cs        ← Modelo de sesión
│       ├── MovimientoCaja.cs    ← Movimientos (venta/ingreso/egreso)
│       ├── Factura.cs           ← Modelo de factura
│       └── DetalleFactura.cs    ← Líneas de factura
├── Application/
│   ├── Services/
│   │   ├── SesionCajaService.cs ← Lógica de caja
│   │   └── FacturaService.cs    ← Lógica de ventas
│   └── Interfaces/
│       ├── ISesionCajaRepository.cs
│       └── IFacturaRepository.cs
├── Infrastructure/
│   └── Repositories/
│       ├── SesionCajaRepository.cs  ← Acceso a datos
│       └── FacturaRepository.cs     ← Acceso a datos
└── Database/
    └── stored_procedures/
        ├── sp_Caja_Abrir
        ├── sp_Caja_Cerrar
        ├── sp_Caja_Inserto/Movimiento
        ├── sp_Caja_GetMovimientos
        ├── sp_Factura_Insert         ← INTEGRACIÓN
        ├── sp_Factura_Anular
        └── sp_Kardex_Registrar       ← Descuento stock
```

---

## 🚀 FLUJO COMPLETO (Resumen)

```
1. USUARIO ABRE CAJA
   GestionCaja.razor
   └─ Click "ABRIR CAJA"
      └─ AbrirAsync(userId=5, bodegaId=2, monto=100)
         └─ sp_Caja_Abrir
            └─ INSERT SesionesCaja
               └─ Id=123 (ABIERTA)

2. USUARIO VENDE EN POS
   POS.razor
   └─ Click "FINALIZAR VENTA"
      └─ FacturaSvc.InsertAsync(factura con SesionCajaId=123)
         └─ sp_Factura_Insert
            ├─ INSERT Facturas
            ├─ INSERT DetallesFactura
            ├─ INSERT MovimientosCaja ⭐ AUTOMÁTICO
            └─ EXEC sp_Kardex_Registrar (descuenta stock)

3. USUARIO VE VENTA EN CAJA
   GestionCaja.razor
   └─ Movimientos se cargan
      ├─ GetMovimientos(sesionCajaId=123)
      └─ Tabla muestra la venta

4. USUARIO CIERRA CAJA
   GestionCaja.razor
   └─ Click "CERRAR CAJA"
      └─ CerrarAsync(id=123, montoDeclarado=159.50)
         └─ sp_Caja_Cerrar
            ├─ Suma ventas/ingresos/egresos
            ├─ Calcula NetoEfectivo = 159.32
            ├─ Calcula Diferencia = +0.18
            └─ UPDATE SesionesCaja
               └─ Estado = 'CERRADA'
```

---

## ⚙️ AUTOMATIZACIONES CLAVE

| Acción | Automático | Mediante | Resultado |
|--------|-----------|----------|-----------|
| Crear movimiento en caja | SÍ | sp_Factura_Insert | Aparece en tabla movimientos |
| Descuento de stock | SÍ | sp_Kardex_Registrar | Stock actualizado |
| Calcular Neto Esperado | SÍ | Propiedad NetoEfectivo | Se muestra en resumen |
| Calcular Diferencia | SÍ | sp_Caja_Cerrar | Se almacena en BD |
| Saldo cliente (crédito) | SÍ | sp_Factura_Insert | Cliente.SaldoDeudor actualizado |
| Número de factura | SÍ | sp_Factura_Insert | Generado secuencial |

---

## ⚠️ VALIDACIONES IMPORTANTES

### Apertura:
- ✓ Usuario no puede tener dos sesiones abiertas
- ✓ Bodega debe ser válida
- ✓ Monto debe ser ≥ 0

### Venta:
- ✓ Cliente requerido
- ✓ Bodega requerida
- ✓ Detalle con al menos 1 producto
- ✓ Cantidades > 0
- ✓ Precios > 0
- ✓ Sesión de caja debe estar ABIERTA (para POS)

### Cierre:
- ✓ Sesión debe estar ABIERTA
- ✓ Monto declarado ≥ 0
- ✓ Se calcula automáticamente la diferencia

---

## 🔍 DATOS ALMACENADOS

### Tabla: `Caja.SesionesCaja`
Guardar información de sesiones de caja abiertas/cerradas

### Tabla: `Caja.MovimientosCaja`
Registro detallado de cada operación (venta/ingreso/egreso)

### Tabla: `Ventas.Facturas`
Facturas emitidas, vinculadas a sesión de caja

### Tabla: `Ventas.DetallesFactura`
Líneas de cada factura

### Tabla: `Inventario.Kardex`
Movimientos de stock (entrada/salida)

---

## 🎓 CONCEPTOS CLAVE

**SesionCaja**: Período de operación desde apertura hasta cierre (1 usuario + 1 bodega)

**MovimientoCaja**: Cualquier operación que afecte el efectivo:
- VENTA: Automática (cliente compra)
- INGRESO: Manual (cambiar billete, cobrar deuda, etc.)
- EGRESO: Manual (pagar servicios, gastos, etc.)

**NetoEfectivo**: Lo que *debería* haber en caja según el sistema

**Diferencia**: Lo que *hay* menos lo que *debería* haber

**Origen**: Tipo de venta:
- POS: Directa en punto de venta
- PEDIDO: Pedido procesado
- DIRECTA: Otra forma

**TipoPago**: Modalidad:
- CONTADO: Se paga inmediatamente
- CREDITO: Se genera saldo a cobrar

---

## 🛠️ PERSONAS QUE USAN ESTO

1. **VENDEDOR** (Cajero)
   - Abre caja
   - Registra ventas
   - Registra ingresos/egresos
   - Cierra caja

2. **GERENTE**
   - Ve historial de cierres
   - Verifica cajas cuadradas
   - Audita diferencias

3. **CONTADOR**
   - Usa reportes de ventas
   - Reconcilia con banco
   - Audita transacciones

---

## 📈 INFORMES GENERADOS

Del sistema se pueden extraer:

1. **Cierre de Caja**: Resumen diario por vendedor
2. **Ventas por Forma Pago**: EFECTIVO vs TARJETA vs TRANSFERENCIA
3. **Productos Más Vendidos**: Top productos en período
4. **Historial de Sesiones**: Todas las cajas abiertas/cerradas
5. **Diferencias de Caja**: Sobrantes/faltantes por sesión

---

## 🔐 SEGURIDAD

- Cada sesión está asociada al usuario (UsuarioId)
- MovimientoCaja registra quién lo creó
- Facturas registran usuario vendedor
- Historial es auditable (FechaCreacion, FechaCierre)
- Sp deletes/updates no existen (solo lógicos)

---

## 💡 CASOS DE USO

### Caso 1: Cliente compra 2 Coca-Cola + 3 Doritos en POS
```
Sistema automáticamente:
├─ Crea factura
├─ Registra venta en Caja
├─ Descuenta 2x de stock Coca-Cola
├─ Descuenta 3x de stock Doritos
└─ Calcula cambio
```

### Caso 2: Vendedor necesita cambiar un billete roto
```
Usuario hace en Gestión de Caja:
├─ Tipo: INGRESO
├─ FormaPago: EFECTIVO
├─ Monto: 50.00
├─ Concepto: "Cambio billete roto"
└─ Sistema registra en MovimientosCaja
   └─ NetoEfectivo se actualiza
```

### Caso 3: Se cierra caja con $0.25 sobrante
```
Sistema:
├─ Calcula NetoEfectivo = $1,234.75
├─ Usuario declara = $1,235.00
├─ Diferencia = +$0.25 (SOBRANTE)
└─ Registra y permite cierre
```

---

## 📞 TROUBLESHOOTING

**P: No puedo abrir caja**
R: Probablemente tienes una abierta. Ciérrala primero.

**P: La venta no aparece en caja**
R: Verifica que SesionCajaId esté asignado en la factura.

**P: La diferencia no cuadra**
R: Calcula: Apertura + VentasEfectivo + Ingresos - Egresos = Neto
   Luego: Dinero contado - Neto = Diferencia

**P: El stock no disminuyó**
R: Se disminuye en BD via sp_Kardex_Registrar (tabla Kardex). Verifica que la venta haya sido procesada correctamente.

---

## 📚 DOCUMENTACIÓN DISPONIBLE

- **ANALISIS_CAJA_VENTAS.md**: Documentación técnica completa (proceso, código, SPs)
- **EJEMPLO_PRACTICO_FLUJO.md**: Ejemplo paso a paso con datos reales
- **GUIA_RAPIDA_REFERENCIA.md**: Referencia rápida de funciones y métodos
- **README.md**: Este documento (resumen ejecutivo)

---

## 🎯 PRÓXIMOS PASOS (Implementación)

1. ✅ Apertura/cierre de caja (completado)
2. ✅ Registración de movimientos (completado)
3. ✅ Integración caja-ventas (completado)
4. ✅ Descuento de stock (completado)
5. ⏳ Reportes avanzados (puede mejorarse)
6. ⏳ Multi-usuario simultáneo (validar concurrencia)
7. ⏳ Cierre de mes/período (puede agregarse)

---

**Última actualización:** 29/03/2026
**Versión:** 1.0

