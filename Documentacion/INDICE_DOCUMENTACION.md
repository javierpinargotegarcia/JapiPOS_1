# 📖 ÍNDICE DE DOCUMENTACIÓN - SISTEMA DE CAJA Y VENTAS

---

## 🎯 ELIGE TU PUNTO DE ENTRADA

### 👤 Soy nuevo en el proyecto
**Comienza aquí:** [`README_CAJA_VENTAS.md`](README_CAJA_VENTAS.md)
- Qué es el sistema en 2 minutos
- Tres procesos principales explicados
- Fórmula del Neto Esperado
- Casos de uso reales

### 💻 Soy desarrollador
**Lee:** [`ANALISIS_CAJA_VENTAS.md`](ANALISIS_CAJA_VENTAS.md)
- Arquitectura completa (Domain/Application/Infrastructure)
- Modelos de datos con explicaciones
- Servicios y Repositorios
- Stored Procedures documentados línea por línea
- Diagramas de flujo
- Ejemplos de código

### 🧩 Necesito entender el flujo paso a paso
**Lee:** [`EJEMPLO_PRACTICO_FLUJO.md`](EJEMPLO_PRACTICO_FLUJO.md)
- Escenario real: María trabaja en POS
- Cada paso mostrado en UI, Backend y BD
- Tablas con datos antes/después
- Cálculos detallados
- Integraciones visibles

### ⚡ Necesito referencia rápida
**Consulta:** [`GUIA_RAPIDA_REFERENCIA.md`](GUIA_RAPIDA_REFERENCIA.md)
- Arquitectura resumida
- Lista de métodos principales
- Tabla de funciones
- Validaciones
- Equivalencias BD/App/UI

---

## 📚 DOCUMENTOS

### 1. `README_CAJA_VENTAS.md` ⭐ INICIO
**Tiempo de lectura:** 5-10 min
**Para:** Gerentes, nuevos usuarios, visión general
**Contiene:**
- Resumen ejecutivo
- Qué hace el sistema
- Tres procesos interconectados
- Integración caja-ventas visual
- Fórmula de Neto Esperado
- Estructura de carpetas
- Automatizaciones clave
- Personas que usan el sistema
- Casos de uso
- Troubleshooting

---

### 2. `ANALISIS_CAJA_VENTAS.md` 🔧 TÉCNICO COMPLETO
**Tiempo de lectura:** 30-45 min
**Para:** Desarrolladores, arquitectos, mantenimiento
**Contiene:**

#### **Sección 1: Proceso de Apertura de Caja**
- Modelos de datos (SesionCaja, MovimientoCaja)
- Servicio de aplicación (SesionCajaService)
- Repositorio (SesionCajaRepository)
- Stored Procedures explicados:
  - `sp_Caja_Abrir` (crear sesión)
  - `sp_Caja_Cerrar` (cierre y cálculo de diferencia)
  - `sp_Caja_InsertMovimiento` (registrar ingresos/egresos)
  - `sp_Caja_GetMovimientos` (obtener lista)
  - `sp_Caja_GetSesionActiva` (sesión abierta)
  - `sp_Caja_GetHistorial` (histórico)
- Componente Blazor (GestionCaja.razor)

#### **Sección 2: Proceso de Punto de Venta**
- Modelos (Factura, DetalleFactura)
- Servicio (FacturaService)
- Repositorio (FacturaRepository)
- Stored Procedure `sp_Factura_Insert` (⭐ INTEGRACIÓN CAJA):
  - Paso 1: Generar número
  - Paso 2: Insertar cabecera
  - Paso 3: Procesar líneas (JSON)
  - Paso 4: Calcular totales
  - Paso 5: Actualizar cabecera
  - **Paso 6: Registrar movimiento en caja automáticamente**
  - **Paso 7: Llamar sp_Kardex_Registrar (descuento stock)**
- Componente POS.razor

#### **Sección 3: Integración Caja-Ventas**
- Flujo de integración visual
- Cálculo de NetoEfectivo (fórmula)
- Registro de transacciones
- Impacto en stock
- Cierre y diferencia
- Diagrama general

---

### 3. `EJEMPLO_PRACTICO_FLUJO.md` 📊 CASO REAL
**Tiempo de lectura:** 20-30 min
**Para:** Entender cómo funciona en la práctica
**Contiene:**

