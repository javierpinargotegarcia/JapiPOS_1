# JAPI POS — ERP Modular

Sistema ERP de punto de venta construido con **.NET 8 + Blazor Server** y **SQL Server**, diseñado con arquitectura limpia por módulos de negocio.

---

## Stack Tecnológico

| Capa | Tecnología |
|---|---|
| Frontend | Blazor Server (.NET 8) — componentes Razor interactivos |
| Backend | C# 12 / .NET 8 — servicios y repositorios |
| Base de datos | SQL Server (schemas por módulo, Stored Procedures) |
| ORM | ADO.NET puro (sin EF Core) — control total sobre SQL |
| Seguridad | SHA-256 + salt aleatorio (32 bytes) |
| Arquitectura | Clean Architecture — Domain / Application / Infrastructure |
| Excel export | ClosedXML 0.102.3 |

---

## Módulos del Sistema

| Módulo | Pantallas principales | Estado |
|---|---|---|
| **Seguridad** | Usuarios, Roles y Permisos (bulk por módulo/sistema) | ✅ Completo |
| **Inventario** | Productos, Categorías, Bodegas, Kardex, Transferencias, Stock Bajo | ✅ Completo |
| **Clientes** | Clientes, Cuenta Corriente | ✅ Completo |
| **Compras** | Proveedores, Órdenes de Compra | ✅ Completo |
| **Ventas** | POS (escritorio + móvil), Factura Directa, Pedidos (escritorio + móvil), Historial, Caja, Sucursales, Terminales POS | ✅ Completo |
| **Informes** | Stock, Valorización, Movimientos, Compras, Cierres de Caja, Cierres General, Clientes | ✅ Completo |
| **Dashboard** | KPIs de ventas del día, pedidos pendientes, OC pendientes, stock bajo, sesiones caja | ✅ Completo |
| **Configuración** | Config por módulo, Terminales POS | ✅ Completo |

---

## Funcionalidades destacadas

### POS y Ventas
- **Vista Escritorio** y **Vista Móvil** (nueva pestaña, misma sesión sin re-login)
- Módulo de caja con apertura, cierre y movimientos
- Asignación de terminal POS por equipo físico (localStorage)
- Pedidos con flujo: PENDIENTE → APROBADO → FACTURADO / ANULADO
- Historial de ventas con paginación y detalle en popup

### Inventario
- Kardex con importación/exportación Excel
- Transferencias entre bodegas con filtros por Sucursal/Documento/Usuario y paginación
- Informes con exportación a Excel

### Excel Export
Todos los informes principales tienen botón **📥 Excel**:
- InformeStock, InformeMovimientos, InformeCompras, InformeCierresCaja, InformeGeneralCierres

### Paginación
Componente `Paginador.razor` reutilizable aplicado a:
- Historial de Ventas, Pedidos, Transferencias

### Roles y Permisos
- Permisos por pantalla (Leer/Crear/Editar/Eliminar/Exportar)
- **Bulk por módulo**: checkbox en el encabezado de cada módulo
- **Bulk sistema**: botones "Conceder todo" / "Revocar todo"

---

## Requisitos

- .NET SDK 8.0 o superior
- SQL Server 2019+ (o SQL Server Express / LocalDB)
- Visual Studio 2022 o VS Code con extensión C#

---

## Configuración Inicial

### 1. Base de datos

Ejecutar los scripts SQL en SSMS **en este orden**:

```
src/Pos.Database/tables/
  01_seguridad_roles.sql
  02_seguridad_usuarios.sql
  03_seguridad_menu.sql
  04_inventario_productos.sql
  05_ventas_clientes_caja.sql
  06_compras.sql

src/Pos.Database/stored_procedures/
  Seguridad/sp_Usuario_CRUD.sql
  Seguridad/sp_Usuario_GetByCredentials.sql
  Seguridad/sp_Menu_GetByRol.sql
  Seguridad/sp_Rol_CRUD.sql
  Seguridad/sp_Permiso_CRUD.sql
  Inventario/sp_Categoria_CRUD.sql
  Inventario/sp_UnidadMedida_CRUD.sql
  Inventario/sp_Bodega_CRUD.sql
  Inventario/sp_Producto_CRUD.sql
  Inventario/sp_Kardex_CRUD.sql
  Inventario/sp_Transferencia_CRUD.sql
  Clientes/sp_Cliente_CRUD.sql
  Compras/sp_Proveedor_CRUD.sql
  Compras/sp_OrdenCompra_CRUD.sql
  Ventas/06_ventas_schema_update.sql
  Ventas/sp_Caja_CRUD.sql
  Ventas/sp_Sucursal_CRUD.sql
  Ventas/sp_Pedido_CRUD.sql
  Ventas/sp_Factura_CRUD.sql

src/Pos.Database/seed_data/
  01_seed_seguridad.sql            ← Usuario admin + roles base
  03_seed_compras_menu.sql
  07_seed_ventas_menu.sql
  08_fix_ventas_menu_historial.sql
  09_seed_seguridad_menu.sql
  11_migration_sucursales.sql      ← Tabla Sucursales + FK en Facturas
  12_seed_ventas_sucursales_menu.sql
```

### 2. Cadena de conexión

Editar `src/Pos.Web/appsettings.json`:

```json
{
  "ConnectionStrings": {
    "PosDatabase": "Server=.;Database=Ventas;Trusted_Connection=True;TrustServerCertificate=True;"
  }
}
```

### 3. Compilar y ejecutar

```bash
dotnet restore Pos.ERP.sln
dotnet build Pos.ERP.sln -c Debug
dotnet run --project src/Pos.Web/Pos.Web.csproj
```

Navegar a: `https://localhost:5001`

**Credenciales por defecto:** `admin` / `admin123`

---

## Publicar

```bash
dotnet publish Pos.ERP.sln -c Release -o ./publish
```

---

## Estructura de Carpetas

```
ErpModular/
├── src/
│   ├── Shared/                          ← Clases base compartidas
│   ├── Modules/
│   │   ├── Seguridad/                   ← Auth, usuarios, roles, permisos
│   │   ├── Inventario/                  ← Productos, bodegas, kardex
│   │   ├── Clientes/                    ← CRM básico
│   │   ├── Compras/                     ← Proveedores, órdenes
│   │   └── Ventas/                      ← Facturación, POS, caja
│   ├── Pos.Web/                         ← App Blazor Server
│   │   ├── Components/
│   │   │   ├── Layout/                  ← MainLayout, MobilePOSLayout, NavMenu
│   │   │   ├── Pages/                   ← Páginas por módulo
│   │   │   └── Shared/                  ← Paginador.razor
│   │   ├── Core/                        ← SessionContext, SessionStorageService, ExcelExportService
│   │   └── wwwroot/                     ← app.css, app.js (terminalStore, sessionStore)
│   └── Pos.Database/                    ← Scripts SQL (tablas, SPs, seeds)
├── README.md
└── ARQUITECTURA.md
```

---

## Convenciones del Proyecto

- Cada módulo sigue **Domain → Application → Infrastructure**
- Los repositorios solo llaman **Stored Procedures** — no SQL inline
- Los servicios validan reglas de negocio antes de llamar al repositorio
- El menú de navegación es **dinámico** (tabla `Seguridad.Menu` en BD)
- Los permisos se asignan **por rol y por pantalla** (no por usuario individual)
- Soft-delete en todas las entidades principales (campo `Activo`)
- Sesión de usuario en `localStorage` para persistir entre pestañas (`SessionStorageService`)
- Terminal POS asignada por equipo en `localStorage` (`terminalStore` en `app.js`)
- Excel export mediante `ExcelExportService` + ClosedXML + función JS `descargarArchivo`
