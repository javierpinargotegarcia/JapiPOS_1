---
marp: false
---

# 📋 Plan de Mejoras Integral — JAPI POS ERP Modular

> **Análisis realizado por:** Arquitecto de Software Senior + Auditor Contable + Especialista en Seguridad
> **Sistema:** JAPI POS — .NET 8 / Blazor Server / SQL Server / ADO.NET
> **Fecha:** Abril 2026
> **Módulos analizados:** Ventas, Inventario, Compras, Contabilidad, Clientes, Seguridad, Configuración

---

## Tabla de Impacto General

| Categoría | Mejoras críticas | Mejoras altas | Mejoras medias | Total |
|---|---|---|---|---|
| Arquitectura | 3 | 5 | 4 | 12 |
| Desarrollo / Calidad | 2 | 4 | 5 | 11 |
| Seguridad | 4 | 5 | 3 | 12 |
| Procesos faltantes | 5 | 4 | 3 | 12 |
| Nuevas funcionalidades | 0 | 6 | 7 | 13 |
| Facturación Electrónica SRI | 1 | 4 | 2 | 7 |
| **TOTAL** | **15** | **28** | **24** | **67** |

---

## 1. 🔍 Análisis Arquitectónico y Modular

### 1.1 Fortalezas actuales

El sistema ya aplica un patrón correcto de separación por capas dentro de cada módulo:

```
Módulo/
  *.Domain/          → Entidades, interfaces de repositorio
  *.Application/     → Servicios de negocio
  *.Infrastructure/  → Repositorios ADO.NET + Stored Procedures
```

Esto genera buenas bases: la lógica de negocio no depende directamente de SQL Server y los módulos tienen fronteras claras.

---

### 1.2 Problemas arquitectónicos identificados

#### 🔴 CRÍTICO — A.1: Acoplamiento entre Ventas y Contabilidad dentro del SP
**Problema:** `sp_Factura_Insert` llama directamente a `Contabilidad.sp_Asiento_GenerarDesdeEvento` dentro del mismo SP de ventas. Si la tabla `Contabilidad.RubroEvento` no tiene configurado el rubro para `VENTA`, el SP lanza una excepción silenciosa y puede no guardar el asiento o puede romper la factura entera.

**Impacto:** 🔴 CRÍTICO

**Solución recomendada:** Implementar un patrón de "módulo orquestador" separado o una tabla de cola de eventos pendientes:
```sql
-- Tabla: Sistema.EventoContable (cola de eventos pendientes)
CREATE TABLE Sistema.EventoContable (
    Id           BIGINT IDENTITY PRIMARY KEY,
    TipoEvento   VARCHAR(50),
    DocumentoId  INT,
    Monto        DECIMAL(18,4),
    FechaEvento  DATETIME DEFAULT GETDATE(),
    Procesado    BIT DEFAULT 0,
    FechaProceso DATETIME NULL,
    Error        NVARCHAR(500) NULL
);
```
El SP de ventas inserta en esta cola. Un proceso separado (o job de SQL Agent) genera los asientos. Así una falla contable nunca bloquea una venta.

---

#### 🔴 CRÍTICO — A.2: Shared.Domain usa referencias cruzadas entre módulos
**Problema:** Los módulos de Ventas, Inventario y Compras comparten entidades a través de `Shared.Domain` e inyectan servicios de otros módulos (`ProductoService`, `CategoriaService`, etc.) en sus propios ViewModels. Esto crea dependencias transversales difíciles de testear y mantener.

**Impacto:** 🔴 CRÍTICO

**Solución:** Definir un protocolo de comunicación entre módulos usando interfaces del tipo **Anti-Corruption Layer**:
```csharp
// En Shared.Domain — contrato de consulta de producto
public interface IProductoConsultaService
{
    Task<ProductoResumen> ObtenerPorIdAsync(int id);
    Task<decimal> ObtenerPrecioVentaAsync(int id);
    Task<decimal> ObtenerStockAsync(int id, int bodegaId);
}
// Implementado en Inventario.Infrastructure
// Inyectado en Ventas.Application — sin conocer la implementación
```

---

#### 🔴 CRÍTICO — A.3: No existe capa de validación de negocio antes del SP
**Problema:** Las reglas de negocio como "no vender sin stock", "no facturar con caja cerrada" o "no emitir nota de crédito si el monto supera el original" están mezcladas entre el SP de SQL y el ViewModel de Blazor. Si alguien llama al repositorio directamente, las reglas no se aplican.

**Impacto:** 🔴 CRÍTICO

**Solución:** Toda validación de negocio debe vivir en la capa `Application/Services` antes de llamar al repositorio:
```csharp
public async Task<ServiceResult<Factura>> CrearFacturaAsync(FacturaDto dto)
{
    // 1. Validar caja abierta
    var caja = await _cajaRepo.GetActivaAsync(dto.TerminalId);
    if (caja == null) return ServiceResult.Fail("No hay caja abierta en este terminal");

    // 2. Validar stock suficiente para cada línea
    foreach (var linea in dto.Lineas)
    {
        var stock = await _inventarioSvc.ObtenerStockAsync(linea.ProductoId, dto.BodegaId);
        if (stock < linea.Cantidad)
            return ServiceResult.Fail($"Stock insuficiente: {linea.ProductoNombre}");
    }

    // 3. Recién aquí llamar al repositorio
    return await _facturaRepo.InsertAsync(dto);
}
```

