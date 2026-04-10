# Matriz de Validación QA — End-to-End
## JAPI POS · ERP Modular · .NET 8 / Blazor Server / SQL Server

> **Propósito:** Guía operativa para auditar el sistema tras cada sprint.  
> Para cada proceso: pantallas involucradas → pasos → qué ocurre internamente → qué revisar en DB → errores indicativos → checklist.  
> Imprimir y usar como auditor propio. **No es documentación teórica.**

---

## Índice rápido

| # | Proceso | Módulos cruzados |
|---|---------|-----------------|
| P01 | Compra → Kardex → Asiento | Compras · Inventario · Contabilidad |
| P02 | Venta POS (EMITIDA) | Ventas · Inventario · Caja · Contabilidad |
| P03 | Venta en BORRADOR vs EMITIDA | Ventas · Inventario |
| P04 | Devolución de Venta | Ventas · Inventario · Contabilidad |
| P05 | Devolución de Compra | Compras · Inventario · Contabilidad |
| P06 | Cierre de Caja | Caja · Ventas |
| P07 | Anulación controlada de Factura | Ventas · Inventario |
| P08 | Períodos contables cerrados (guard) | Contabilidad · Ventas · Compras |
| P09 | Coherencia de Informes vs DB | Informes · Todas las tablas |
| P10 | CxP / CxC / IVA acumulado | Compras · Ventas · Contabilidad |
| P11 | Cierre Contable Mensual | Contabilidad |

---

## P01 — Compra → Kardex → Asiento contable

### Pantallas
- `/compras/ordenes` — `OrdenesCompra.razor`
- `/inventario/kardex` — `Kardex.razor`
- `/contabilidad/informes` — `InformesContables.razor`

### Pasos a ejecutar
1. Crear una OC con al menos 2 productos distintos, bodega asignada.
2. Agregar líneas de detalle (cantidad, costo unitario).
3. Hacer clic en **"Recibir"** → estado pasa a `RECIBIDA`.

### Qué ocurre internamente (SPs)
| Orden | SP | Efecto |
|------|----|--------|
| 1 | `Compras.sp_OrdenCompra_Insert` | Crea OC en estado `PENDIENTE` |
| 2 | `Compras.sp_OrdenCompra_DetalleSave` | Agrega líneas, solo si OC = `PENDIENTE` |
| 3 | `Compras.sp_OrdenCompra_Recibir` | Cambia a `RECIBIDA` → llama `Inventario.sp_Kardex_Registrar` (tipo `COMPRA`) por cada línea → recalcula costo promedio |
| 4 | `sp_Asiento_GenerarDesdeEvento` ('COMPRA') | Solo si hay `RubroEvento.RubroId` asignado para `COMPRA` |

### Qué revisar en DB
```sql
-- 1. OC en RECIBIDA
SELECT Id, Numero, Estado, FechaRecepcion FROM Compras.OrdenesCompra WHERE Id = @OC_ID;
-- Esperado: Estado = 'RECIBIDA', FechaRecepcion NOT NULL

-- 2. Movimientos Kardex generados
SELECT TipoMovimiento, Cantidad, CostoUnitario, CostoPromedio, DocumentoRef
FROM Inventario.Kardex WHERE DocumentoRef = @NumeroOC ORDER BY FechaMovimiento;
-- Esperado: 1 fila tipo 'COMPRA' por cada producto de la OC

-- 3. Stock actualizado en bodega
SELECT ProductoId, BodegaId, Stock FROM Inventario.StockPorBodega
WHERE ProductoId IN (SELECT ProductoId FROM Compras.DetalleOrdenCompra WHERE OrdenCompraId = @OC_ID);

-- 4. Asiento contable (si hay Rubro configurado)
SELECT * FROM Contabilidad.Asientos WHERE DocumentoRef = @NumeroOC;
```

### Errores indicativos
| Error SQL | Causa |
|-----------|-------|
| `Msg 50020: Solo se pueden modificar órdenes en estado PENDIENTE` | OC ya recibida o anulada |
| `Msg 50024: Solo se pueden recibir órdenes en estado PENDIENTE` | OC en estado incorrecto |
| Kardex no creado pero OC = RECIBIDA | SP `sp_Kardex_Registrar` falló silenciosamente — revisar logs |
| Asiento no creado | `RubroEvento` no tiene `RubroId` para 'COMPRA' — ir a `/contabilidad/config-contable` |

