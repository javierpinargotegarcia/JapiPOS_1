# JAPI POS — Arquitectura y Diseño del Sistema

---

## 1. Estructura de la Solución

```
Pos.ERP.sln
src/
├── Shared/
│   ├── Shared.Domain/
│   │   └── Common/
│   │       ├── EntityBase.cs          ← Id, Activo, FechaCreacion
│   │       └── ServiceBase.cs         ← ExecuteAsync + ServiceResult<T>
│   └── Shared.Infrastructure/
│       ├── Data/
│       │   ├── IDbConnectionFactory.cs
│       │   └── DbConnectionFactory.cs ← SqlConnection factory (Singleton)
│       └── Common/
│           └── RepositoryBase.cs      ← ExecuteReader / NonQuery / Scalar
│
├── Modules/
│   ├── Seguridad/     → Usuario, Rol, Permiso, MenuItem
│   ├── Inventario/    → Producto, Bodega, Categoria, MovimientoKardex, Transferencia
│   ├── Clientes/      → Cliente
│   ├── Compras/       → Proveedor, OrdenCompra, DetalleOrdenCompra
│   └── Ventas/        → Factura, Pedido, SesionCaja, MovimientoCaja, Sucursal
│
├── Pos.Web/           ← Blazor Server — Composition Root + UI
└── Pos.Database/      ← Scripts SQL (tablas, SPs, seeds, migraciones)
    ├── tables/
    ├── stored_procedures/
    └── seed_data/
```

Cada módulo tiene 3 proyectos:
```
[Modulo].Domain         → Entidades y objetos de valor (sin dependencias externas)
[Modulo].Application    → Interfaces + Servicios de aplicación
[Modulo].Infrastructure → Repositorios ADO.NET (implementan las interfaces)
```

---

## 2. Grafo de Dependencias

```
                    ┌─────────────────────────────────────────┐
                    │              Pos.Web (UI)                │
                    │  Program.cs = Composition Root (DI)      │
                    └────────┬────────────────────────┬────────┘
                             │ conoce servicios        │ registra repositorios
                    ┌────────▼────────┐      ┌────────▼──────────────┐
                    │  *.Application  │      │  *.Infrastructure      │
                    │  Services +     │◄─────│  Repositories          │
                    │  Interfaces     │      │  (ADO.NET + SPs)       │
                    └────────┬────────┘      └───────────────────────┘
                             │ depende de
                    ┌────────▼────────┐
                    │   *.Domain      │
                    │  Entidades      │
                    └────────┬────────┘
                             │ depende de
                    ┌────────▼────────┐
                    │  Shared.Domain  │
                    │  EntityBase     │
                    │  ServiceResult  │
                    └─────────────────┘

REGLA: Las flechas solo apuntan hacia abajo. Las capas internas nunca
       conocen las externas. Los módulos no se conocen entre sí.
```

---

## 3. Esquema de Base de Datos (Schemas SQL Server)

```
Ventas (database)
├── Seguridad.*          ← Roles, Usuarios, Menú, Permisos, RolMenu
├── Inventario.*         ← Productos, Categorias, Bodegas, Kardex, Transferencias
├── Clientes.*           ← Clientes
├── Compras.*            ← Proveedores, OrdenesCompra, DetallesOrdenCompra
├── Ventas.*             ← Facturas, DetallesFactura, Pedidos, Sucursales
└── Caja.*               ← SesionesCaja, MovimientosCaja
```

---

## 4. Pantallas del Sistema

### Seguridad
| Pantalla | Ruta | ViewModelTarget |
|---|---|---|
| Usuarios | `/seguridad/usuarios` | `UsuariosViewModel` |
| Roles y Permisos | `/seguridad/roles` | `RolesViewModel` |

### Inventario
| Pantalla | Ruta | ViewModelTarget |
|---|---|---|
| Productos | `/inventario/productos` | `ProductosViewModel` |
| Categorías | `/inventario/categorias` | `CategoriasViewModel` |
| Bodegas | `/inventario/bodegas` | `BodegasViewModel` |
| Unidades de Medida | `/inventario/unidades-medida` | `UnidadMedidaViewModel` |
| Kardex | `/inventario/kardex` | `KardexViewModel` |
| Transferencias | `/inventario/transferencias` | `TransferenciasViewModel` |
| Stock Bajo | `/inventario/stock-bajo` | `StockBajoViewModel` |
| Informe Stock | `/inventario/informes/stock` | `InformeStockViewModel` |
| Informe Valorización | `/inventario/informes/valorizacion` | `InformeValorizacionViewModel` |
| Informe Movimientos | `/inventario/informes/movimientos` | `InformeMovimientosViewModel` |