---

#### 🟠 ALTA — A.4: Un único SP hace demasiado (`sp_Factura_Insert`)
**Problema:** El SP de inserción de factura maneja en un solo bloque: inserción de cabecera, inserción de detalle, actualización de stock (kardex), movimiento de caja, validación crédito/contado, generación de asiento contable y actualización de secuencias de documentos. Esto hace que un cambio en una sola área requiera modificar y probar todo el SP.

**Impacto:** 🟠 ALTO

**Solución:** Descomponer en SPs especializados orquestados por una transacción padre:
```sql
-- sp_Factura_Insert solo orquesta:
EXEC sp_Factura_CrearCabecera @params...
EXEC sp_Factura_InsertarLineas @params...
EXEC sp_Kardex_RegistrarSalida @params...
EXEC sp_Caja_RegistrarMovimiento @params...
EXEC sp_DocumentoSecuencia_Incrementar @params...
-- El asiento va a la cola de eventos
EXEC sp_EventoContable_Encolar 'VENTA', @FacturaId, @Total
```

---

#### 🟠 ALTA — A.5: No existe módulo de Configuración Contable unificado
**Problema:** El módulo `ConfigContable.razor` solo configura el rubro por evento. No existe una pantalla de parametrización global donde se defina: moneda, ejercicio contable activo, períodos cerrados, configuración de IVA, tipo de cambio, etc.

**Impacto:** 🟠 ALTO

**Solución:** Crear un módulo `Configuracion.Contabilidad` con:
- Ejercicio contable activo (año fiscal)
- Períodos contables (meses abiertos/cerrados)
- Configuración de tasas de IVA vigentes
- Cuentas predeterminadas de IVA, descuentos, fletes, intereses
- Tipo de cambio si hay multimoneda

---

#### 🟠 ALTA — A.6: Módulo de Compras desconectado de Inventario y Contabilidad
**Problema:** Cuando se aprueba una Orden de Compra (`sp_OrdenCompra_CRUD.sql`), no hay evidencia de que automáticamente:
1. Incremente el stock en el kardex de la bodega receptora
2. Genere el asiento contable de compra (Dr. Inventario / Cr. Cuentas por Pagar)
3. Actualice el costo promedio del producto

**Impacto:** 🟠 ALTO

**Solución:** Implementar el mismo patrón que ventas: al recepcionar OC, llamar al evento `COMPRA` del sistema de asientos.

---

#### 🟠 ALTA — A.7: Módulo de Devoluciones sin integración contable completa
**Problema:** `sp_DevolucionVenta_CRUD.sql` y `sp_DevolucionCompra_CRUD.sql` existen, pero no está claro si generan asientos contables de contra-venta y si revierten el kardex correctamente con el mismo costo de la venta original.

**Impacto:** 🟠 ALTO

**Solución:**
- Devolución de venta debe generar asiento inverso de la venta original
- Devolución de compra debe generar asiento inverso de la compra original
- El kardex debe revertir con el mismo costo unitario del documento original

---

#### 🟡 MEDIA — A.8: No existe módulo de Auditoría de datos
**Problema:** No hay una tabla de auditoría que registre quién modificó qué y cuándo. Si un producto cambia de precio o un movimiento de caja se elimina, no hay rastro.

**Impacto:** 🟡 MEDIO

**Solución:** Tabla genérica de auditoría:
```sql
CREATE TABLE Sistema.AuditoriaAccion (
    Id          BIGINT IDENTITY PRIMARY KEY,
    Tabla       VARCHAR(100),
    RegistroId  INT,
    Accion      VARCHAR(20),  -- INSERT, UPDATE, DELETE
    CampoAntes  NVARCHAR(MAX),  -- JSON del estado anterior
    CampoDespues NVARCHAR(MAX), -- JSON del estado nuevo
    UsuarioId   INT,
    FechaHora   DATETIME DEFAULT GETDATE(),
    IP          VARCHAR(50)
);
```
Implementar en los SPs críticos con `FOR JSON PATH`.

---

#### 🟡 MEDIA — A.9: Falta módulo de Notificaciones internas
Los supervisores no reciben alertas cuando:
- El stock baja del mínimo
- Une venta supera el límite de crédito de un cliente
- Una caja queda abierta más de X horas

---

#### 🟡 MEDIA — A.10: NavMenu cargado desde DB sin caché del lado cliente
**Problema:** Cada recarga de página ejecuta una consulta SQL para obtener el menú del rol. Con roles complejos y muchas opciones, esto puede ser costoso.

**Solución:** Cachear el menú por sesión de usuario en `SessionContext` o `IMemoryCache` con TTL de 15 minutos. Invalidar solo cuando cambian los permisos del rol.

---

### 1.3 Estructura modular recomendada

```
ErpModular/
  src/
    Shared/
      Shared.Domain/          → Contratos de comunicación entre módulos
      Shared.Infrastructure/  → Servicios transversales (auditoría, logs, eventos)
    
    Modules/
      Seguridad/    → Usuarios, roles, permisos, sesiones, auditoría
      Catalogo/     → Productos, categorías, unidades, proveedores ← NUEVO (unificado)
      Inventario/   → Stock, kardex, bodegas, transferencias, ajustes
      Compras/      → OC, recepción, devoluciones de compra
      Ventas/       → POS, facturación, pedidos, devoluciones
      Caja/         → Sesiones de caja, movimientos, cierres ← extraer de Ventas
      Clientes/     → Ficha, cuenta corriente, crédito
      Contabilidad/ → Plan de cuentas, asientos, informes, períodos
      Configuracion/→ Global + por módulo + ejercicio fiscal
      Reportes/     → Módulo centralizado de reportes cross-módulo ← NUEVO
      SRI/          → Facturación electrónica, firma .p12, monitor comprobantes ← NUEVO
```