### Checklist ✔/✖
- [ ] OC cambia a `RECIBIDA` al hacer clic en Recibir
- [ ] `FechaRecepcion` se rellena en la OC
- [ ] Se crea 1 movimiento `COMPRA` en Kardex por cada producto
- [ ] El stock en `StockPorBodega` aumentó en la bodega indicada
- [ ] El `CostoPromedio` del producto se recalculó (no es igual al anterior si el costo era distinto)
- [ ] Si Rubro configurado: aparece asiento en Contabilidad > Informes, filtrado por fecha

---

## P02 — Venta POS (factura EMITIDA)

### Pantallas
- `/ventas/pos` — `POS.razor` (o `/ventas/pos-mobile`)
- `/ventas/gestion-caja` — `GestionCaja.razor`
- `/ventas/historial` — `HistorialVentas.razor`
- `/inventario/kardex` — `Kardex.razor`

### Pasos a ejecutar
1. Abrir sesión de caja si no hay una activa (`Caja.sp_Caja_Abrir`).
2. Agregar productos al carrito, seleccionar cliente (opcional: Consumidor Final).
3. Seleccionar forma de pago (CONTADO / CRÉDITO), ingresar monto pagado.
4. Emitir factura → estado `EMITIDA`.

### Qué ocurre internamente (SPs)
| Orden | SP | Efecto |
|------|----|--------|
| 1 | `Ventas.sp_Factura_Insert` con `@Estado = 'EMITIDA'` | Inserta factura + detalle |
| 2 | (dentro del mismo SP) `Inventario.sp_Kardex_Registrar` tipo `SAL` | Descuenta stock por bodega |
| 3 | (dentro del mismo SP) `Contabilidad.sp_Asiento_GenerarDesdeEvento` ('VENTA') | Genera asiento si hay Rubro |
| 4 | Caja acumula la venta automáticamente en `TotalEfectivo` / `TotalTarjeta` |

### Qué revisar en DB
```sql
-- 1. Factura emitida
SELECT NumeroFactura, Estado, Total, TipoPago, SaldoPendiente, SesionCajaId
FROM Ventas.Facturas WHERE NumeroFactura = @NF;
-- Esperado: Estado='EMITIDA', SaldoPendiente=0 si CONTADO pagado completo

-- 2. Kardex de salida
SELECT TipoMovimiento, Cantidad, CostoUnitario FROM Inventario.Kardex
WHERE DocumentoRef = @NF;
-- Esperado: 1 fila 'SAL' por cada producto

-- 3. Stock reducido
SELECT Stock FROM Inventario.StockPorBodega WHERE ProductoId = @PID AND BodegaId = @BID;

-- 4. Asiento contable generado
SELECT * FROM Contabilidad.Asientos WHERE DocumentoRef = @NF;
```

### Errores indicativos
| Error | Causa |
|-------|-------|
| `Stock insuficiente` | Stock en `StockPorBodega` < cantidad solicitada |
| Factura en estado `BORRADOR` al emitir | Lógica no pasó a `EMITIDA`; revisar `@Estado` al llamar Insert |
| Caja `SesionCajaId = NULL` en factura | No se abrió sesión de caja antes de vender |
| `SaldoPendiente > 0` en venta de contado | `MontoPagado < Total` — revisar UI del POS |

### Checklist ✔/✖
- [ ] Factura visible en Historial de Ventas con estado `EMITIDA`
- [ ] `NumeroFactura` con prefijo de secuencia correcto (ej: `VTA-000001`)
- [ ] Kardex tiene 1 movimiento `SAL` por producto
- [ ] Stock baja exactamente la cantidad vendida en la bodega de la sesión
- [ ] `SaldoPendiente = 0` para venta de contado pagada completa
- [ ] Cambio calculado correctamente si `MontoPagado > Total`
- [ ] Si crédito: `SaldoPendiente = Total`, `DiasCredito` asignado