### Compras
| Pantalla | Ruta | ViewModelTarget |
|---|---|---|
| Proveedores | `/compras/proveedores` | `ProveedoresViewModel` |
| Órdenes de Compra | `/compras/ordenes` | `OrdenesCompraViewModel` |

### Ventas
| Pantalla | Ruta | ViewModelTarget |
|---|---|---|
| POS (escritorio) | `/ventas/pos` | `PuntoVentaViewModel` |
| POS (móvil, nueva pestaña) | `/ventas/pos/mobile` | — (layout MobilePOSLayout) |
| Factura Directa | `/ventas/factura-directa` | `FacturaDirectaViewModel` |
| Pedidos (escritorio) | `/ventas/pedidos` | `PedidosViewModel` |
| Pedidos (móvil, nueva pestaña) | `/ventas/pedidos/mobile` | — (layout MobilePOSLayout) |
| Historial de Ventas | `/ventas/historial` | `HistorialVentasViewModel` |
| Caja | `/ventas/caja` | `SesionCajaViewModel` |
| Sucursales | `/ventas/sucursales` | `SucursalesViewModel` |
| Terminales POS | `/ventas/config/terminales` | `TerminalPOSViewModel` |
| Informe Cierres Caja | `/ventas/informes/cierres-caja` | `InformeCierresCajaViewModel` |
| Informe General Cierres | `/ventas/informes/cierres-general` | `InformeGeneralCierresViewModel` |

### Compras — Informes
| Pantalla | Ruta | ViewModelTarget |
|---|---|---|
| Informe de Compras | `/compras/informes/proveedores` | `InformeComprasProvViewModel` |

### Clientes
| Pantalla | Ruta | ViewModelTarget |
|---|---|---|
| Clientes | `/clientes` | `ClientesViewModel` |

---

## 5. Flujo de Procesos

### 5.1 Autenticación

```
Usuario ingresa credenciales
        │
        ▼
Login.razor ──► UsuarioService.LoginAsync()
        │
        ├── 1. GetByCredencialesAsync(usuario, "") ← busca el registro para obtener salt
        │
        ├── 2. ComputeHash(password + salt)        ← SHA-256
        │
        ├── 3. GetByCredencialesAsync(usuario, hash) ← valida hash en BD
        │
        ├── 4. UpdateUltimoAccesoAsync()            ← fire & forget
        │
        ▼
SessionContext.IniciarSesion(usuario, menu)
        │
        ├── UsuarioActual = usuario (contiene RolId, RolNombre, RequiereCambioPassword)
        └── MenuItems = MenuService.GetMenuPorRolAsync(rolId) ← árbol de navegación
```

### 5.2 Sistema de Menú y Permisos

```
BD: Seguridad.Menu (catálogo de todas las pantallas)
        │
        ├── Seguridad.RolMenu   ─► qué pantallas VE cada rol (Activo=1)
        │                            ↑ se sincroniza automáticamente al guardar permisos
        │
        └── Seguridad.Permisos  ─► qué puede HACER cada rol en cada pantalla
                                    (PuedeLeer, PuedeCrear, PuedeEditar,
                                     PuedeEliminar, PuedeExportar)
                                     ↑ por pantalla (MenuId FK), no por módulo

Al guardar permisos (RolesPermisos.razor):
  sp_Permiso_Upsert × N pantallas
        │
        ▼
  sp_RolMenu_SyncDesdePermisos
        ├── Activa en RolMenu pantallas con ≥1 permiso
        ├── Desactiva pantallas sin ningún permiso
        ├── Activa grupos padre con hijo activo
        └── Desactiva grupos padre sin hijos activos

Nota: el menú del usuario se actualiza al volver a iniciar sesión.
```

### 5.3 Ciclo de Venta (Factura Directa)

```
FacturaDirecta.razor
        │
        ├── Selecciona Sucursal  ─► pre-selecciona la principal
        ├── Busca Cliente        ─► ClienteService.BuscarAsync()
        ├── Selecciona Bodega
        ├── Agrega productos     ─► ProductoService.BuscarAsync()
        └── Define forma de pago
        │
        ▼
FacturaService.InsertAsync(factura)
        │
        ▼
sp_Factura_Insert (transacción atómica)
        ├── Genera número: {CodEstab}-{PuntoEmis}-{000000001}
        │   o formato legado FAC-00001 si no hay sucursal
        ├── INSERT Ventas.Facturas
        ├── Por cada línea de detalle:
        │   ├── INSERT Ventas.DetallesFactura
        │   └── EXEC sp_Kardex_Registrar (SAL - VENTA)
        │       └── actualiza Inventario.Kardex + stock en Productos
        └── UPDATE cabecera con totales calculados
```