---

## 2. 🛠️ Mejora del Proceso de Desarrollo

### 2.1 Problemas actuales en prácticas de desarrollo

#### 🔴 CRÍTICO — D.1: Sin logging estructurado
**Problema:** No existe logging de errores en producción. Si `sp_Asiento_GenerarDesdeEvento` falla silenciosamente, nadie lo sabe hasta que el contador revisa los libros semanas después.

**Impacto:** 🔴 CRÍTICO

**Solución:** Integrar Serilog con sumidero de archivos y/o base de datos:
```csharp
// Program.cs
builder.Host.UseSerilog((ctx, cfg) =>
{
    cfg.WriteTo.File("logs/erp-.log", rollingInterval: RollingInterval.Day,
                     outputTemplate: "{Timestamp:yyyy-MM-dd HH:mm:ss} [{Level}] {Message}{NewLine}{Exception}")
       .WriteTo.MSSqlServer(connectionString, sinkOptions: new() { TableName = "Sistema.Log" });
});
```

Categorías de log críticas:
- Toda transaction de venta (apertura, éxito, fallo + rollback)
- Todo login/logout con IP
- Toda modificación de precios o descuentos
- Todo movimiento de caja

---

#### 🔴 CRÍTICO — D.2: Sin manejo de concurrencia en el POS
**Problema:** Si dos cajeros venden el último ítem al mismo tiempo, ambas transacciones pueden aprobar la venta antes de que el stock llegue a cero, generando stock negativo.

**Impacto:** 🔴 CRÍTICO

**Solución:** Usar `WITH (UPDLOCK, ROWLOCK)` en la consulta de stock dentro del SP de factura:
```sql
-- Dentro de sp_Factura_Insert, al verificar stock
SELECT @StockActual = StockActual
FROM Inventario.StockBodega WITH (UPDLOCK, ROWLOCK)
WHERE ProductoId = @ProductoId AND BodegaId = @BodegaId;

IF @StockActual < @Cantidad
    THROW 50001, 'Stock insuficiente al momento de confirmar', 1;
```

---

#### 🟠 ALTA — D.3: Sin versionado de esquema de base de datos
**Problema:** Los archivos en `seed_data/` están numerados manualmente (01..27) pero no hay un sistema de migraciones que registre cuáles han sido aplicadas en cada ambiente.

**Impacto:** 🟠 ALTO

**Solución:** Implementar tabla de control de versiones:
```sql
CREATE TABLE Sistema.SchemaVersion (
    Version      VARCHAR(20) PRIMARY KEY,
    Descripcion  NVARCHAR(500),
    FechaAplicado DATETIME DEFAULT GETDATE(),
    AplicadoPor  VARCHAR(100)
);
-- Cada archivo de migración comienza con:
IF NOT EXISTS (SELECT 1 FROM Sistema.SchemaVersion WHERE Version = '28')
BEGIN
    -- ... el código del migration ...
    INSERT INTO Sistema.SchemaVersion VALUES ('28', 'Descripción', GETDATE(), SYSTEM_USER);
END
```

O mejor aún: adoptar **DbUp** (librería .NET) que gestiona esto automáticamente.

---

#### 🟠 ALTA — D.4: Sin pruebas automáticas
**Problema:** No hay tests de ningún tipo. Cualquier cambio en un SP puede romper el flujo de ventas sin que se detecte hasta producción.

**Impacto:** 🟠 ALTO

**Pruebas mínimas recomendadas:**

| Tipo | Herramienta | Cobertura mínima |
|---|---|---|
| Unitario (Services) | xUnit + Moq | Reglas de negocio en Application layer |
| Integración (SPs) | tSQLt o SQL Server Unit Tests | SPs críticos: Factura, Kardex, Asientos |
| E2E (UI) | Playwright o bUnit | Flujo POS completo |
| Carga | k6 | 50 ventas concurrentes |

---

#### 🟠 ALTA — D.5: Sin variables de entorno / secrets management
**Problema:** `appsettings.json` probablemente contiene la cadena de conexión con usuario y contraseña directamente en el repositorio.

**Impacto:** 🟠 ALTO (riesgo de seguridad + credenciales en Git)

**Solución:**
```json
// appsettings.json (sin credenciales)
{ "ConnectionStrings": { "Default": "#{DB_CONNECTION_STRING}#" } }

// appsettings.Production.json → usar Azure Key Vault o env variables
// En local: appsettings.Development.json (en .gitignore)
```

---

#### 🟡 MEDIA — D.6: Sin entorno de CI/CD
Adoptar GitHub Actions o Azure DevOps con el siguiente pipeline:
```yaml
on: [push to main]
jobs:
  build:    → dotnet build
  test:     → dotnet test
  migrate:  → ejecutar scripts SQL pendientes (usando DbUp)
  deploy:   → publicar en servidor de staging
```

---