#### **Paso 1: María abre caja (09:00 AM)**
- UI: Formular abierto
- Backend: Llamadas de servicio
- BD: SQL ejecutado
- Resultado: Tabla SesionesCaja con nueva fila

#### **Paso 2: María atiende primer cliente (10:15 AM)**
- Productos en carrito
- Cálculos de líneas
- **Integración: Caja + Stock + Factura automáticos**
- Tablas afectadas
- Datos antes/después

#### **Paso 3: María ve la venta en Caja (10:20 AM)**
- UI actualizada
- Movimiento visible en tabla
- NetoEfectivo recalculado

#### **Paso 4: Movimiento manual - Cambiar billete (11:30 AM)**
- UI y código
- BD inserta movimiento
- Vista actualizada

#### **Paso 5: María cierra caja (05:00 PM)**
- Cuenta dinero: $159.50
- Sistema calcula: Neto = $159.32
- Diferencia: +$0.18 (SOBRANTE)
- Diagrama de cierre

#### **Resumen visual**
- Tabla de caja.SesionesCaja
- Tabla de caja.MovimientosCaja
- Tabla de Inventario.Kardex
- Tabla de Ventas.Facturas

---

### 4. `GUIA_RAPIDA_REFERENCIA.md` ⚡ BÚSQUEDA RÁPIDA
**Tiempo de lectura:** 5-15 min (consulta mientras programas)
**Para:** Referencia rápida durante desarrollo
**Contiene:**

#### **Arquitectura Multicapa**
- Diagrama visual (Presentation → Application → Infrastructure → Database)
- Componentes en cada capa

#### **Modelos de Dominio**
- SesionCaja.cs (propiedades)
- MovimientoCaja.cs (propiedades)
- Factura.cs (propiedades)
- DetalleFactura.cs (propiedades)

#### **Métodos Principales**
1. **AbrirAsync** (parámetros, retorna, errores)
2. **InsertMovimientoAsync** (parámetros, retorna, errores)
3. **CerrarAsync** (parámetros, retorna, errores)
4. **InsertAsync (Factura)** (parámetros, retorna, automático)

#### **Funciones de Cálculo (Blazor)**
```csharp
TotalVentasEfectivo
TotalVentasTarjeta
TotalVentasTransferencia
TotalIngresos
TotalEgresos
NetoEfectivo
```

#### **Tabla de Referencia Rápida**
- Función → Ubicación → Parámetros → Retorna → Propósito

#### **Validaciones**
- Apertura (3 validaciones)
- Movimiento manual (3 validaciones)
- Cierre (3 validaciones)
- Factura (7 validaciones)

#### **Estados de UI**
- Sin sesión abierta
- Sesión abierta (ABIERTA)
- Sesión cerrada (CERRADA)

---

## 🗺️ MAPA MENTAL

```
SISTEMA DE CAJA Y VENTAS
├─ APERTURA
│  ├─ Modelo: SesionCaja
│  ├─ Servicio: SesionCajaService.AbrirAsync()
│  ├─ Repositorio: SesionCajaRepository.AbrirAsync()
│  ├─ SP: sp_Caja_Abrir
│  └─ UI: GestionCaja.razor → método AbrirCaja()
│
├─ MOVIMIENTOS
│  ├─ VENTA (automática)
│  │  └─ Desde: FacturaService.InsertAsync()
│  ├─ INGRESO (manual)
│  │  └─ Desde: GestionCaja.razor → método RegistrarMovimiento()
│  └─ EGRESO (manual)
│     └─ Desde: GestionCaja.razor → método RegistrarMovimiento()
│
├─ VENTAS POS
│  ├─ Modelo: Factura + DetalleFactura
│  ├─ Servicio: FacturaService.InsertAsync()
│  ├─ Repositorio: FacturaRepository.InsertAsync()
│  ├─ SP: sp_Factura_Insert (⭐ INTEGRACIÓN)
│  │  ├─ Paso 6: INSERT MovimientosCaja
│  │  └─ Paso 7: EXEC sp_Kardex_Registrar
│  └─ UI: POS.razor → método FinalizarVenta()
│
├─ CÁLCULOS CAJA
│  ├─ NetoEfectivo = Apertura + VentasEfectivo + Ingresos - Egresos
│  ├─ Diferencia = MontoDeclarado - NetoEfectivo
│  └─ UI: GestionCaja.razor → propiedad NetoEfectivo
│
└─ CIERRE
   ├─ Servicio: SesionCajaService.CerrarAsync()
   ├─ Repositorio: SesionCajaRepository.CerrarAsync()
   ├─ SP: sp_Caja_Cerrar
   │  ├─ Suma MovimientosCaja
   │  ├─ Calcula NetoEfectivo
   │  └─ Calcula Diferencia
   └─ UI: GestionCaja.razor → método CerrarCaja()
```