### 5.4 Ciclo de Compra (Orden de Compra → Recepción)

```
OrdenesCompra.razor
        │
        ├── Selecciona Proveedor
        ├── Agrega productos + cantidades + precios
        └── Estado inicial: PENDIENTE
        │
        ▼
Al recibir mercadería (botón Recibir):
OrdenCompraService.RecibirAsync()
        │
        ▼
sp_OrdenCompra_Recibir (transacción)
        ├── Valida estado PENDIENTE
        ├── Por cada línea:
        │   └── EXEC sp_Kardex_Registrar (ENT - COMPRA, afectaCosto=1)
        │       └── actualiza stock + recalcula costo promedio
        └── Estado → RECIBIDA
```

### 5.5 Ciclo de Caja

```
Apertura (GestionCaja.razor)
  SesionCajaService.AbrirAsync(montoApertura)
        │
        ▼
  sp_Caja_Abrir → INSERT SesionesCaja, Estado=ABIERTA

Durante el turno:
  ├── Ventas POS         → SesionCajaId se graba en cada Factura
  ├── INGRESO/EGRESO     → INSERT MovimientosCaja
  └── Consultar estado   → sp_Caja_GetEstado (calcula neto en tiempo real)

Cierre:
  sp_Caja_Cerrar
        ├── Suma ventas en efectivo del turno
        ├── Suma ingresos y egresos manuales
        ├── NetoEfectivo = Apertura + VentasEfectivo + Ingresos - Egresos
        ├── Diferencia   = MontoDeclarado - NetoEfectivo
        └── Estado → CERRADA
```

### 5.6 Flujo de Pedido → Factura

```
Pedidos.razor
        │
        ├── Crea pedido           → Estado: PENDIENTE
        ├── Edita / actualiza     → Estado: PENDIENTE
        └── Convierte a factura   → Pedidos.razor botón "Convertir"
        │
        ▼
sp_Pedido_Convertir (transacción)
        ├── Valida estado PENDIENTE
        ├── EXEC sp_Factura_Insert (con OUTPUT params para evitar INSERT-EXEC)
        │   └── genera factura completa + kardex
        └── Estado pedido → FACTURADO + graba FacturaId
```

---

## 6. Seguridad de Contraseñas

```
Crear / Resetear password:
  GenerateSalt()  → 32 bytes aleatorios → Base64
  ComputeHash()   → SHA-256(password + salt) → Base64
  BD almacena: PasswordHash + PasswordSalt

Verificar login (2 round-trips):
  1. GetByCredenciales(usuario, "")     → obtiene salt del usuario
  2. ComputeHash(passwordIngresado + salt)
  3. GetByCredenciales(usuario, hash)   → valida en BD
```

---

## 7. Convenciones de Código

| Convención | Regla |
|---|---|
| Repositorios | Solo llaman Stored Procedures. Sin SQL inline. |
| Servicios | Validan reglas de negocio. Llaman al repositorio. |
| Modelos | Propiedades PascalCase. Strings = `string.Empty` por defecto. |
| Soft-delete | Campo `Activo BIT`. Nunca DELETE físico en entidades principales. |
| Errores | `ServiceResult<T>` con `IsSuccess`, `ErrorMessage`, `Data`. |
| Nulos en SP | `DBNull.Value` para parámetros opcionales. |
| Menú dinámico | `ViewModelTarget` en BD → ruta en `NavMenu._rutas` dictionary. |
| Numeración facturas | `{CodEstab}-{PuntoEmis}-{Secuencial9}` si tiene sucursal. |

---

## 8. Mejoras Propuestas / Roadmap

### Alta prioridad

| Mejora | Descripción |
|---|---|
| **Impresión de facturas** | Generar PDF o ticket térmico (80mm) al emitir factura. Opciones: QuestPDF, FastReport. |
| **Facturación electrónica SRI** | Firmar XML con certificado digital, enviar al SRI (Ecuador). Integra con el campo RUC + códigos de sucursal ya implementados. |
| **Cambio de contraseña propio** | Pantalla para que el usuario cambie su password (RequiereCambioPassword=true redirige aquí). |
| **Verificación de permisos en UI** | Mostrar/ocultar botones (Crear, Editar, Eliminar) según `TienePermisoAsync(rolId, menuId, p => p.PuedeCrear)`. |