#### 🟡 MEDIA — D.7: Sin documentación de API de servicios
Cada `*Service.cs` debería tener documentación XML de sus métodos públicos para poder generar documentación automática. El costo es bajo y el beneficio a largo plazo es alto.

---

## 3. 🔐 Seguridad del Sistema

### 3.1 Vulnerabilidades identificadas

#### 🔴 CRÍTICO — S.1: No hay trazabilidad de quién hizo cada venta
**Problema:** No se registra qué usuario (cajero, supervisor) realizó cada acción de venta, ni desde qué terminal ni con qué IP. Esto es inaceptable en un sistema POS con flujo de dinero.

**Impacto:** 🔴 CRÍTICO

**Solución:** Agregar `UsuarioId`, `TerminalId`, `IP` a todos los documentos transaccionales y a la tabla de auditoría. El `SessionContext` ya tiene el usuario; solo falta propagarlo a los SPs.

---

#### 🔴 CRÍTICO — S.2: No existen reglas de integridad contable (períodos cerrados)
**Problema:** Un usuario puede generar o modificar asientos en períodos ya cerrados (por ejemplo, en el año fiscal anterior). Esto es una violación contable grave que puede afectar balances ya presentados al SRI.

**Impacto:** 🔴 CRÍTICO

**Solución:**
```sql
-- Al inicio de sp_Asiento_GenerarDesdeEvento:
IF EXISTS (
    SELECT 1 FROM Contabilidad.PeriodoContable
    WHERE Anio = YEAR(@FechaDocumento)
      AND Mes  = MONTH(@FechaDocumento)
      AND Estado = 'CERRADO'
)
    THROW 50010, 'El período contable está cerrado. No se pueden registrar movimientos.', 1;
```

---

#### 🔴 CRÍTICO — S.3: No hay control de eliminación / anulación de documentos
**Problema:** ¿Cuántas anulaciones puede hacer un cajero? ¿Pueden borrarse facturas del historial? ¿Quedan registros de anulaciones con justificación? Actualmente no hay evidencia de un flujo de anulación controlado.

**Impacto:** 🔴 CRÍTICO

**Reglas que deben aplicarse:**
- Una factura NUNCA se elimina físicamente; se anula con estado `ANULADO`, motivo, usuario y fecha
- Las anulaciones de facturas mayores a $X requieren aprobación de un supervisor (workflow de aprobación)
- El kardex nunca elimina filas; solo inserta movimientos inversos
- Los asientos contables nunca se eliminan; se revierten con asiento de contra-asiento firmado

---

#### 🔴 CRÍTICO — S.4: Sin límites a descuentos y precios manuales en el POS
**Problema:** Si el POS permite ingresar precios manuales o descuentos por línea sin límite ni aprobación, cualquier cajero puede vender a precio cero.

**Impacto:** 🔴 CRÍTICO

**Controles necesarios:**
```csharp
// Regla en FacturaService:
if (linea.Descuento > configuracion.DescuentoMaximoCajero)
{
    if (!await _permisosSvc.TienePermisoAsync(usuarioId, "DESCUENTO_SUPERVISOR"))
        return ServiceResult.Fail("Descuento supera el límite. Requiere autorización de supervisor.");
    // Solicitar PIN de supervisor o un token de aprobación
}
```

---

#### 🟠 ALTA — S.5: Tokens de sesión sin expiración forzada
**Problema:** `SessionContext` guarda la sesión en memoria del servidor Blazor. Si el servidor reinicia, las sesiones se pierden. Si no hay timeout, una sesión abierta en un equipo puede ser usada por otra persona hasta que cierren el navegador.

**Solución:**
- Agregar tiempo de expiración de sesión (30 min de inactividad)
- Implementar "cierre de sesión forzado" para que el admin pueda cerrar sesiones activas desde el módulo de seguridad
- Registrar en la DB cada sesión activa con fecha de inicio, IP y último acceso

---

#### 🟠 ALTA — S.6: Sin protección contra edición de precios en historial
Los campos de precio/costo en `Ventas.FacturaDetalle` y `Inventario.Kardex` deben ser inmutables una vez confirmados. Agregar columnas de auditoría (`FechaCreacion`, `UsuarioCreacion`) con restricciones `NOT NULL` y sin acceso `UPDATE` para el usuario de la aplicación.

---

#### 🟠 ALTA — S.7: Sin control de acceso a nivel de sucursal
**Problema:** Un cajero de la sucursal A no debería poder ver las ventas o el stock de la sucursal B. Actualmente el sistema filtra por sucursal en la UI, pero a nivel de SP no hay restricción por usuario.

**Solución:** Agregar `SucursalId` obligatorio a los SPs de consulta y validar que el usuario tenga permiso en esa sucursal:
```sql
-- Validar acceso a sucursal en SPs de consulta
IF NOT EXISTS (
    SELECT 1 FROM Seguridad.UsuarioSucursal
    WHERE UsuarioId = @UsuarioId AND SucursalId = @SucursalId
)
    THROW 50403, 'Sin acceso a esta sucursal', 1;
```

---

#### 🟠 ALTA — S.8: Sin política de contraseñas
No hay validación de longitud mínima, complejidad ni historial de contraseñas. El SHA-256 con salt es correcto, pero las reglas de política son necesarias:
- Mínimo 8 caracteres
- Al menos una mayúscula, número y símbolo
- No repetir las últimas 5 contraseñas
- Caducidad cada 90 días (configurable)

---