---

## P03 — Venta en BORRADOR vs EMITIDA (comportamiento diferencial)

### Pantallas
- `/ventas/pos` o `/ventas/factura-directa`

### Regla de negocio crítica
> **BORRADOR no descuenta stock ni genera asiento.**  
> Solo `EMITIDA` activa el Kardex y la contabilidad.

### Pasos a ejecutar
1. Crear factura en estado `BORRADOR`.
2. Verificar que el stock NO cambió.
3. Emitir la misma factura (cambiar a `EMITIDA`).
4. Verificar que ahora sí descuenta stock y genera asiento.

### Qué revisar en DB
```sql
-- Después de BORRADOR: sin Kardex
SELECT COUNT(*) FROM Inventario.Kardex WHERE DocumentoRef = @NF;
-- Esperado: 0

-- Después de EMITIDA: con Kardex
SELECT COUNT(*) FROM Inventario.Kardex WHERE DocumentoRef = @NF;
-- Esperado: N (uno por producto)
```

### Checklist ✔/✖
- [ ] BORRADOR: stock sin cambios
- [ ] BORRADOR: sin asiento contable generado
- [ ] Emitir BORRADOR → stock se reduce
- [ ] Emitir BORRADOR → asiento generado (si Rubro configurado)
- [ ] No se puede volver de EMITIDA a BORRADOR

---

## P04 — Devolución de Venta

### Pantallas
- `/ventas/devoluciones` — `DevolucionVentas.razor`
- `/inventario/kardex` — verificación posterior

### Pasos a ejecutar
1. Buscar factura `EMITIDA` por número.
2. Seleccionar productos y cantidades a devolver.
3. Ingresar motivo (campo obligatorio).
4. Confirmar devolución → estado `PROCESADA`.

### Qué ocurre internamente
| Orden | SP | Efecto |
|------|----|--------|
| 1 | `Ventas.sp_DevolucionVenta_Insert` | Valida que factura = `EMITIDA`; crea cabecera en `PROCESADA` |
| 2 | (dentro del SP) `Inventario.sp_Kardex_Registrar` tipo `DEV_VTA` | Re-ingresa stock a bodega |
| 3 | `sp_Asiento_GenerarDesdeEvento` ('DEV_VENTA') | Si hay Rubro configurado |

### Qué revisar en DB
```sql
-- 1. Devolución creada
SELECT NumeroDevolucion, Estado, Total FROM Ventas.DevolucionesVenta
WHERE FacturaId = @FACTURA_ID;
-- Esperado: Estado = 'PROCESADA'

-- 2. Kardex de reingreso
SELECT TipoMovimiento, Cantidad FROM Inventario.Kardex
WHERE TipoMovimiento = 'DEV_VTA' AND DocumentoRef = @NumDev;
-- Esperado: 1 fila positiva por producto devuelto

-- 3. Stock repuesto
SELECT Stock FROM Inventario.StockPorBodega WHERE ProductoId = @PID AND BodegaId = @BID;
```

### Errores indicativos
| Error SQL | Causa |
|-----------|-------|
| `Msg 50060: Factura no encontrada o no está EMITIDA` | Número incorrecto o factura anulada |
| `Msg 50066: La devolución ya está anulada` | Se intenta procesar dos veces |
| Cantidad devuelta > vendida | Validación en UI debe impedirlo; si pasa, revisar SP |

### Checklist ✔/✖
- [ ] Solo acepta devolución de facturas `EMITIDA`
- [ ] Motivo es obligatorio (no permite guardar sin él)
- [ ] Kardex muestra movimiento `DEV_VTA` con cantidad positiva
- [ ] Stock subió en la bodega de la devolución
- [ ] Devolución aparece en historial con `NumeroDevolucion`
- [ ] No se puede anular dos veces la misma devolución

---

## P05 — Devolución de Compra

### Pantallas
- `/compras/devoluciones` — `DevolucionCompras.razor`

### Pasos a ejecutar
1. Seleccionar OC en estado `RECIBIDA`.
2. Indicar productos y cantidades a devolver al proveedor.
3. Confirmar → Kardex debe revertirse.