### Media prioridad

| Mejora | Descripción |
|---|---|
| ~~**Dashboard con KPIs reales**~~ | ✅ Implementado: KPIs de ventas del día, pedidos pendientes, OC pendientes, sesiones caja, stock bajo. |
| **Módulo de Cuentas por Cobrar** | Créditos a clientes, vencimientos, abonos parciales, estado de cuenta. |
| **Módulo de Cuentas por Pagar** | Deudas a proveedores vinculadas a órdenes de compra recibidas. |
| **Multi-bodega en POS** | Seleccionar bodega activa por sesión de caja. |
| **Descuentos globales en factura** | Descuento porcentual aplicado a toda la factura (además del descuento por línea). |
| **Lista de precios** | Precios distintos por tipo de cliente (REGULAR, VIP, MAYORISTA). |

### Baja prioridad / Futuro

| Mejora | Descripción |
|---|---|
| **Módulo de RRHH básico** | Empleados, turnos, horarios. |
| **API REST** | Exponer endpoints para integración con apps móviles o terceros. |
| **Notificaciones en tiempo real** | SignalR para alertar stock bajo, pedidos nuevos. |
| **Auditoría** | Tabla de log de cambios (quién modificó qué y cuándo). |
| **Backup automático** | Tarea programada de respaldo de BD. |
| **Tests unitarios** | xUnit + Moq para servicios de aplicación. |
| **Migración a microservicios** | Cada módulo ya tiene las capas listas para ser extraído. |

---

## 9. Cómo Agregar un Nuevo Módulo

```
1. Crear src/Modules/NuevoModulo/
   ├── NuevoModulo.Domain/
   ├── NuevoModulo.Application/
   └── NuevoModulo.Infrastructure/

2. Crear los 3 .csproj (copiar patrón de Clientes)

3. Agregar entidades en NuevoModulo.Domain
   namespace NuevoModulo.Domain.NuevoModulo;
   public class MiEntidad : EntityBase { ... }

4. Crear interfaz e implementación
   IRepository → RepositoryBase + SP
   Service     → ServiceBase + validaciones

5. Registrar en Program.cs
   builder.Services.AddScoped<IRepo, Repo>();
   builder.Services.AddScoped<MiService>();

6. Crear SPs SQL en src/Pos.Database/stored_procedures/NuevoModulo/

7. Agregar ítem de menú en BD (seed SQL)
   INSERT INTO Seguridad.Menu ...

8. Agregar ViewModelTarget → ruta en NavMenu.razor._rutas

9. Crear pantalla .razor en src/Pos.Web/Components/Pages/NuevoModulo/
```

**Ningún módulo existente se modifica. Cero contaminación cruzada.**

---

## 10. Orden de Ejecución de Scripts SQL

```
TABLAS (ejecutar una vez al crear la BD):
  01_seguridad_roles.sql
  02_seguridad_usuarios.sql
  03_seguridad_menu.sql
  04_inventario_productos.sql
  05_ventas_clientes_caja.sql
  06_compras.sql

STORED PROCEDURES (re-ejecutar al actualizar):
  Seguridad/sp_Usuario_CRUD.sql
  Seguridad/sp_Usuario_GetByCredentials.sql
  Seguridad/sp_Menu_GetByRol.sql        ← incluye sp_Permiso_GetByRolYMenu
  Seguridad/sp_Rol_CRUD.sql
  Seguridad/sp_Permiso_CRUD.sql         ← incluye sp_RolMenu_SyncDesdePermisos
  Inventario/*.sql
  Clientes/sp_Cliente_CRUD.sql
  Compras/*.sql
  Ventas/06_ventas_schema_update.sql
  Ventas/sp_Caja_CRUD.sql
  Ventas/sp_Sucursal_CRUD.sql
  Ventas/sp_Pedido_CRUD.sql
  Ventas/sp_Factura_CRUD.sql

SEEDS Y MIGRACIONES (ejecutar en orden numérico):
  01_seed_seguridad.sql
  03_seed_compras_menu.sql
  07_seed_ventas_menu.sql
  08_fix_ventas_menu_historial.sql
  09_seed_seguridad_menu.sql
  10_migration_permisos_por_pantalla.sql  ← migrar tabla Permisos
  11_migration_sucursales.sql             ← crear tabla Sucursales
  12_seed_ventas_sucursales_menu.sql
```
