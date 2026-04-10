using Pos.Web;
using Serilog;
using Serilog.Events;

// Módulo Seguridad
using Seguridad.Application.Interfaces;
using Seguridad.Application.Services;
using Seguridad.Infrastructure.Repositories;
// Módulo Inventario
using Inventario.Application.Interfaces;
using Inventario.Application.Services;
using Inventario.Infrastructure.Repositories;

// Módulo Clientes
using Clientes.Application.Interfaces;
using Clientes.Application.Services;
using Clientes.Infrastructure.Repositories;

// Módulo Compras
using Compras.Application.Interfaces;
using Compras.Application.Services;
using Compras.Infrastructure.Repositories;

// Módulo Contabilidad
using Contabilidad.Application.Interfaces;
using Contabilidad.Application.Services;
using Contabilidad.Infrastructure.Repositories;

// Módulo Ventas
using Ventas.Application.Interfaces;
using Ventas.Application.Services;
using Ventas.Infrastructure.Repositories;

// Shared
using Shared.Infrastructure.Data;

using Pos.Web.Core;

var builder = WebApplication.CreateBuilder(args);

// -------------------------------------------------------
// D.1 — SERILOG: logging estructurado a archivo rotativo
// -------------------------------------------------------
Log.Logger = new LoggerConfiguration()
    .MinimumLevel.Information()
    .MinimumLevel.Override("Microsoft", LogEventLevel.Warning)
    .MinimumLevel.Override("Microsoft.AspNetCore", LogEventLevel.Warning)
    .Enrich.FromLogContext()
    .WriteTo.Console(outputTemplate: "{Timestamp:HH:mm:ss} [{Level:u3}] {Message:lj}{NewLine}{Exception}")
    .WriteTo.File(
        path: "logs/erp-.log",
        rollingInterval: RollingInterval.Day,
        retainedFileCountLimit: 7,   // 1 semana — archivos más viejos se eliminan automáticamente
        outputTemplate: "{Timestamp:yyyy-MM-dd HH:mm:ss} [{Level:u3}] {Message:lj}{NewLine}{Exception}")
    .CreateLogger();

builder.Host.UseSerilog();

// -------------------------------------------------------
// BLAZOR SERVER
// -------------------------------------------------------
builder.Services.AddRazorComponents()
    .AddInteractiveServerComponents(options =>
    {
        options.DetailedErrors = builder.Environment.IsDevelopment();
    });

builder.Services.AddHttpContextAccessor(); // S.1 — para capturar IP en auditoría

var connectionString = builder.Configuration.GetConnectionString("PosDatabase")
    ?? throw new InvalidOperationException("Connection string 'PosDatabase' no encontrada en appsettings.json.");

// -------------------------------------------------------
// INFRAESTRUCTURA COMPARTIDA
// -------------------------------------------------------
builder.Services.AddSingleton<IDbConnectionFactory>(_ =>
    new DbConnectionFactory(connectionString));

// -------------------------------------------------------
// MÓDULO SEGURIDAD
// -------------------------------------------------------
builder.Services.AddScoped<IUsuarioRepository,      UsuarioRepository>();
builder.Services.AddScoped<IMenuRepository,         MenuRepository>();
builder.Services.AddScoped<IRolRepository,          RolRepository>();
builder.Services.AddScoped<IPermisoRepository,      PermisoRepository>();
builder.Services.AddScoped<IUsuarioLocalRepository, UsuarioLocalRepository>();
builder.Services.AddScoped<IAuditoriaRepository,    AuditoriaRepository>();  // S.1
builder.Services.AddScoped<IConfigSesionRepository, ConfigSesionRepository>(); // S.5
builder.Services.AddScoped<ISesionActivaRepository, SesionActivaRepository>(); // S.5
builder.Services.AddScoped<UsuarioService>();
builder.Services.AddScoped<MenuService>();
builder.Services.AddScoped<RolService>();
builder.Services.AddScoped<PermisoService>();
builder.Services.AddScoped<UsuarioLocalService>();
builder.Services.AddScoped<AuditoriaService>();                               // S.1

// -------------------------------------------------------
// MÓDULO INVENTARIO
// -------------------------------------------------------
builder.Services.AddScoped<IProductoRepository,      ProductoRepository>();
builder.Services.AddScoped<ICategoriaRepository,     CategoriaRepository>();
builder.Services.AddScoped<IUnidadMedidaRepository,  UnidadMedidaRepository>();
builder.Services.AddScoped<IBodegaRepository,        BodegaRepository>();
builder.Services.AddScoped<IKardexRepository,              KardexRepository>();
builder.Services.AddScoped<ITransferenciaRepository,       TransferenciaRepository>();
builder.Services.AddScoped<ISecuenciaDocumentoRepository,  SecuenciaDocumentoRepository>();
builder.Services.AddScoped<ProductoService>();
builder.Services.AddScoped<CategoriaService>();
builder.Services.AddScoped<UnidadMedidaService>();
builder.Services.AddScoped<BodegaService>();
builder.Services.AddScoped<KardexService>();
builder.Services.AddScoped<TransferenciaService>();
builder.Services.AddScoped<SecuenciaDocumentoService>();