### Qué revisar en DB
```sql
-- Kardex de salida por devolución de compra
SELECT TipoMovimiento, Cantidad, DocumentoRef FROM Inventario.Kardex
WHERE TipoMovimiento = 'DEV_COM' AND DocumentoRef LIKE '%DEV%';

-- Stock reducido
SELECT Stock FROM Inventario.StockPorBodega WHERE ProductoId = @PID;
```

### Checklist ✔/✖
- [ ] Solo aparecen OCs en estado `RECIBIDA` para devolver
- [ ] Kardex genera movimiento `DEV_COM` con cantidad negativa (salida)
- [ ] Stock baja en la bodega
- [ ] Si hay Rubro `DEV_COMPRA` configurado: asiento generado

---

## P06 — Cierre de Caja

### Pantallas
- `/ventas/gestion-caja` — `GestionCaja.razor`
- `/ventas/informes/cierres` — `InformeCierresCaja.razor`

### Pasos a ejecutar
1. Verificar que la sesión esté `ABIERTA`.
2. Ingresar **monto declarado** de efectivo.
3. Hacer clic en **"Cerrar Caja"**.

### Qué ocurre internamente (`Caja.sp_Caja_Cerrar`)
- Suma todas las ventas de la sesión por tipo de pago.
- Calcula: `Diferencia = MontoDeclarado − (Apertura + VentasEfectivo + Ingresos − Egresos)`.
- Cambia estado a `CERRADA`.
- Rellena `TotalEfectivo`, `TotalTarjeta`, `TotalTransferencia`, `Diferencia`.

### Qué revisar en DB
```sql
SELECT Estado, MontoApertura, TotalEfectivo, TotalTarjeta,
       MontoDeclarado, Diferencia, FechaCierre
FROM Caja.SesionesCaja WHERE Id = @SID;
-- Esperado: Estado = 'CERRADA', FechaCierre NOT NULL

-- Facturas asociadas a la sesión
SELECT COUNT(*), SUM(Total) FROM Ventas.Facturas
WHERE SesionCajaId = @SID AND Estado = 'EMITIDA';
-- Esperado: coincide con TotalEfectivo + TotalTarjeta + TotalTransferencia (aprox.)

-- Movimientos extras (ingresos/egresos manuales)
SELECT TipoMovimiento, Monto, Concepto FROM Caja.MovimientosCaja
WHERE SesionCajaId = @SID;
```

### Errores indicativos
| Error | Causa |
|-------|-------|
| No aparece botón "Cerrar Caja" | No hay sesión `ABIERTA` para el usuario |
| `Diferencia` muy alta sin explicación | Movimientos manuales (`EGRESO`/`INGRESO`) no visibles en UI |
| Sesión no cierra | SP `sp_Caja_Cerrar` falló; revisar logs en `/seguridad/logs` |

### Checklist ✔/✖
- [ ] Sesión activa visible con montos acumulados en tiempo real
- [ ] `TotalEfectivo` suma solo facturas `EMITIDA` de pago `CONTADO`/`EFECTIVO`
- [ ] `TotalTarjeta` suma solo facturas con pago `TARJETA`
- [ ] La `Diferencia` es correcta: declarado − (apertura + ventas efectivo + ingresos − egresos)
- [ ] Estado pasa a `CERRADA` con `FechaCierre`
- [ ] No se puede cerrar una sesión ya `CERRADA`
- [ ] El informe de cierres muestra el cierre recién realizado

---

## P07 — Anulación controlada de Factura

### Pantallas
- `/ventas/historial` — `HistorialVentas.razor` (botón Anular)

### Reglas del negocio
- Solo facturas `EMITIDA` o `BORRADOR` se pueden anular.
- Motivo obligatorio (campo `@Motivo`).
- Si `EMITIDA`: el Kardex se revierte (entrada de stock).
- Si `BORRADOR`: no hay Kardex que revertir.