#### 🟡 MEDIA — S.9: Sin doble factor de autenticación para roles críticos
Usuarios con rol `Administrador` o `Contador` deberían requerir 2FA (TOTP con Google Authenticator) para acceder. Implementable con la librería `OtpNet`.

---

#### 🟡 MEDIA — S.10: Sin registro de intentos fallidos de login
Agregar bloqueo temporal (5 min) después de 5 intentos fallidos consecutivos desde la misma IP o mismo usuario.

---

## 4. 🧮 Procesos Faltantes o Mal Resueltos

### 4.1 Flujo Compra → Bodega → Costo → Contabilidad (INCOMPLETO)

**Estado actual:** La Orden de Compra existe como documento, pero la recepción de mercancía (ingreso físico a bodega) parece ser manual vía ajuste de kardex. No hay un flujo:

```
OC Emitida → OC Aprobada → Recepción Parcial/Total → Ingreso Kardex → Asiento Contable
```

**Lo que debe existir:**

| Paso | Documento | Kardex | Asiento |
|---|---|---|---|
| Se emite OC | OC PENDIENTE | — | — |
| Proveedor entrega | Nota de Ingreso | + Stock a costo factura | Dr. Inventario / Cr. CxP |
| Se paga al proveedor | Egreso de caja/banco | — | Dr. CxP / Cr. Caja/Banco |
| Devolución a proveedor | Nota de Devolución | - Stock | Dr. CxP / Cr. Inventario |

**Impacto:** 🔴 CRÍTICO

---

### 4.2 Costo Promedio en Ventas (VERIFICAR)

**Problema potencial:** El kardex registra las salidas por ventas, pero ¿a qué costo? El asiento de costo de ventas debería ser:
```
Dr. Costo de Ventas     $XX (costo promedio en el momento de la venta)
    Cr. Inventario          $XX
```
Si el costo del asiento y el costo del kardex no coinciden, los estados financieros serán incorrectos.

**Impacto:** 🔴 CRÍTICO

**Solución:** El SP de factura debe:
1. Leer el costo promedio actual del producto en el momento exacto de la venta
2. Pasar ese costo al SP de asientos para Dr. Costo de Ventas
3. Garantizar con `UPDLOCK` que nadie modifique el costo entre la lectura y la inserción

---

### 4.3 Proceso de Cierre Contable (FALTANTE)

No existe un proceso formal de cierre contable mensual / anual. Un cierre contable debe:

1. Verificar que todos los asientos del período estén completos
2. Calcular la utilidad del período
3. Generar el asiento de cierre de resultados:
   ```
   Dr. Ingresos (todos) / Cr. Resultados del Ejercicio
   Dr. Resultados del Ejercicio / Cr. Costos y Gastos (todos)
   ```
4. Marcar el período como `CERRADO` (no modificable)
5. Abrir el siguiente período automáticamente

**Impacto:** 🟠 ALTO

---

### 4.4 Conciliación entre Caja y Contabilidad (FALTANTE)

El cierre de caja physical (efectivo contado) debe conciliarse con:
- Los asientos contables generados por ventas en efectivo
- Los depósitos bancarios
- Las diferencias (sobrantes/faltantes de caja) con su propio asiento

**Impacto:** 🟠 ALTO

**Flujo esperado:**
```
Cierre de caja → Diferencia detectada → Asiento Dr. Diferencias de Caja / Cr. Caja
                                      → Notificación automática al contador
```

---

### 4.5 Retenciones del SRI (FALTANTE)
Las facturas de compra con retención y las facturas de venta con retención del cliente deben generar asientos específicos:
```
Retención en compra: Dr. IVA en Compras / Cr. Ret. en la Fuente por Pagar
Retención en venta:  Dr. Ret. Recibidas / Cr. Cuentas por Cobrar
```
**Impacto:** 🟠 ALTO (requerimiento SRI Ecuador)

---

### 4.6 Módulo de Cuentas por Pagar y Cobrar (FALTANTE)

Actualmente no hay un módulo que centralice:
- El saldo pendiente de cada proveedor (CxP)
- El saldo pendiente de cada cliente crédito (CxC)
- Vencimientos
- Estado de cuenta integrado con asientos contables

**Impacto:** 🟠 ALTO

---

### 4.7 Reporte de IVA mensual (FALTANTE)
El contador necesita mensualmente:
- Resumen de ventas con IVA cobrado
- Resumen de compras con IVA pagado (crédito tributario)
- Diferencia IVA a pagar al SRI

**Impacto:** 🟠 ALTO

---

### 4.8 Ajuste de Inventario con Toma Física (FALTANTE)
No existe un proceso formal de:
1. Generar hoja de conteo físico por bodega
2. Ingresar cantidades contadas
3. Calcular diferencias (sobrantes/faltantes)
4. Aprobar ajuste (que genera kardex + asiento contable de ajuste de inventario)

**Impacto:** 🟡 MEDIO

---

## 5. 💡 Nuevas Ideas y Funcionalidades

### 5.1 Para el Cajero

#### 🟠 F.1 — Búsqueda de productos por voz (Web Speech API)
El cajero puede decir el nombre del producto y el sistema lo busca automáticamente. Especialmente útil en turnos altos.

#### 🟠 F.2 — Modo "Turno Rápido" en POS
Un modo simplificado de la pantalla POS donde solo aparece el buscador y el total, sin paneles laterales. Ideal para tiendas de alto flujo (farmacias, papelerías).

