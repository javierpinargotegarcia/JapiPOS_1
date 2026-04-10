# 🏦 Módulo de Configuración Contable — Guía para No Contadores

> **¿Para quién es esta guía?**
> Para administradores del sistema, desarrolladores y personas que necesitan configurar el ERP pero no tienen formación contable.

---

## ¿Qué hace este módulo?

Es el **panel de control central** de toda la contabilidad del sistema. Antes de emitir facturas, registrar compras o cerrar el mes, el sistema necesita saber ciertas cosas sobre tu empresa. Este módulo es donde se configuran esas cosas.

Piénsalo como la **ficha técnica del negocio** para efectos fiscales y contables.

---

## Las 4 secciones del módulo

### 🇪🇨 Sección 1 — Datos SRI

**¿Qué es?** Tu identificación ante el Servicio de Rentas Internas (SRI) de Ecuador.

| Campo | ¿Qué poner? | Ejemplo |
|---|---|---|
| RUC | El número de RUC de tu empresa. 10 dígitos si eres persona natural, 13 si eres empresa. | `1791234567001` |
| Razón Social | El nombre legal exacto como aparece en el SRI | `COMERCIAL XYZ S.A.` |
| Nombre Comercial | Cómo se conoce el negocio popularmente (opcional) | `Tienda XYZ` |
| Régimen Tributario | Cómo tributa tu empresa (ver abajo) | `GENERAL` |
| Tipo Contribuyente | Si eres persona natural o empresa/sociedad | `SOCIEDAD` |
| Obligado a Contabilidad | ¿El SRI te obliga a llevar contabilidad? | ✅ Sí |
| Agente de Retención | ¿Tienes resolución del SRI para retener impuestos a tus proveedores? | ✅ / ❌ |
| Ejercicio Fiscal Activo | El año en el que estás trabajando actualmente | `2026` |

#### ¿Qué régimen elegir?

| Régimen | ¿Cuándo aplica? |
|---|---|
| **GENERAL** | Empresas con ingresos anuales mayores a $300.000. Deben llevar contabilidad completa. |
| **RIMPE Emprendedor** | Negocios pequeños con ingresos entre $20.000 y $300.000. Contabilidad simplificada. |
| **RIMPE Negocio Popular** | Negocios muy pequeños con ingresos menores a $20.000. El más simplificado. |

#### ¿Qué es el Agente de Retención?
Cuando compras algo a un proveedor, normalmente ellos cobran el 100% del valor. Un **Agente de Retención** tiene autorización del SRI para **descontarle al proveedor un porcentaje** (llamado retención) y pagarlo directamente al SRI en nombre del proveedor. Si tu empresa tiene esta autorización, activa esta opción y pega el número de resolución que el SRI te entregó.

---

### 📊 Sección 2 — Tasas de IVA

**¿Qué es?** El IVA (Impuesto al Valor Agregado) es el impuesto que cobras en cada venta y que pagas en cada compra. En Ecuador hay varias tasas según el tipo de producto.

#### Las tasas preconfiguradas para Ecuador:

| Código | % | ¿Cuándo se usa? | Código SRI |
|---|---|---|---|
| **IVA15** | 15% | Mayoría de productos y servicios — tarifa general vigente desde 2025 | `4` |
| **IVA5** | 5% | Bienes de uso masivo (canasta básica ampliada) | `5` |
| **IVA0** | 0% | Alimentos básicos, medicamentos, exportaciones | `2` |
| **NOOBJ** | 0% | Servicios que no "entran" al IVA (ej: servicios financieros) | `6` |
| **EXENTO** | 0% | Productos expresamente excluidos por ley | `7` |

> ⚠️ **¿Por qué importan los Códigos SRI?** Cuando envíes reportes al SRI (por ejemplo el Anexo Transaccional), el sistema necesita codificar cada venta con el código correcto. Si este número está mal, el SRI puede rechazar tu declaración.

#### ¿Cuál marcar como "Predeterminado"?
La tasa marcada como predeterminada es la que el sistema aplicará **automáticamente** en el POS cuando crees un nuevo producto sin especificar tasa. Normalmente debe ser **IVA15** (15%).

---

### 📅 Sección 3 — Ejercicios y Períodos

**¿Qué es un Ejercicio Fiscal?**
Un ejercicio fiscal es simplemente **un año de operaciones contables**. En Ecuador el ejercicio fiscal es siempre del 1 de enero al 31 de diciembre.

**¿Qué es un Período Contable?**
Cada mes del año (enero, febrero, marzo...). Son las "cajas" donde se guardan todos los movimientos de ese mes.

#### ¿Para qué sirve abrir/cerrar períodos?

Piénsalo así: cuando cierras un período estás diciendo **"este mes ya está revisado y aprobado, nadie puede modificar nada de él"**. Esto es fundamental para la integridad contable:

```
Enero 2026 ─── CERRADO ───► No admite más asientos
Febrero 2026 ── CERRADO ───► No admite más asientos
Marzo 2026 ──── ABIERTO ───► Se pueden registrar operaciones
Abril 2026 ───── ABIERTO ───► Se pueden registrar operaciones
```

#### Flujo normal de trabajo:

1. Al terminar el mes (ej: enero), el contador revisa que todo esté correcto.
2. Cuando todo está OK, **cierra el período de enero**.
3. A partir de ese momento, el sistema **no permite** registrar facturas ni compras con fecha de enero (aunque sean retroactivas).
4. Si el contador encuentra un error después, puede **reabrir** el período, corregir y volver a cerrar.