---

## 🔍 BÚSQUEDA RÁPIDA POR TEMA

### Quiero entender...

#### **La vinculación Caja ↔ Ventas**
→ `ANALISIS_CAJA_VENTAS.md` → Sección 3 (Integración Caja-Ventas)
→ `EJEMPLO_PRACTICO_FLUJO.md` → Paso 2 y Paso 3

#### **Cómo se calcula la Diferencia**
→ `README_CAJA_VENTAS.md` → "Fórmula de Neto Esperado"
→ `ANALISIS_CAJA_VENTAS.md` → `sp_Caja_Cerrar` (pasos 3-5)
→ `EJEMPLO_PRACTICO_FLUJO.md` → Paso 5

#### **Cómo se registra stock**
→ `ANALISIS_CAJA_VENTAS.md` → `sp_Factura_Insert` (Paso 7)
→ `EJEMPLO_PRACTICO_FLUJO.md` → Paso 2 (PASO 7)

#### **Qué métodos existen**
→ `GUIA_RAPIDA_REFERENCIA.md` → "Métodos Principales"
→ `GUIA_RAPIDA_REFERENCIA.md` → "Tabla de Referencia Rápida"

#### **Arquitectura del código**
→ `GUIA_RAPIDA_REFERENCIA.md` → "Arquitectura Multicapa"
→ `ANALISIS_CAJA_VENTAS.md` → Secciones 1.2 y 2.2

#### **Validaciones**
→ `GUIA_RAPIDA_REFERENCIA.md` → "Validaciones Importantes"
→ `ANALISIS_CAJA_VENTAS.md` → Cada servicio

#### **Casos de uso reales**
→ `README_CAJA_VENTAS.md` → "Casos de Uso"
→ `EJEMPLO_PRACTICO_FLUJO.md` → Todo el documento

#### **Errores y troubleshooting**
→ `README_CAJA_VENTAS.md` → "Troubleshooting"

---

## 📊 TABLA COMPARATIVA DOCUMENTOS

| Aspecto | README | ANALISIS | EJEMPLO | GUIA_RAPIDA |
|---------|--------|----------|---------|-------------|
| **Nivel Técnico** | Básico | Avanzado | Intermedio | Intermedio |
| **Tiempo Lectura** | 5-10 min | 30-45 min | 20-30 min | 5-15 min |
| **Código Completo** | ✗ | ✓ | Parcial | Resumen |
| **Ejemplos Reales** | ✗ | ✓ | ✓ | ✗ |
| **Visuales/Diagramas** | ✓ | ✓ | ✓ | ✓ |
| **Para: Gerentes** | ✓ | ✗ | ✗ | ✗ |
| **Para: Desarrolladores** | ✗ | ✓ | ✓ | ✓ |
| **Para: Referencia Rápida** | ✗ | ✗ | ✗ | ✓ |

---

## 🎓 RUTAS DE APRENDIZAJE RECOMENDADAS

### Ruta 1: Ejecutivo/Gerente (30 min)
1. `README_CAJA_VENTAS.md` (completo)
2. `EJEMPLO_PRACTICO_FLUJO.md` (Paso 1 y Paso 5)

### Ruta 2: Nuevo Desarrollador (2-3 horas)
1. `README_CAJA_VENTAS.md` (completo)
2. `EJEMPLO_PRACTICO_FLUJO.md` (completo)
3. `ANALISIS_CAJA_VENTAS.md` (secciones 1.1 a 1.5, 2.1 a 2.5)
4. `GUIA_RAPIDA_REFERENCIA.md` (arquitectura y métodos)