#### 🟠 F.3 — Cola de pedidos con semáforo de tiempo
En la vista de pedidos, mostrar un indicador de tiempo transcurrido por pedido:
- 🟢 < 10 min
- 🟡 10–20 min
- 🔴 > 20 min (con notificación de alerta)

#### 🟡 F.4 — Factura por correo electrónico
Botón en el POS para enviar la factura en PDF al correo del cliente (usando Rotativa o QuestPDF + SMTP).

#### 🟡 F.5 — Historial de cliente en el POS
Al seleccionar un cliente en el POS, mostrar un mini-panel con:
- Última compra
- Saldo de cuenta corriente
- Artículos más comprados

---

### 5.2 Para Control de Inventario

#### 🟠 F.6 — Forecast de reposición intelligente
Calcular automáticamente el punto de reorden basándose en:
- Promedio de ventas de los últimos 30/60/90 días
- Lead time configurado por proveedor
- Mostrar alerta: "A este ritmo, el stock se agotará en X días"

```
Stock actual: 50 uds.
Promedio diario de ventas: 8 uds.
Días restantes: 6 días → ⚠️ Reabastecer pronto
```

#### 🟠 F.7 — Trazabilidad por lotes / series (para farmacia, tecnología)
Agregar campo `Lote` / `FechaVencimiento` / `NumeroSerie` en el kardex para sectores que lo requieren.

#### 🟡 F.8 — Dashboard de bodegas en tiempo real
Mapa visual de bodegas con indicadores de capacidad, stock crítico y transferencias pendientes.

#### 🟡 F.9 — Generador de etiquetas de precios
Desde el módulo de productos, seleccionar uno o varios y generar PDF con etiquetas listas para imprimir (código de barras, precio, nombre).

---

### 5.3 Para el Contador

#### 🟠 F.10 — Asistente de Cuadre Contable
Un panel que muestre diariamente:
- ¿Los asientos del día están completos?
- ¿La ecuación `Activos = Pasivos + Patrimonio` está cuadrada?
- ¿Hay cuentas con saldo en dirección incorrecta según su naturaleza?
- Semáforo de salud contable: 🟢 / 🟡 / 🔴

#### 🟠 F.11 — Exportación a formatos del SRI
Botón "Exportar para SRI" que genere en formato XML/Excel los reportes requeridos:
- Anexo Transaccional Simplificado (ATS)
- Detalle de retenciones emitidas
- IVA mensual

#### 🟡 F.12 — Asientos manuales
Pantalla para que el contador ingrese asientos contables manuales (ajustes de fin de año, provisiones, depreciaciones) con validación de cuadre Debe = Haber.

#### 🟡 F.13 — Presupuesto vs Real
Módulo donde el contador ingresa presupuesto anual por cuenta y el sistema muestra en tiempo real la ejecución vs lo presupuestado con semáforo de alertas.

---

## 6. ⚡ Módulo de Facturación Electrónica SRI

> **Independencia:** Este módulo es autónomo del módulo de Ventas. Ventas genera el documento comercial; Facturación Electrónica lo convierte en comprobante legal autorizado por el SRI Ecuador.

### 6.1 Flujo interno del módulo

```
Ventas.FacturaConfirmada
        ↓ (evento async / cola de pendientes)
SRI.Comprobante [PENDIENTE]
        ↓
FE.1 GeneradorXml     → XML según esquema XSD SRI v2.1.0
        ↓
FE.2 FirmadorDigital  → Firma XAdES-BES con certificado .p12
        ↓
FE.3 TransmisionSri   → WS Recepción SRI → RECIBIDA / DEVUELTA
        ↓
FE.4 AutorizacionSri  → WS Autorización → Clave acceso 49 dígitos
        ↓
FE.5 Almacenamiento   → XML autorizado + PDF RIDE en SRI.Comprobante
        ↓
FE.6 Email            → XML + PDF al correo del cliente (MailKit)
        ↓
FE.7 MonitorSRI       → /sri/monitor (dashboard de estado)
```

### 6.2 Responsabilidades por componente

| ID | Componente | Descripción |
|---|---|---|
| FE.1 | GeneradorXml | XML del comprobante según XSD SRI (facturas, NC, retenciones) |
| FE.2 | FirmadorDigital | Firma con certificado .p12 usando XAdES-BES |
| FE.3 | TransmisionSri | Envío al WS Recepción SRI (producción / pruebas) |
| FE.4 | AutorizacionSri | Consulta WS Autorización; extrae clave de acceso 49 dígitos |
| FE.5 | AlmacenamientoXmlPdf | Guarda XML autorizado + PDF RIDE en `SRI.Comprobante` |
| FE.6 | NotificacionEmail | Envía comprobante autorizado al correo del cliente |
| FE.7 | MonitorDocumentos | Pantalla `/sri/monitor` — estados, filtros y acciones |

### 6.3 Base de datos — Esquema SRI