> ⚠️ **Importante:** Un ejercicio fiscal solo puede cerrarse cuando ya no necesitas registrar NINGÚN movimiento en ese año. Al cerrar el ejercicio, **todos sus meses quedan cerrados permanentemente**.

#### Crear un nuevo ejercicio:
Al inicio de cada año nuevo, crea el ejercicio fiscal del nuevo año (ej: 2027). El sistema generará automáticamente los 12 períodos mensuales, todos en estado **ABIERTO**.

---

### 🗂 Sección 4 — Cuentas Predeterminadas

**¿Qué es una cuenta contable?**
En contabilidad, cada tipo de movimiento de dinero tiene un "cajón" donde se registra. Esos cajones se llaman **cuentas contables**. Por ejemplo:
- La cuenta "Caja General" registra el efectivo físico.
- La cuenta "IVA en Ventas" registra el IVA que cobras a tus clientes.
- La cuenta "Costo de Ventas" registra cuánto te costó lo que vendiste.

**¿Qué son las cuentas predeterminadas?**
Son las cuentas que el sistema usará **automáticamente** para generar los asientos contables cuando procesa una venta, una compra, etc. Sin estas cuentas configuradas, el sistema no sabe a qué "cajón" enviar cada tipo de movimiento.

#### Las cuentas que debes configurar:

| Parámetro | ¿Para qué sirve? | Típicamente es... |
|---|---|---|
| `IVA_VENTAS` | El IVA que cobras a tus clientes (es una deuda con el SRI) | Una cuenta de **Pasivo** |
| `IVA_COMPRAS` | El IVA que pagas en tus compras (crédito contra el IVA de ventas) | Una cuenta de **Activo** |
| `RET_FUENTE_PAG` | Retenciones que retienes a tus proveedores y debes pagar al SRI | Una cuenta de **Pasivo** |
| `RET_IVA_PAG` | Retenciones de IVA que retienes y debes pagar al SRI | Una cuenta de **Pasivo** |
| `RET_FUENTE_REC` | Retenciones que tus clientes te aplican a ti | Una cuenta de **Activo** |
| `DESCUENTOS_VENTAS` | Los descuentos que das a tus clientes | Reducción de **Ingresos** |
| `COSTO_VENTAS` | Cuánto te costó lo que vendiste | Una cuenta de **Costo** |
| `INVENTARIO` | El valor de tu mercadería en bodega | Una cuenta de **Activo** |
| `CXP_PROVEEDORES` | Lo que le debes a tus proveedores | Una cuenta de **Pasivo** |
| `CXC_CLIENTES` | Lo que te deben tus clientes a crédito | Una cuenta de **Activo** |
| `CAJA_GENERAL` | El efectivo físico en caja | Una cuenta de **Activo** |
| `VENTAS` | Los ingresos por ventas | Una cuenta de **Ingreso** |
| `ICE_VENTAS` | Impuesto a Consumos Especiales (solo si vendes licores, tabacos, etc.) | Una cuenta de **Pasivo** |

> 💡 **Consejo práctico:** Para asignar las cuentas correctas, tu contador debe indicarte los códigos del Plan de Cuentas de tu empresa que correspondan a cada parámetro. Una vez configurado, el sistema genera los asientos automáticamente en cada operación.

---

## ¿Qué pasa si no configuro esto?

| Sección no configurada | Consecuencia |
|---|---|
| Datos SRI incompletos | El SRI podría rechazar tus comprobantes electrónicos |
| Tasa IVA sin predeterminada | El POS no sabrá qué IVA aplicar por defecto |
| Sin ejercicio fiscal activo | No se podrán registrar operaciones contables |
| Períodos sin gestionar | Se podrían modificar meses ya declarados al SRI (riesgo fiscal) |
| Cuentas predeterminadas vacías | Los asientos contables automáticos no se generarán correctamente |

---

## Preguntas frecuentes

**¿Puedo reabrir un período ya cerrado?**
Sí, pero solo si el Ejercicio Fiscal de ese año sigue abierto. Un contador autorizado puede reabrirlo, hacer la corrección y volver a cerrarlo. Cada cierre y reapertura queda registrado con fecha y usuario.

**¿Cada cuánto debo cerrar períodos?**
Lo recomendable es cerrar cada mes después de que el contador haya revisado y aprobado todos los movimientos. No hay una fecha obligatoria, pero es buena práctica cerrar dentro de los primeros 10 días del mes siguiente.

**¿Qué pasa si cambio la tasa de IVA a mitad de año?**
El sistema guarda la `Fecha de Vigencia` de cada tasa. Actualiza el porcentaje y la fecha a partir de cuando aplica el cambio. Las facturas antiguas no se ven afectadas porque guardan el valor del IVA al momento de emitirse.

**¿Debo crear un nuevo ejercicio fiscal cada año?**
Sí. Al inicio de cada año crea el ejercicio del nuevo año desde la sección "Ejercicios y Períodos". El sistema genera los 12 meses automáticamente. Recuerda también actualizar el **Ejercicio Fiscal Activo** en la sección de Datos SRI.

---

*Módulo implementado como parte del plan de mejoras A.5 — JAPI POS ERP Modular*