### Ruta 3: Desarrollador Experimentado (1-2 horas)
1. `ANALISIS_CAJA_VENTAS.md` (completo - enfoque en SPs)
2. `GUIA_RAPIDA_REFERENCIA.md` (métodos y validaciones)
3. `EJEMPLO_PRACTICO_FLUJO.md` (si hay duda)

### Ruta 4: Mantenimiento de código (1 hora)
1. `GUIA_RAPIDA_REFERENCIA.md` (arquitectura)
2. `ANALISIS_CAJA_VENTAS.md` (buscar SP específico)
3. `EJEMPLO_PRACTICO_FLUJO.md` (si hay duda)

---

## 🔗 ENLACES DIRECTOS A ARCHIVOS

| Documento | Archivo | Línea | Tema |
|-----------|---------|-------|------|
| Modelo de Caja | `SesionCaja.cs` | 1-30 | Propiedades |
| Modelo de Movimiento | `MovimientoCaja.cs` | 1-20 | Propiedades |
| Modelo de Factura | `Factura.cs` | 1-60 | Propiedades (incluye SesionCajaId) |
| Servicio de Caja | `SesionCajaService.cs` | 1-150 | Métodos principales |
| Repositorio de Caja | `SesionCajaRepository.cs` | 1-150 | SQL execution |
| Servicio de Factura | `FacturaService.cs` | 1-80 | Validaciones |
| Repositorio de Factura | `FacturaRepository.cs` | 1-150 | sp_Factura_Insert |
| UI Caja | `GestionCaja.razor` | 400-500 | Métodos AbrirCaja, CerrarCaja, etc. |
| UI POS | `POS.razor` | 1-200 | Interfaz de ventas |
| SP Apertura | `sp_Caja_Abrir` | Database | Crear sesión |
| SP Cierre | `sp_Caja_Cerrar` | Database | Calcular diferencia |
| SP Integración | `sp_Factura_Insert` | Database | **PASO 6: MovimientosCaja** |

---

## ✅ CHECKLIST DE LECTURA

- [ ] He leído `README_CAJA_VENTAS.md`
- [ ] Entiendo los 3 procesos principales
- [ ] Entiendo la fórmula de Neto Esperado
- [ ] He leído `EJEMPLO_PRACTICO_FLUJO.md`
- [ ] Entiendo el caso práctico de María
- [ ] He leído `ANALISIS_CAJA_VENTAS.md` (modelos)
- [ ] He leído `ANALISIS_CAJA_VENTAS.md` (servicios)
- [ ] He leído `ANALISIS_CAJA_VENTAS.md` (repositories)
- [ ] He leído `ANALISIS_CAJA_VENTAS.md` (SPs)
- [ ] He leído `GUIA_RAPIDA_REFERENCIA.md`
- [ ] Puedo explicar la integración caja-ventas
- [ ] Sé dónde buscar cada función
- [ ] Entiendo todas las validaciones

---

## 🆘 NECESITO AYUDA CON...

| Duda | Buscar en |
|------|-----------|
| "No entiendo qué es NetoEfectivo" | README (Fórmula) → EJEMPLO (Paso 5) |
| "No veo cómo se vincula caja con venta" | ANALISIS (Sección 3) → EJEMPLO (Paso 2-3) |
| "¿Dónde está el código de AbrirCaja?" | ANALISIS (1.5) → GUIA (Métodos) |
| "¿Cómo funciona el cierre?" | EJEMPLO (Paso 5) → ANALISIS (sp_Caja_Cerrar) |
| "¿Qué validaciones hay?" | GUIA (Validaciones) → ANALISIS (cada servicio) |
| "Necesito el SQL del SP" | ANALISIS (Database Layer) |
| "¿Cómo se descuenta stock?" | ANALISIS (sp_Factura_Insert Paso 7) → EJEMPLO (Paso 2) |
| "¿Qué métodos puedo llamar?" | GUIA (Tabla de Referencia) |

---

**Última actualización: 30/03/2026**
**Versión: 2.0 — Incluye: POS Móvil, Pedidos Móvil, ExcelExportService, Paginador, InformeGeneralCierres, Dashboard KPIs, Roles bulk permisos**