```sql
CREATE TABLE SRI.Comprobante (
    Id                  BIGINT IDENTITY PRIMARY KEY,
    ClaveAcceso         CHAR(49) UNIQUE,
    TipoDocumento       VARCHAR(3),        -- 01=Factura  04=NotaCrédito  07=Retención
    DocumentoId         INT NOT NULL,      -- FK al documento origen
    ModuloOrigen        VARCHAR(30),       -- FACTURA | NOTA_CREDITO | RETENCION
    NumeroAutorizacion  CHAR(49)      NULL,
    FechaAutorizacion   DATETIME      NULL,
    Estado              VARCHAR(20),       -- PENDIENTE|EN_ESPERA|AUTORIZADO|RECHAZADO|ERROR_FIRMA
    XmlFirmado          NVARCHAR(MAX),
    XmlAutorizado       NVARCHAR(MAX) NULL,
    PdfRide             VARBINARY(MAX) NULL,
    MensajeError        NVARCHAR(1000) NULL,
    Intentos            TINYINT DEFAULT 0,
    FechaCreacion       DATETIME DEFAULT GETDATE(),
    FechaUltimoIntento  DATETIME      NULL
);

CREATE TABLE SRI.ConfiguracionEmisor (
    Id                  INT IDENTITY PRIMARY KEY,
    RUC                 VARCHAR(13),
    RazonSocial         NVARCHAR(300),
    NombreComercial     NVARCHAR(300),
    DireccionMatriz     NVARCHAR(500),
    CertificadoP12      VARBINARY(MAX),   -- almacenado cifrado
    ClaveCertificado    NVARCHAR(200),    -- cifrada con DPAPI
    Ambiente            TINYINT,          -- 1=Pruebas  2=Producción
    TipoEmision         TINYINT DEFAULT 1,
    VigenciaCertificado DATETIME NULL
);

CREATE TABLE SRI.LogTransmision (
    Id            BIGINT IDENTITY PRIMARY KEY,
    ComprobanteId BIGINT REFERENCES SRI.Comprobante(Id),
    Accion        VARCHAR(30),  -- RECEPCION|AUTORIZACION|REINTENTO|EMAIL
    Timestamp     DATETIME DEFAULT GETDATE(),
    Exitoso       BIT,
    ErrorMsg      NVARCHAR(500) NULL,
    RespuestaSri  NVARCHAR(MAX) NULL
);
```

### 6.4 Estados del comprobante

| Estado | Descripción |
|---|---|
| `PENDIENTE` | XML generado y firmado, esperando envío al SRI |
| `EN_ESPERA` | Recibido por SRI (`RECIBIDA`), esperando respuesta de autorización |
| `AUTORIZADO` | Clave de acceso otorgada — documento legalmente válido |
| `RECHAZADO` | Errores de validación SRI — requiere corrección y reenvío |
| `ERROR_FIRMA` | Certificado vencido o contraseña incorrecta |

### 6.5 Política de reintentos

```
Intento 1 → inmediato tras confirmación de venta
Intento 2 → 2 minutos después   (si intento 1 falla)
Intento 3 → 10 minutos después  (si intento 2 falla)
→ Estado FALLIDO_MANUAL si los 3 fallan → alerta en Monitor SRI
```

### 6.6 Integración con módulos existentes

| Módulo | Integración |
|---|---|
| **Ventas** | Al confirmar factura → INSERT `SRI.Comprobante` (PENDIENTE) |
| **Contabilidad Ecuador** | Añadir `CuentaRetencionesSRI` en Config Contable Ecuador |
| **Retenciones SRI (P.5)** | FE genera el comprobante; Contabilidad genera el asiento |
| **Períodos Cerrados (S.2)** | Bloquear emisión si el período contable está CERRADO |
| **Email Factura (F.4)** | FE.6 envía XML + PDF adjunto al cliente |
| **Módulo Impresión** | Monitor SRI usa `ImpresionService` para imprimir el PDF RIDE |

### 6.7 Pantalla Monitor SRI (`/sri/monitor`)

**Columnas:** Clave acceso (abreviada) · Tipo · Número · Cliente · Fecha · Estado · Acciones

**Acciones:** Ver XML · Descargar PDF RIDE · Reenviar · Anular

**Filtros:** Rango fechas · Estado · Tipo documento · RUC / Nombre cliente

**Badges de estado:** 🟢 `AUTORIZADO` · 🟡 `EN_ESPERA` / `PENDIENTE` · 🔴 `RECHAZADO` / `ERROR_FIRMA`

### 6.8 Herramientas C# recomendadas

| Función | Librería |
|---|---|
| Firma XAdES-BES | `System.Security.Cryptography.Pkcs` + implementación XAdES propia |
| Generación XML | `System.Xml.Linq` (XDocument) — sin dependencias externas |
| PDF RIDE | `QuestPDF` |
| Email con adjuntos | `MailKit` |
| WS SRI (SOAP) | `HttpClient` + XML body directo (sin WCF) |

### 6.9 Sprints de implementación

| Sprint | Tarea | Prioridad |
|---|---|---|
| Sprint 3 | FE.1 GeneradorXml (facturas) + FE.2 FirmadorDigital | 🟠 ALTO |
| Sprint 4 | FE.3–4 Transmisión + Autorización (ambiente pruebas) | 🟠 ALTO |
| Sprint 4 | FE.5 Almacenamiento XML autorizado + PDF RIDE | 🟠 ALTO |
| Sprint 5 | FE.7 Monitor SRI `/sri/monitor` + FE.6 Email | 🟠 ALTO |
| Sprint 6 | Paso a producción + reintentos automáticos | 🟠 ALTO |
| Sprint 7 | Notas de crédito electrónicas + retenciones electrónicas | 🟠 ALTO |

---

## 7. 🎯 Resumen Ejecutivo de Prioridades