### Qué ocurre internamente (`Ventas.sp_Factura_Anular`)
1. Valida que motivo no sea vacío (error 50001).
2. Verifica que no esté ya `ANULADA` (error 50002).
3. Marca factura como `ANULADA` + rellena `MotivoAnulacion`, `FechaAnulacion`, `UsuarioAnulacion`.
4. Si `EMITIDA`: cursor sobre el detalle → `sp_Kardex_Registrar` tipo `ANU_VTA` (entrada) por cada producto.

### Qué revisar en DB
```sql
-- 1. Estado ANULADA
SELECT Estado, MotivoAnulacion, FechaAnulacion, UsuarioAnulacion
FROM Ventas.Facturas WHERE NumeroFactura = @NF;

-- 2. Kardex de reversión (solo si era EMITIDA)
SELECT TipoMovimiento, Cantidad FROM Inventario.Kardex
WHERE DocumentoRef = @NF AND TipoMovimiento = 'ANU_VTA';
-- Esperado: cantidad positiva (reingreso)

-- 3. Stock recuperado
SELECT Stock FROM Inventario.StockPorBodega WHERE ProductoId = @PID AND BodegaId = @BID;
```

### Errores indicativos
| Error SQL | Causa |
|-----------|-------|
| `Msg 50001: El motivo de anulación es obligatorio` | Campo vacío en UI |
| `Msg 50002: La factura ya está anulada` | Doble clic o intento repetido |
| Stock no se recuperó | Era `BORRADOR`, no `EMITIDA` — comportamiento correcto |

### Checklist ✔/✖
- [ ] No se puede anular sin motivo
- [ ] No se puede anular dos veces la misma factura
- [ ] Factura anulada no aparece en informes de ventas (o aparece marcada)
- [ ] SI era EMITIDA: `ANU_VTA` en Kardex con cantidad correcta
- [ ] Stock se recupera en la bodega original
- [ ] Los datos de auditoría (`FechaAnulacion`, `UsuarioAnulacion`) se guardan

---

## P08 — Períodos contables cerrados (guard de integridad)

### Pantallas
- `/contabilidad/config-global` (Tab "Ejercicios y Períodos") — `ConfigContableGlobal.razor`

### Objetivo del test
Verificar que el sistema **no permite** registrar asientos en períodos cerrados.

### Pasos a ejecutar
1. Cerrar el período actual (ej: Enero 2026) desde Config Contable Global.
2. Intentar hacer una venta con fecha en ese mes.
3. El asiento automático debe fallar (o no generarse).

### Qué ocurre internamente
`sp_Asiento_GenerarDesdeEvento` llama a `sp_PeriodoContable_GetEstado(@Anio, @Mes)`.  
Si devuelve `CERRADO`, el SP debe rechazar o saltar la generación del asiento.

### Qué revisar en DB
```sql
-- Estado del período
SELECT Anio, Mes, Estado FROM Contabilidad.PeriodoContable
WHERE Anio = 2026 AND Mes = 1;
-- Esperado: Estado = 'CERRADO'

-- No debe existir asiento en ese período tras la venta
SELECT * FROM Contabilidad.Asientos
WHERE YEAR(Fecha) = 2026 AND MONTH(Fecha) = 1
AND FechaCreacion > @FechaCierre;
```

### Checklist ✔/✖
- [ ] Período se cierra desde la UI sin error
- [ ] `FechaCierre` y `UsuarioCierre` quedan guardados
- [ ] Período reabierto vuelve a `ABIERTO`
- [ ] No se pueden crear asientos en períodos cerrados
- [ ] No se puede cerrar ejercicio si tiene períodos abiertos con movimientos (validación `sp_EjercicioFiscal_Cerrar`)

---

## P09 — Coherencia de Informes vs DB

### Pantallas
- `/ventas/informes/ventas` — `InformeVentas.razor`
- `/inventario/informes/stock` — `InformeStock.razor`
- `/inventario/informes/movimientos` — `InformeMovimientos.razor`
- `/contabilidad/informes` — `InformesContables.razor`
- `/compras/informes` — `InformeCompras.razor`

### Pasos a ejecutar
Tras ejecutar P01 + P02, verificar que los informes reflejan los datos reales.