// -------------------------------------------------------
// MÓDULO CLIENTES
// -------------------------------------------------------
builder.Services.AddScoped<IClienteRepository, ClienteRepository>();
builder.Services.AddScoped<ClienteService>();

// -------------------------------------------------------
// MÓDULO COMPRAS
// -------------------------------------------------------
builder.Services.AddScoped<IProveedorRepository,       ProveedorRepository>();
builder.Services.AddScoped<IOrdenCompraRepository,     OrdenCompraRepository>();
builder.Services.AddScoped<IDevolucionCompraRepository,DevolucionCompraRepository>();
builder.Services.AddScoped<ProveedorService>();
builder.Services.AddScoped<OrdenCompraService>();
builder.Services.AddScoped<DevolucionCompraService>();

// -------------------------------------------------------
// MÓDULO VENTAS
// -------------------------------------------------------
builder.Services.AddScoped<IFacturaRepository,          FacturaRepository>();
builder.Services.AddScoped<IPedidoRepository,           PedidoRepository>();
builder.Services.AddScoped<ISesionCajaRepository,       SesionCajaRepository>();
builder.Services.AddScoped<ISucursalRepository,         SucursalRepository>();
builder.Services.AddScoped<ITerminalPOSRepository,      TerminalPOSRepository>();
builder.Services.AddScoped<IDevolucionVentaRepository,  DevolucionVentaRepository>();
builder.Services.AddScoped<IStockConsultaRepository,    StockConsultaRepository>();
builder.Services.AddScoped<FacturaService>(sp =>
{
    var repo      = sp.GetRequiredService<IFacturaRepository>();
    var cajaRepo  = sp.GetRequiredService<ISesionCajaRepository>();
    var stockRepo = sp.GetRequiredService<IStockConsultaRepository>();
    // S.4: límite configurable de descuento (appsettings VentasConfig:DescuentoMaximoPct)
    var maxDto = builder.Configuration.GetValue<decimal>("VentasConfig:DescuentoMaximoPct", 30m);
    return new FacturaService(repo, cajaRepo, stockRepo, maxDto);
});
builder.Services.AddScoped<PedidoService>();
builder.Services.AddScoped<SesionCajaService>();
builder.Services.AddScoped<SucursalService>();
builder.Services.AddScoped<TerminalPOSService>();
builder.Services.AddScoped<DevolucionVentaService>();

// -------------------------------------------------------
// MÓDULO CONTABILIDAD
// -------------------------------------------------------
builder.Services.AddScoped<IPlanCuentasRepository,    PlanCuentasRepository>();
builder.Services.AddScoped<PlanCuentasService>();
builder.Services.AddScoped<IConfigContableRepository, ConfigContableRepository>(); // A.5
builder.Services.AddScoped<IRubroRepository, RubroRepository>();
builder.Services.AddScoped<RubroService>();
builder.Services.AddScoped<IRubroEventoRepository, RubroEventoRepository>();
builder.Services.AddScoped<RubroEventoService>();
builder.Services.AddScoped<IInformeContableRepository, InformeContableRepository>();
builder.Services.AddScoped<InformeContableService>();

// -------------------------------------------------------
// SESIÓN DE USUARIO
// Scoped = una instancia por circuito Blazor Server.
// -------------------------------------------------------
builder.Services.AddScoped<SessionContext>();
builder.Services.AddScoped<SessionStorageService>();
builder.Services.AddScoped<ExcelExportService>();

// MÓDULO IMPRESIÓN
builder.Services.AddScoped<Pos.Web.Core.Impresion.IImpresionRepository,
                           Pos.Web.Core.Impresion.ImpresionRepository>();
builder.Services.AddScoped<Pos.Web.Core.Impresion.ImpresionService>();

// S.5 — CircuitHandler: detecta cierre de pestaña y marca sesión inactiva en DB
builder.Services.AddScoped<Microsoft.AspNetCore.Components.Server.Circuits.CircuitHandler, SesionCircuitHandler>();

var app = builder.Build();

if (!app.Environment.IsDevelopment())
{
    app.UseExceptionHandler("/Error");
    app.UseHsts();
}

if (!app.Environment.IsDevelopment())
    app.UseHttpsRedirection();
app.UseStaticFiles();
app.UseAntiforgery();

app.MapRazorComponents<App>()
    .AddInteractiveServerRenderMode();

app.Run();