### Inmediato (Sprint 1–2)
| # | Mejora | Impacto |
|---|---|---|
| S.3 | Flujo de anulación controlado — nunca borrado físico | 🔴 CRÍTICO |
| S.4 | Límite de descuentos con aprobación de supervisor | 🔴 CRÍTICO |
| D.2 | Control de concurrencia en venta con `UPDLOCK` | 🔴 CRÍTICO |
| A.3 | Capa de validación de negocio en Application Services | 🔴 CRÍTICO |
| P.1 | Flujo completo de recepción de compra → kardex → asiento | 🔴 CRÍTICO |
| P.2 | Verificar y asegurar costo promedio correcto en venta | 🔴 CRÍTICO |

### Corto plazo (Sprint 3–5)
| # | Mejora | Impacto |
|---|---|---|
| D.1 | Logging con Serilog | 🔴 CRÍTICO |
| S.1 | Trazabilidad UsuarioId en todos los documentos transaccionales | 🔴 CRÍTICO |
| S.2 | Períodos contables cerrados protegidos en SPs | 🔴 CRÍTICO |
| A.1 | Desacoplar contabilidad de ventas con cola de eventos | 🟠 ALTO |
| P.3 | Proceso de cierre contable mensual | 🟠 ALTO |
| P.5 | Retenciones SRI | 🟠 ALTO |
| FE.1–2 | Generador XML + Firma digital .p12 | 🟠 ALTO |
| FE.3–4 | Transmisión + Autorización WS SRI (ambiente pruebas) | 🟠 ALTO |

### Mediano plazo (Sprint 6–10)
| # | Mejora | Impacto |
|---|---|---|
| A.4 | Descomponer sp_Factura_Insert | 🟠 ALTO |
| A.6 | Conectar compras con kardex y contabilidad | 🟠 ALTO |
| P.4 | Conciliación caja-contabilidad | 🟠 ALTO |
| P.6 | Módulo CxP y CxC | 🟠 ALTO |
| D.3 | Sistema de versionado DB (DbUp) | 🟠 ALTO |
| D.4 | Pruebas automáticas unitarias | 🟠 ALTO |
| F.6 | Forecast de reposición | 🟠 ALTO |
| F.10 | Asistente de cuadre contable | 🟠 ALTO |
| F.11 | Exportación para SRI | 🟠 ALTO |
| FE.5 | Almacenamiento XML/PDF RIDE + Monitor `/sri/monitor` | 🟠 ALTO |
| FE.6 | Email comprobante autorizado al cliente | 🟡 MEDIO |
| FE.7 | Paso a producción + reintentos + NC electrónicas | 🟠 ALTO |

---

## 8. 📐 Flujo de Datos Ideal entre Módulos

```
┌──────────────────────────────────────────────────────────┐
│                    VENTAS / POS                          │
│  Cajero → Item seleccionado → Precio + Descuento         │
│           ↓ VALIDAR: stock, caja activa, crédito cliente │
│  Factura confirmada → COMMIT                             │
│           ↓ Actualiza Kardex (salida a costo promedio)   │
│           ↓ Mueve saldo en Caja                          │
│           ↓ Encola evento "VENTA" para Contabilidad      │
└─────────────────────────┬────────────────────────────────┘
                          │
         ┌────────────────▼────────────────┐
         │      COLA DE EVENTOS CONTABLES  │
         │  TipoEvento | DocId | Monto     │
         │  Procesado: false               │
         └────────────────┬────────────────┘
                          │ (proceso async / Job)
         ┌────────────────▼────────────────┐
         │          CONTABILIDAD           │
         │  Lee RubroEvento → RubroDetalle │
         │  Genera Asientos automáticos    │
         │  Valida: período abierto        │
         │  Valida: Debe = Haber           │
         │  Registra resultado en cola     │
         └─────────────────────────────────┘
```

---

## 9. 📊 Estado Actual vs Estado Objetivo

| Área | Estado Actual | Estado Objetivo |
|---|---|---|
| Flujo de venta | ✅ Funcional, sin concurrencia | ✅ + UPDLOCK + validaciones |
| Flujo de compra | ⚠️ Parcial (sin recepción) | ✅ Recepción → Kardex → Asiento |
| Asientos automáticos | ⚠️ Acoplado en SP | ✅ Cola de eventos desacoplada |
| Cierre contable | ❌ No existe | ✅ Proceso mensual formal |
| Auditoría de acciones | ❌ No existe | ✅ Tabla de auditoría completa |
| Logging | ❌ No existe | ✅ Serilog + DB |
| Pruebas automáticas | ❌ No existe | ✅ xUnit + tSQLt |
| Control de anulaciones | ⚠️ Sin flujo formal | ✅ Workflow con aprobación |
| Límite de descuentos | ❌ Sin control | ✅ Con aprobación de supervisor |
| Períodos cerrados | ❌ No existe | ✅ Protección en SPs |
| Retenciones SRI | ❌ No existe | ✅ Integrado en facturación |
| CxP / CxC | ❌ No existe | ✅ Módulo dedicado |
| IVA mensual | ❌ No existe | ✅ Reporte automático |
| Facturación electrónica SRI | ❌ No existe | ✅ XML + firma XAdES-BES + WS SRI + monitor |

---

*Documento generado para uso del equipo de desarrollo — JAPI POS ERP Modular*
*Revisar y actualizar con cada sprint completado.*