### Verificaciones cruzadas
```sql
-- A. Ventas del día según UI vs DB
SELECT SUM(Total) FROM Ventas.Facturas
WHERE CAST(FechaEmision AS DATE) = CAST(GETDATE() AS DATE)
AND Estado = 'EMITIDA';

-- B. Stock actual según UI vs DB
SELECT p.Nombre, spb.Stock
FROM Inventario.StockPorBodega spb
INNER JOIN Inventario.Productos p ON p.Id = spb.ProductoId
ORDER BY p.Nombre;

-- C. Movimientos de inventario: suma de ENT - SAL = Stock actual
SELECT ProductoId,
  SUM(CASE WHEN TipoMovimiento IN ('COMPRA','DEV_VTA','AJU_ENT') THEN Cantidad ELSE 0 END) AS TotalEntradas,
  SUM(CASE WHEN TipoMovimiento IN ('SAL','DEV_COM','AJU_SAL') THEN Cantidad ELSE 0 END) AS TotalSalidas,
  SUM(CASE WHEN TipoMovimiento IN ('COMPRA','DEV_VTA','AJU_ENT') THEN Cantidad
           WHEN TipoMovimiento IN ('SAL','DEV_COM','AJU_SAL') THEN -Cantidad ELSE 0 END) AS StockCalculado
FROM Inventario.Kardex
GROUP BY ProductoId;

-- D. Comparar StockCalculado vs StockPorBodega
-- (Si difieren → datos sucios entre tablas)
```

### Checklist ✔/✖
- [ ] Total ventas del día en informe = suma DB con filtro `Estado='EMITIDA'`
- [ ] Stock en informe = stock en `StockPorBodega`
- [ ] Stock calculado desde Kardex ≈ stock en `StockPorBodega` (tolerancia 0)
- [ ] Asientos en informe contable = filas en `Contabilidad.Asientos`
- [ ] Informes respetan el filtro de fechas (no devuelven más allá del rango)
- [ ] Facturas anuladas `NO` aparecen en totales de ventas

---

## P10 — CxP / CxC / IVA acumulado

### Pantallas
- `/compras/informes/deuda` — `DeudaVsPagos.razor`
- `/ventas/historial` (filtro crédito)

### Conceptos a verificar

**CxC (Cuentas por Cobrar):**  
Facturas con `TipoPago = 'CREDITO'` y `SaldoPendiente > 0`.

**CxP (Cuentas por Pagar):**  
OCs recibidas con `NumeroFactura` del proveedor + saldo no pagado (según módulo de pagos).

**IVA acumulado:**  
`SUM(TotalImpuesto)` en facturas `EMITIDA` del período.

### Qué revisar en DB
```sql
-- CxC: saldo pendiente por cobrar
SELECT ClienteId, SUM(SaldoPendiente) AS TotalPendiente
FROM Ventas.Facturas
WHERE TipoPago = 'CREDITO' AND Estado = 'EMITIDA' AND SaldoPendiente > 0
GROUP BY ClienteId;

-- IVA ventas del mes
SELECT SUM(TotalImpuesto) AS IvaVentas
FROM Ventas.Facturas
WHERE Estado = 'EMITIDA'
  AND YEAR(FechaEmision) = 2026 AND MONTH(FechaEmision) = MONTH(GETDATE());

-- IVA compras del mes (crédito tributario)
SELECT SUM(d.Cantidad * d.CostoUnitario * 0.15) AS IvaCompras
FROM Compras.DetalleOrdenCompra d
INNER JOIN Compras.OrdenesCompra oc ON oc.Id = d.OrdenCompraId
WHERE oc.Estado = 'RECIBIDA'
  AND YEAR(oc.FechaRecepcion) = 2026 AND MONTH(oc.FechaRecepcion) = MONTH(GETDATE());
```

### Checklist ✔/✖
- [ ] Facturas a crédito tienen `SaldoPendiente = Total` (si no se registró pago parcial)
- [ ] El informe de deuda vs pagos lista todas las OCs recibidas con saldo
- [ ] IVA en ventas ≈ `TotalImpuesto` acumulado del mes (± decimales)
- [ ] Facturas anuladas no inciden en CxC (su `SaldoPendiente` debería ser 0 al anular)

---

## P11 — Cierre Contable Mensual

### Pantallas
- `/contabilidad/config-global` (Tab "Ejercicios y Períodos") — `ConfigContableGlobal.razor`
- `/contabilidad/informes` — balance antes y después del cierre

### Pasos a ejecutar
1. Verificar que todos los asientos del mes estén correctos en Informes Contables.
2. Cerrar el período desde la UI (botón 🔒 junto al mes).
3. Intentar generar un nuevo asiento en ese período → debe fallar.
4. Verificar que el período muestra `FechaCierre` y `UsuarioCierre`.

### Qué ocurre internamente (`Contabilidad.sp_PeriodoContable_Cerrar`)
1. Verifica que existe el período y está `ABIERTO`; error 50005 si no.
2. Actualiza `Estado = 'CERRADO'`, `FechaCierre = GETDATE()`, `UsuarioCierre = @Usuario`.

### Qué revisar en DB
```sql
-- Período cerrado
SELECT Mes, Estado, FechaCierre, UsuarioCierre
FROM Contabilidad.PeriodoContable WHERE Anio = 2026 AND Mes = @Mes;
-- Esperado: Estado='CERRADO', FechaCierre NOT NULL

-- Todos los períodos de un ejercicio
SELECT Mes, Descripcion, Estado FROM Contabilidad.PeriodoContable
WHERE Anio = 2026 ORDER BY Mes;

-- Ejercicio solo puede cerrarse si todos sus períodos están cerrados
SELECT Estado FROM Contabilidad.EjercicioFiscal WHERE Anio = 2026;
```

### Checklist ✔/✖
- [ ] Botón "Cerrar" solo visible en períodos `ABIERTO`
- [ ] Tras cerrar: badge cambia a "Cerrado" con fecha
- [ ] `UsuarioCierre` = usuario logueado en el sistema
- [ ] No se generan nuevos asientos en el período cerrado
- [ ] Se puede reabrir el período si el ejercicio está abierto
- [ ] No se puede reabrir si el ejercicio está cerrado (error 50006)
- [ ] Cierre de ejercicio fuerza el cierre de todos los períodos pendientes

---

## Apéndice — Consultas rápidas de diagnóstico

### Stock duplicado o negativo
```sql
SELECT ProductoId, BodegaId, Stock FROM Inventario.StockPorBodega
WHERE Stock < 0;
-- Si devuelve filas: stock en negativo, revisar movimientos Kardex del producto
```

### Facturas sin sesión de caja
```sql
SELECT NumeroFactura, Estado, FechaEmision FROM Ventas.Facturas
WHERE SesionCajaId IS NULL AND Estado = 'EMITIDA';
-- Solo facturas desde FacturaDirecta son aceptables sin sesión
```

### Asientos sin documento origen
```sql
SELECT * FROM Contabilidad.Asientos WHERE DocumentoRef IS NULL OR DocumentoRef = '';
-- No debe haber asientos huérfanos
```

### Kardex sin documento origen
```sql
SELECT * FROM Inventario.Kardex WHERE DocumentoRef IS NULL OR DocumentoRef = '';
```

### OCs en PENDIENTE con más de 30 días
```sql
SELECT Numero, FechaCreacion, ProveedorId FROM Compras.OrdenesCompra
WHERE Estado = 'PENDIENTE' AND FechaCreacion < DATEADD(DAY, -30, GETDATE());
```

### Usuarios con sesión caja abierta mayor a 24h
```sql
SELECT s.Id, u.NombreUsuario, s.FechaApertura
FROM Caja.SesionesCaja s
INNER JOIN Seguridad.Usuarios u ON u.Id = s.UsuarioId
WHERE s.Estado = 'ABIERTA'
  AND s.FechaApertura < DATEADD(HOUR, -24, GETDATE());
```

---

## Estado del QA por Sprint

| Sprint | Procesos validados | Resultado |
|--------|--------------------|-----------|
| Sprint actual | P01–P11 (primera revisión) | ⏳ Pendiente |

> Actualizar esta tabla tras cada sprint con los resultados reales.  
> Usar ✅ si todos los checkboxes pasaron, ⚠️ si hay observaciones, ❌ si falló.
